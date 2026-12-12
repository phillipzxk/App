import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coach_app/checkin/checkin.dart';
import 'package:coach_app/feed/muster.dart';
import 'package:coach_app/home/wurzelwerk.dart';
import 'package:coach_app/teilen/teilen_daten.dart';
import 'package:coach_app/teilen/teilen_seite.dart';

CheckIn _am(DateTime d, int wert) => CheckIn(
  datum: d,
  training: 'a',
  ernaehrung: 'b',
  schlaf: 'c',
  mindset: 'd',
  werte: {
    for (final k in [
      'training',
      'ernaehrung',
      'schlaf',
      'produktiv',
      'persoenlich',
      'mindset',
    ])
      k: wert,
  },
);

WurzelBereich _b(String id, List<int?> woche) =>
    WurzelBereich(id: id, name: id, icon: Icons.circle, woche: woche);

Muster _m(int tag, {bool ab = false}) => Muster(
  datum: DateTime(2026, 12, tag),
  text: 'Muster $tag',
  kurz: 'Kurz $tag',
  schritt: 'Schritt $tag',
  von: 'schlaf',
  nach: 'training',
  abgelehnt: ab,
);

void main() {
  final sonntag = DateTime(2026, 12, 13, 19);

  test('week card: number, mean and growth since week 1', () {
    final start = DateTime(2026, 11, 29);
    final checkIns = [
      for (var i = 0; i < 7; i++) _am(start.add(Duration(days: i)), 4),
      for (var i = 7; i < 15; i++) _am(start.add(Duration(days: i)), 7),
    ];
    final w = teilenWoche(
      [
        _b('koerper', [7, 7, 7]),
        _b('produktiv', [6, 8]),
        _b('persoenlich', [7]),
        _b('mindset', [7, null]),
      ],
      checkIns,
      sonntag,
    );
    expect(w.nummer, 3);
    expect(w.schnitt, closeTo(7, .01));
    expect(w.seitStart, closeTo(3, .01));
    expect(w.bereiche.map((b) => b.wert), [7, 7, 7, 7]);
  });

  test('first week has no growth line', () {
    final w = teilenWoche(
      [
        _b('koerper', [5]),
      ],
      [_am(DateTime(2026, 12, 10), 5)],
      sonntag,
    );
    expect(w.nummer, 1);
    expect(w.seitStart, isNull);
  });

  test('Heute offers sharing on Sunday and on streak milestones', () {
    expect(
      teilenAnlass(heute: sonntag, streak: 3, eingecheckt: true),
      TeilenAnlass.woche,
    );
    expect(
      teilenAnlass(heute: DateTime(2026, 12, 9), streak: 21, eingecheckt: true),
      TeilenAnlass.serie,
    );
    expect(
      teilenAnlass(heute: DateTime(2026, 12, 9), streak: 5, eingecheckt: true),
      isNull,
    );
    expect(
      teilenAnlass(heute: sonntag, streak: 21, eingecheckt: false),
      isNull,
    );
  });

  test('streak sentence and newest kept pattern', () {
    expect(serienSatz(21), 'Diesmal nicht nach 3 Wochen aufgehört.');
    expect(teilenMuster([_m(3), _m(9, ab: true), _m(5)])!.text, 'Muster 5');
    expect(teilenMuster([]), isNull);
  });

  testWidgets('share page shows the cards and shares a picture', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    Uint8List? geteilt;
    String? name;
    await t.pumpWidget(
      MaterialApp(
        home: TeilenSeite(
          woche: const TeilenWoche(
            nummer: 3,
            schnitt: 7,
            seitStart: 3,
            bereiche: [
              (name: 'Körper', wert: 7),
              (name: 'Fokus', wert: 6),
              (name: 'Persönlichkeit', wert: 8),
              (name: 'Mindset', wert: 7),
            ],
          ),
          streak: 21,
          letzte7: List.filled(7, true),
          muster: _m(5),
          start: TeilenArt.serie,
          teilen: (png, n) async {
            geteilt = png;
            name = n;
          },
        ),
      ),
    );
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Deine Woche'), findsOneWidget);
    expect(find.text('Am Stück'), findsOneWidget);
    expect(find.text('Dein Muster'), findsOneWidget);
    expect(find.text('Dein Name steht nicht drauf.'), findsOneWidget);
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('teilen-knopf')));
      for (var i = 0; i < 100 && name == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    await t.pump();
    expect(name, 'groundset-21-tage.png');
    expect(geteilt, isNotNull);
  });
}
