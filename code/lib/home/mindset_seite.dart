part of 'home_page.dart';

/// Mindset: four pages Heute, Dranbleiben, Ruhe, Langfristig (vault
/// Umsetzung/Mindset komplett, Entwurf 7, Phillip "Ja" 2026-10-29).
extension _Mindset on _HomePageState {
  MindsetCoach get _mindsetCoach => widget.coach is MindsetCoach
      ? widget.coach as MindsetCoach
      : const NoMindsetCoach();

  /// What comes next today, for the Danach-Plan.
  List<String> _tagDanach() {
    final jetzt = widget.clock();
    final m = jetzt.hour * 60 + jetzt.minute;
    final r = _tagRahmen;
    final punkte = <(int, String)>[
      for (final s in _mahlzeitSlots) (s.minute, '${s.name} ${s.uhrzeit}'),
      if (r.training case final t?)
        (t, '${shortDay(_woche.forDay(jetzt).trim())} ${formatUhrzeit(t)}'),
      if (_bettzeit?.bett case final b?)
        (b, 'Ins Bett ${formatUhrzeit(b % 1440)}'),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return [
      for (final p in punkte)
        if (p.$1 > m) p.$2,
    ];
  }

  /// The dark full-screen moment "Kopf frei" (Entwurf 3).
  Future<void> _oeffneKopfFrei() {
    final tage = checkInStreak(_checkIns, widget.clock());
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => KopfFreiSeite(
          u: _mindsetUmfeld,
          erfolg: tage >= 2 ? 'Seit $tage Tagen am Stück eingecheckt.' : '',
        ),
      ),
    );
  }

  /// Ticks today's "Kopf frei" step off, or on again.
  Future<void> _kopfSchrittUmschalten() async {
    final k = _mindset.d.kopfSchrittAm(dayKey(widget.clock()));
    if (k == null) return;
    await _mindset.setze(
      _mindset.d.copyWith(kopfSchritt: k.mitErledigt(!k.erledigt)),
    );
  }

  MindsetUmfeld get _mindsetUmfeld => MindsetUmfeld(
    stand: _mindset,
    profile: widget.profile,
    coach: _mindsetCoach,
    jetzt: widget.clock,
    tagDanach: _tagDanach(),
    kontext: _essenTagText(),
  );

  Feld _mFeld(
    String titel,
    IconData icon,
    String coach,
    Widget Function(MindsetUmfeld u) seite,
  ) => Feld(
    titel: titel,
    icon: icon,
    coach: coach,
    inhalt: (_) => [seite(_mindsetUmfeld)],
  );

  Widget _mindsetSeite() {
    const b = Bereich.mindset;
    final d = _mindset.d;
    final heute = widget.clock();
    final name = widget.profile.name.trim();
    final offen = d.offeneSteine;
    final w = wortWoche(d, heute);
    final stufe = selbststaendig(d);
    final aus = ausredenListe(d);
    final muster = sichtbareMuster(_muster);
    final durch = inWoche(_durchgezogen, heute).length;
    final durchVorher = inWoche(
      _durchgezogen,
      heute.subtract(const Duration(days: 7)),
    ).length;
    final ruhe = ruheWoche(d, heute);
    final werteSchnittW = werteSchnitt(d, heute);
    final brief = naechsterBrief(d, heute);
    final offeneBriefeN = offeneBriefe(d, heute).length;
    final rad = d.raeder.lastOrNull;
    final radTage = tageBisRad(d, heute);

    final bergF = _mFeld(
      'Dein Berg',
      Icons.landscape,
      offen.isEmpty
          ? 'Leg alles drauf, wovor du dich drückst. Jeder Stein bekommt einen '
                'ersten Schritt von 2 Minuten.'
          : 'Tipp einen Stein an. Ich will heute nur 2 Minuten von dir.',
      (u) => BergSeite(u: u),
    );
    final wortF = _mFeld(
      'Wort gehalten',
      Icons.handshake_outlined,
      'Morgens bis zu 3 Sachen vornehmen, abends ehrlich abhaken.',
      (u) => WortSeite(u: u),
    );
    final ruheF = _mFeld(
      'Ruhe-Knopf',
      Icons.self_improvement,
      'Drei Minuten. Alles andere aus.',
      (u) => RuheSeite(u: u),
    );
    final durchF = Feld(
      titel: 'Durchgezogen',
      icon: Icons.bolt,
      coach:
          'Was du trotzdem gemacht hast. Ich trage ein, was ich klar sehe, '
          'du trägst den Rest ein.',
      inhalt: (_) => [
        _lebendig(
          () => DurchgezogenKarte(
            alle: _durchgezogen,
            today: widget.clock(),
            onAdd: _durchAdd,
            onAlle: _durchAlle,
          ),
        ),
      ],
    );
    final stufeF = _mFeld(
      'Selbstständig',
      Icons.stairs_outlined,
      '${stufe.eigene} erste Schritte kamen bisher von dir.',
      (u) => StufeSeite(u: u),
    );
    final ausF = _mFeld(
      'Ausreden-Spiegel',
      Icons.psychology_alt_outlined,
      aus.isEmpty
          ? 'Kein Vorwurf. Nur damit du siehst, was dich wann abhält.'
          : '„${aus.first.text}“ kam ${aus.first.n} Mal'
                '${aus.first.wann == null ? '' : ', ${aus.first.wann}'}.',
      (u) => AusredenSeite(u: u),
    );
    final musterF = Feld(
      titel: 'Deine Muster',
      icon: Icons.insights,
      coach:
          'Ich zeige nur, was ich klar sehe. Stimmt etwas nicht, nehme ich es '
          'raus und sage es nicht wieder.',
      inhalt: (_) => [
        _lebendig(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final m in sichtbareMuster(_muster))
                MusterKarte(
                  muster: m,
                  onAblehnen: () => _musterAblehnen(m),
                  onAlle: _oeffneMuster,
                ),
              if (sichtbareMuster(_muster).isEmpty)
                Block(
                  children: [
                    Text(
                      'Gerade kein klares Muster. Ich melde mich, sobald ich '
                      'eins sicher sehe.',
                      style: Glas.tSoft.copyWith(fontSize: 13.5),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
    final werteF = _mFeld(
      'Deine Werte',
      Icons.diamond_outlined,
      'Sei ehrlich mit dir: Wie gut hast du diese Woche danach gelebt?',
      (u) => WerteSeite(u: u),
    );
    final sorgenF = _mFeld(
      'Kopf frei',
      Icons.cloud_outlined,
      'Ein kurzer Moment nur für dich.',
      (u) => MainButton(label: 'Kopf frei öffnen', onPressed: _oeffneKopfFrei),
    );
    final abendF = _mFeld(
      'Frage heute Abend',
      Icons.nightlight_round,
      'Eine Frage pro Abend, nach dem Abend-Journal.',
      (u) => AbendFrageSeite(u: u),
    );
    final radF = _mFeld(
      'Dein Lebensrad',
      Icons.donut_large,
      radSatz(d) ??
          'Alle 3 Monate einmal ehrlich: Wie zufrieden bist du in jedem '
              'Bereich?',
      (u) => RadSeite(u: u),
    );
    final briefF = _mFeld(
      'Brief an dich',
      Icons.mail_outline,
      brief == null
          ? 'Schreib dir heute. Er öffnet sich erst in 6 Monaten.'
          : 'Versiegelt. In ${brief.tageBis(heute)} Tagen lege ich dir daneben, '
                'was sich verändert hat.',
      (u) => BriefSeite(u: u),
    );
    final zieleF = _mFeld(
      'Lebensziele',
      Icons.brightness_7_outlined,
      'Ganz unten im Wurzelwerk. Alles andere wächst darauf zu.',
      (u) => ZieleSeite(u: u),
    );
    final warumF = Feld(
      titel: 'Dein Warum',
      icon: Icons.favorite_border,
      coach:
          'Deine eigenen Worte vom Anfang. Ich hole sie raus, wenn es zäh '
          'wird.',
      inhalt: (c) => [
        Block(
          art: GlasArt.gold,
          children: [
            Text(
              widget.profile.warum.isEmpty
                  ? 'Noch kein Warum. Du kannst den Fragebogen unten neu machen.'
                  : '„${widget.profile.warum}“',
              style: CoachStyle.question.copyWith(
                fontSize: 19,
                color: Glas.text,
              ),
            ),
            if (_warumSatz case final s?) ...[
              const SizedBox(height: 12),
              CoachZeile(s),
            ],
          ],
        ),
        // Moved here from the bottom of Heute (Rundgang 2026-10-31).
        Center(
          child: TextButton(
            key: const ValueKey('fragebogen-neu'),
            onPressed: () {
              Navigator.of(c).popUntil((r) => r.isFirst);
              widget.onRestartOnboarding();
            },
            child: Text(
              'Fragebogen neu machen',
              style: Glas.tSoft.copyWith(fontSize: 13),
            ),
          ),
        ),
      ],
    );

    // For the pictures (draft "Bereiche als Bilder" 3).
    final woche = dayKey(montagVon(heute));
    final gelebt = d.werte.where((x) => (x.noten[woche] ?? 0) >= 4).length;
    final radMitte = rad == null
        ? ''
        : rad.schnitt.toStringAsFixed(1).replaceAll('.', ',');

    String coachHeute() {
      if (offen.isNotEmpty) {
        final s = offen.first;
        final n = tageSeit(s.seit, heute);
        return '${name.isEmpty ? '' : '$name, '}'
            '${name.isEmpty ? 'Der' : 'der'} Stein „${s.titel}“ liegt '
            '${n == 0 ? 'seit heute' : seitText(s.seit, heute)}. Heute nur 2 '
            'Minuten, mehr will ich nicht.';
      }
      return _coach(
        b,
        'Wovor drückst du dich gerade? Leg es auf deinen Berg, wir machen es '
        'klein.',
      );
    }

    // New structure with more motivation (vault Umsetzung/Schlaf und
    // Mindset Aufbau, Phillip "passt" 2026-11-13). All numbers are counted
    // from real entries.
    final heuteKey = dayKey(heute);
    final stark = name.isEmpty
        ? 'Geschafft. Stark.'
        : 'Geschafft. Stark, $name.';
    final warum = widget.profile.warum;
    final dafuer = warum.isEmpty ? null : '„$warum“';
    final wortTage = <String, bool>{};
    for (final v in d.vorsaetze) {
      wortTage[v.tag] = (wortTage[v.tag] ?? true) && v.gehalten;
    }
    final serieWort = serieTage([
      for (final e in wortTage.entries)
        if (e.value) e.key,
    ], heute);
    final serieDurch = serieWochen([
      for (final x in _durchgezogen) dayKey(montagVon(x.datum)),
    ], heute);
    final serieRuhe = serieTage([for (final r in d.ruhe) dayKey(r)], heute);
    final weg = d.steine.where((x) => x.erledigt != null).toList();
    final wegHeute = [
      for (final x in weg)
        if (x.erledigt == heuteKey) x,
    ];
    final durchHeute = [
      for (final x in _durchgezogen)
        if (dayKey(x.datum) == heuteKey) x,
    ];
    final ruheHeute = d.ruhe.any((r) => dayKey(r) == heuteKey);
    final geschafft = <(String, String)>[
      for (final x in inWoche(_durchgezogen, heute)) (x.text, dayKey(x.datum)),
      for (final x in weg)
        if (x.erledigt!.compareTo(woche) >= 0)
          ('Stein geschafft: ${x.titel}', x.erledigt!),
      for (final v in d.vorsaetze)
        if (v.gehalten && v.tag.compareTo(woche) >= 0)
          ('Wort gehalten: ${v.text}', v.tag),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    final geschafftListe = [
      for (final g in geschafft.take(4)) (g.$1, tagKurz(DateTime.parse(g.$2))),
    ];
    BSerie serie(({int jetzt, int rekord}) x, String einheit, String text) =>
        BSerie(
          zahl: x.jetzt,
          einheit: einheit,
          text: x.jetzt == 0 ? 'Startet mit deinem nächsten Eintrag' : text,
          rekord: x.rekord,
        );
    final serieWortK = serie(
      serieWort,
      serieWort.jetzt == 1 ? 'Tag' : 'Tage',
      'in Folge Wort gehalten',
    );
    // At 0 the series still says what counts (Rundgang 2026-11-28).
    final serieWortH = serieWortK.zahl == 0
        ? BSerie(
            zahl: 0,
            einheit: 'Tage',
            text: 'mit gehaltenem Wort',
            rekord: serieWortK.rekord,
          )
        : serieWortK;
    final wortWert = w.vorgenommen == 0
        ? null
        : '${w.gehalten}/${w.vorgenommen}';

    final seiten = [
      BSeite(
        name: 'Heute',
        coach: coachHeute(),
        bild: BBild(
          bau: (tipp, v, t) => BergBild(
            steine: [
              for (final x in offen.take(3))
                (
                  titel: x.titel,
                  seit: tageSeit(x.seit, heute) == 0
                      ? 'seit heute'
                      : seitText(x.seit, heute),
                ),
            ],
            gehalten: w.gehalten,
            vorgenommen: w.vorgenommen,
            tipp: tipp,
            v: v,
            t: t,
          ),
          zahlen: [
            BZahl('${offen.length}', 'Steine', ziel: 'm-berg'),
            BZahl(
              w.vorgenommen == 0 ? '–' : '${w.gehalten}/${w.vorgenommen}',
              'Wort gehalten',
              ziel: 'm-wort',
            ),
            const BZahl('3 min', 'Ruhe', ziel: 'm-ruhe-seite'),
          ],
          knopf: ('2 Minuten starten', 'm-berg'),
          knopf2: (Icons.self_improvement, 'm-ruhe'),
        ),
        aufbau: BAufbau(
          dafuer: dafuer,
          jetzt: wegHeute.isNotEmpty
              ? BJetzt(
                  fertig: true,
                  titel: stark,
                  text: '„${wegHeute.last.titel}“ ist weg von deinem Berg.',
                  knopf: offen.isEmpty ? null : ('Nächster Stein', 'm-berg'),
                )
              : offen.isEmpty
              ? const BJetzt(
                  titel: 'Leg deinen ersten Stein',
                  text: 'Wovor drückst du dich gerade? Wir machen es klein.',
                  mitte: '2:00',
                  unter: 'Start',
                  knopf: ('Stein legen', 'm-berg'),
                )
              : BJetzt(
                  titel: 'Dein Stein heute: ${offen.first.titel}',
                  text: 'Nur 2 Minuten. Danach darfst du aufhören.',
                  mitte: '2:00',
                  unter: 'Start',
                  knopf: ('2 Minuten starten', 'm-berg'),
                ),
          serie: serieWortH,
          naechstes: d.steine.isEmpty
              ? const BNaechstes(
                  titel: 'Erster Stein',
                  anteil: 0,
                  text: 'Leg ihn drauf, dann geht es los.',
                )
              : BNaechstes(
                  titel: offen.isEmpty ? 'Berg ist frei' : 'Berg abtragen',
                  anteil: weg.length / d.steine.length,
                  text: offen.isEmpty
                      ? 'Alle ${weg.length} Steine sind weg.'
                      : 'Noch ${offen.length} '
                            '${offen.length == 1 ? 'Stein' : 'Steine'}, dann '
                            'ist er frei.',
                ),
          geschafft: geschafftListe,
          mehr: [
            BMehr('Wort gehalten', wert: wortWert, ziel: 'm-wort'),
            const BMehr('Ruhe-Knopf', wert: '3 Min', ziel: 'm-ruhe-seite'),
            BMehr(
              'Alle Steine',
              wert: offen.isEmpty ? null : '${offen.length} offen',
              ziel: 'm-berg',
            ),
          ],
        ),
        kacheln: [
          BKachel(
            id: 'm-berg',
            titel: 'Dein Berg',
            icon: Icons.landscape,
            groesse: KachelGroesse.hoch,
            gold: true,
            hot: offen.isEmpty ? null : 'heute dran',
            wert: '${offen.length} ${offen.length == 1 ? 'Stein' : 'Steine'}',
            unter: offen.isEmpty
                ? 'Leg deinen ersten Stein'
                : 'Nächster: ${offen.first.titel}, 2 Min',
            bild: BergMini(daten: d),
            feld: bergF,
          ),
          BKachel(
            id: 'm-wort',
            titel: 'Wort gehalten',
            icon: Icons.handshake_outlined,
            wert: '${w.gehalten}/${w.vorgenommen}',
            unter: 'diese Woche',
            feld: wortF,
          ),
          BKachel(
            id: 'm-ruhe',
            titel: 'Ruhe-Knopf',
            icon: Icons.self_improvement,
            text: '3 Minuten nur atmen',
            knopf: 'Starten',
            onKnopf: () => starteRuhe(context, _mindsetUmfeld),
            feld: ruheF,
          ),
          // The Ruhe page itself, for the numbers under the pictures.
          BKachel(
            id: 'm-ruhe-seite',
            titel: 'Ruhe-Knopf',
            icon: Icons.self_improvement,
            feld: ruheF,
          ),
        ],
      ),
      BSeite(
        name: 'Dranbleiben',
        coach: w.vorgenommen == 0 && stufe.eigene == 0
            ? 'Nimm dir morgens etwas vor und schlag erste Schritte selbst '
                  'vor. So brauchst du mich immer weniger.'
            : [
                if (w.vorgenommen > 0)
                  'Diese Woche ${w.gehalten} von ${w.vorgenommen} Mal Wort '
                      'gehalten.',
                if (stufe.eigene > 0)
                  '${stufe.eigene} erste Schritte kamen von dir.',
              ].join(' '),
        bild: BBild(
          bau: (tipp, v, t) => DranBild(
            ausreden: [for (final a in aus.take(3)) (text: a.text, n: a.n)],
            stufe: stufe.stufe,
            durch: durch,
            tipp: tipp,
            v: v,
            t: t,
          ),
          zahlen: [
            BZahl('$durch', 'durchgezogen', ziel: 'm-durch'),
            BZahl('${stufe.stufe}/5', 'Stufe', ziel: 'm-stufe'),
            BZahl(
              aus.isEmpty ? '–' : aus.first.text,
              'häufigste Ausrede',
              ziel: 'm-aus',
            ),
          ],
          knopf: ('Durchgezogen eintragen', 'm-durch'),
          knopf2: (Icons.insights, 'm-muster'),
        ),
        aufbau: BAufbau(
          dafuer: dafuer,
          jetzt: durchHeute.isNotEmpty
              ? BJetzt(
                  fertig: true,
                  titel: stark,
                  // The entry already says what was done ("… durchgezogen"),
                  // so it stands alone (Rundgang 2026-11-15, point 10).
                  text: durchHeute.last.text,
                  knopf: ('Noch etwas eintragen', 'm-durch'),
                )
              : BJetzt(
                  titel: 'Was hast du trotzdem gemacht?',
                  text: 'Trag ein, was du heute durchgezogen hast.',
                  ring: durch / math.max(durchVorher, 1),
                  mitte: '$durch',
                  unter: 'diese Woche',
                  knopf: ('Durchgezogen eintragen', 'm-durch'),
                ),
          mitUnterbau: false,
          serie: serie(
            serieDurch,
            serieDurch.jetzt == 1 ? 'Woche' : 'Wochen',
            'in Folge etwas durchgezogen',
          ),
          naechstes: stufe.stufe >= 5
              ? const BNaechstes(
                  titel: 'Höchste Stufe',
                  anteil: 1,
                  text: 'Du findest deine ersten Schritte selbst.',
                )
              : BNaechstes(
                  titel: 'Stufe ${stufe.stufe + 1}',
                  anteil: (3 - stufe.bisNaechste) / 3,
                  text:
                      'Noch ${stufe.bisNaechste} eigene erste '
                      '${stufe.bisNaechste == 1 ? 'Schritt' : 'Schritte'}.',
                ),
          geschafft: geschafftListe,
          mehr: [
            BMehr(
              'Selbstständig',
              wert: 'Stufe ${stufe.stufe}',
              ziel: 'm-stufe',
            ),
            BMehr(
              'Ausreden-Spiegel',
              wert: aus.isEmpty ? null : aus.first.text,
              ziel: 'm-aus',
            ),
            BMehr(
              'Deine Muster',
              wert: muster.isEmpty ? null : '${muster.length} erkannt',
              ziel: 'm-muster',
            ),
          ],
        ),
        kacheln: [
          BKachel(
            id: 'm-durch',
            titel: 'Durchgezogen',
            icon: Icons.bolt,
            wert: '$durch×',
            unter: 'seit Montag · letzte Woche $durchVorher',
            feld: durchF,
          ),
          BKachel(
            id: 'm-stufe',
            titel: 'Selbstständig',
            icon: Icons.stairs_outlined,
            wert: 'Stufe ${stufe.stufe}',
            bild: StufenStriche(stufe: stufe.stufe),
            feld: stufeF,
          ),
          BKachel(
            id: 'm-aus',
            titel: 'Ausreden-Spiegel',
            icon: Icons.psychology_alt_outlined,
            groesse: KachelGroesse.mittel,
            text: aus.isEmpty ? 'Noch keine Ausrede' : '„${aus.first.text}“',
            unter: aus.isEmpty
                ? 'kommt, wenn du einen Stein liegen lässt'
                : aus.first.wann ?? '${aus.first.n} Mal',
            feld: ausF,
          ),
          BKachel(
            id: 'm-muster',
            titel: 'Deine Muster',
            icon: Icons.insights,
            groesse: KachelGroesse.schmal,
            hot: muster.isEmpty ? null : '${muster.length} erkannt',
            text: muster.isEmpty
                ? 'Gerade kein klares Muster'
                : muster.first.text,
            unter: muster.isEmpty
                ? null
                : 'Gegenschritt: ${muster.first.schritt}',
            feld: musterF,
          ),
        ],
      ),
      BSeite(
        name: 'Ruhe',
        coach: werteSchnittW == null
            ? (ruhe.n > 0
                  ? 'Diese Woche ${ruhe.n} Mal Ruhe genommen. Wie gut hast du '
                        'nach deinen Werten gelebt?'
                  : 'Wie gut hast du diese Woche nach deinen Werten gelebt?')
            : werteSchnittW >= 4
            ? 'Diese Woche hast du gut nach deinen Werten gelebt.'
            : 'Bei deinen Werten ist diese Woche noch Luft. Was hat gefehlt?',
        bild: BBild(
          bau: (tipp, v, t) => RuheBild(
            frage: abendFrage(d, heute),
            werte: [
              for (final x in d.werte.take(3))
                (
                  name: x.name,
                  wert: x.noten[woche] == null ? null : x.noten[woche]! / 5,
                ),
            ],
            tipp: tipp,
            v: v,
            t: t,
          ),
          zahlen: [
            BZahl(
              d.werte.isEmpty ? '–' : '$gelebt/${d.werte.length}',
              'Werte gelebt',
              ziel: 'm-werte',
            ),
            const BZahl('3 min', 'Ruhe-Knopf', ziel: 'm-ruhe-seite'),
            BZahl(
              abendHeute(d, heute) == null ? '1' : '0',
              'Frage heute',
              ziel: 'm-abend',
            ),
          ],
          knopf: ('Ruhe-Knopf', 'm-ruhe'),
          knopf2: (Icons.edit_outlined, 'm-sorgen'),
        ),
        aufbau: BAufbau(
          dafuer: dafuer,
          oben: BOben(
            frage: 'Zu viel im Kopf?',
            knopf: ('Kopf frei', 'm-sorgen'),
            schritt: d.kopfSchrittAm(heuteKey)?.text,
            schrittErledigt: d.kopfSchrittAm(heuteKey)?.erledigt ?? false,
            onSchritt: () => _kopfSchrittUmschalten(),
          ),
          jetzt: ruheHeute
              ? BJetzt(
                  fertig: true,
                  titel: stark,
                  text: 'Heute hast du dir Ruhe genommen.',
                  knopf: ('Noch einmal 3 Minuten', 'm-ruhe'),
                )
              : const BJetzt(
                  titel: 'Drei Minuten Ruhe',
                  text: 'Nur atmen. Alles andere aus.',
                  mitte: '3:00',
                  unter: 'Start',
                  knopf: ('Ruhe-Knopf starten', 'm-ruhe'),
                ),
          mitUnterbau: false,
          serie: serie(
            serieRuhe,
            serieRuhe.jetzt == 1 ? 'Tag' : 'Tage',
            'in Folge Ruhe genommen',
          ),
          naechstes: d.werte.isEmpty
              ? const BNaechstes(
                  titel: 'Deine Werte',
                  anteil: 0,
                  text: 'Leg fest, was dir wichtig ist.',
                )
              : BNaechstes(
                  titel: 'Alle Werte gelebt',
                  anteil: gelebt / d.werte.length,
                  text: '$gelebt von ${d.werte.length} diese Woche gelebt.',
                ),
          geschafft: geschafftListe,
          mehr: [
            BMehr(
              'Deine Werte',
              wert: d.werte.isEmpty ? null : '$gelebt/${d.werte.length}',
              ziel: 'm-werte',
            ),
            const BMehr('Kopf frei', ziel: 'm-sorgen'),
            const BMehr('Ruhe-Knopf einstellen', ziel: 'm-ruhe-seite'),
            BMehr(
              'Frage heute Abend',
              wert: abendHeute(d, heute) == null ? 'offen' : 'beantwortet',
              ziel: 'm-abend',
            ),
          ],
        ),
        kacheln: [
          BKachel(
            id: 'm-werte',
            titel: 'Deine Werte',
            icon: Icons.diamond_outlined,
            text: d.werte.isEmpty
                ? 'Leg deine Werte fest'
                : d.werte.map((x) => x.name).join(' · '),
            unter: werteSchnittW == null
                ? 'diese Woche noch offen'
                : 'Schnitt ${werteSchnittW.toStringAsFixed(1)} von 5',
            feld: werteF,
          ),
          BKachel(
            id: 'm-sorgen',
            titel: 'Kopf frei',
            icon: Icons.cloud_outlined,
            text: 'Was geht dir gerade durch den Kopf?',
            unter: 'Schreiben ›',
            onKnopf: _oeffneKopfFrei,
            feld: sorgenF,
          ),
          BKachel(
            id: 'm-abend',
            titel: 'Frage heute Abend',
            icon: Icons.nightlight_round,
            groesse: KachelGroesse.mittel,
            nacht: true,
            text: '„${abendFrage(d, heute)}“',
            unter: abendHeute(d, heute) == null
                ? 'nach dem Abend-Journal'
                : 'heute beantwortet',
            feld: abendF,
          ),
          // The Ruhe-Knopf also starts from this page (new structure).
          BKachel(
            id: 'm-ruhe',
            titel: 'Ruhe-Knopf',
            icon: Icons.self_improvement,
            onKnopf: () => starteRuhe(context, _mindsetUmfeld),
            feld: ruheF,
          ),
          BKachel(
            id: 'm-ruhe-seite',
            titel: 'Ruhe-Knopf',
            icon: Icons.self_improvement,
            feld: ruheF,
          ),
        ],
      ),
      BSeite(
        name: 'Langfristig',
        coach: radSatz(d) ?? 'Füll dein Lebensrad aus. Dann sehe ich, wo am meisten zu holen ist.',
        bild: BBild(
          bau: (tipp, v, t) => LangBild(
            rad: [for (final b in radBereiche) (name: b, wert: rad?.werte[b])],
            mitte: radMitte,
            briefText: brief != null
                ? 'öffnet in ${brief.tageBis(heute)} Tagen'
                : offeneBriefeN > 0
                ? 'dein Brief ist offen'
                : 'Schreib dir',
            versiegelt: brief != null,
            ziele: [for (final z in d.ziele) z.text],
            tipp: tipp,
            v: v,
            t: t,
          ),
          zahlen: [
            BZahl(rad == null ? '–' : radMitte, 'Lebensrad', ziel: 'm-rad'),
            BZahl(
              brief == null ? '–' : '${brief.tageBis(heute)}',
              'Tage bis Brief',
              ziel: 'm-brief',
            ),
            BZahl('${d.ziele.length}', 'Lebensziele', ziel: 'm-ziele'),
          ],
          knopf: ('Dein Warum', 'm-warum'),
          knopf2: (Icons.edit_outlined, 'm-brief'),
        ),
        aufbau: BAufbau(
          dafuer: dafuer,
          jetzt: rad == null || radTage == 0
              ? BJetzt(
                  titel: 'Dein Lebensrad',
                  text: rad == null
                      ? 'Einmal ehrlich: Wie zufrieden bist du in jedem '
                            'Bereich?'
                      : 'Drei Monate sind um. Zeit für ein neues.',
                  mitte: rad == null ? '–' : radMitte,
                  unter: 'Schnitt',
                  knopf: ('Lebensrad ausfüllen', 'm-rad'),
                )
              : BJetzt(
                  titel: 'Lies dein Warum',
                  text: 'Deine eigenen Worte vom Anfang.',
                  ring: rad.schnitt / 10,
                  mitte: radMitte,
                  unter: 'Lebensrad',
                  knopf: ('Dein Warum', 'm-warum'),
                ),
          mitUnterbau: false,
          serie: serieWortK,
          naechstes: rad == null
              ? const BNaechstes(
                  titel: 'Erstes Lebensrad',
                  anteil: 0,
                  text: 'Dann sehe ich, wo am meisten zu holen ist.',
                )
              : BNaechstes(
                  titel: 'Nächstes Lebensrad',
                  anteil: 1 - radTage / 90,
                  text: radTage == 0
                      ? 'Es ist dran.'
                      : 'In $radTage ${radTage == 1 ? 'Tag' : 'Tagen'}.',
                ),
          geschafft: geschafftListe,
          mehr: [
            BMehr(
              'Brief an dich',
              wert: brief == null
                  ? null
                  : 'öffnet in ${brief.tageBis(heute)} Tagen',
              ziel: 'm-brief',
            ),
            BMehr('Lebensziele', wert: '${d.ziele.length}', ziel: 'm-ziele'),
            BMehr(
              rad == null || radTage == 0 ? 'Dein Warum' : 'Dein Lebensrad',
              ziel: rad == null || radTage == 0 ? 'm-warum' : 'm-rad',
            ),
          ],
        ),
        kacheln: [
          BKachel(
            id: 'm-rad',
            titel: 'Dein Lebensrad',
            icon: Icons.donut_large,
            groesse: KachelGroesse.hoch,
            wert: rad == null ? 'Ausfüllen' : 'Ø ${rad.schnitt.round()}',
            unter: rad == null
                ? 'alle 3 Monate, 5 Bereiche'
                : radTage == 0
                ? 'neues ist dran'
                : 'nächstes in $radTage Tagen',
            hot: rad != null && radTage == 0 ? 'dran' : null,
            bild: rad == null
                ? null
                : RadBild(
                    jetzt: rad.werte,
                    vorher: radVorher(d)?.werte,
                    size: 110,
                    namen: false,
                  ),
            feld: radF,
          ),
          BKachel(
            id: 'm-brief',
            titel: 'Brief an dich',
            icon: Icons.mail_outline,
            hot: offeneBriefeN > 0 ? 'offen' : null,
            wert: brief == null ? null : '${brief.tageBis(heute)}',
            text: brief == null
                ? (offeneBriefeN > 0 ? 'Dein Brief ist offen' : 'Schreib dir')
                : null,
            unter: brief == null
                ? 'öffnet nach 6 Monaten'
                : 'Tage, bis er sich öffnet',
            feld: briefF,
          ),
          BKachel(
            id: 'm-ziele',
            titel: 'Lebensziele',
            icon: Icons.brightness_7_outlined,
            text: d.ziele.isEmpty
                ? 'Was willst du erreichen?'
                : d.ziele.map((z) => z.text).join(' · '),
            unter: d.ziele.isEmpty
                ? 'ganz groß gedacht'
                : '${d.ziele.length} ${d.ziele.length == 1 ? 'Ziel' : 'Ziele'}',
            feld: zieleF,
          ),
          BKachel(
            id: 'm-warum',
            titel: 'Dein Warum',
            icon: Icons.favorite_border,
            groesse: KachelGroesse.schmal,
            text: widget.profile.motivation.trim().isEmpty
                ? 'Noch kein Warum'
                : '„${widget.profile.motivation.trim()}“',
            feld: warumF,
          ),
        ],
      ),
    ];

    return BereichSeite(
      key: const ValueKey('mindset-seite'),
      name: 'Mindset',
      wert: _wert(b).$1,
      teile: [
        Unterbereich(
          id: b.name,
          name: 'Mindset',
          icon: Icons.landscape,
          wert: _wert(b).$1,
          woche: _woche7(b),
          sub: _subZeile(b),
          seiten: seiten,
        ),
      ],
      verlauf: Feld(
        titel: 'Mindset im Verlauf',
        icon: Icons.show_chart,
        coach: 'Die letzten 30 Tage. Die gestrichelte Linie ist dein Schnitt.',
        inhalt: (_) => [
          _lebendig(
            () => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AreaChart(bereich: b),
                if (_heute?.gruende[b.name]?.trim() case final g?
                    when g.isNotEmpty)
                  Block(
                    label: 'Warum gerade hier',
                    children: [Text(g, style: Glas.tText)],
                  ),
              ],
            ),
          ),
        ],
      ),
      frag: (_) => Feld(
        titel: 'Frag den Coach',
        icon: Icons.chat_bubble_outline,
        coach:
            'Alles zu Mindset. Ich kenne deinen Berg, deine Ausreden und '
            'deine Check-ins.',
        inhalt: (_) => [
          _lebendig(
            () => AskCoachCard(
              title: 'Wovor drückst du dich gerade?',
              hint:
                  'Schreib es auf, und wir finden den ersten kleinen Schritt.',
              today: _todayFragen(b),
              onSend: _ask(b),
            ),
          ),
        ],
      ),
    );
  }
}
