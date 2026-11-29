import 'package:flutter/material.dart';

import '../ui/takt.dart';

import '../feed/feed_data.dart';
import '../feed/kcal.dart';
import '../planner/planner_data.dart';
import '../sleep/schlafzeiten.dart';
import '../bereiche/glas.dart';
import '../ui/coach_style.dart';
import 'feed_widgets.dart';

/// The day plan on "Heute" (see Umsetzung/Tages-Planer.md): appointments
/// written in the user's own words, today's training from their plan,
/// meals and bedtime. Fitting training, meals and bedtime around the
/// appointments is the AI's job; until it is connected those rows say so.
class DayPlanCard extends StatelessWidget {
  const DayPlanCard({
    super.key,
    required this.today,
    required this.termine,
    required this.training,
    required this.mahlzeiten,
    required this.kcalZiel,
    required this.onAddTermin,
    required this.onRemoveTermin,
    required this.onSetMahlzeiten,
    this.onOpenTraining,
    this.foto,
    this.onOpenFoto,
    this.bettzeit,
    this.schlafStunden = 8,
    this.routineAb,
    this.onOpenSchlaf,
    this.aufstehen,
    this.mahlzeitZeiten = const [],
    this.kalender,
    this.onKalenderVerbinden,
    this.extra = const [],
  });

  /// More timed rows from the sun arc: supplements, the evening routine
  /// and the coach's points. Minutes may pass 1440 after midnight.
  final List<
    ({int minute, String art, String titel, String? text, bool erledigt})
  >
  extra;

  /// Kalender verbinden (vault Umsetzung/Kalender verbinden.md): the
  /// calendar's name ("iPhone-Kalender") once connected. Then the
  /// appointments come only from there and the own entry field is gone.
  final String? kalender;

  /// Shows "Kalender verbinden" while not connected; null where the phone
  /// has no calendar to connect. Gets where the button is, for the dots.
  final Future<void> Function(Offset von)? onKalenderVerbinden;

  /// Today's meals with their planned time (minute, name), placed by the
  /// coach like on the sun arc. Empty until the number of meals is set.
  final List<(int, String)> mahlzeitZeiten;

  /// Today's wake-up time in minutes, null until set.
  final int? aufstehen;

  /// Tonight's bedtime, null until a wake-up time is set.
  final Bettzeit? bettzeit;
  final double schlafStunden;

  /// Time of the first step of the evening routine, e.g. "22:00".
  final String? routineAb;

  /// Opens the Schlaf page, where the wake-up times are set.
  final VoidCallback? onOpenSchlaf;

  final DateTime today;

  /// All appointments; the card picks today's and the coming week's.
  final List<Termin> termine;

  /// Today's entry of the user's training plan, empty on a day off.
  final String training;

  /// Meals per day, null until set.
  final int? mahlzeiten;

  /// Null until the kcal target is set up on the Ernährung page.
  final int? kcalZiel;

  final Future<void> Function(String text) onAddTermin;
  final Future<void> Function(Termin termin) onRemoveTermin;
  final Future<void> Function(int anzahl) onSetMahlzeiten;

  /// Opens the Training page, where exercises and the next target are.
  final VoidCallback? onOpenTraining;

  /// On the photo day (or its catch-up day) e.g. "Foto · Woche 7": a fixed
  /// morning slot that is never moved (see Umsetzung/Dein zukünftiges Ich.md).
  final String? foto;
  final VoidCallback? onOpenFoto;

  Future<void> _pickMahlzeiten(BuildContext context) async {
    final n = await showDialog<int>(
      context: context,
      builder: (context) => _MahlzeitenDialog(current: mahlzeiten),
    );
    if (n != null) await onSetMahlzeiten(n);
  }

  @override
  Widget build(BuildContext context) {
    final heute = termineAm(termine, today);
    final start = DateTime(today.year, today.month, today.day);
    final demnaechst = [
      for (var i = 1; i <= 7; i++)
        ...termineAm(termine, start.add(Duration(days: i))),
    ];
    final meals = mahlzeiten;
    return GlasBox(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The day comes first, setting it up below (Rundgang
          // 2026-11-28).
          ..._zeitstrahl(heute, meals),
          const SizedBox(height: 16),
          Text('Termine und Mahlzeiten', style: Glas.tLabel),
          const SizedBox(height: 8),
          if (kalender case final k?)
            _KalenderVerbunden(name: k, heute: heute.length)
          else ...[
            if (onKalenderVerbinden case final v?) ...[
              _KalenderVerbinden(onTap: v),
              const SizedBox(height: 10),
            ],
            _TerminField(onAdd: onAddTermin),
          ],
          const SizedBox(height: 10),
          _MealsLine(
            mahlzeiten: meals,
            kcalZiel: kcalZiel,
            onTap: () => _pickMahlzeiten(context),
          ),
          if (demnaechst.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('Nächste Termine', style: Glas.tLabel),
            const SizedBox(height: 4),
            for (final t in demnaechst)
              _UpcomingRow(
                key: ObjectKey(t),
                termin: t,
                onRemove: t.kalender != null ? null : () => onRemoveTermin(t),
              ),
          ],
        ],
      ),
    );
  }
}

extension on DayPlanCard {
  Widget _bettRow() {
    final b = bettzeit;
    if (b == null) {
      return _PlanRow(
        key: const ValueKey('tag-bettzeit'),
        zeit: '–',
        art: 'Schlaf',
        titel: 'Bettzeit',
        text: 'Trag ein, wann du aufstehst',
        last: true,
        onTap: onOpenSchlaf,
      );
    }
    final t = b.termin;
    final grund = t != null
        ? 'Morgen früh: ${t.text}. Darum schon um ${formatUhrzeit(b.aufstehen)} raus.'
        : 'Morgen um ${formatUhrzeit(b.aufstehen)} raus, '
              '${formatStunden(schlafStunden)} Stunden Schlaf.';
    // Only when the routine starts before bedtime (same evening) and has
    // no row of its own.
    final ab = parseUhrzeit(routineAb ?? '');
    final routine =
        ab != null &&
            ab < b.bett &&
            b.bett - ab <= 180 &&
            !extra.any((x) => x.titel == 'Abendroutine')
        ? '\nAbendroutine ab ${formatUhrzeit(ab)}.'
        : '';
    return _PlanRow(
      key: const ValueKey('tag-bettzeit'),
      zeit: formatUhrzeit(b.bett),
      art: 'Schlaf',
      titel: 'Bettzeit',
      text: '$grund$routine',
      last: true,
      onTap: onOpenSchlaf,
    );
  }
}

extension on DayPlanCard {
  /// Rows in time order on a gold time line with a glowing "Jetzt" line
  /// between done and next. Rows without a time come after the timed ones,
  /// bedtime is always last.
  List<Widget> _zeitstrahl(List<Termin> heute, int? meals) {
    final jetzt = today.hour * 60 + today.minute;
    final trZeit = trainingZeit(training);
    final frei = training.trim().isEmpty;
    final zeilen = <(int?, Widget Function(bool vorbei))>[
      if (aufstehen != null)
        (
          aufstehen,
          (v) => _PlanRow(
            key: const ValueKey('tag-aufstehen'),
            zeit: formatUhrzeit(aufstehen!),
            art: 'Morgen',
            titel: 'Aufstehen',
            vorbei: v,
          ),
        ),
      if (foto != null)
        (
          aufstehen == null ? null : aufstehen! + 15,
          (v) => _PlanRow(
            key: const ValueKey('tag-foto'),
            zeit: 'früh',
            art: 'Foto',
            hell: true,
            titel: foto!,
            text: 'Dauert 30 Sekunden.',
            onTap: onOpenFoto,
            vorbei: v,
          ),
        ),
      for (final t in heute)
        (
          parseUhrzeit(t.zeit ?? ''),
          (v) => _PlanRow(
            key: ObjectKey(t),
            zeit: t.zeit ?? '–',
            art: t.kalender != null ? 'Kalender' : 'Termin',
            titel: t.text,
            onRemove: t.kalender != null ? null : () => onRemoveTermin(t),
            vorbei: v,
          ),
        ),
      for (final (m, name) in mahlzeitZeiten)
        (
          m,
          (v) => _PlanRow(
            key: ValueKey('tag-essen-$m'),
            zeit: formatUhrzeit(m),
            art: 'Essen',
            titel: name,
            vorbei: v,
          ),
        ),
      (
        frei ? null : trZeit,
        (v) => _PlanRow(
          key: const ValueKey('tag-training'),
          zeit: trZeit == null || frei ? 'heute' : formatUhrzeit(trZeit),
          art: 'Training',
          hell: true,
          titel: frei ? 'Heute frei' : shortDay(training),
          text: frei ? null : 'Übungen in deinem Plan',
          onTap: onOpenTraining,
          vorbei: v,
        ),
      ),
      for (final x in extra)
        (
          x.minute,
          (v) => _PlanRow(
            key: ValueKey('tag-extra-${x.minute}-${x.titel}'),
            zeit: formatUhrzeit(x.minute % 1440),
            art: x.art,
            titel: x.titel,
            text: x.text,
            vorbei: v || x.erledigt,
          ),
        ),
      if (mahlzeitZeiten.isEmpty)
        (
          null,
          (v) => _PlanRow(
            zeit: '–',
            art: 'Essen',
            titel: meals == null ? 'Mahlzeiten' : '$meals Mahlzeiten',
          ),
        ),
    ];
    final mitZeit = [
      for (final z in zeilen)
        if (z.$1 != null) z,
    ]..sort((a, b) => a.$1!.compareTo(b.$1!));
    final ohneZeit = [
      for (final z in zeilen)
        if (z.$1 == null) z,
    ];
    final out = <Widget>[];
    var linie = false;
    void jetztLinie() {
      if (linie) return;
      linie = true;
      out.add(_JetztLinie(zeit: formatUhrzeit(jetzt)));
    }

    // Rows without a time sit right under "Jetzt": they are still open
    // today, not after the last appointment (Rundgang 2026-11-28).
    void jetztMitOffenen() {
      if (linie) return;
      jetztLinie();
      for (final (_, bau) in ohneZeit) {
        out.add(bau(false));
      }
    }

    for (final (m, bau) in mitZeit) {
      final vorbei = m! <= jetzt;
      if (!vorbei) jetztMitOffenen();
      out.add(bau(vorbei));
    }
    jetztMitOffenen();
    out.add(_bettRow());
    return out;
  }
}

/// "JETZT 14:10" with a breathing gold dot and a fading line.
class _JetztLinie extends StatelessWidget {
  const _JetztLinie({required this.zeit});

  final String zeit;

  @override
  Widget build(BuildContext context) => Padding(
    key: const ValueKey('tag-jetzt'),
    // The dot sits on the gold time line (after the 46 px time column).
    padding: const EdgeInsets.fromLTRB(47, 6, 0, 6),
    child: Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [Color(0xFFFFF0C8), Color(0xFFE0BF7E), Color(0x00E0BF7E)],
              stops: [0, .5, 1],
            ),
          ),
        ),
        const SizedBox(width: 13),
        // Only "JETZT": the live clock right above shows the minute, so the
        // two can never disagree (Rundgang 2026-11-15, point 10).
        Text(
          'JETZT',
          style: CoachStyle.goldLabel.copyWith(
            color: const Color(0xFFF0C878),
            letterSpacing: 2,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 1,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFE0BF7E), Color(0x00E0BF7E)],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _TerminField extends StatefulWidget {
  const _TerminField({required this.onAdd});

  final Future<void> Function(String text) onAdd;

  @override
  State<_TerminField> createState() => _TerminFieldState();
}

class _TerminFieldState extends State<_TerminField> {
  final _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() => _busy = true);
    await widget.onAdd(text);
    _controller.clear();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final rand = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Glas.edge),
    );
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: const ValueKey('termin-feld'),
            controller: _controller,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            cursorColor: CoachStyle.gold,
            style: Glas.tText.copyWith(fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              hintText: 'z. B. Zahnarzt Do 17 Uhr',
              hintStyle: Glas.tSoft.copyWith(fontSize: 14),
              isDense: true,
              filled: true,
              fillColor: const Color(0x14FFECDC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              border: rand,
              enabledBorder: rand,
              focusedBorder: rand.copyWith(
                borderSide: const BorderSide(color: Glas.goldEdge),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: CoachStyle.goldGradient,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: const ValueKey('termin-eintragen'),
              borderRadius: BorderRadius.circular(14),
              onTap: _submit,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                child: Text(
                  'Eintragen',
                  style: TextStyle(
                    fontFamily: 'Sora',
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: CoachStyle.goldInk,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// "4 Mahlzeiten am Tag · kcal-Ziel 2.600", tap to change.
class _MealsLine extends StatelessWidget {
  const _MealsLine({
    required this.mahlzeiten,
    required this.kcalZiel,
    required this.onTap,
  });

  final int? mahlzeiten;
  final int? kcalZiel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final parts = [
      mahlzeiten == null
          ? 'Wie viele Mahlzeiten am Tag?'
          : '$mahlzeiten Mahlzeiten am Tag',
      if (kcalZiel != null) 'kcal-Ziel ${formatKcal(kcalZiel!)}',
    ];
    return Material(
      color: const Color(0x0DFFECDC),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Glas.edge),
      ),
      child: InkWell(
        key: const ValueKey('mahlzeiten'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  parts.join(' · '),
                  style: Glas.tSoft.copyWith(fontSize: 13),
                ),
              ),
              Text(
                mahlzeiten == null ? 'Festlegen' : 'Ändern',
                style: Glas.tLabel.copyWith(fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One stop on the gold time line: time, title, text and a small kind
/// label on the right. Done stops are dimmed and ticked.
class _PlanRow extends StatelessWidget {
  const _PlanRow({
    super.key,
    required this.zeit,
    required this.art,
    required this.titel,
    this.text,
    this.hell = false,
    this.last = false,
    this.onRemove,
    this.onTap,
    this.vorbei = false,
  });

  /// Already over: dimmed with a tick.
  final bool vorbei;
  final String zeit;
  final String art;
  final String titel;
  final String? text;

  /// Stands out with a gold dot (training, photo).
  final bool hell;
  final bool last;
  final VoidCallback? onRemove;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 46,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                zeit,
                style: Glas.tLabel.copyWith(
                  fontSize: 13,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          _Spur(hell: hell, vorbei: vorbei, last: last),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titel, style: Glas.tText.copyWith(fontSize: 14.5)),
                  if (text != null) ...[
                    const SizedBox(height: 3),
                    Text(text!, style: Glas.tSoft.copyWith(fontSize: 12.5)),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 8, top: 13),
            child: Text(
              art.toUpperCase(),
              style: Glas.tSoft.copyWith(
                fontSize: 9.5,
                letterSpacing: 1.2,
                color: hell ? Glas.label : Glas.soft.withValues(alpha: .7),
              ),
            ),
          ),
          if (vorbei)
            const Padding(
              padding: EdgeInsets.only(left: 6, top: 11),
              child: Icon(Icons.check, size: 16, color: CoachStyle.gold),
            ),
          if (onRemove != null)
            IconButton(
              tooltip: 'Termin löschen',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 17, color: Glas.soft),
              onPressed: onRemove,
            ),
          if (onTap != null)
            const Padding(
              padding: EdgeInsets.only(left: 4, top: 10),
              child: Icon(Icons.chevron_right, size: 20, color: Glas.label),
            ),
        ],
      ),
    );
    final sichtbar = vorbei ? Opacity(opacity: .45, child: row) : row;
    if (onTap == null) return sichtbar;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: sichtbar,
    );
  }
}

/// The piece of the gold time line next to one stop: a thin line and a dot.
class _Spur extends StatelessWidget {
  const _Spur({required this.hell, required this.vorbei, required this.last});

  final bool hell;
  final bool vorbei;
  final bool last;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 14,
    child: Stack(
      alignment: Alignment.topCenter,
      children: [
        Positioned(
          top: 0,
          bottom: last ? null : 0,
          height: last ? 18 : null,
          child: Container(
            width: 1.5,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  CoachStyle.gold.withValues(alpha: .55),
                  CoachStyle.gold.withValues(alpha: .25),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 14,
          child: Container(
            width: hell ? 11 : 9,
            height: hell ? 11 : 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: vorbei || hell ? CoachStyle.goldGradient : null,
              color: vorbei || hell ? null : const Color(0xFF1A130E),
              border: Border.all(color: CoachStyle.gold, width: 1.3),
              boxShadow: hell && !vorbei
                  ? const [BoxShadow(color: Color(0x88E0BF7E), blurRadius: 8)]
                  : null,
            ),
          ),
        ),
      ],
    ),
  );
}

/// An appointment in the coming week, e.g. "Fr · 19:00 Geburtstag".
class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({super.key, required this.termin, this.onRemove});

  final Termin termin;

  /// Null for calendar appointments: they are changed in the calendar.
  final VoidCallback? onRemove;

  static const _days = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

  @override
  Widget build(BuildContext context) {
    final d = termin.datum;
    final when =
        '${_days[d.weekday - 1]} ${d.day}.${d.month}.'
        '${termin.zeit == null ? '' : ' · ${termin.zeit}'}';
    return Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(when, style: Glas.tLabel.copyWith(fontSize: 13)),
        ),
        Expanded(
          child: Text(
            termin.text,
            style: Glas.tText.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        if (onRemove != null)
          IconButton(
            tooltip: 'Termin löschen',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 16, color: Glas.soft),
            onPressed: onRemove,
          )
        else
          const SizedBox(height: 40),
      ],
    );
  }
}

class _MahlzeitenDialog extends StatelessWidget {
  const _MahlzeitenDialog({required this.current});

  final int? current;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: CoachStyle.card,
      title: const Text(
        'Wie viele Mahlzeiten willst du am Tag essen?',
        style: CoachStyle.cardTitle,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HintText('Snacks zählen mit.'),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var n = 1; n <= 6; n++)
                ChoiceChip(
                  key: ValueKey('mahlzeiten-$n'),
                  label: Text('$n'),
                  selected: current == n,
                  selectedColor: CoachStyle.selectedFill,
                  onSelected: (_) => Navigator.pop(context, n),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Kalender verbinden" with a small calendar sheet and a slow gold shine
/// (Entwurf Kalender verbinden, Bildschirm 1).
class _KalenderVerbinden extends StatefulWidget {
  const _KalenderVerbinden({required this.onTap});

  final Future<void> Function(Offset von) onTap;

  @override
  State<_KalenderVerbinden> createState() => _KalenderVerbindenState();
}

class _KalenderVerbindenState extends State<_KalenderVerbinden>
    with SingleTickerProviderStateMixin {
  late final bool _lebendig = !WidgetsBinding.instance.runtimeType
      .toString()
      .contains('Test');
  late final _glanz = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  final _knopf = GlobalKey();
  bool _laeuft = false;

  @override
  void initState() {
    super.initState();
    if (_lebendig) _glanz.taktRepeat();
  }

  @override
  void dispose() {
    _glanz.taktDispose();
    super.dispose();
  }

  Future<void> _tippen() async {
    if (_laeuft) return;
    final box = _knopf.currentContext?.findRenderObject() as RenderBox?;
    final von = box == null
        ? Offset.zero
        : box.localToGlobal(box.size.center(Offset.zero));
    setState(() => _laeuft = true);
    try {
      await widget.onTap(von);
    } finally {
      if (mounted) setState(() => _laeuft = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final jetzt = DateTime.now();
    const monate = [
      'JAN',
      'FEB',
      'MÄR',
      'APR',
      'MAI',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OKT',
      'NOV',
      'DEZ',
    ];
    return ClipRRect(
      key: const ValueKey('kalender-karte'),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.fromLTRB(13, 12, 12, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: const Color(0x14F5DFAE),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _glanz,
                  builder: (_, _) {
                    final t = (_glanz.value / .6).clamp(0.0, 1.0);
                    return FractionalTranslation(
                      translation: Offset(-1.2 + 2.4 * t, 0),
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0x00F0D49A),
                              Color(0x24F0D49A),
                              Color(0x00F0D49A),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 42,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E9D8),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: const [
                      BoxShadow(color: Color(0x59000000), blurRadius: 12),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 2.5),
                        decoration: const BoxDecoration(
                          gradient: CoachStyle.goldGradient,
                        ),
                        child: Text(
                          monate[jetzt.month - 1],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Sora',
                            fontSize: 7.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .5,
                            color: Color(0xFF2A1D0D),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            '${jetzt.day}',
                            style: const TextStyle(
                              fontFamily: 'Sora',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2A1D0D),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kalender verbinden',
                        style: Glas.tText.copyWith(
                          fontFamily: 'Sora',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Deine Termine kommen von selbst rein.',
                        style: Glas.tSoft.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  key: const ValueKey('kalender-verbinden'),
                  onTap: _tippen,
                  child: Container(
                    key: _knopf,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: CoachStyle.goldGradient,
                    ),
                    child: Text(
                      _laeuft ? '…' : 'Verbinden',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A1D0D),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "iPhone-Kalender verbunden · 3 Termine heute" instead of the field.
class _KalenderVerbunden extends StatelessWidget {
  const _KalenderVerbunden({required this.name, required this.heute});

  final String name;
  final int heute;

  @override
  Widget build(BuildContext context) => Padding(
    key: const ValueKey('kalender-verbunden'),
    padding: const EdgeInsets.fromLTRB(2, 2, 2, 0),
    child: Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: CoachStyle.goldLight,
            boxShadow: [BoxShadow(color: Color(0xAAF0D49A), blurRadius: 8)],
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            '$name verbunden',
            style: Glas.tText.copyWith(fontSize: 12.5),
          ),
        ),
        Text(
          heute == 0
              ? 'heute keine Termine'
              : heute == 1
              ? '1 Termin heute'
              : '$heute Termine heute',
          style: Glas.tSoft.copyWith(fontSize: 12),
        ),
      ],
    ),
  );
}
