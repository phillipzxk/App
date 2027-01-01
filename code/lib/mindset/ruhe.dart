import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ui/takt.dart';

import '../bereiche/glas.dart';
import '../checkin/checkin.dart';
import '../ui/coach_style.dart';
import '../ui/coach_widgets.dart';
import '../ui/umbau.dart';
import 'mindset_coach.dart';
import 'mindset_data.dart';
import 'mindset_logik.dart';
import 'mindset_ui.dart';

/// The breathing circle (in 5 s, out 5 s).
class Atemkreis extends StatefulWidget {
  const Atemkreis({super.key, this.size = 200, this.text});
  final double size;
  final String? text;

  @override
  State<Atemkreis> createState() => _AtemkreisState();
}

class _AtemkreisState extends State<Atemkreis>
    with SingleTickerProviderStateMixin {
  // Endless motion is off in widget tests (they wait for all animations).
  late final bool _lebendig = !WidgetsBinding.instance.runtimeType
      .toString()
      .contains('Test');
  late final _a = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
    value: .3,
  );

  @override
  void initState() {
    super.initState();
    if (_lebendig) _a.taktRepeat(reverse: true);
  }

  @override
  void dispose() {
    _a.taktDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    builder: (context, _) {
      final t = Curves.easeInOutSine.transform(_a.value);
      final r = widget.size * (.55 + .45 * t);
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: Center(
          child: Container(
            width: r,
            height: r,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0x66F5DFAE),
                  const Color(0x22E0BF7E),
                  CoachStyle.goldLight.withValues(alpha: 0),
                ],
                stops: const [0, .6, 1],
              ),
              border: Border.all(color: const Color(0x55F5DFAE)),
            ),
            child: widget.text == null
                ? null
                : Text(widget.text!, style: Glas.tText.copyWith(fontSize: 16)),
          ),
        ),
      );
    },
  );
}

/// Three minutes only breathing; everything else is locked until the
/// time is up.
class RuheModus extends StatefulWidget {
  const RuheModus({super.key, this.dauer = 180, required this.onFertig});
  final int dauer;
  final Future<void> Function() onFertig;

  @override
  State<RuheModus> createState() => _RuheModusState();
}

class _RuheModusState extends State<RuheModus> {
  late int _rest = widget.dauer;
  Timer? _uhr;
  bool get _fertig => _rest <= 0;

  @override
  void initState() {
    super.initState();
    _uhr = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _rest--);
      if (_fertig) {
        t.cancel();
        widget.onFertig();
      }
    });
  }

  @override
  void dispose() {
    _uhr?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gelaufen = widget.dauer - _rest;
    final atem = (gelaufen ~/ 5).isEven ? 'einatmen' : 'ausatmen';
    return PopScope(
      canPop: _fertig,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0907),
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Atemkreis(size: 240, text: _fertig ? 'Gut gemacht' : atem),
                const SizedBox(height: 28),
                GoldSchrift(
                  '${math.max(0, _rest) ~/ 60}:'
                  '${(math.max(0, _rest) % 60).toString().padLeft(2, '0')}',
                  key: const ValueKey('ruhe-zeit'),
                  style: Glas.tBig.copyWith(fontSize: 44),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _fertig ? Icons.lock_open : Icons.lock_outline,
                      size: 14,
                      color: Glas.soft,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _fertig
                            ? 'Drei Minuten nur für dich.'
                            : 'Alles andere ist gesperrt, bis die Zeit um ist',
                        style: Glas.tSoft,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 36),
                if (_fertig)
                  SizedBox(
                    width: 220,
                    child: GlasKnopf(
                      key: const ValueKey('ruhe-fertig'),
                      label: 'Zurück',
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  )
                else
                  TextButton(
                    key: const ValueKey('ruhe-abbrechen'),
                    onPressed: () {
                      _uhr?.cancel();
                      Navigator.of(context).pop();
                    },
                    child: Text(
                      'Abbrechen',
                      style: Glas.tSoft.copyWith(fontSize: 13),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the 3 minutes and saves the run when it reaches the end.
Future<void> starteRuhe(
  BuildContext context,
  MindsetUmfeld u, {
  int dauer = 180,
}) => Navigator.of(context).push(
  PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 700),
    pageBuilder: (_, _, _) => RuheModus(
      dauer: dauer,
      onFertig: () async {
        final d = u.stand.d;
        await u.stand.setze(d.copyWith(ruhe: [...d.ruhe, u.jetzt()]));
      },
    ),
    transitionsBuilder: (_, a, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
      child: ScaleTransition(
        scale: Tween(begin: 1.06, end: 1.0).animate(a),
        child: child,
      ),
    ),
  ),
);

class RuheSeite extends StatelessWidget {
  const RuheSeite({super.key, required this.u, this.dauer = 180});
  final MindsetUmfeld u;
  final int dauer;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: u.stand,
    builder: (context, _) {
      final w = ruheWoche(u.stand.d, u.jetzt());
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 18),
          Center(
            child: GestureDetector(
              key: const ValueKey('ruhe-start'),
              onTap: () => starteRuhe(context, u, dauer: dauer),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Atemkreis(size: 210),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.self_improvement,
                        size: 34,
                        color: CoachStyle.goldLight,
                      ),
                      const SizedBox(height: 4),
                      Text('Starten', style: Glas.tText.copyWith(fontSize: 17)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Danach ist für 3 Minuten alles gesperrt. Nur atmen.',
            textAlign: TextAlign.center,
            style: Glas.tSoft,
          ),
          Block(
            label: 'Diese Woche',
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      w.n == 0
                          ? 'Noch keine Ruhe genommen'
                          : '${w.n} Mal Ruhe genommen',
                      style: Glas.tText,
                    ),
                  ),
                  if (w.wann != null) Text(w.wann!, style: Glas.tSoft),
                ],
              ),
            ],
          ),
        ],
      );
    },
  );
}

/// Deine Werte (rated honestly once a week), calm habits to tick off and
/// the user's own practice.
class WerteSeite extends StatefulWidget {
  const WerteSeite({super.key, required this.u});
  final MindsetUmfeld u;

  @override
  State<WerteSeite> createState() => _WerteSeiteState();
}

class _WerteSeiteState extends State<WerteSeite> {
  MindsetUmfeld get u => widget.u;
  final _name = TextEditingController();
  final _wie = TextEditingController();
  final _gName = TextEditingController();
  final _gWann = TextEditingController();
  late final _praxis = TextEditingController(text: u.stand.d.praxis);

  @override
  void dispose() {
    for (final c in [_name, _wie, _gName, _gWann, _praxis]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: u.stand,
    builder: (context, _) {
      final d = u.stand.d;
      final woche = wocheVon(u.jetzt());
      final heute = dayKey(u.jetzt());
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Block(
            label: 'Wie gut hast du diese Woche danach gelebt?',
            children: [
              for (var i = 0; i < d.werte.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.werte[i].name, style: Glas.tText),
                            if (d.werte[i].wie.isNotEmpty)
                              Text(d.werte[i].wie, style: Glas.tSoft),
                          ],
                        ),
                      ),
                      for (var n = 1; n <= 5; n++)
                        _Note(
                          key: ValueKey('wert-$i-$n'),
                          n: n,
                          an: n <= (d.werte[i].noten[woche] ?? 0),
                          onTap: () => u.stand.setze(
                            d.copyWith(
                              werte: [
                                for (var j = 0; j < d.werte.length; j++)
                                  j == i
                                      ? d.werte[j].mitNote(woche, n)
                                      : d.werte[j],
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              if (d.werte.length < 5) ...[
                const SizedBox(height: 6),
                GlasFeld(
                  key: const ValueKey('wert-name'),
                  controller: _name,
                  hint: 'Ein Wert, z. B. Ruhig bleiben',
                ),
                const SizedBox(height: 8),
                GlasFeld(
                  key: const ValueKey('wert-wie'),
                  controller: _wie,
                  hint: 'Woran man es merkt (optional)',
                ),
                const SizedBox(height: 8),
                GlasKnopf(
                  key: const ValueKey('wert-dazu'),
                  label: 'Wert dazu',
                  ghost: true,
                  onTap: () {
                    final n = _name.text.trim();
                    if (n.isEmpty) return;
                    u.stand.setze(
                      d.copyWith(
                        werte: [
                          ...d.werte,
                          Wert(name: n, wie: _wie.text.trim()),
                        ],
                      ),
                    );
                    _name.clear();
                    _wie.clear();
                  },
                ),
              ],
            ],
          ),
          Block(
            label: 'Ruhe im Alltag',
            children: [
              for (var i = 0; i < d.gewohnheiten.length; i++)
                HakenZeile(
                  key: ValueKey('gewohnheit-$i'),
                  an: d.gewohnheiten[i].tage.contains(heute),
                  onTap: () => u.stand.setze(
                    d.copyWith(
                      gewohnheiten: [
                        for (var j = 0; j < d.gewohnheiten.length; j++)
                          j == i
                              ? d.gewohnheiten[j].umschalten(heute)
                              : d.gewohnheiten[j],
                      ],
                    ),
                  ),
                  titel: d.gewohnheiten[i].name,
                  unter: d.gewohnheiten[i].wann,
                  rechts: d.gewohnheiten[i].tage.contains(heute)
                      ? 'heute'
                      : 'offen',
                ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: GlasFeld(
                      key: const ValueKey('gewohnheit-name'),
                      controller: _gName,
                      hint: 'z. B. Lesen',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: GlasFeld(
                      key: const ValueKey('gewohnheit-wann'),
                      controller: _gWann,
                      hint: 'wann',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GlasKnopf(
                key: const ValueKey('gewohnheit-dazu'),
                label: 'Dazu',
                ghost: true,
                onTap: () {
                  final n = _gName.text.trim();
                  if (n.isEmpty) return;
                  u.stand.setze(
                    d.copyWith(
                      gewohnheiten: [
                        ...d.gewohnheiten,
                        RuheGewohnheit(name: n, wann: _gWann.text.trim()),
                      ],
                    ),
                  );
                  _gName.clear();
                  _gWann.clear();
                },
              ),
            ],
          ),
          Block(
            label: 'Deine Praxis',
            children: [
              Text(
                'Was dir Halt gibt, Glaube, Gebet oder Stille. Du legst fest, '
                'was es ist, ich erinnere nur.',
                style: Glas.tSoft.copyWith(fontSize: 13.5),
              ),
              const SizedBox(height: 8),
              GlasFeld(
                key: const ValueKey('praxis-feld'),
                controller: _praxis,
                hint: 'Deine Praxis in deinen Worten',
                zeilen: 2,
                onChanged: (t) =>
                    u.stand.setze(u.stand.d.copyWith(praxis: t.trim())),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class _Note extends StatelessWidget {
  const _Note({
    super.key,
    required this.n,
    required this.an,
    required this.onTap,
  });
  final int n;
  final bool an;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 26,
      height: 26,
      margin: const EdgeInsets.only(left: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: an ? CoachStyle.goldGradient : null,
        color: an ? null : const Color(0x12FFECC8),
      ),
      child: Text(
        '$n',
        style: Glas.tLabel.copyWith(
          fontSize: 12,
          color: an ? CoachStyle.goldInk : Glas.soft,
        ),
      ),
    ),
  );
}

/// Kopf frei (Entwurf 3, Phillip "ja" 2027-01-01, vault Umsetzung/Kopf
/// frei.md): a short dark full-screen moment. Write what goes through your
/// head, let go (the words sink into a root while you breathe), then three
/// personal sentences from the coach and one small step, which a tap puts
/// into "Heute dran". A text that sounds like a crisis gets the help hint
/// instead of a step.
class KopfFreiSeite extends StatefulWidget {
  const KopfFreiSeite({super.key, required this.u, this.erfolg = ''});
  final MindsetUmfeld u;

  /// What already works (e.g. days in a row), for the coach.
  final String erfolg;

  @override
  State<KopfFreiSeite> createState() => _KopfFreiSeiteState();
}

/// Always shown small under the answer.
const kopfFreiHilfe =
    'Geht es dir länger schlecht: Telefonseelsorge 0800\u00a0111\u00a00\u00a0111, '
    'kostenlos, rund um die Uhr.';

enum _KopfSchritt { schreiben, loslassen, antwort }

class _KopfFreiSeiteState extends State<KopfFreiSeite>
    with SingleTickerProviderStateMixin {
  MindsetUmfeld get u => widget.u;
  final _text = TextEditingController();
  var _stand = _KopfSchritt.schreiben;
  String _losgelassen = '';
  bool _fehler = false;
  KopfFreiAntwort? _antwort;

  /// The letting go: words sink, the root grows, one breath.
  late final _los = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );

  @override
  void dispose() {
    _text.dispose();
    _los.dispose();
    super.dispose();
  }

  Future<void> _loslassen() async {
    final t = _text.text.trim();
    if (t.isEmpty || _stand != _KopfSchritt.schreiben) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _losgelassen = t;
      _fehler = false;
      _stand = _KopfSchritt.loslassen;
    });
    _los.forward(from: 0);
    final (r, _) = await (
      u.coach.kopfFrei(
        u.profile,
        t,
        mindsetKontext(u.stand.d, u.jetzt()),
        widget.erfolg,
      ),
      // At least one breath, even when the coach is fast.
      Future<void>.delayed(const Duration(milliseconds: 4200)),
    ).wait;
    if (!mounted) return;
    if (r == null) {
      setState(() {
        _fehler = true;
        _stand = _KopfSchritt.schreiben;
      });
      return;
    }
    _text.clear();
    setState(() {
      _antwort = r;
      _stand = _KopfSchritt.antwort;
    });
  }

  bool _uebernommen(String schritt) =>
      u.stand.d.kopfSchrittAm(dayKey(u.jetzt()))?.text == schritt;

  Future<void> _machIchHeute(String schritt) async {
    if (_uebernommen(schritt)) return;
    final j = u.jetzt();
    // Half an hour from now, so it is the next thing on the arc.
    final minute = math.min(j.hour * 60 + j.minute + 30, 23 * 60 + 30);
    await u.stand.setze(
      u.stand.d.copyWith(
        kopfSchritt: KopfSchritt(tag: dayKey(j), text: schritt, minute: minute),
      ),
    );
    if (mounted) setState(() {});
  }

  static const _creme = Color(0xFFFBF1DE);
  static const _leise = Color(0xFFA8977B);

  @override
  Widget build(BuildContext context) {
    final name = u.profile.name.trim();
    return Scaffold(
      backgroundColor: const Color(0xFF0E0A07),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -.4),
            radius: 1.1,
            colors: [Color(0xFF2A1F16), Color(0xFF0E0A07)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              if (_stand == _KopfSchritt.loslassen)
                Positioned.fill(child: _loslassenBild()),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 60, 28, 40),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: switch (_stand) {
                      _KopfSchritt.schreiben => _schreiben(name),
                      _KopfSchritt.loslassen => const SizedBox.shrink(),
                      _KopfSchritt.antwort => _antwortAnsicht(),
                    },
                  ),
                ),
              ),
              Positioned(
                left: 8,
                top: 4,
                child: IconButton(
                  key: const ValueKey('kopf-zu'),
                  tooltip: 'Schließen',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close_rounded, color: _leise),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _schreiben(String name) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        name.isEmpty
            ? 'Was geht dir gerade durch den Kopf?'
            : 'Was geht dir gerade durch den Kopf, $name?',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'Sora',
          fontWeight: FontWeight.w700,
          fontSize: 24,
          height: 1.25,
          color: _creme,
        ),
      ),
      const SizedBox(height: 10),
      Text(
        'Schreib einfach. Ohne Ordnung.',
        textAlign: TextAlign.center,
        style: Glas.tSoft.copyWith(fontSize: 14, color: _leise),
      ),
      const SizedBox(height: 26),
      TextField(
        key: const ValueKey('kopf-feld'),
        controller: _text,
        minLines: 3,
        maxLines: 8,
        cursorColor: CoachStyle.goldLight,
        style: Glas.tText.copyWith(fontSize: 16, color: _creme),
        decoration: const InputDecoration(
          border: UnderlineInputBorder(
            borderSide: BorderSide(color: Color(0x59F3D999)),
          ),
          enabledBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: Color(0x59F3D999)),
          ),
          focusedBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: CoachStyle.goldLight),
          ),
        ),
      ),
      const SizedBox(height: 26),
      MainButton(
        key: const ValueKey('kopf-loslassen'),
        label: 'Loslassen',
        onPressed: _loslassen,
      ),
      if (_fehler) ...[
        const SizedBox(height: 12),
        Text(
          'Ich bin gerade nicht erreichbar. Dein Text bleibt stehen, '
          'versuch es gleich nochmal.',
          textAlign: TextAlign.center,
          style: Glas.tSoft.copyWith(color: _leise),
        ),
      ],
    ],
  );

  /// The words sink down and fade, a root grows from the bottom, one slow
  /// breath in the middle.
  Widget _loslassenBild() => AnimatedBuilder(
    key: const ValueKey('kopf-los'),
    animation: _los,
    builder: (context, _) {
      final t = _los.value;
      final sinken = Curves.easeIn.transform(((t - .15) / .6).clamp(0.0, 1.0));
      final atem = math.sin(t * math.pi);
      return LayoutBuilder(
        builder: (context, c) => Stack(
          children: [
            Positioned(
              left: 28,
              right: 28,
              top: c.maxHeight * .22 + sinken * c.maxHeight * .25,
              child: Opacity(
                opacity: 1 - sinken,
                child: Text(
                  _losgelassen,
                  textAlign: TextAlign.center,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: Glas.tText.copyWith(fontSize: 16, color: _creme),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: c.maxHeight * .5 - 50,
              child: Center(
                child: Container(
                  width: 100 * (.7 + .35 * atem),
                  height: 100 * (.7 + .35 * atem),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: CoachStyle.goldLight.withValues(
                        alpha: .5 + .5 * atem,
                      ),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: CoachStyle.goldLight.withValues(
                          alpha: .3 * atem,
                        ),
                        blurRadius: 40,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: c.maxHeight * .5 + 70,
              child: Text(
                t < .5 ? 'Einatmen …' : 'Ausatmen …',
                textAlign: TextAlign.center,
                style: Glas.tSoft.copyWith(color: _leise),
              ),
            ),
            Positioned(
              left: c.maxWidth / 2 - 1,
              bottom: 0,
              child: Container(
                width: 2,
                height: c.maxHeight * .3 * Curves.easeOut.transform(t),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      CoachStyle.goldLight.withValues(alpha: 0),
                      CoachStyle.goldLight,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _antwortAnsicht() {
    final r = _antwort!;
    final schritt = r.schritt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: CoachAvatar(size: 68)),
        const SizedBox(height: 20),
        Text(
          r.nachricht,
          key: const ValueKey('kopf-nachricht'),
          textAlign: TextAlign.center,
          style: Glas.tText.copyWith(fontSize: 17, height: 1.5, color: _creme),
        ),
        if (r.krise) ...[
          const SizedBox(height: 22),
          Container(
            key: const ValueKey('kopf-krise'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: Umbau.grad,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Bitte hol dir jetzt Unterstützung: Telefonseelsorge '
              '0800\u00a0111\u00a00\u00a0111, kostenlos und rund um die Uhr. '
              'Im Notfall die 112.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Sora',
                fontWeight: FontWeight.w600,
                fontSize: 15,
                height: 1.4,
                color: CoachStyle.goldInk,
              ),
            ),
          ),
        ],
        if (schritt != null) ...[
          const SizedBox(height: 28),
          GestureDetector(
            key: const ValueKey('kopf-heute'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _machIchHeute(schritt),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                gradient: _uebernommen(schritt) ? Umbau.grad : null,
                borderRadius: BorderRadius.circular(999),
                border: _uebernommen(schritt)
                    ? null
                    : Border.all(color: const Color(0x80F3D999)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_uebernommen(schritt)) ...[
                    const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: CoachStyle.goldInk,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      _uebernommen(schritt)
                          ? 'Steht in Heute dran'
                          : 'Heute nur: $schritt',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Sora',
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        color: _uebernommen(schritt)
                            ? CoachStyle.goldInk
                            : CoachStyle.goldLight,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 22),
        Text(
          kopfFreiHilfe,
          textAlign: TextAlign.center,
          style: Glas.tSoft.copyWith(fontSize: 11.5, color: _leise),
        ),
      ],
    );
  }
}

/// The evening question: one per night, the answers form the Leitsatz.
class AbendFrageSeite extends StatefulWidget {
  const AbendFrageSeite({super.key, required this.u});
  final MindsetUmfeld u;

  @override
  State<AbendFrageSeite> createState() => _AbendFrageSeiteState();
}

class _AbendFrageSeiteState extends State<AbendFrageSeite> {
  MindsetUmfeld get u => widget.u;
  final _text = TextEditingController();
  bool _laedt = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _guteNacht() async {
    final t = _text.text.trim();
    if (t.isEmpty || _laedt) return;
    setState(() => _laedt = true);
    final d = u.stand.d;
    final antwort = Abendantwort(
      tag: dayKey(u.jetzt()),
      frage: abendFrage(d, u.jetzt()),
      antwort: t,
    );
    final alle = [...d.abend, antwort];
    await u.stand.setze(d.copyWith(abend: alle));
    final satz = await u.coach.leitsatz(u.profile, alle);
    if (satz != null) {
      await u.stand.setze(u.stand.d.copyWith(leitsatz: satz));
    }
    if (mounted) setState(() => _laedt = false);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: u.stand,
    builder: (context, _) {
      final d = u.stand.d;
      final heute = abendHeute(d, u.jetzt());
      final n = d.abend.length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          Text(
            '„${abendFrage(d, u.jetzt())}“',
            textAlign: TextAlign.center,
            style: CoachStyle.title.copyWith(
              fontSize: 22,
              height: 1.3,
              color: Glas.text,
            ),
          ),
          if (heute == null) ...[
            const SizedBox(height: 14),
            GlasFeld(
              key: const ValueKey('abend-feld'),
              controller: _text,
              hint: 'Ehrlich, in ein paar Sätzen',
              zeilen: 3,
            ),
            const SizedBox(height: 10),
            GlasKnopf(
              key: const ValueKey('abend-gute-nacht'),
              label: _laedt ? 'Einen Moment …' : 'Gute Nacht',
              icon: Icons.nightlight_round,
              onTap: _laedt ? null : _guteNacht,
            ),
          ] else
            Block(
              art: GlasArt.nacht,
              children: [
                Text(heute.antwort, style: Glas.tText),
                const SizedBox(height: 6),
                Text(
                  'Schlaf gut${u.profile.name.trim().isEmpty ? '' : ', ${u.profile.name.trim()}'}.',
                  style: Glas.tSoft.copyWith(color: const Color(0xFFB9C0EE)),
                ),
              ],
            ),
          Block(
            key: const ValueKey('leitsatz'),
            art: GlasArt.nacht,
            label: d.leitsatz == null
                ? 'Dein Leitsatz wächst'
                : 'Dein Leitsatz · aus $n Antworten',
            children: [
              if (d.leitsatz != null)
                Text(
                  '„${d.leitsatz}“',
                  style: Glas.tText.copyWith(fontSize: 18, height: 1.35),
                )
              else
                Text(
                  n == 0
                      ? 'Aus deinen Antworten forme ich deinen Leitsatz. Nach '
                            'jeder Antwort wird er ein Stück klarer.'
                      : 'Aus $n Antworten bisher. Nach jeder Antwort wird er '
                            'ein Stück klarer.',
                  style: Glas.tSoft,
                ),
            ],
          ),
        ],
      );
    },
  );
}
