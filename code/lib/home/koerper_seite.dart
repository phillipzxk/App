part of 'home_page.dart';

/// Körper: Training, Ernährung and Schlaf & Routine switch directly at the
/// top, each with its four pages and everything already built (vault
/// Umsetzung/Körper komplett, Entwurf 3, Phillip "Passt" 2026-10-29).
extension _Koerper on _HomePageState {
  static const _teile = [Bereich.training, Bereich.ernaehrung, Bereich.schlaf];

  Widget _koerperSeite(Bereich start) {
    final werte = [for (final b in _teile) _wert(b).$1];
    final da = [for (final w in werte) ?w];
    final koerper = da.isEmpty
        ? null
        : (da.reduce((a, b) => a + b) / da.length).round();
    return BereichSeite(
      key: const ValueKey('koerper-seite'),
      name: 'Körper',
      wert: koerper,
      start: _teile.indexOf(start).clamp(0, 2),
      teile: [_teilTraining(), _teilErnaehrung(), _teilSchlaf()],
      verlauf: _koerperVerlauf(),
      frag: _frag,
    );
  }

  /// Under the Körper ring: what the number is and how it moved, the
  /// values of the three parts are in the bar below.
  String _koerperZeile() {
    final heute = <int>[], gestern = <int>[];
    for (final b in _teile) {
      final (w, d) = _wert(b);
      if (w == null) continue;
      heute.add(w);
      if (d != null) gestern.add(w - d);
    }
    if (heute.isEmpty) return 'Heute noch kein Wert, erst nach dem Check-in';
    int schnitt(List<int> l) => (l.reduce((a, b) => a + b) / l.length).round();
    if (gestern.length != heute.length) return 'Schnitt aus allen drei';
    final d = schnitt(heute) - schnitt(gestern);
    final diff = d == 0
        ? 'gleich wie gestern'
        : '${d > 0 ? '+' : '−'}${d.abs()} zu gestern';
    return 'Schnitt aus allen drei · $diff';
  }

  String _subZeile(Bereich b) {
    final (w, d) = _wert(b);
    if (w == null) return 'Heute noch kein Wert, erst nach dem Check-in';
    final diff = d == null
        ? ''
        : d == 0
        ? 'gleich wie gestern'
        : '${d > 0 ? '+' : '−'}${d.abs()} zu gestern';
    return diff.isEmpty ? '$w von 10' : diff;
  }

  /// "Plan anlegen" opens the plan straight away, without the page in
  /// between (Rundgang 2026-10-31).
  Widget _planAnlegen(BuildContext _) => TrainingPlanEditor(
    plan: _plan,
    sportarten: _training.sportarten,
    schwerpunkt: _schwerpunkt,
    startTag: widget.clock().weekday - 1,
    onFertig: (r) async {
      await widget.feed.saveTraining(
        _training.copyWith(sportarten: r.sportarten),
      );
      if (r.schwerpunkt case final sp?) {
        await widget.feed.saveSchwerpunkt(sp);
      }
      await widget.feed.savePlan(r.plan);
      await _reload();
    },
  );

  String _coach(Bereich b, String sonst) {
    final g = _heute?.gruende[b.name]?.trim() ?? '';
    return g.isEmpty ? sonst : g;
  }

  List<int?> _woche7(Bereich b) =>
      werteVerlauf(_checkIns, b, widget.clock(), 7);

  /// A tile page with one part of an existing area page in it.
  Feld _feld(
    Bereich b,
    String teil,
    String titel,
    IconData icon,
    String coach,
  ) => Feld(
    titel: titel,
    icon: icon,
    coach: coach,
    inhalt: (_) => [_lebendig(() => _seite(b, teil: teil))],
  );

  Feld _frag(Unterbereich t) {
    final b = Bereich.values.byName(t.id);
    final (titel, hint) = switch (b) {
      Bereich.training => (
        'Wie war dein Training?',
        'Was hast du geschafft, was nicht, und warum? Der Coach sieht auch '
            'deine Einträge.',
      ),
      Bereich.ernaehrung => (
        'Wie sieht deine Ernährung heute aus?',
        'Schreib grob, was du heute gegessen hast. Der Coach schätzt ein, ob '
            'es zu deinem Ziel passt.',
      ),
      _ => ('Frag zu deinem Schlaf', 'Was stört dich gerade beim Schlafen?'),
    };
    return Feld(
      titel: 'Frag den Coach',
      icon: Icons.chat_bubble_outline,
      coach:
          'Alles zu ${t.name}. Ich kenne deinen Plan, deine Check-ins und '
          'deine Muster.',
      inhalt: (_) => [
        _lebendig(
          () => AskCoachCard(
            title: titel,
            hint: hint,
            today: _todayFragen(b),
            onSend: _ask(b),
          ),
        ),
      ],
    );
  }

  /// Behind the Körper ring: everything together (the old Verlauf page).
  Feld _koerperVerlauf() => Feld(
    titel: 'Körper im Verlauf',
    icon: Icons.show_chart,
    coach:
        'Training, Ernährung und Schlaf zusammen. Die gestrichelte Linie ist '
        'jeweils dein Schnitt.',
    inhalt: (_) => [
      _lebendig(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final b in _teile) AreaChart(bereich: b),
            if (_essen.d.zusammenhang?.satz case final z?)
              GlasBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hängt zusammen', style: Glas.tLabel),
                    const SizedBox(height: 6),
                    Text(z, style: Glas.tText),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            FutureMeCard(
              today: widget.clock(),
              einstellungen: _fotoEinstellungen,
              fotos: _wochenFotos,
              onOpen: () => _oeffneZukunft(zurueck: 'Körper'),
            ),
          ],
        ),
      ),
    ],
  );

  // ---------------------------------------------------------------- Training

  /// Sets and target of a planned exercise, e.g. "4×8 · 62,5 kg".
  /// Today's target of an exercise, e.g. "87,5 kg × 6", as the session
  /// prefills it; the plan line when there is none yet.
  String _zielHeute(PlanUebung u, DateTime heute) {
    final z = zielFuer(u, _training, heute);
    return z.saetze.isEmpty ? _zielText(u) : satzText(u.art, z.saetze.first);
  }

  static String _zielText(PlanUebung u) {
    final wdh = u.modus == WdhModus.rir
        ? 'bis kurz vor Schluss'
        : u.wdhVon == u.wdhBis || u.modus == WdhModus.fest
        ? '${u.wdhVon}'
        : '${u.wdhVon}-${u.wdhBis}';
    final einheit = switch (u.art) {
      UebungArt.gewicht || UebungArt.zusatzgewicht => ' kg',
      UebungArt.zeit => ' s',
      UebungArt.strecke => ' km',
      UebungArt.koerpergewicht => '',
    };
    final w = u.wert;
    return '${u.saetze}×$wdh${w == null || einheit.isEmpty ? '' : ' · ${_zahl1(w)}$einheit'}';
  }

  /// The best value of each logged session of one exercise.
  List<double> _bestwerte(String name) => [
    for (final (_, w) in _bestwerteMitTag(name)) w,
  ];

  /// Best value per training with its day, oldest first.
  List<(DateTime, double)> _bestwerteMitTag(String name) => [
    for (final (tag, log) in _training.verlauf(name))
      if (log.saetze.where((x) => x.fertig && x.wert != null).isNotEmpty)
        (
          tag,
          log.saetze
              .where((x) => x.fertig && x.wert != null)
              .map((x) => x.wert!)
              .reduce(math.max),
        ),
  ];

  /// What was done on one day of an exercise, for the tapped column on
  /// Fortschritt, e.g. "Do 26.11. · 4 Sätze · 87,5 kg × 6, 6, 6, 5"
  /// (Rundgang 2026-11-28, point 3).
  String _tagDetail(String name, DateTime tag) {
    final logs = [
      for (final (t, l) in _training.verlauf(name))
        if (dayKey(t) == dayKey(tag)) l,
    ];
    final saetze = [for (final l in logs) ...l.fertige];
    final datum = '${tagKurz(tag)} ${tag.day}.${tag.month}.';
    if (logs.isEmpty || saetze.isEmpty) return datum;
    final art = logs.first.art;
    final gewichte = {for (final x in saetze) x.wert};
    final text =
        gewichte.length == 1 &&
            gewichte.first != null &&
            (art == UebungArt.gewicht || art == UebungArt.zusatzgewicht)
        ? '${satzText(art, SatzWert(gewichte.first, null)).split(' × ').first}'
              ' × ${saetze.map((x) => x.menge == null ? '–' : _zahl1(x.menge!)).join(', ')}'
        : saetze
              .map((x) => satzText(art, SatzWert(x.wert, x.menge)))
              .join(', ');
    final n = saetze.length;
    return '$datum · $n ${n == 1 ? 'Satz' : 'Sätze'} · $text';
  }

  Unterbereich _teilTraining() {
    const b = Bereich.training;
    final today = widget.clock();
    final tag = _woche.forDay(today);
    final name = shortDay(tag);
    final heuteIndex = today.weekday - 1;
    final planHeute = _woche.uebungenAm(heuteIndex);
    final uebungen = [
      for (final l in dayDetails(tag).split('\n'))
        if (l.trim().isNotEmpty) l.trim(),
    ];
    final frei = name == 'frei';
    final einheit = _training.einheitAm(today);
    final fertig = einheit?.status == EinheitStatus.fertig;
    bool erledigt(String n) =>
        fertig ||
        (einheit?.uebungen.any(
              (x) =>
                  x.name.toLowerCase() == n.toLowerCase() &&
                  x.saetze.any((s) => s.fertig),
            ) ??
            false);
    int fertigeSaetze(String n) =>
        einheit?.uebungen
            .where((x) => x.name.toLowerCase() == n.toLowerCase())
            .fold<int>(
              0,
              (a, x) => a + x.saetze.where((s) => s.fertig).length,
            ) ??
        0;
    final heuteListe = <HeuteUebung>[
      if (planHeute.isNotEmpty)
        for (final u in planHeute)
          (
            name: u.name,
            ziel: _zielText(u),
            fertig: erledigt(u.name),
            saetze: u.saetze,
            fertigeSaetze: fertigeSaetze(u.name),
          )
      else
        for (final l in uebungen)
          (name: l, ziel: '', fertig: erledigt(l), saetze: 0, fertigeSaetze: 0),
    ];
    final zeitHeute = trainingZeit(tag);
    final woche = _trainingsWoche();
    final gemacht = woche.where((x) => x == true).length;
    // Without a plan nothing is "planned": trained days still count, but
    // never as "4 von 4" (Rundgang 2026-11-15, point 1).
    final geplant = _plan.isEmpty ? 0 : woche.where((x) => x != null).length;
    // Trained today (check-in or logged), even on a free plan day.
    final trainiertHeute = woche[heuteIndex] == true;
    final heuteWort = frei ? (trainiertHeute ? 'trainiert' : 'frei') : name;
    final stag = stagnationFaellig(_training, planUebungen(_plan), today);
    final alle = planUebungen(_plan);
    final sport = _training.sportarten;
    final planTage = _plan.tage.where((t) => t.trim().isNotEmpty).length;
    final mitVerlauf = [
      for (final n in {..._training.geloggteUebungen, ...alle})
        if (_bestwerte(n).isNotEmpty) n,
    ];
    // Fortschritt opens with the exercise that has the most entries
    // (Rundgang 2026-11-28, point 3).
    final meiste = [...mitVerlauf]
      ..sort((a, b) => _bestwerte(b).length.compareTo(_bestwerte(a).length));
    final zeigeUebung = meiste.isNotEmpty
        ? meiste.first
        : (alle.isEmpty ? null : alle.first);
    // "Hier hängst du fest": the exercise and where it stands (no word
    // "Stagnation" any more, Phillip 2026-11-28).
    String? festText;
    if (stag != null) {
      final h = _training.verlauf(stag);
      festText = h.isEmpty || h.last.$2.bester == null
          ? '$stag: seit 3 Wochen gleich'
          : '$stag: seit 3 Wochen bei '
                '${satzText(h.last.$2.art, h.last.$2.bester!)}';
    }
    final tf = _training.tagesform;
    final tagesform =
        tf != null && tf.tag == dayKey(today) && tf.satz.isNotEmpty
        ? tf.satz
        : tagesformOhneCoach(_heute);
    final werte = zeigeUebung == null
        ? const <double>[]
        : _bestwerte(zeigeUebung);
    final rekord = werte.isEmpty ? null : werte.reduce(math.max);
    final art = zeigeUebung == null
        ? null
        : planUebung(_plan, zeigeUebung)?.art;
    final kg =
        art == null ||
        art == UebungArt.gewicht ||
        art == UebungArt.zusatzgewicht;
    Feld f(String teil, String titel, IconData icon, String coach) =>
        _feld(b, teil, titel, icon, coach);
    final heute = f(
      'heute',
      'Training heute',
      Icons.fitness_center,
      // The page brings its own bubble with today's form (Rundgang
      // 2026-11-28, point 4).
      '',
    );
    final wocheF = f(
      'woche',
      'Deine Woche',
      Icons.calendar_today,
      'Kommt ein Termin dazu, schiebe ich die Einheit und sage dir warum.',
    );
    final planF = f(
      'plan',
      'Dein Plan',
      Icons.list_alt,
      'Einmal angelegt, läuft er von selbst weiter.',
    );
    final verlaufF = f(
      'uebungen',
      'Übungen im Verlauf',
      Icons.trending_up,
      'Kurve, Rekorde und Form-Videos pro Übung.',
    );
    final wochenTage = <WochenTag>[
      for (var i = 0; i < 7; i++)
        (
          tag: const ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'][i],
          name: woche[i] == null
              ? ''
              : _woche.tage[i].trim().isEmpty && woche[i] == true
              ? 'trainiert'
              : shortDay(_woche.tage[i]),
          zeit: switch (trainingZeit(_woche.tage[i])) {
            final m? => formatUhrzeit(m),
            null => '',
          },
          uebungen: _woche.uebungenAm(i).isNotEmpty
              ? [for (final u in _woche.uebungenAm(i)) u.name].join(' · ')
              : [
                  for (final l in dayDetails(_woche.tage[i]).split('\n'))
                    if (l.trim().isNotEmpty) l.trim(),
                ].join(' · '),
          fertig: woche[i],
          heute: i == heuteIndex,
        ),
    ];
    final leer = _plan.isEmpty
        ? (
            label: 'NOCH KEIN PLAN',
            titel: 'Plan anlegen',
            unter: 'einmal festlegen, dann läuft er',
          )
        : frei
        ? (
            label: 'HEUTE FREI',
            titel: 'Erholung zählt mit',
            unter: woche.contains(false)
                ? 'diese Woche noch ${geplant - gemacht} offen'
                : 'morgen geht es weiter',
          )
        : null;

    // New structure with more motivation, like Schlaf and Mindset (vault
    // Umsetzung/Schlaf und Mindset Aufbau; Phillip "gut weiter"
    // 2026-11-14). All numbers are counted from real entries.
    final ich = widget.profile.name.trim();
    final stark = ich.isEmpty ? 'Geschafft. Stark.' : 'Geschafft. Stark, $ich.';
    final zielSatz = widget.profile.zielSatz;
    final dafuer = zielSatz.isEmpty ? null : '„$zielSatz“';
    final montag = montagVon(today);
    final fertige = [
      for (final e in _training.einheiten)
        if (e.status == EinheitStatus.fertig) e,
    ];
    // Trained days from the check-in count as well, like in the week.
    final ausCheckIn = [
      for (final c in _checkIns)
        if (c.training.trim().isNotEmpty &&
            !c.training.trim().startsWith('Pause') &&
            !fertige.any((e) => dayKey(e.datum) == dayKey(c.datum)))
          c,
    ];
    final serieT = serieWochen([
      for (final e in fertige) dayKey(montagVon(e.datum)),
      for (final c in ausCheckIn) dayKey(montagVon(c.datum)),
    ], today);
    final serie = BSerie(
      zahl: serieT.jetzt,
      einheit: serieT.jetzt == 1 ? 'Woche' : 'Wochen',
      text: serieT.jetzt == 0
          ? 'Startet mit deinem nächsten Training'
          : 'in Folge trainiert',
      rekord: serieT.rekord,
    );
    final wocheZiel = geplant == 0
        ? const BNaechstes(
            titel: 'Erster Plan',
            anteil: 0,
            text: 'Leg ihn einmal an, dann läuft er.',
          )
        : BNaechstes(
            titel: 'Woche voll machen',
            anteil: gemacht / geplant,
            text: gemacht >= geplant
                ? 'Alle $geplant Einheiten geschafft.'
                : 'Noch ${geplant - gemacht} '
                      '${geplant - gemacht == 1 ? 'Einheit' : 'Einheiten'} '
                      'diese Woche.',
          );
    final geschafftT = <(String, DateTime)>[
      for (final e in fertige)
        if (!e.datum.isBefore(montag))
          ('${e.name.trim().isEmpty ? 'Training' : e.name} trainiert', e.datum),
      for (final c in ausCheckIn)
        if (!c.datum.isBefore(montag)) (c.training.trim(), c.datum),
      for (final n in mitVerlauf)
        if (_bestwerteMitTag(n) case final w
            when w.length >= 2 &&
                !w.last.$1.isBefore(montag) &&
                w.last.$2 >
                    w
                        .sublist(0, w.length - 1)
                        .map((x) => x.$2)
                        .reduce(math.max))
          ('Neuer Bestwert: $n', w.last.$1),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    // Only the records: the training days already stand in the week
    // (Aufräumen 2027-01-01). Hidden while there is none.
    final geschafftListe = [
      for (final g
          in geschafftT.where((g) => g.$1.startsWith('Neuer Bestwert')).take(4))
        (g.$1, tagKurz(g.$2)),
    ];
    final wocheText = geplant == 0 ? '$gemacht' : '$gemacht/$geplant';
    final fertigeUebungen = heuteListe.where((x) => x.fertig).length;

    return Unterbereich(
      id: b.name,
      name: 'Training',
      icon: Icons.fitness_center,
      wert: _wert(b).$1,
      woche: _woche7(b),
      sub: _koerperZeile(),
      seiten: [
        BSeite(
          name: 'Heute',
          coach: _coach(
            b,
            frei && trainiertHeute
                ? 'Heute trainiert, das zählt mit.'
                : frei
                ? 'Heute ist frei. Erholung gehört zum Training.'
                : fertig
                ? 'Heute $name geschafft. Stark durchgezogen.'
                // Today's form instead of repeating the card (Rundgang
                // 2026-11-28, point 1).
                : tagesform ??
                      (_heute == null
                          ? 'Nach dem Check-in sage ich dir, wie du heute '
                                'rangehst.'
                          : 'Gut erholt. Heute kannst du die Ziele voll '
                                'angehen.'),
          ),
          bild: BBild(
            bau: (tipp, v, t) => TrainingHeuteBild(
              uebungen: heuteListe,
              titel: leer != null ? '' : name,
              unter: [
                if (zeitHeute != null) 'heute ${formatUhrzeit(zeitHeute)}',
                '${heuteListe.length} ${heuteListe.length == 1 ? 'Übung' : 'Übungen'}',
              ].join(' · '),
              leer: leer,
              tipp: tipp,
              v: v,
              t: t,
            ),
            zahlen: [
              BZahl(leer != null ? '–' : '${heuteListe.length}', 'Übungen'),
              BZahl(heuteWort, 'heute'),
              BZahl(
                geplant == 0 ? '$gemacht' : '$gemacht/$geplant',
                'diese Woche',
              ),
            ],
            knopf: _plan.isEmpty
                ? ('Plan anlegen', 't-heute')
                : frei
                ? ('Training ansehen', 't-heute')
                : fertig
                ? ('Training ansehen', 't-heute')
                : ('Training starten', 't-modus'),
            knopf2: _plan.isEmpty || frei
                ? null
                : (Icons.videocam_outlined, 't-form'),
          ),
          aufbau: BAufbau(
            dafuer: dafuer,
            jetzt: _plan.isEmpty
                ? const BJetzt(
                    titel: 'Leg deinen Plan an',
                    text: 'Einmal festlegen, dann läuft er von selbst.',
                    mitte: '–',
                    unter: 'Plan',
                    knopf: ('Plan anlegen', 't-heute'),
                  )
                : fertig
                ? BJetzt(
                    fertig: true,
                    titel: stark,
                    text: 'Heute $name durchgezogen.',
                    knopf: ('Training ansehen', 't-heute'),
                  )
                : frei
                ? BJetzt(
                    titel: 'Heute ist frei',
                    text: 'Erholung gehört zum Training.',
                    ring: geplant == 0 ? null : gemacht / geplant,
                    mitte: wocheText,
                    unter: 'diese Woche',
                    knopf: ('Training ansehen', 't-heute'),
                  )
                : BJetzt(
                    titel: 'Heute: $name',
                    text: zeitHeute == null
                        ? ''
                        : 'Um ${formatUhrzeit(zeitHeute)}.',
                    // At most four exercises, so the card never gets long
                    // (Phillip 2026-11-28).
                    zeilen: planHeute.isEmpty
                        ? [for (final u in heuteListe.take(4)) (u.name, u.ziel)]
                        : [
                            for (final u in planHeute.take(4))
                              (u.name, _zielHeute(u, today)),
                          ],
                    weitere: heuteListe.length > 4
                        ? '+ ${heuteListe.length - 4} weitere '
                              '${heuteListe.length == 5 ? 'Übung' : 'Übungen'}'
                        : null,
                    zeilenZiel: 't-heute',
                    ring: heuteListe.isEmpty
                        ? null
                        : fertigeUebungen / heuteListe.length,
                    mitte: '$fertigeUebungen/${heuteListe.length}',
                    unter: 'Übungen',
                    knopf: ('Training starten', 't-modus'),
                  ),
            serie: serie,
            naechstes: wocheZiel,
            // Without a plan: small Serie and Ziel, and the week from the
            // check-in instead of an empty picture (draft "Leere Stellen",
            // Phillip 2026-11-18).
            klein: _plan.isEmpty,
            bildErsatz: _plan.isEmpty
                ? (tipp) => tipp(
                    't-heute',
                    _WocheAusCheckIn(woche: woche, heute: heuteIndex),
                  )
                : null,
            geschafft: geschafftListe,
            // The exercises stand in "Jetzt dran", so the picture with
            // the discs and the "Mehr" list go (Rundgang 2026-11-28).
            mitBild: _plan.isEmpty,
            mitMehr: false,
          ),
          kacheln: [
            BKachel(
              id: 't-heute',
              titel: frei ? 'Heute' : 'Heute · $name',
              icon: Icons.fitness_center,
              feld: _plan.isEmpty ? null : heute,
              seite: _plan.isEmpty ? _planAnlegen : null,
            ),
            BKachel(
              id: 't-modus',
              titel: 'Trainings-Modus',
              icon: Icons.crop_portrait,
              feld: heute,
            ),
            BKachel(
              id: 't-form',
              titel: 'Form filmen',
              icon: Icons.videocam_outlined,
              feld: heute,
            ),
          ],
        ),
        BSeite(
          name: 'Woche',
          coach: stag != null
              ? 'Bei $stag hängst du seit 3 Wochen fest. Tipp auf „Zusammen '
                    'ansehen“, dann schauen wir drauf.'
              : geplant == 0
              ? 'Leg einmal deinen Plan an. Dann siehst du hier deine Woche.'
              : '$gemacht von $geplant geschafft. Verschiebt sich etwas, sage '
                    'ich dir warum.',
          bild: BBild(
            bau: (tipp, v, t) =>
                TrainingWocheBild(tage: wochenTage, tipp: tipp, v: v, t: t),
            zahlen: [
              BZahl(
                geplant == 0 ? '$gemacht' : '$gemacht/$geplant',
                'Einheiten',
              ),
              BZahl(
                sport.isEmpty ? '–' : sport.first,
                sport.length > 1 ? '+ ${sport.length - 1} mehr' : 'Sportart',
                ziel: 't-balance',
              ),
              BZahl(
                stag == null ? 'nichts' : 'ansehen',
                'hängt fest',
                ziel: 't-stag',
              ),
            ],
            knopf: (_plan.isEmpty ? 'Plan anlegen' : 'Plan ändern', 't-plan'),
            knopf2: (Icons.sports_gymnastics, 't-sport'),
          ),
          aufbau: BAufbau(
            dafuer: dafuer,
            jetzt: stag != null
                ? BJetzt(
                    titel: 'Hier hängst du fest',
                    text: festText!,
                    mitte: wocheText,
                    unter: 'Einheiten',
                    knopf: ('Zusammen ansehen', 't-stag'),
                  )
                : _plan.isEmpty
                ? const BJetzt(
                    titel: 'Leg deinen Plan an',
                    text: 'Dann siehst du hier deine Woche.',
                    mitte: '–',
                    unter: 'Plan',
                    knopf: ('Plan anlegen', 't-plan'),
                  )
                : BJetzt(
                    fertig: geplant > 0 && gemacht >= geplant,
                    titel: geplant > 0 && gemacht >= geplant
                        ? stark
                        : 'Deine Woche',
                    text: '$gemacht von $geplant Einheiten geschafft.',
                    ring: geplant == 0 ? null : gemacht / geplant,
                    mitte: wocheText,
                    unter: 'Einheiten',
                    knopf: ('Plan ändern', 't-plan'),
                  ),
            // Serie, Ziel and "Geschafft" only on Heute, no "Mehr"
            // (Rundgang 2026-11-28, point 2).
            mitUnterbau: false,
            mitMehr: false,
          ),
          kacheln: [
            BKachel(
              id: 't-woche',
              titel: 'Woche',
              icon: Icons.calendar_today,
              // Without a plan the week is empty: go straight to the plan
              // editor (Rundgang 2026-11-15, point 8).
              feld: _plan.isEmpty ? null : wocheF,
              seite: _plan.isEmpty ? _planAnlegen : null,
            ),
            BKachel(
              id: 't-balance',
              titel: 'Hybrid-Balance',
              icon: Icons.balance,
              // Without a plan the week is empty: go straight to the plan
              // editor (Rundgang 2026-11-15, point 8).
              feld: _plan.isEmpty ? null : wocheF,
              seite: _plan.isEmpty ? _planAnlegen : null,
            ),
            BKachel(
              id: 't-stag',
              titel: 'Hier hängst du fest',
              icon: Icons.timeline,
              // Without a plan the week is empty: go straight to the plan
              // editor (Rundgang 2026-11-15, point 8).
              feld: _plan.isEmpty ? null : wocheF,
              seite: _plan.isEmpty ? _planAnlegen : null,
            ),
            BKachel(
              id: 't-plan',
              titel: 'Dein Plan',
              icon: Icons.list_alt,
              wert: _plan.isEmpty ? 'Anlegen' : '$planTage Tage',
              feld: _plan.isEmpty ? null : planF,
              seite: _plan.isEmpty ? _planAnlegen : null,
            ),
            BKachel(
              id: 't-sport',
              titel: 'Sportarten',
              icon: Icons.sports,
              feld: _plan.isEmpty ? null : planF,
              seite: _plan.isEmpty ? _planAnlegen : null,
            ),
          ],
        ),
        BSeite(
          name: 'Fortschritt',
          coach: werte.length >= 2 && rekord != null
              ? '${zeigeUebung!}: ${werte.last >= rekord ? 'neuer Bestwert' : 'Bestwert ${_zahl1(rekord)}${kg ? ' kg' : ''}'}. '
                    'Was schlägst du als nächstes Ziel vor?'
              : 'Jede Übung bekommt ihre Kurve. Jeder Rekord lässt einen '
                    'goldenen Trieb wachsen.',
          bild: BBild(
            bau: (tipp, v, t) => TrainingVerlaufBild(
              uebungen: [
                ?zeigeUebung,
                for (final n in alle)
                  if (n != zeigeUebung) n,
              ].take(3).toList(),
              werte: werte,
              labels: [
                for (final (tag, _)
                    in zeigeUebung == null
                        ? const <(DateTime, double)>[]
                        : _bestwerteMitTag(zeigeUebung))
                  dayKey(tag) == dayKey(today)
                      ? 'heute'
                      : '${tag.day}.${tag.month}.',
              ],
              details: [
                for (final (tag, _)
                    in zeigeUebung == null
                        ? const <(DateTime, double)>[]
                        : _bestwerteMitTag(zeigeUebung))
                  _tagDetail(zeigeUebung!, tag),
              ],
              einheit: kg ? 'kg' : '',
              tipp: tipp,
              v: v,
              t: t,
            ),
            zahlen: [
              BZahl(
                rekord == null ? '–' : _zahl1(rekord),
                kg ? 'Rekord kg' : 'Rekord',
                ziel: 't-rekorde',
              ),
              BZahl(
                werte.length < 2
                    ? '–'
                    : '${werte.last - werte.first >= 0 ? '+' : '−'}${_zahl1((werte.last - werte.first).abs())}',
                'seit Start',
              ),
              BZahl('${alle.length}', 'Übungen'),
            ],
            knopf: ('Nächstes Ziel vorschlagen', 't-selbst'),
            knopf2: (Icons.play_circle_outline, 't-videos'),
          ),
          aufbau: BAufbau(
            dafuer: dafuer,
            jetzt: BJetzt(
              titel: 'Schlag dein nächstes Ziel vor',
              text: 'So brauchst du mich Schritt für Schritt weniger.',
              ring: rekord == null || rekord == 0 ? null : werte.last / rekord,
              mitte: rekord == null ? '–' : _zahl1(rekord),
              unter: kg ? 'Rekord kg' : 'Rekord',
              knopf: ('Nächstes Ziel vorschlagen', 't-selbst'),
            ),
            mitUnterbau: false,
            mitMehr: false,
          ),
          kacheln: [
            BKachel(
              id: 't-kurve',
              titel: 'Übungen im Verlauf',
              icon: Icons.trending_up,
              feld: verlaufF,
            ),
            BKachel(
              id: 't-rekorde',
              titel: 'Rekorde',
              icon: Icons.emoji_events_outlined,
              feld: verlaufF,
            ),
            BKachel(
              id: 't-videos',
              titel: 'Form-Videos',
              icon: Icons.play_circle_outline,
              feld: verlaufF,
            ),
            BKachel(
              id: 't-selbst',
              titel: 'Nächstes Ziel',
              icon: Icons.spa_outlined,
              feld: _plan.isEmpty ? null : heute,
              seite: _plan.isEmpty ? _planAnlegen : null,
            ),
          ],
        ),
      ],
    );
  }

  // --------------------------------------------------------------- Ernährung

  Unterbereich _teilErnaehrung() {
    const b = Bereich.ernaehrung;
    final today = widget.clock();
    final u = _essenUmfeld;
    final d = _essen.d;
    final slots = _mahlzeitSlots;
    final eintraege = d.tag(dayKey(today));
    final gegessen = slots.where((s) => eintraege[s.id]?.gegessen == true);
    final naechste = slots.where((s) => eintraege[s.id]?.gegessen != true);
    final minuteNun = today.hour * 60 + today.minute;
    // The meal due now: the first open one that is not long past, else
    // the last open one (Rundgang 2026-11-28, point 1).
    final dran =
        naechste.where((s) => s.minute + 90 >= minuteNun).firstOrNull ??
        naechste.lastOrNull;
    final verpasst = <int>{
      for (final (i, s) in slots.indexed)
        if (eintraege[s.id]?.gegessen != true &&
            dran != null &&
            s.minute < dran.minute)
          i,
    };
    final blaetter = kochbuchBlaetter(d);
    final rettung = d.gerichte.where((g) => g.quelle == 'coach').length;
    // The plant shows open dishes, cooked ones first; one rescue dish
    // glows as today's dish for the user.
    final kuechenGerichte = [
      ...d.gerichte.where((g) => g.freiAb == null && g.imKochbuch),
      ...d.gerichte.where((g) => g.freiAb == null && !g.imKochbuch),
    ].take(6).toList();
    final heuteGericht = kuechenGerichte
        .where((g) => g.quelle == 'coach' || g.gegen != null)
        .firstOrNull;
    final gesperrt = d.gerichte.where((g) => g.freiAb != null).toList()
      ..sort((a, b) => a.freiAb!.compareTo(b.freiAb!));
    final nochKochen = gesperrt.isEmpty
        ? null
        : math.max(1, gesperrt.first.freiAb! - kochenGesamt(d));
    final knospe = nochKochen == null ? null : 'nach $nochKochen Mal kochen';
    final offen = einkaufsliste(d)
        .where((p) => !d.einkauf.erledigt.contains(p.key))
        .length;
    final ids = {for (final s in _supplements) s.id};
    final gen = _genommen.where(ids.contains).length;
    final ziel = _kcalZiel;
    final next = naechsteOffene(_supplements, _genommen, today);
    final suppOffen = _supplements.length - gen;
    final trink = d.trinkTag(dayKey(today));
    final wasser = wasserZiel(u.kg, training: u.training != null);
    final minuteJetzt = today.hour * 60 + today.minute;
    double tagPos(int m) => ((m - 6 * 60) / (17 * 60)).clamp(0.0, 1.0);
    final wenigWasser = today.hour >= 13 && trink.liter < wasser / 2;
    final teller = tagesTeller(slots, eintraege);
    final kg = _weights.isEmpty ? null : _weights.last.kg;
    final vor14 = _weights.where(
      (w) => !w.datum.isAfter(today.subtract(const Duration(days: 14))),
    );
    final diff = kg == null || vor14.isEmpty ? null : kg - vor14.last.kg;
    // The goal range on the scale: from the weight two weeks ago, the
    // healthy step for the goal's direction (vault Körper komplett).
    final richtung = zielRichtung(u.profile.ziel);
    final (double, double)? zielBereich = vor14.isEmpty
        ? null
        : switch (richtung) {
            < 0 => (vor14.last.kg - 1.0, vor14.last.kg - .2),
            > 0 => (vor14.last.kg + .2, vor14.last.kg + 1.0),
            _ => (vor14.last.kg - .5, vor14.last.kg + .5),
          };
    Widget seite(Widget Function() bau) => _lebendig(bau);

    // New structure with more motivation, like Schlaf and Mindset (vault
    // Umsetzung/Schlaf und Mindset Aufbau; Phillip "gut weiter"
    // 2026-11-14). All numbers are counted from real entries.
    final ich = widget.profile.name.trim();
    final stark = ich.isEmpty ? 'Geschafft. Stark.' : 'Geschafft. Stark, $ich.';
    final zielSatz = widget.profile.zielSatz;
    final dafuer = zielSatz.isEmpty ? null : '„$zielSatz“';
    final montag = dayKey(montagVon(today));
    final wasserBasis = wasserZiel(u.kg, training: false);
    final alleGegessen = [
      if (slots.isNotEmpty)
        for (final e in d.tage.entries)
          if (e.value.values.where((m) => m.gegessen).length >= slots.length)
            e.key,
    ];
    final genugGetrunken = [
      for (final e in d.trinken.entries)
        if (e.value.liter >= wasserBasis) e.key,
    ];
    final serieEssen = serieTage(alleGegessen, today);
    final serieE = BSerie(
      zahl: serieEssen.jetzt,
      einheit: serieEssen.jetzt == 1 ? 'Tag' : 'Tage',
      text: serieEssen.jetzt == 0
          ? 'mit allen Mahlzeiten'
          : 'in Folge alle Mahlzeiten gegessen',
      rekord: serieEssen.rekord,
    );
    final serieWiegen = serieWochen([
      for (final w in _weights) dayKey(montagVon(w.datum)),
    ], today);
    final geschafftE = <(String, String, String)>[
      for (final t in alleGegessen)
        if (t.compareTo(montag) >= 0) ('Alle Mahlzeiten gegessen', t, 'c'),
      for (final t in genugGetrunken)
        if (t.compareTo(montag) >= 0) ('Genug getrunken', t, 'b'),
      for (final w in _weights)
        if (dayKey(w.datum).compareTo(montag) >= 0)
          ('Gewicht eingetragen', dayKey(w.datum), 'a'),
    ]..sort((a, b) => '${b.$2}${b.$3}'.compareTo('${a.$2}${a.$3}'));
    final geschafftListe = [
      for (final g in geschafftE.take(4)) (g.$1, tagKurz(DateTime.parse(g.$2))),
    ];
    final gewogenHeute = _weights.any((w) => dayKey(w.datum) == dayKey(today));
    final fehltWasser = wasser - trink.liter;

    return Unterbereich(
      id: b.name,
      name: 'Ernährung',
      icon: Icons.restaurant,
      wert: _wert(b).$1,
      woche: _woche7(b),
      sub: _koerperZeile(),
      seiten: [
        BSeite(
          name: 'Heute',
          coach: _coach(
            b,
            wenigWasser
                ? 'Erst ${literText(trink.liter)} von ${literText(wasser)} l. '
                      'Wenig Wasser macht nachmittags müde.'
                : slots.isEmpty
                ? 'Leg einmal fest, wie oft du isst. Dann plane ich deine '
                      'Mahlzeiten um Training und Termine.'
                : '${gegessen.length} von ${slots.length} Mahlzeiten. '
                      '${naechste.isEmpty ? 'Alles gegessen.' : 'Als Nächstes ${naechste.first.name} um ${naechste.first.uhrzeit}.'}',
          ),
          bild: BBild(
            bau: (tipp, v, t) => EssenHeuteBild(
              mahlzeiten: [
                for (final m in slots)
                  (
                    tagPos(m.minute),
                    eintraege[m.id]?.gegessen == true,
                    m.uhrzeit,
                  ),
              ],
              jetzt: tagPos(minuteJetzt),
              teller: [teller.eiweiss, teller.gemuese, teller.energie],
              liter: trink.liter,
              ziel: wasser,
              tipp: tipp,
              v: v,
              t: t,
            ),
            zahlen: [
              BZahl(
                slots.isEmpty ? '–' : '${gegessen.length}/${slots.length}',
                'Mahlzeiten',
              ),
              BZahl(
                naechste.isEmpty ? '–' : naechste.first.uhrzeit,
                'als Nächstes',
              ),
              BZahl('${literText(trink.liter)} l', 'Wasser', ziel: 'e-trinken'),
            ],
            knopf: ('Foto machen', 'e-foto'),
            knopf2: (Icons.local_fire_department_outlined, 'e-heiss'),
          ),
          aufbau: BAufbau(
            dafuer: dafuer,
            jetzt: slots.isEmpty
                ? const BJetzt(
                    titel: 'Leg deine Mahlzeiten fest',
                    text: 'Dann plane ich sie um Training und Termine.',
                    mitte: '–',
                    unter: 'Mahlzeiten',
                    knopf: ('Essen heute öffnen', 'e-essen'),
                  )
                : naechste.isEmpty
                ? BJetzt(
                    fertig: true,
                    titel: stark,
                    text: 'Alle ${slots.length} Mahlzeiten gegessen.',
                    knopf: ('Essen heute ansehen', 'e-essen'),
                  )
                : BJetzt(
                    titel: '${dran!.name} um ${dran.uhrzeit}',
                    text: 'Ohne Kalorienzählen.',
                    ring: gegessen.length / slots.length,
                    mitte: '${gegessen.length}/${slots.length}',
                    unter: 'Mahlzeiten',
                    knopf: ('Essen eintragen', 'e-essen'),
                    zeilen: [
                      for (final (i, s) in slots.indexed)
                        (
                          verpasst.contains(i)
                              ? '${s.name} · nachtragen'
                              : s.name,
                          s.uhrzeit,
                        ),
                    ],
                    haken: [
                      for (final s in slots) eintraege[s.id]?.gegessen == true,
                    ],
                    hell: slots.indexOf(dran),
                    leise: verpasst,
                    zeilenZiel: 'e-essen',
                  ),
            serie: serieE,
            naechstes: BNaechstes(
              titel: 'Wasser heute',
              anteil: wasser == 0 ? 0 : trink.liter / wasser,
              text: fehltWasser <= 0
                  ? '${literText(trink.liter)} l, geschafft.'
                  : 'Noch ${literText(fehltWasser)} l bis '
                        '${literText(wasser)} l.',
            ),
            geschafft: geschafftListe,
            // Only what the picture cannot open: Foto and Heißhunger
            // (Rundgang 2026-11-28; Trinken sits in the glass).
            mehr: const [
              BMehr('Foto vom Teller', ziel: 'e-foto'),
              BMehr('Heißhunger', ziel: 'e-heiss'),
            ],
          ),
          kacheln: [
            BKachel(
              id: 'e-essen',
              titel: 'Dein Essen heute',
              icon: Icons.show_chart,
              feld: _feld(
                b,
                'energie,teller',
                'Dein Essen heute',
                Icons.show_chart,
                'Oben deine Mahlzeiten auf der Energie-Kurve, darunter füllt '
                    'sich dein Teller. Gezählt wird nichts.',
              ),
            ),
            BKachel(
              id: 'e-foto',
              titel: 'Foto',
              icon: Icons.photo_camera_outlined,
              seite: (_) => seite(() => FotoSeite(umfeld: u)),
            ),
            BKachel(
              id: 'e-heiss',
              titel: 'Heißhunger',
              icon: Icons.local_fire_department_outlined,
              seite: (_) => seite(() => HeisshungerSeite(umfeld: u)),
            ),
            BKachel(
              id: 'e-trinken',
              titel: 'Trinken',
              icon: Icons.local_drink_outlined,
              seite: (_) => seite(() => TrinkenSeite(umfeld: u)),
            ),
          ],
        ),
        BSeite(
          name: 'Küche',
          coach: blaetter == 0
              ? 'Jedes Gericht, das du kochst und bewertest, wird ein Blatt. '
                    'Die Einkaufsliste kommt aus deinen Gerichten.'
              : '$blaetter ${blaetter == 1 ? 'Gericht' : 'Gerichte'} in deinem '
                    'Kochbuch. Die Einkaufsliste kommt von selbst daraus.',
          bild: BBild(
            bau: (tipp, v, t) => KuecheBild(
              blaetter: [
                for (final g in kuechenGerichte)
                  (
                    name: g.name,
                    voll: g.imKochbuch,
                    rettung: g.quelle == 'coach',
                    heute: g.id == heuteGericht?.id,
                  ),
              ],
              knospe: knospe,
              korb: offen,
              tipp: tipp,
              v: v,
              t: t,
            ),
            zahlen: [
              BZahl('$blaetter', 'Gerichte', ziel: 'e-koch'),
              BZahl('$rettung', 'Rettung'),
              BZahl('$offen', 'im Korb'),
            ],
            knopf: ('Einkaufsliste', 'e-einkauf'),
            knopf2: (Icons.menu_book_outlined, 'e-koch'),
          ),
          aufbau: BAufbau(
            dafuer: dafuer,
            jetzt: BJetzt(
              titel: heuteGericht == null
                  ? 'Koch etwas aus deinem Kochbuch'
                  : 'Heute kochen: ${heuteGericht.name}',
              text:
                  'Jedes Gericht, das du kochst und bewertest, wird ein '
                  'Blatt.',
              ring: blaetter / variantenAb,
              mitte: '$blaetter',
              unter: blaetter == 1 ? 'Gericht' : 'Gerichte',
              knopf: ('Kochbuch öffnen', 'e-koch'),
            ),
            serie: serieE,
            naechstes: gesperrt.isNotEmpty
                ? BNaechstes(
                    titel: 'Neues Gericht freischalten',
                    anteil: kochenGesamt(d) / gesperrt.first.freiAb!,
                    text: 'Noch $nochKochen Mal kochen.',
                  )
                : BNaechstes(
                    titel: 'Eigene Varianten',
                    anteil: blaetter / variantenAb,
                    text: blaetter >= variantenAb
                        ? 'Du baust jetzt deine eigenen Varianten.'
                        : 'Noch ${variantenAb - blaetter} '
                              '${variantenAb - blaetter == 1 ? 'Blatt' : 'Blätter'}.',
                  ),
            geschafft: geschafftListe,
            mitUnterbau: false,
            mitMehr: false,
          ),
          kacheln: [
            BKachel(
              id: 'e-koch',
              titel: 'Dein Kochbuch',
              icon: Icons.menu_book_outlined,
              seite: (_) => seite(() => KochbuchSeite(umfeld: u)),
            ),
            BKachel(
              id: 'e-einkauf',
              titel: 'Einkaufsliste',
              icon: Icons.shopping_cart_outlined,
              seite: (_) => seite(() => EinkaufslisteSeite(umfeld: u)),
            ),
          ],
        ),
        BSeite(
          name: 'Ziel',
          coach: suppOffen > 0 && next != null
              ? 'Supplements: $suppOffen offen, nächste ${next.zeit} '
                    '${next.name}. Tipp auf die Kapseln zum Abhaken.'
              : diff == null
              ? 'Das kcal-Ziel ist nur Orientierung. Gezählt wird nichts.'
              : 'In zwei Wochen ${diff > 0 ? '+' : (diff < 0 ? '−' : '±')}'
                    '${_HomePageState._komma(diff.abs())} kg. Der Wochenschnitt '
                    'zählt, nicht der einzelne Tag.',
          bild: BBild(
            bau: (tipp, v, t) => ZielBild(
              kcal: ziel,
              kg: kg,
              kgAlt: vor14.isEmpty ? null : vor14.last.kg,
              bereich: zielBereich,
              unter: diff == null
                  ? (kg == null ? '' : 'heute')
                  : '${diff > 0 ? '+' : (diff < 0 ? '−' : '±')}'
                        '${_HomePageState._komma(diff.abs())} in 2 Wochen · ',
              unterGold: diff == null || zielBereich == null
                  ? ''
                  : kg! >= zielBereich.$1 && kg <= zielBereich.$2
                  ? 'passt zum Ziel'
                  : 'noch nicht im Zielbereich',
              kapseln: [
                for (final s in _supplements)
                  (s.name, _genommen.contains(s.id)),
              ],
              tipp: tipp,
              v: v,
              t: t,
            ),
            zahlen: [
              BZahl(
                kg == null ? '–' : _HomePageState._komma(kg),
                'kg heute',
                ziel: 'e-ziel',
              ),
              BZahl(
                diff == null
                    ? '–'
                    : '${diff > 0 ? '+' : (diff < 0 ? '−' : '±')}${_HomePageState._komma(diff.abs())}',
                'in 2 Wochen',
              ),
              BZahl(
                _supplements.isEmpty ? '–' : '$gen/${_supplements.length}',
                'Supplements',
                ziel: 'e-supp',
              ),
            ],
            knopf: ('Gewicht eintragen', 'e-ziel'),
            knopf2: (Icons.medication_outlined, 'e-supp'),
          ),
          aufbau: BAufbau(
            dafuer: dafuer,
            jetzt: suppOffen > 0 && next != null
                ? BJetzt(
                    titel: 'Supplement: ${next.name}',
                    text: 'Um ${next.zeit}. Noch $suppOffen offen für heute.',
                    ring: gen / _supplements.length,
                    mitte: '$gen/${_supplements.length}',
                    unter: 'genommen',
                    knopf: ('Abhaken', 'e-supp'),
                  )
                : !gewogenHeute
                ? BJetzt(
                    titel: 'Trag dein Gewicht ein',
                    text: 'Der Wochenschnitt zählt, nicht der einzelne Tag.',
                    mitte: kg == null ? '–' : _HomePageState._komma(kg),
                    unter: 'kg zuletzt',
                    knopf: ('Gewicht eintragen', 'e-ziel'),
                  )
                : BJetzt(
                    fertig: true,
                    titel: stark,
                    text: _supplements.isEmpty
                        ? 'Gewicht ist für heute eingetragen.'
                        : 'Gewicht und Supplements sind für heute erledigt.',
                    knopf: ('kcal und Gewicht ansehen', 'e-ziel'),
                  ),
            serie: BSerie(
              zahl: serieWiegen.jetzt,
              einheit: serieWiegen.jetzt == 1 ? 'Woche' : 'Wochen',
              text: serieWiegen.jetzt == 0
                  ? 'Startet mit deinem nächsten Eintrag'
                  : 'in Folge gewogen',
              rekord: serieWiegen.rekord,
            ),
            naechstes: _supplements.isEmpty
                ? BNaechstes(
                    titel: 'Gewicht diese Woche',
                    anteil:
                        serieWiegen.jetzt > 0 &&
                            _weights.any(
                              (w) => dayKey(w.datum).compareTo(montag) >= 0,
                            )
                        ? 1
                        : 0,
                    text: 'Einmal pro Woche reicht.',
                  )
                : BNaechstes(
                    titel: 'Alle ${_supplements.length} Kapseln',
                    anteil: gen / _supplements.length,
                    text: suppOffen == 0
                        ? 'Alle $gen genommen.'
                        : 'Noch $suppOffen offen heute.',
                  ),
            geschafft: geschafftListe,
            mitUnterbau: false,
            mitMehr: false,
          ),
          kacheln: [
            BKachel(
              id: 'e-ziel',
              titel: 'kcal & Gewicht',
              icon: Icons.monitor_weight_outlined,
              feld: _feld(
                b,
                'kcal,gewicht',
                'kcal & Gewicht',
                Icons.monitor_weight_outlined,
                'Bewegt sich dein Gewicht 3 Wochen nicht passend zum Ziel, '
                    'frage ich dich zuerst.',
              ),
            ),
            BKachel(
              id: 'e-supp',
              titel: 'Supplements',
              icon: Icons.medication_outlined,
              feld: _feld(
                b,
                'supp',
                'Supplement-Routine',
                Icons.medication_outlined,
                'Du legst alles selbst fest. Bei Fragen zu Mitteln oder '
                    'Mengen: frag deinen Arzt.',
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --------------------------------------------------------- Schlaf & Routine

  Unterbereich _teilSchlaf() {
    const b = Bereich.schlaf;
    final today = widget.clock();
    final u = _schlafUmfeld;
    final d = _schlaf.d;
    final morgen = d.morgenAm(dayKey(today));
    final bz = _bettzeit;
    final journal = d.journalAm(dayKey(today));
    final muster = sichtbareSchlafMuster(d);
    final letzte = _sleep.reversed.take(7).toList().reversed.toList();
    final naechte = [
      for (final e in letzte) (e.stunden, 'MDMDFSS'[e.datum.weekday - 1]),
    ];
    final schnitt = letzte.isEmpty
        ? null
        : letzte.map((e) => e.stunden).reduce((a, b) => a + b) / letzte.length;
    final kurz = letzte.where((e) => e.stunden < 6.5).length;
    final minute = today.hour * 60 + today.minute;
    int? minuten(String z) {
      final m = RegExp(r'^(\d{1,2})[:.](\d{2})').firstMatch(z.trim());
      return m == null
          ? null
          : int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
    }

    final dankbar =
        journal?.dankbar.where((x) => x.trim().isNotEmpty).length ?? 0;
    final besser =
        journal?.besser.where((x) => x.trim().isNotEmpty).length ?? 0;
    final gewaehlt = morgen == null
        ? null
        : morgen.himmel >= 67
        ? 0
        : morgen.himmel >= 34
        ? 1
        : 2;
    Widget seite(Widget Function() bau) => _lebendig(bau);

    // New structure with more motivation (vault Umsetzung/Schlaf und
    // Mindset Aufbau, Phillip "passt" 2026-11-13). All numbers are counted
    // from real entries.
    final name = widget.profile.name.trim();
    final stark = name.isEmpty
        ? 'Geschafft. Stark.'
        : 'Geschafft. Stark, $name.';
    final zielSatz = widget.profile.zielSatz;
    final dafuer = zielSatz.isEmpty ? null : '„$zielSatz“';
    final montag = dayKey(montagVon(today));
    final brauch = u.zeiten.stunden;
    final serieNacht = serieTage([
      for (final e in _sleep)
        if (e.stunden >= 7) dayKey(e.datum),
    ], today);
    final geschafft = <(String, String, String)>[
      for (final m in d.morgen)
        if (m.tag.compareTo(montag) >= 0) ...[
          if (m.wert >= 75) ('Schlafwert ${m.wert}', m.tag, 'b'),
          if (m.stunden >= brauch)
            (
              '${_HomePageState._komma(m.stunden)} Stunden geschlafen',
              m.tag,
              'a',
            ),
        ],
      for (final j in d.journal)
        if (j.tag.compareTo(montag) >= 0 && (j.guteNacht != null || j.fertig))
          ('Abend-Journal komplett', j.tag, 'c'),
    ]..sort((a, b) => '${b.$2}${b.$3}'.compareTo('${a.$2}${a.$3}'));
    final geschafftListe = [
      for (final g in geschafft.take(4)) (g.$1, tagKurz(DateTime.parse(g.$2))),
    ];
    final wecker = u.weckzeit == null ? null : formatUhrzeit(u.weckzeit!);
    final bettText = bz == null ? null : formatUhrzeit(bz.bett);

    // The day after the morning entry as rows, like Training and Ernährung
    // (Rundgang 2026-11-28, point 1): what is done gets a tick, what is
    // due now sits on the light band. Light only until noon.
    const wieNamen = ['Frisch', 'Okay', 'Gerädert'];
    final routineAb = _routine.isEmpty ? null : minuten(_routine.first.zeit);
    final journalFertig =
        journal != null && (journal.guteNacht != null || journal.fertig);
    final tagZeilen = <(String, String, bool, String)>[
      if (morgen != null)
        (
          'Aufgewacht · ${wieNamen[gewaehlt!].toLowerCase()}',
          'Wert ${morgen.wert}',
          true,
          's-himmel',
        ),
      if (today.hour < 12) ('Licht am Morgen', '5 Min', false, 's-licht'),
      if (routineAb != null)
        (
          'Abendroutine',
          _routine.first.zeit,
          minute >= routineAb + 30,
          's-routine',
        ),
      ('Abend-Journal', '${dankbar + besser}/6', journalFertig, 's-journal'),
      if (bettText != null)
        ('Ins Bett', bettText, journal?.guteNacht != null, 's-ruhe'),
    ];
    final dranIndex = tagZeilen.indexWhere((z) => !z.$3);
    final dran = dranIndex < 0 ? null : tagZeilen[dranIndex];
    final (String, String)? dranTitel = switch (dran?.$4) {
      's-licht' => ('Jetzt 5 Minuten ins Licht', 'Licht-Timer starten'),
      's-routine' =>
        minute >= (routineAb ?? 0)
            ? ('Deine Abendroutine läuft', 'Abendroutine ansehen')
            : (
                'Um ${_routine.first.zeit} startet deine Abendroutine',
                'Abendroutine ansehen',
              ),
      's-journal' => ('Dein Abend-Journal', 'Abend-Journal öffnen'),
      's-ruhe' => ('Um $bettText ins Bett', 'Gute Nacht'),
      _ => null,
    };

    return Unterbereich(
      id: b.name,
      name: 'Schlaf & Routine',
      icon: Icons.bedtime,
      wert: _wert(b).$1,
      woche: _woche7(b),
      sub: _koerperZeile(),
      // From 17:00 the evening comes first, not "Guten Morgen"
      // (Rundgang 2026-11-15, point 9).
      startSeite: switch (widget.clock().hour) {
        >= 17 || < 4 => 2,
        _ => 0,
      },
      seiten: [
        BSeite(
          name: 'Morgen',
          coach: _coach(
            b,
            morgen == null
                ? 'Guten Morgen. Ein Tipp im Himmel unten, dann steht dein '
                      'Schlafwert.'
                : today.hour < 12
                ? 'Schlafwert ${morgen.wert} heute. Jetzt 5 Minuten raus ins '
                      'Licht, das macht dich wach.'
                : dranTitel == null
                ? 'Schlafwert ${morgen.wert} heute. Dein Tag ist erledigt.'
                : 'Schlafwert ${morgen.wert} heute. Als Nächstes: '
                      '${dranTitel.$1.replaceFirst('Dein ', 'dein ')}.',
          ),
          bild: BBild(
            bau: (tipp, v, t) => MorgenBild(
              licht: 0,
              gewaehlt: gewaehlt,
              tipp: tipp,
              v: v,
              t: t,
              wert: morgen?.wert,
              wie: gewaehlt == null ? '' : '${wieNamen[gewaehlt]} aufgewacht',
              unter: morgen == null
                  ? ''
                  : '${_HomePageState._komma(morgen.stunden)} h geschlafen'
                        ' · tippen zum Ändern',
              teile: morgen == null
                  ? const []
                  : [
                      for (final e in teilNamen.entries)
                        (e.value, morgen.teile[e.key] ?? 0),
                    ],
            ),
            zahlen: [
              BZahl(
                u.weckzeit == null ? '–' : formatUhrzeit(u.weckzeit!),
                'Wecker',
                ziel: 's-wecker',
              ),
              BZahl(morgen == null ? '–' : '${morgen.wert}', 'Schlafwert'),
              BZahl(
                morgen == null
                    ? '–'
                    : '${_HomePageState._komma(morgen.stunden)} h',
                'geschlafen',
              ),
            ],
            knopf: ('Licht-Timer starten', 's-licht'),
            knopf2: (Icons.alarm, 's-wecker'),
          ),
          aufbau: BAufbau(
            dafuer: dafuer,
            // Without an answer the sky picture below asks; "Jetzt dran"
            // shows the day instead of asking a second time (Aufräumen
            // 2027-01-01).
            jetzt: morgen == null && dranTitel == null
                ? const BJetzt(
                    titel: 'Wie bist du aufgewacht?',
                    text: 'Ein Tipp, dann steht dein Schlafwert.',
                    mitte: '–',
                    unter: 'Schlafwert',
                    knopf: ('Aufwachen eintragen', 's-himmel'),
                  )
                : dranTitel == null
                ? BJetzt(
                    fertig: true,
                    titel: stark,
                    text: 'Dein Tag ist erledigt. Gute Nacht.',
                  )
                : BJetzt(
                    titel: dranTitel.$1,
                    text: today.hour < 12
                        ? 'Das macht dich wach und stellt deine innere Uhr.'
                        : morgen == null
                        ? 'Das ist als Nächstes dran.'
                        : 'Dein Morgen ist erledigt. Das ist als Nächstes '
                              'dran.',
                    ring: morgen == null ? null : morgen.wert / 100,
                    mitte: morgen == null ? '' : '${morgen.wert}',
                    unter: morgen == null ? '' : 'Schlafwert',
                    knopf: (dranTitel.$2, dran!.$4),
                    zeilen: [for (final z in tagZeilen) (z.$1, z.$2)],
                    haken: [for (final z in tagZeilen) z.$3],
                    hell: dranIndex,
                  ),
            // One series for the whole area, the one that fits the goal:
            // nights with enough sleep (Rundgang 2026-11-28, point 5).
            serie: BSerie(
              zahl: serieNacht.jetzt,
              einheit: serieNacht.jetzt == 1 ? 'Nacht' : 'Nächte',
              text: 'mit 7 Stunden oder mehr',
              rekord: serieNacht.rekord,
            ),
            naechstes: letzte.isEmpty
                ? const BNaechstes(
                    titel: 'Erste Nacht',
                    anteil: 0,
                    text: 'Trag morgen früh ein, wie du aufgewacht bist.',
                  )
                : BNaechstes(
                    titel: 'Woche ohne kurze Nacht',
                    anteil: (letzte.length - kurz) / 7,
                    text: kurz == 0
                        ? '${letzte.length} von 7 Nächten lang genug.'
                        : '$kurz ${kurz == 1 ? 'kurze Nacht' : 'kurze Nächte'} '
                              'in den letzten 7.',
                  ),
            geschafft: geschafftListe,
            // Only what nothing else opens (Rundgang 2026-11-28, point 4).
            mehr: [BMehr('Wecker', wert: wecker, ziel: 's-wecker')],
          ),
          kacheln: [
            BKachel(
              id: 's-himmel',
              titel: 'Aufwach-Himmel',
              icon: Icons.wb_twilight,
              seite: (_) => seite(() => AufwachSeite(umfeld: u)),
            ),
            BKachel(
              id: 's-licht',
              titel: 'Sonnenlicht',
              icon: Icons.wb_sunny_outlined,
              seite: (_) => seite(() => AufwachSeite(umfeld: u)),
            ),
            BKachel(
              id: 's-wecker',
              titel: 'Wecker',
              icon: Icons.alarm,
              seite: (_) => seite(() => WeckerSeite(umfeld: u)),
            ),
          ],
        ),
        BSeite(
          name: 'Nacht',
          coach: muster.isNotEmpty
              ? 'Ich habe etwas bei dir erkannt: ${muster.first.text} Tipp '
                    'rechts unten, dann siehst du alles.'
              : bz == null
              ? 'Leg deine Schlafzeiten fest. Daraus rechne ich jeden Abend '
                    'deine Bettzeit.'
              : 'Heute ${formatUhrzeit(bz.bett)} ins Bett, dann passt die '
                    'Nacht zu deinem Wecker.',
          bild: BBild(
            bau: (tipp, v, t) => NachtBild(
              bett: bz == null ? '–' : formatUhrzeit(bz.bett),
              auf: bz == null ? '–' : formatUhrzeit(bz.aufstehen),
              // Tonight only; last night's score lives on Morgen
              // (Rundgang 2026-11-28, point 3).
              wert: bz == null ? '–' : '${_HomePageState._komma(brauch)} h',
              unter: bz == null ? 'Leg deine Schlafzeiten fest' : 'heute Nacht',
              naechte: naechte,
              tipp: tipp,
              v: v,
              t: t,
            ),
            zahlen: [
              BZahl(
                schnitt == null ? '–' : '${_HomePageState._komma(schnitt)} h',
                'Schnitt',
              ),
              BZahl(
                bz == null ? '–' : formatUhrzeit(bz.bett),
                'ins Bett',
                ziel: 's-zeiten',
              ),
              BZahl('$kurz', 'kurze Nächte', ziel: 's-naechte'),
            ],
            knopf: ('Schlafzeiten', 's-zeiten'),
            knopf2: (Icons.hub_outlined, 's-muster'),
          ),
          aufbau: BAufbau(
            dafuer: dafuer,
            jetzt: bz == null
                ? const BJetzt(
                    titel: 'Leg deine Schlafzeiten fest',
                    text: 'Daraus rechne ich jeden Abend deine Bettzeit.',
                    mitte: '–',
                    unter: 'Bettzeit',
                    knopf: ('Schlafzeiten festlegen', 's-zeiten'),
                  )
                : BJetzt(
                    titel: 'Heute um $bettText ins Bett',
                    text: 'Dann passt die Nacht zu deinem Wecker.',
                    ring: schnitt == null ? null : schnitt / brauch,
                    mitte: schnitt == null
                        ? '–'
                        : _HomePageState._komma(schnitt),
                    unter: 'Std im Schnitt',
                    knopf: ('Schlafzeiten', 's-zeiten'),
                  ),
            mitUnterbau: false,
            mehr: [
              BMehr(
                'Erkannt bei dir',
                wert: muster.isEmpty ? null : '${muster.length}',
                ziel: 's-muster',
              ),
            ],
          ),
          kacheln: [
            BKachel(
              id: 's-wert',
              titel: 'Schlafwert',
              icon: Icons.nightlight_round,
              feld: _feld(
                b,
                'wert',
                'Schlafwert',
                Icons.nightlight_round,
                'Aus vier Teilen. Später kommen die Daten auch von Uhr oder '
                    'Ring.',
              ),
            ),
            BKachel(
              id: 's-naechte',
              titel: 'Nächte',
              icon: Icons.bar_chart,
              feld: _feld(
                b,
                'naechte',
                'Letzte Nächte',
                Icons.bar_chart,
                'Deine Nächte und wie lange du geschlafen hast.',
              ),
            ),
            BKachel(
              id: 's-zeiten',
              titel: 'Schlafzeiten',
              icon: Icons.schedule,
              feld: _feld(
                b,
                'zeiten',
                'Deine Schlafzeiten',
                Icons.schedule,
                'Daraus rechne ich jeden Abend deine Bettzeit.',
              ),
            ),
            BKachel(
              id: 's-muster',
              titel: 'Erkannt bei dir',
              icon: Icons.hub_outlined,
              seite: (_) => seite(() => SchlafMusterSeite(umfeld: u)),
            ),
          ],
        ),
        BSeite(
          name: 'Abend',
          coach: journal?.guteNacht != null
              ? 'Heute ist alles erledigt. Gute Nacht.'
              : _routine.isEmpty
              ? 'Leg einmal fest, wie dein Abend aussieht. Danach 3 und 3, '
                    'dann Gute Nacht.'
              : 'Um ${_routine.first.zeit} geht deine Routine los. Danach 3 '
                    'und 3, dann Gute Nacht.',
          bild: BBild(
            bau: (tipp, v, t) => AbendBild(
              kerzen: [
                for (final r in _routine.take(3))
                  (r.was, (minuten(r.zeit) ?? 24 * 60) <= minute),
              ],
              dankbar: dankbar,
              besser: besser,
              tipp: tipp,
              v: v,
              t: t,
            ),
            zahlen: [
              BZahl(
                _routine.isEmpty ? '–' : _routine.first.zeit,
                'Routine ab',
                ziel: 's-routine',
              ),
              BZahl('${dankbar + besser}/6', 'Sterne', ziel: 's-journal'),
              BZahl(bz == null ? '–' : formatUhrzeit(bz.bett), 'Bett'),
            ],
            knopf: ('Gute Nacht', 's-ruhe'),
            knopf2: (Icons.wb_sunny_outlined, 's-tag'),
          ),
          aufbau: BAufbau(
            dafuer: dafuer,
            jetzt: journal?.guteNacht != null
                ? BJetzt(
                    fertig: true,
                    titel: stark,
                    text: 'Heute ist alles erledigt. Gute Nacht.',
                  )
                : BJetzt(
                    titel: 'Dein Abend-Journal',
                    text:
                        '3 Mal dankbar, 3 Mal morgen besser. Dann Gute Nacht.',
                    ring: (dankbar + besser) / 6,
                    mitte: '${dankbar + besser}/6',
                    unter: 'Sterne',
                    knopf: ('Gute Nacht', 's-ruhe'),
                  ),
            mitUnterbau: false,
            mehr: [const BMehr('Dein Tag vom Coach', ziel: 's-tag')],
          ),
          kacheln: [
            BKachel(
              id: 's-journal',
              titel: 'Abend-Journal',
              icon: Icons.auto_awesome_outlined,
              seite: (_) => seite(() => AbendSeite(umfeld: u)),
            ),
            BKachel(
              id: 's-routine',
              titel: 'Abendroutine',
              icon: Icons.format_list_bulleted,
              feld: _feld(
                b,
                'routine',
                'Abendroutine',
                Icons.format_list_bulleted,
                'Einmal festgelegt. Wenn der Schlaf öfter schlecht ist, passe '
                    'ich sie an.',
              ),
            ),
            BKachel(
              id: 's-ruhe',
              titel: 'Ruhezustand',
              icon: Icons.dark_mode_outlined,
              seite: (_) => seite(() => AbendSeite(umfeld: u)),
            ),
            BKachel(
              id: 's-tag',
              titel: 'Dein Tag vom Coach',
              icon: Icons.wb_sunny,
              seite: (_) => seite(() => TagesablaufSeite(umfeld: u)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Mo..So as small dots: gold = trained, ring = planned.

/// "62,5" or "60": one decimal at most.
String _zahl1(double v) {
  final r = (v * 10).round() / 10;
  return (r == r.roundToDouble() ? r.toInt().toString() : '$r').replaceAll(
    '.',
    ',',
  );
}

/// Training without a plan: the week as 7 discs, gold where the check-in
/// says trained.
class _WocheAusCheckIn extends StatelessWidget {
  const _WocheAusCheckIn({required this.woche, required this.heute});

  final List<bool?> woche;
  final int heute;

  @override
  Widget build(BuildContext context) {
    final n = woche.where((x) => x == true).length;
    final satz = n == 0
        ? 'Noch keine Einheit diese Woche.'
        : '$n ${n == 1 ? 'Einheit' : 'Einheiten'} diese Woche, aus deinem '
              'Check-in.';
    return Container(
      key: const ValueKey('woche-check-in'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: Klar.glas,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('DEINE WOCHE', style: Umbau.label),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < 7; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: woche[i] == true ? Umbau.grad : null,
                        color: woche[i] == true
                            ? null
                            : const Color(0x14FFF5E6),
                        border: i == heute
                            ? Border.all(color: Glas.label, width: 1.5)
                            : null,
                        boxShadow: woche[i] == true
                            ? const [
                                BoxShadow(
                                  color: Color(0x40E0BF7E),
                                  blurRadius: 12,
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        const ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'][i],
                        style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          color: woche[i] == true ? Umbau.tinte : Glas.soft,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '$satz\nMit Plan stehen hier deine Übungen.',
            textAlign: TextAlign.center,
            style: Glas.tSoft.copyWith(fontSize: 12.5, height: 1.45),
          ),
        ],
      ),
    );
  }
}
