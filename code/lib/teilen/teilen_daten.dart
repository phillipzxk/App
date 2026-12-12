import '../checkin/checkin.dart';
import '../feed/muster.dart';
import '../home/wurzelwerk.dart';

/// What the share cards show (vault Umsetzung/Teilen.md, draft approved by
/// Phillip 2026-12-12 "Ja und eine Teilenoption allgemein").

/// Streaks that get their own moment on Heute.
const serienMarken = {7, 21, 30, 100};

/// Card A: the week as a number, the four areas and the growth since the
/// first week.
class TeilenWoche {
  const TeilenWoche({
    required this.nummer,
    required this.schnitt,
    required this.bereiche,
    this.seitStart,
  });

  /// Week of use, 1 for the first 7 days.
  final int nummer;
  final double? schnitt;
  final List<({String name, int? wert})> bereiche;

  /// Change of the week mean since week 1, null in week 1.
  final double? seitStart;
}

double? _mittel(Iterable<num?> l) {
  final da = [for (final x in l) ?x];
  if (da.isEmpty) return null;
  return da.fold<double>(0, (a, b) => a + b) / da.length;
}

/// Mean of one check-in over the four areas, the way Fundament groups
/// them (Körper = Training, Essen and Schlaf).
double? checkInSchnitt(CheckIn c) {
  final w = c.werte;
  final koerper = _mittel([w['training'], w['ernaehrung'], w['schlaf']]);
  return _mittel([koerper, w['produktiv'], w['persoenlich'], w['mindset']]);
}

TeilenWoche teilenWoche(
  List<WurzelBereich> bereiche,
  List<CheckIn> checkIns,
  DateTime heute,
) {
  final werte = [
    for (final b in bereiche)
      (name: b.name, wert: _mittel(b.woche)?.round() ?? b.wert),
  ];
  final schnitt = _mittel([for (final b in bereiche) _mittel(b.woche)]);
  final sortiert = [...checkIns]..sort((a, b) => a.datum.compareTo(b.datum));
  if (sortiert.isEmpty) {
    return TeilenWoche(nummer: 1, schnitt: schnitt, bereiche: werte);
  }
  final start = sortiert.first.datum;
  final tag0 = DateTime(start.year, start.month, start.day);
  final h = DateTime(heute.year, heute.month, heute.day);
  final nummer = h.difference(tag0).inDays ~/ 7 + 1;
  double? seit;
  if (nummer > 1 && schnitt != null) {
    final ersteWoche = _mittel([
      for (final c in sortiert)
        if (c.datum.difference(tag0).inDays < 7) checkInSchnitt(c),
    ]);
    if (ersteWoche != null) seit = schnitt - ersteWoche;
  }
  return TeilenWoche(
    nummer: nummer,
    schnitt: schnitt,
    bereiche: werte,
    seitStart: seit,
  );
}

/// The sentence under the streak on card B.
String serienSatz(int tage) {
  if (tage >= 100) return 'Hundert Tage. Das ist jetzt ein Fundament.';
  if (tage >= 30) return 'Ein Monat, jeden Tag ein Schritt.';
  if (tage >= 21) return 'Diesmal nicht nach 3 Wochen aufgehört.';
  if (tage >= 7) return 'Eine ganze Woche drangeblieben.';
  return 'Jeden Tag ein kleiner Schritt.';
}

/// Leaves on the sprout of card B: one per milestone reached.
int serienBlaetter(int tage) =>
    [
      for (final m in serienMarken)
        if (tage >= m) m,
    ].length +
    1;

/// Newest pattern the user did not reject, for card C.
Muster? teilenMuster(List<Muster> muster) {
  Muster? n;
  for (final m in muster) {
    if (m.abgelehnt) continue;
    if (n == null || m.datum.isAfter(n.datum)) n = m;
  }
  return n;
}

/// Why Heute offers sharing today, or null.
enum TeilenAnlass { woche, serie }

TeilenAnlass? teilenAnlass({
  required DateTime heute,
  required int streak,
  required bool eingecheckt,
}) {
  if (!eingecheckt) return null;
  if (serienMarken.contains(streak)) return TeilenAnlass.serie;
  if (heute.weekday == DateTime.sunday) return TeilenAnlass.woche;
  return null;
}
