import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../feed/muster.dart';
import '../ui/umbau.dart';
import 'teilen_daten.dart';

/// The three share cards, drawn at story size (9:16). [TeilenKarte.groesse]
/// is the logical size; the image is rendered at 3x (1080 x 1920).

const _gold1 = Color(0xFFF6E2AD);
const _gold2 = Color(0xFFC99A4A);
const _sand = Color(0xFFCDBB9C);
const _creme = Color(0xFFF3E9D8);
const _label = Color(0xFFC9A560);

String _komma(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

class TeilenKarte extends StatelessWidget {
  const TeilenKarte({super.key, required this.child});
  final Widget child;

  static const groesse = Size(360, 640);

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: groesse,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -1.05),
          radius: 1.25,
          colors: [Color(0xFF4A3420), Color(0xFF21170F), Color(0xFF120C08)],
          stops: [0, .5, 1],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 34, 28, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: child),
            const _Marke(),
          ],
        ),
      ),
    ),
  );
}

class _Marke extends StatelessWidget {
  const _Marke();

  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'GROUND',
                style: TextStyle(color: _creme),
              ),
              TextSpan(
                text: 'SET',
                style: TextStyle(color: Color(0xFFE2B866)),
              ),
            ],
          ),
          style: TextStyle(
            fontFamily: 'Sora',
            fontWeight: FontWeight.w700,
            fontSize: 17,
            letterSpacing: 4.5,
          ),
        ),
        SizedBox(height: 3),
        Text(
          'Bau dein Fundament fürs Leben.',
          style: TextStyle(fontFamily: 'Figtree', fontSize: 12, color: _sand),
        ),
      ],
    ),
  );
}

Text _klein(String t) => Text(
  t.toUpperCase(),
  style: const TextStyle(
    fontFamily: 'Sora',
    fontWeight: FontWeight.w700,
    fontSize: 10.5,
    letterSpacing: 2.2,
    color: _label,
  ),
);

Widget _goldText(String t, double size) => GoldMaske(
  child: Text(
    t,
    style: TextStyle(
      fontFamily: 'Sora',
      fontWeight: FontWeight.w700,
      fontSize: size,
      height: 1,
      letterSpacing: -size * .03,
      color: Colors.white,
    ),
  ),
);

/// A: "Deine Woche".
class WochenKarte extends StatelessWidget {
  const WochenKarte({super.key, required this.woche, this.von, this.bis});
  final TeilenWoche woche;
  final DateTime? von;
  final DateTime? bis;

  @override
  Widget build(BuildContext context) {
    final s = woche.schnitt;
    final seit = woche.seitStart;
    final zeit = von == null || bis == null
        ? ''
        : ' · ${von!.day}.–${bis!.day}.${bis!.month}.';
    return TeilenKarte(
      child: Stack(
        children: [
          Positioned.fill(
            top: 250,
            child: CustomPaint(
              painter: TeilenWurzeln(staerke: math.min(1, woche.nummer / 8)),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _klein('Woche ${woche.nummer}$zeit'),
              const SizedBox(height: 10),
              _goldText(s == null ? '–' : _komma(s), 76),
              const SizedBox(height: 6),
              Text(
                seit == null
                    ? 'Mein Schnitt diese Woche'
                    : '${seit >= 0 ? '+' : '−'}${_komma(seit.abs())} seit Woche 1',
                style: const TextStyle(
                  fontFamily: 'Sora',
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: Color(0xFFE2C27A),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final b in woche.bereiche)
                    _Ring(name: _kurz(b.name), wert: b.wert),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _kurz(String n) => switch (n) {
    'Fokus & Arbeit' => 'Fokus',
    'Ausstrahlung' => 'Ausstr.',
    _ => n,
  };
}

class _Ring extends StatelessWidget {
  const _Ring({required this.name, required this.wert});
  final String name;
  final int? wert;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 66,
    child: Column(
      children: [
        SizedBox(
          width: 52,
          height: 52,
          child: CustomPaint(
            painter: _RingMaler((wert ?? 0) / 10),
            child: Center(
              child: Text(
                wert?.toString() ?? '–',
                style: const TextStyle(
                  fontFamily: 'Sora',
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: _creme,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          name,
          maxLines: 1,
          style: const TextStyle(
            fontFamily: 'Figtree',
            fontSize: 11,
            color: _sand,
          ),
        ),
      ],
    ),
  );
}

class _RingMaler extends CustomPainter {
  _RingMaler(this.anteil);
  final double anteil;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(3, 3, size.width - 6, size.height - 6);
    canvas.drawArc(
      r,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..color = const Color(0x26F3D999),
    );
    canvas.drawArc(
      r,
      -math.pi / 2,
      math.pi * 2 * anteil.clamp(0, 1),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(colors: [_gold1, _gold2])
            .createShader(r),
    );
  }

  @override
  bool shouldRepaint(_RingMaler o) => o.anteil != anteil;
}

/// Ground line, sprout and a root system that gets fuller with [staerke]
/// (0..1, grows with the weeks of use).
class TeilenWurzeln extends CustomPainter {
  TeilenWurzeln({required this.staerke, this.blaetter = 0, this.boden = .18});
  final double staerke;
  final int blaetter;

  /// Height of the ground line as part of the canvas.
  final double boden;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final y0 = h * boden;
    final mx = w / 2;
    canvas.drawLine(
      Offset(0, y0),
      Offset(w, y0),
      Paint()
        ..color = const Color(0x59F3D999)
        ..strokeWidth = 1,
    );
    final rect = Rect.fromLTWH(0, y0, w, h - y0);
    Paint strich(double breite) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = breite
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF1D79A), Color(0x26C99A4A)],
      ).createShader(rect);
    final tief = .55 + .45 * staerke;
    // Main root.
    canvas.drawPath(
      Path()
        ..moveTo(mx, y0)
        ..cubicTo(mx, y0 + 80, mx - 6, y0 + 160, mx, y0 + (h - y0) * tief),
      strich(7),
    );
    // Side roots, more and longer with [staerke].
    final seiten = 2 + (staerke * 6).round();
    for (var i = 0; i < seiten; i++) {
      final links = i.isEven;
      final t = (i + 1) / (seiten + 1);
      final sy = y0 + (h - y0) * tief * t * .85;
      final laenge = (w * .42) * (.55 + .45 * staerke) * (1 - t * .35);
      final ex = mx + (links ? -laenge : laenge);
      final ey = sy + laenge * .7;
      canvas.drawPath(
        Path()
          ..moveTo(mx, sy)
          ..cubicTo(
            mx + (ex - mx) * .3,
            sy + 10,
            mx + (ex - mx) * .7,
            sy + (ey - sy) * .4,
            ex,
            ey,
          ),
        strich(i < 2 ? 3.2 : 2.2),
      );
      // A fine twig on each side root.
      final tx = mx + (ex - mx) * .6, ty = sy + (ey - sy) * .5;
      canvas.drawPath(
        Path()
          ..moveTo(tx, ty)
          ..quadraticBezierTo(
            tx + (links ? -14 : 14),
            ty + 14,
            tx + (links ? -26 : 26),
            ty + 16,
          ),
        strich(1.4),
      );
    }
    // Sprout.
    final spross = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.4
      ..color = const Color(0xFFE2C27A);
    final top = y0 - 26 - blaetter * 8.0;
    canvas.drawPath(
      Path()
        ..moveTo(mx, y0)
        ..quadraticBezierTo(mx - 3, (y0 + top) / 2, mx, top),
      spross,
    );
    final blatt = Paint()
      ..shader = const LinearGradient(colors: [_gold1, _gold2])
          .createShader(Rect.fromLTWH(mx - 40, top - 20, 80, y0 - top + 20));
    final n = math.max(1, blaetter);
    for (var i = 0; i < n; i++) {
      final links = i.isEven;
      final by = top + 6 + i * 13.0;
      final s = links ? -1.0 : 1.0;
      canvas.drawPath(
        Path()
          ..moveTo(mx, by)
          ..quadraticBezierTo(mx + s * 16, by - 14, mx + s * 34, by - 6)
          ..quadraticBezierTo(mx + s * 18, by + 6, mx, by)
          ..close(),
        blatt,
      );
    }
  }

  @override
  bool shouldRepaint(TeilenWurzeln o) =>
      o.staerke != staerke || o.blaetter != blaetter;
}

/// B: days in a row.
class SerienKarte extends StatelessWidget {
  const SerienKarte({super.key, required this.tage, required this.letzte7});
  final int tage;

  /// Check-in on each of the last 7 days, oldest first.
  final List<bool> letzte7;

  static const _tage = ['M', 'D', 'M', 'D', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final heute = DateTime.now().weekday;
    return TeilenKarte(
      child: Stack(
        children: [
          Positioned.fill(
            top: 300,
            child: CustomPaint(
              painter: TeilenWurzeln(
                staerke: math.min(1, tage / 60),
                blaetter: serienBlaetter(tage),
                boden: .34,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _klein('Dranbleiben'),
              const SizedBox(height: 30),
              _goldText('$tage', 112),
              const SizedBox(height: 6),
              Text(
                tage == 1 ? 'Tag am Stück' : 'Tage am Stück',
                style: const TextStyle(
                  fontFamily: 'Sora',
                  fontWeight: FontWeight.w700,
                  fontSize: 21,
                  color: _creme,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _Tag(
                        // The last 7 days end today.
                        _tage[(heute - 7 + i) % 7],
                        letzte7.length == 7 && letzte7[i],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                serienSatz(tage),
                style: const TextStyle(
                  fontFamily: 'Figtree',
                  fontSize: 15,
                  color: _sand,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.buchstabe, this.an);
  final String buchstabe;
  final bool an;

  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: an
          ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_gold1, _gold2],
            )
          : null,
      border: an
          ? null
          : Border.all(color: const Color(0x59F3D999), width: 1.5),
    ),
    child: Text(
      buchstabe,
      style: TextStyle(
        fontFamily: 'Sora',
        fontWeight: FontWeight.w700,
        fontSize: 11,
        color: an ? const Color(0xFF2A1D10) : _sand,
      ),
    ),
  );
}

/// C: the newest pattern the coach found.
class MusterKarte extends StatelessWidget {
  const MusterKarte({super.key, required this.muster, this.tage});
  final Muster muster;

  /// Days of check-ins the coach looked at, if known.
  final int? tage;

  @override
  Widget build(BuildContext context) => TeilenKarte(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _klein('Mein Muster'),
        const SizedBox(height: 44),
        Text(
          '„${muster.text.trim()}“',
          maxLines: 7,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Sora',
            fontWeight: FontWeight.w600,
            fontSize: 24,
            height: 1.3,
            color: _creme,
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _gold2, width: 2),
                image: const DecorationImage(
                  image: AssetImage('assets/images/coach.jpg'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                tage == null
                    ? 'Erkannt von meinem Coach'
                    : 'Mein Coach hat das in $tage Tagen erkannt',
                style: const TextStyle(
                  fontFamily: 'Figtree',
                  fontSize: 13.5,
                  color: _sand,
                ),
              ),
            ),
          ],
        ),
        if (muster.schritt.trim().isNotEmpty) ...[
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: const Color(0x0DFFF0D7),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0x26F3D999)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GoldMaske(
                  child: const Text(
                    'Mein Gegenschritt',
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  muster.schritt.trim(),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Figtree',
                    fontSize: 14,
                    height: 1.35,
                    color: _sand,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}
