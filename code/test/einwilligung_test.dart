import 'dart:convert';

import 'package:coach_app/data/user_profile.dart';
import 'package:coach_app/datenschutz/einwilligung.dart';
import 'package:coach_app/main.dart';
import 'package:coach_app/ui/coach_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Widget _app(MemoryProfileStore store) => CoachApp(
  store: store,
  diary: MemoryDiaryStore(),
  feed: MemoryFeedStore(),
  clock: fixedClock,
  einwilligungFragen: true,
);

Future<void> _beideHaken(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const ValueKey('haken-gesundheit')));
  await tester.tap(find.byKey(const ValueKey('haken-gesundheit')));
  await tester.pump();
  await tester.ensureVisible(find.byKey(const ValueKey('haken-ki')));
  await tester.tap(find.byKey(const ValueKey('haken-ki')));
  await tester.pump();
}

bool _knopfAn(WidgetTester tester) =>
    tester
        .widget<MainButton>(find.byKey(const ValueKey('einwilligung-los')))
        .onPressed !=
    null;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('nach dem Namen kommt die Einwilligung, dann Frage 1', (
    tester,
  ) async {
    await tester.pumpWidget(_app(MemoryProfileStore()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Jonas');
    await tester.pump();
    await tester.tap(find.text('Weiter'));
    await tester.pumpAndSettle();

    expect(find.text('Was mit deinen Daten passiert'), findsOneWidget);
    expect(find.textContaining('echten Coach dazu'), findsOneWidget);
    expect(_knopfAn(tester), isFalse);

    await tester.ensureVisible(find.byKey(const ValueKey('haken-gesundheit')));
    await tester.tap(find.byKey(const ValueKey('haken-gesundheit')));
    await tester.pump();
    expect(_knopfAn(tester), isFalse, reason: 'beide Haken nötig');

    await tester.ensureVisible(find.byKey(const ValueKey('haken-ki')));
    await tester.tap(find.byKey(const ValueKey('haken-ki')));
    await tester.pump();
    expect(_knopfAn(tester), isTrue);

    await tester.tap(find.text("Einverstanden, los geht's"));
    await tester.pumpAndSettle();
    expect(find.text('Was mit deinen Daten passiert'), findsNothing);
    expect(find.textContaining('FRAGE 1 VON'), findsOneWidget);

    final e = await ladeEinwilligung();
    expect(e?.gesundheit, isNotNull);
    expect(e?.ki, isNotNull);
  });

  testWidgets('wer schon drin ist, wird einmal gefragt', (tester) async {
    final store = MemoryProfileStore(
      const UserProfile(name: 'Jonas', ziel: 'Stärker werden'),
    );
    await tester.pumpWidget(_app(store));
    await tester.pumpAndSettle();
    expect(find.text('Was mit deinen Daten passiert'), findsOneWidget);

    await _beideHaken(tester);
    await tester.tap(find.text("Einverstanden, los geht's"));
    await tester.pumpAndSettle();
    expect(find.text('Was mit deinen Daten passiert'), findsNothing);
  });

  testWidgets('mit Einwilligung kommt sie nicht noch einmal', (tester) async {
    final jetzt = DateTime(2026, 12, 6);
    SharedPreferences.setMockInitialValues({
      einwilligungKey: jsonEncode(
        Einwilligung(gesundheit: jetzt, ki: jetzt).toJson(),
      ),
    });
    final store = MemoryProfileStore(
      const UserProfile(name: 'Jonas', ziel: 'Stärker werden'),
    );
    await tester.pumpWidget(_app(store));
    await tester.pumpAndSettle();
    expect(find.text('Was mit deinen Daten passiert'), findsNothing);
  });
}
