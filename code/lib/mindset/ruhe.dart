import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ui/takt.dart';

import '../bereiche/glas.dart';
import '../checkin/checkin.dart';
import '../ui/coach_style.dart';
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

/// Kopf frei (was "Sorgen abgeben"; Phillip "A" 2027-01-01, vault
/// Umsetzung/Kopf frei.md): write freely, the coach says what is up to the
/// user and what not, gives one sentence with distance and one small step
/// for today, which "Mach ich heute" puts into "Heute dran". A text that
/// sounds like a crisis gets the help hint instead of a step.
class KopfFreiSeite extends StatefulWidget {
  const KopfFreiSeite({super.key, required this.u});
  final MindsetUmfeld u;

  @override
  State<KopfFreiSeite> createState() => _KopfFreiSeiteState();
}

/// Always shown small under the answer.
const kopfFreiHilfe =
    'Wenn es dir länger schlecht geht: Telefonseelsorge 0800\u00a0111\u00a00\u00a0111, '
    'kostenlos, rund um die Uhr.';

class _KopfFreiSeiteState extends State<KopfFreiSeite> {
  MindsetUmfeld get u => widget.u;
  final _text = TextEditingController();
  bool _laedt = false;
  bool _fehler = false;
  KopfFreiAntwort? _antwort;
  Sorge? _neu;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _abgeben() async {
    final t = _text.text.trim();
    if (t.isEmpty || _laedt) return;
    setState(() {
      _laedt = true;
      _fehler = false;
    });
    final r = await u.coach.kopfFrei(
      u.profile,
      t,
      mindsetKontext(u.stand.d, u.jetzt()),
    );
    if (!mounted) return;
    if (r == null) {
      setState(() {
        _laedt = false;
        _fehler = true;
      });
      return;
    }
    final sorge = Sorge(
      tag: dayKey(u.jetzt()),
      text: t.length > 140 ? '${t.substring(0, 139)}…' : t,
      aendern: r.liegt,
      nicht: r.nicht,
    );
    await u.stand.setze(
      u.stand.d.copyWith(sorgen: [...u.stand.d.sorgen, sorge]),
    );
    _text.clear();
    setState(() {
      _laedt = false;
      _antwort = r;
      _neu = sorge;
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
    if (!mounted) return;
    setState(() {});
    hinweis(context, 'Steht jetzt in Heute dran.');
  }

  @override
  Widget build(BuildContext context) {
    final r = _antwort;
    final alt = [
      for (final s in u.stand.d.sorgen.reversed)
        if (s != _neu) s,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Block(
          label: 'Raus damit, ohne Ordnung',
          children: [
            GlasFeld(
              key: const ValueKey('kopf-feld'),
              controller: _text,
              hint: 'Was geht dir gerade durch den Kopf?',
              zeilen: 4,
            ),
            const SizedBox(height: 10),
            GlasKnopf(
              key: const ValueKey('kopf-abgeben'),
              label: _laedt ? 'Ich sortiere …' : 'Abgeben',
              onTap: _laedt ? null : _abgeben,
            ),
            if (_fehler) ...[
              const SizedBox(height: 8),
              Text(
                'Ich bin gerade nicht erreichbar. Dein Text bleibt stehen, '
                'versuch es gleich nochmal.',
                style: Glas.tSoft,
              ),
            ],
          ],
        ),
        if (r != null && r.krise)
          Block(
            key: const ValueKey('kopf-krise'),
            art: GlasArt.gold,
            children: [
              Text(
                'Das klingt gerade richtig schwer. Bitte hol dir jetzt '
                'Unterstützung: Telefonseelsorge 0800\u00a0111\u00a00\u00a0111, kostenlos '
                'und rund um die Uhr. Im Notfall die 112.',
                style: Glas.tText,
              ),
              if (r.abstand.isNotEmpty) ...[
                const SizedBox(height: 10),
                CoachZeile(r.abstand),
              ],
            ],
          ),
        if (r != null && !r.krise) ...[
          Block(
            key: const ValueKey('kopf-liegt'),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Liegt bei dir', style: Glas.tLabel),
                        const SizedBox(height: 4),
                        Text(r.liegt, style: Glas.tText.copyWith(fontSize: 14)),
                      ],
                    ),
                  ),
                  if (r.nicht.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Liegt nicht bei dir',
                            style: Glas.tLabel.copyWith(color: Glas.soft),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            r.nicht,
                            style: Glas.tSoft.copyWith(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          Block(
            label: 'Mit Abstand',
            children: [Text(r.abstand, style: Glas.tText)],
          ),
          if (r.schritt case final schritt?)
            Block(
              key: const ValueKey('kopf-schritt'),
              label: 'Ein Schritt für heute',
              art: GlasArt.gold,
              children: [
                Text(
                  schritt,
                  style: Glas.tText.copyWith(
                    fontFamily: 'Sora',
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 10),
                GlasKnopf(
                  key: const ValueKey('kopf-heute'),
                  label: _uebernommen(schritt)
                      ? 'Steht in Heute dran'
                      : 'Mach ich heute',
                  onTap: _uebernommen(schritt)
                      ? null
                      : () => _machIchHeute(schritt),
                ),
              ],
            ),
        ],
        if (r != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
            child: Text(
              kopfFreiHilfe,
              textAlign: TextAlign.center,
              style: Glas.tSoft.copyWith(fontSize: 12),
            ),
          ),
        if (alt.isNotEmpty)
          Block(
            label: 'Schon abgegeben',
            children: [
              for (final s in alt.take(8))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Text('„${s.text}“', style: Glas.tSoft),
                ),
            ],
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
