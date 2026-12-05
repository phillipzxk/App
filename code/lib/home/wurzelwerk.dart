import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../ui/glas_filter.dart';

import '../ui/takt.dart';

import '../ui/coach_style.dart';
import '../ui/umbau.dart';

/// "Home-Feed als Wurzelwerk" (vault Umsetzung/Home-Schichten.md, decided
/// with Phillip 2026-10-25): below the gold ground line a drawn root system
/// with a small tree on top. Each area hangs on its own root at a different
/// depth. Tapping one: light runs down its root, sparks fly, then the area
/// opens over the whole screen ([oeffneMitKreis]).

/// What one area node shows.
class WurzelBereich {
  const WurzelBereich({
    required this.id,
    required this.name,
    required this.icon,
    this.wert,
    this.diff,
    this.grund,
    this.woche = const [],
    this.infos = const [],
    this.teile = const [],
  });

  /// Key of the area: koerper, produktiv, business, persoenlich, mindset.
  final String id;
  final String name;
  final IconData icon;

  /// Today's score 1..10 from the coach, null before the first rating.
  final int? wert;

  /// Change to the day before, null if unknown.
  final int? diff;

  /// The coach's sentence why the area stands where it does today.
  final String? grund;

  /// Scores of the last 7 days, oldest first (null = no rating).
  final List<int?> woche;

  /// Two short facts from the area's tiles, e.g. ("Heute", "Push 17:30").
  final List<(String, String)> infos;

  /// Körper names its three parts on the card.
  final List<String> teile;
}

/// Where the areas hang: x as share of the width, y as share of the
/// depth below the ground line. Not in one line on purpose.
/// The big version on Heute: zig-zag so each area and its coach line has
/// room (five roots since the glass look, 2026-10-28).
List<Offset> _lagenGross(int n) => [
  for (var i = 0; i < n; i++)
    Offset(i.isEven ? .70 : .30, n < 2 ? 0 : i / (n - 1)),
];

/// Space per area in the big version.
const _abstandGross = 150.0;

/// Room at the bottom for the life goals.
const _zieleHoehe = 230.0;

/// Circle radius of the big version.
const _rGross = 46.0;

const _lagen = [
  Offset(.74, .10),
  Offset(.22, .34),
  Offset(.72, .58),
  Offset(.36, .86),
];

class _Rnd {
  _Rnd(this.s);
  int s;
  double next() {
    s = (s * 16807) % 2147483647;
    return (s - 1) / 2147483646;
  }
}

class _P {
  const _P(this.x, this.y, this.w);
  final double x, y, w;
  Offset get o => Offset(x, y);
}

class _Ast {
  _Ast(this.a, this.b, this.w, this.tiefe, this.ph, this.s);
  final Offset a, b;
  final double w, ph, s;
  final int tiefe;
}

/// Everything that stays put: computed once per size.
class _Geo {
  _Geo(
    this.size,
    this.boden,
    this.ziele,
    this.haupt,
    this.picture,
    this.baum, [
    this.schein,
  ]);

  /// The soft gold glow under the roots of the big version; it breathes.
  final ui.Picture? schein;
  final Size size;
  final double boden;
  final List<Offset> ziele;
  final List<List<_P>> haupt;
  final ui.Picture picture;
  final List<_Ast> baum;

  /// [schein] drawn once into a picture of pixels. Redrawing the blurred
  /// glow on every frame was the heaviest work in the app and made the
  /// switch to Fundament stutter on the iPhone (Phillip 2026-12-05). The
  /// glow is soft anyway, so one pixel per point looks the same.
  ui.Image? _scheinBild;

  /// In the web app the roots themselves are also drawn once into pixels
  /// (two per point, enough for the iPhone web app), so a frame draws one
  /// picture instead of thousands of lines.
  (ui.Image, double)? _wurzelBild;
  (ui.Image, double)? wurzelBild() => _wurzelBild;
  (ui.Image, double)? _machWurzelBild() {
    if (!kIsWeb) return null;
    var k = 2.0;
    final lang = math.max(size.width, size.height);
    if (lang * k > 4096) k = 4096 / lang;
    final rec = ui.PictureRecorder();
    Canvas(rec)
      ..scale(k)
      ..drawPicture(picture);
    final bild = rec.endRecording().toImageSync(
      (size.width * k).ceil(),
      (size.height * k).ceil(),
    );
    return (bild, k);
  }

  ui.Image? scheinBild() => _scheinBild;

  /// Whether the pixel pictures are made. Making them costs one short
  /// pause, so it happens only once the page stands still, and the result
  /// is kept for the next visits.
  bool get vorbereitet => _fertig;
  bool _fertig = false;
  void vorbereiten() {
    if (_fertig) return;
    _fertig = true;
    if (schein case final s?) {
      _scheinBild = s.toImageSync(size.width.ceil(), size.height.ceil());
    }
    _wurzelBild = _machWurzelBild();
    _seitFertig.start();
  }

  final _seitFertig = Stopwatch();
  double einblenden() =>
      (_seitFertig.elapsedMilliseconds / 900).clamp(0.0, 1.0);
}

_Geo _baue(
  Size size,
  double boden,
  int wurzeln, {
  bool gross = false,
  int n = 4,
  bool lebensziele = false,
}) {
  final r = _Rnd(11);
  final w = size.width, cx = w * .5;
  final h = size.height - (lebensziele ? _zieleHoehe : 0);
  final unten = h - boden - (gross ? 330 : 96);
  final ziele = [
    for (final l in gross ? _lagenGross(n) : _lagen)
      Offset(
        // Big version: the circle sits at the edge, its info card beside it.
        gross ? (l.dx < .5 ? 24 + _rGross : w - 24 - _rGross) : l.dx * w,
        boden + (gross ? 130 : 34) + l.dy * unten,
      ),
  ];

  List<_P> pfad(Offset a, Offset b, double w0, double w1, double wob) {
    final pts = <_P>[];
    const n = 46;
    final ph1 = r.next() * 6, ph2 = r.next() * 6;
    final c1 = Offset(a.dx + (b.dx - a.dx) * .08, a.dy + (b.dy - a.dy) * .55);
    final c2 = Offset(a.dx + (b.dx - a.dx) * .7, b.dy - (b.dy - a.dy) * .12);
    var prev = a;
    for (var i = 0; i <= n; i++) {
      final t = i / n, u = 1 - t;
      final p =
          a * (u * u * u) +
          c1 * (3 * u * u * t) +
          c2 * (3 * u * t * t) +
          b * (t * t * t);
      final d = p - prev;
      final l = d.distance == 0 ? 1.0 : d.distance;
      final nrm = Offset(-d.dy / l, d.dx / l);
      final off =
          (math.sin(t * 9 + ph1) * .6 + math.sin(t * 23 + ph2) * .4) *
          wob *
          math.sin(math.pi * t);
      prev = p;
      pts.add(
        _P(
          p.dx + nrm.dx * off,
          p.dy + nrm.dy * off,
          w0 + (w1 - w0) * math.pow(t, .8),
        ),
      );
    }
    return pts;
  }

  final neben = <List<_P>>[];
  void ast(double x, double y, double a, double len, double wd, int tiefe) {
    final pts = <_P>[_P(x, y, wd)];
    final steps = math.max(4, len ~/ 7);
    for (var i = 1; i <= steps; i++) {
      a += (r.next() - .5) * .5 + (math.pi / 2 - a) * .04;
      x += math.cos(a) * len / steps;
      y += math.sin(a) * len / steps;
      final p = _P(x, y, wd * (1 - i / steps * .85));
      pts.add(p);
      if (tiefe > 0 && i > 2 && r.next() < .16) {
        final s = r.next() < .5 ? -1 : 1;
        ast(
          x,
          y,
          a + s * (.5 + r.next() * .7),
          len * (.35 + r.next() * .3),
          p.w * .8,
          tiefe - 1,
        );
      }
    }
    neben.add(pts);
  }

  final haupt = [
    for (final z in ziele)
      pfad(
        Offset(
          cx +
              (gross ? (ziele.indexOf(z) - (ziele.length - 1) / 2) * 7 : 0) +
              (r.next() - .5) * 6,
          boden,
        ),
        z.translate(0, gross ? -(_rGross - 2) : -26),
        gross ? 17 : 10,
        gross ? 5 : 2.6,
        10 + r.next() * 8,
      ),
    // The tap root ends in the life goals.
    if (lebensziele)
      pfad(
        Offset(cx, boden),
        Offset(cx, size.height - _zieleHoehe + 40),
        gross ? 19 : 10,
        gross ? 6 : 2.6,
        14,
      ),
  ];
  for (final p in haupt) {
    for (var k = 0; k < 4; k++) {
      final i = 8 + (r.next() * 30).floor();
      final a = p[i], b = p[i + 1];
      final dir = math.atan2(b.y - a.y, b.x - a.x);
      final s = r.next() < .5 ? -1 : 1;
      ast(
        a.x,
        a.y,
        dir + s * (.6 + r.next() * .8),
        40 + r.next() * 80,
        a.w * .55,
        2,
      );
    }
  }
  // Roots that lead nowhere, so it reads as a real root ball. They reach
  // deeper with each "Heute geschafft" of the week.
  final tief = .7 + wurzeln.clamp(0, 7) / 7 * .5;
  for (var k = 0; k < 5; k++) {
    ast(
      cx + (r.next() - .5) * 10,
      boden + 4,
      math.pi / 2 + (r.next() - .5) * 2.2,
      (70 + r.next() * 120) * tief,
      5 + r.next() * 3,
      2,
    );
  }

  // Tree above the ground: short trunk that splits, gold leaves at the tips.
  final baum = <_Ast>[];
  void zweig(Offset a, double ang, double len, double wd, int d) {
    final b = a + Offset(math.cos(ang) * len, math.sin(ang) * len);
    baum.add(_Ast(a, b, wd, d, r.next() * 6, .6 + r.next() * .4));
    if (d == 0) return;
    final n = d > 2 ? 2 : 2 + (r.next() < .4 ? 1 : 0);
    for (var i = 0; i < n; i++) {
      zweig(
        b,
        ang + (i - (n - 1) / 2) * (.55 + r.next() * .3) + (r.next() - .5) * .2,
        len * (.68 + r.next() * .12),
        wd * .66,
        d - 1,
      );
    }
  }

  // With the big tree above (BaumKrone), only its trunk foot shows here.
  if (!gross) zweig(Offset(cx, boden), -math.pi / 2, 28, 6.5, 4);

  // Draw soil and roots once.
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  final erde = Rect.fromLTRB(0, boden, w, h);
  // Since the Umbau (2026-11-12) the big version has no soil: the roots
  // glow in champagne gold right on the living background.
  if (!gross) {
    c.drawRect(
      erde,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A1F15), Color(0xFF1F170F), Color(0xF2120D09)],
          stops: [0, .4, 1],
        ).createShader(erde),
    );
    for (var b = 0; b < 6; b++) {
      final y = boden + 40 + b * (h - boden) / 6 + r.next() * 20;
      final path = Path()..moveTo(0, y);
      for (double x = 0; x <= w; x += 20) {
        path.lineTo(x, y + math.sin(x / 60 + b) * 6 + r.next() * 3);
      }
      path
        ..lineTo(w, y + 30)
        ..lineTo(0, y + 30)
        ..close();
      c.drawPath(path, Paint()..color = Color.fromARGB(30, 60 + b * 4, 44, 28));
    }
    final speck = Paint();
    for (var i = 0; i < w * (h - boden) / 260; i++) {
      speck.color = Color.fromARGB(
        (13 + r.next() * 30).round(),
        (150 + r.next() * 80).round(),
        (110 + r.next() * 60).round(),
        (70 + r.next() * 40).round(),
      );
      c.drawCircle(
        Offset(r.next() * w, boden + r.next() * (h - boden)),
        r.next() * 1.4 + .3,
        speck,
      );
    }
    for (var i = 0; i < 8; i++) {
      final o = Offset(r.next() * w, boden + 30 + r.next() * (h - boden - 50));
      final rx = 4 + r.next() * 9, ry = rx * (.55 + r.next() * .3);
      final rect = Rect.fromCenter(center: o, width: rx * 2, height: ry * 2);
      c.drawOval(
        rect,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.3, -.4),
            colors: [Color(0xFF5A4A3A), Color(0xFF241A12)],
          ).createShader(rect),
      );
    }
    c.drawRect(
      Rect.fromLTWH(0, boden - 8, w, 8),
      Paint()..color = const Color(0x14F0C878),
    );
  }
  c.drawLine(
    Offset(0, boden),
    Offset(w, boden),
    Paint()
      ..strokeWidth = 2
      ..shader = LinearGradient(
        colors: [
          const Color(0x00C9A25C),
          Color(gross ? 0x66E0BF7E : 0xFFC9A25C),
          Color(gross ? 0x66E0BF7E : 0xFFC9A25C),
          const Color(0x00C9A25C),
        ],
        stops: const [0, .12, .88, 1],
      ).createShader(Rect.fromLTWH(0, boden, w, 2)),
  );

  // The logo's sprout where the roots start.
  if (gross) {
    final gold = Paint()
      ..shader = CoachStyle.goldGradient.createShader(
        Rect.fromLTWH(cx - 16, boden - 30, 32, 30),
      );
    c.drawLine(
      Offset(cx, boden),
      Offset(cx, boden - 20),
      Paint()
        ..color = const Color(0xFFC9A25C)
        ..strokeWidth = 2.4,
    );
    c.drawPath(
      Path()
        ..moveTo(cx, boden - 12)
        ..cubicTo(cx - 11, boden - 12, cx - 16, boden - 21, cx - 16, boden - 27)
        ..cubicTo(cx - 8, boden - 27, cx, boden - 21, cx, boden - 12),
      gold,
    );
    c.drawPath(
      Path()
        ..moveTo(cx, boden - 16)
        ..cubicTo(cx, boden - 24, cx + 6, boden - 30, cx + 16, boden - 30)
        ..cubicTo(cx + 16, boden - 22, cx + 10, boden - 16, cx, boden - 16),
      gold,
    );
  }
  final haar = Paint()
    ..color = Color(gross ? 0x80D9B878 : 0x73967046)
    ..strokeWidth = .6;
  for (final pts in [...haupt, ...neben]) {
    for (var i = 0; i < pts.length; i += 3) {
      final p = pts[i];
      if (p.w < 1 || r.next() > .6) continue;
      final a = r.next() * math.pi * 2, l = 4 + r.next() * 10;
      c.drawLine(
        p.o,
        p.o + Offset(math.cos(a) * l, (math.sin(a)).abs() * l + 2),
        haar,
      );
    }
  }
  for (final p in neben) {
    if (!gross) _linie(c, p, (q) => q.w + 1.4, const Color(0xFF20160D));
    _linie(c, p, (q) => q.w, Color(gross ? 0xFFAE8A52 : 0xFF6E5032));
  }
  for (final p in haupt) {
    if (!gross) _linie(c, p, (q) => q.w + 2.2, const Color(0xFF1D140C));
    _linie(c, p, (q) => q.w, Color(gross ? 0xFFC8A468 : 0xFF86613B));
    if (gross) {
      // A darker side gives the root its round body.
      _linie(
        c,
        [for (final q in p) _P(q.x + q.w * .22, q.y, q.w)],
        (q) => math.max(.6, q.w * .3),
        const Color(0x738A6535),
      );
    }
    _linie(
      c,
      [for (final q in p) _P(q.x - q.w * .18, q.y, q.w)],
      (q) => math.max(.6, q.w * .25),
      Color(gross ? 0x73F6E2B4 : 0x66E8C691),
    );
  }
  ui.Picture? schein;
  if (gross) {
    final r2 = ui.PictureRecorder();
    final c2 = Canvas(r2);
    for (final p in haupt) {
      _linie(c2, p, (q) => q.w + 6, const Color(0x2EF2CF8A), blur: 10);
    }
    for (final p in neben) {
      _linie(c2, p, (q) => q.w + 3, const Color(0x1AF2CF8A), blur: 5);
    }
    schein = r2.endRecording();
  }
  return _Geo(size, boden, ziele, haupt, rec.endRecording(), baum, schein);
}

void _linie(
  Canvas c,
  List<_P> pts,
  double Function(_P) breite,
  Color farbe, {
  double blur = 0,
}) {
  final p = Paint()
    ..color = farbe
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  if (blur > 0) p.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
  for (var i = 1; i < pts.length; i++) {
    p.strokeWidth = breite(pts[i]);
    c.drawLine(pts[i - 1].o, pts[i].o, p);
  }
}

class _Maler extends CustomPainter {
  _Maler({
    required this.geo,
    required this.zeit,
    required this.lebendig,
    required this.licht,
    required this.lichtWert,
    required this.funken,
    required this.funkenWo,
    required this.jubel,
    required this.blaetter,
    required this.bereit,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final bool bereit;

  final _Geo geo;
  final double Function() zeit;
  final bool lebendig;
  final int licht;
  final double Function() lichtWert;
  final double Function() funken;
  final Offset? Function() funkenWo;
  final double Function() jubel;
  final int blaetter;

  @override
  void paint(Canvas canvas, Size size) {
    final ms = zeit();
    if (geo.schein case final s?) {
      // The glow breathes slowly.
      final a = lebendig ? .72 + .28 * math.cos(ms / 5000 * math.pi * 2) : .8;
      final bild = geo.scheinBild();
      if (bild != null) {
        // In the web app the glow comes once its picture is ready and
        // fades in softly.
        final ein = kIsWeb ? geo.einblenden() : 1.0;
        canvas.drawImage(
          bild,
          Offset.zero,
          Paint()
            ..color = Color.fromRGBO(255, 255, 255, a * ein)
            ..filterQuality = FilterQuality.low,
        );
      } else if (!kIsWeb) {
        canvas
          ..saveLayer(
            Offset.zero & size,
            Paint()..color = Color.fromRGBO(255, 255, 255, a),
          )
          ..drawPicture(s)
          ..restore();
      }
    }
    if (geo.wurzelBild() case (final bild, final k)) {
      canvas
        ..save()
        ..scale(1 / k)
        ..drawImage(
          bild,
          Offset.zero,
          Paint()..filterQuality = FilterQuality.medium,
        )
        ..restore();
    } else {
      canvas.drawPicture(geo.picture);
    }
    if (lebendig && geo.schein != null) {
      // Big version: a small bright light runs down each root.
      final punkt = Paint()..color = const Color(0xFFFFF3D0);
      final hof = Paint()
        ..color = const Color(0xB3FFD98A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      for (var i = 0; i < geo.haupt.length; i++) {
        final r = geo.haupt[i];
        final ph = ((ms / (2600 + i * 700)) + i * .27) % 1;
        final q = ph * (r.length - 1);
        final k = q.floor();
        final o = Offset.lerp(
          r[k].o,
          r[math.min(r.length - 1, k + 1)].o,
          q - k,
        )!;
        final sicht = (ph < .1 ? ph / .1 : (ph > .85 ? (1 - ph) / .15 : 1.0));
        canvas
          ..drawCircle(
            o,
            7,
            hof..color = Color.fromRGBO(255, 217, 138, .7 * sicht),
          )
          ..drawCircle(
            o,
            3,
            punkt..color = Color.fromRGBO(255, 243, 208, sicht),
          );
      }
    }
    // Sap: a soft light travels down each root to its area.
    if (lebendig && geo.schein == null) {
      for (var i = 0; i < geo.haupt.length; i++) {
        final r = geo.haupt[i];
        final ph = ((ms / 3600) + i * .27) % 1;
        final n = r.length, c = (ph * n * 1.25).floor();
        final a = math.max(0, c - 9), b = math.min(n, c);
        if (b - a > 1) {
          _linie(
            canvas,
            r.sublist(a, b),
            (q) => q.w * .45 + 1,
            const Color(0x80F5D796),
            blur: 2.5,
          );
        }
      }
    }
    // The chosen root lights up fully; on a cheer all of them do.
    final j = jubel();
    for (var i = 0; i < geo.haupt.length; i++) {
      final t = i == licht ? lichtWert() : (j > 0 && j < 1 ? j : 0.0);
      if (t <= 0) continue;
      final r = geo.haupt[i];
      final k = math.max(2, (t * r.length).ceil());
      final fade = i == licht ? 1.0 : math.sin(t * math.pi);
      _linie(
        canvas,
        r.sublist(0, math.min(k, r.length)),
        (q) => q.w * .75 + 1.2,
        Color.fromRGBO(245, 217, 154, .45 * fade),
        blur: 6,
      );
      _linie(
        canvas,
        r.sublist(0, math.min(k, r.length)),
        (q) => q.w * .55 + .8,
        Color.fromRGBO(245, 217, 154, fade),
      );
    }
    // Tree, swaying slightly. Leaves come with the days in a row.
    final stamm = Paint()
      ..color = const Color(0xFF8A6640)
      ..strokeCap = StrokeCap.round;
    var blatt = 0;
    for (final b in geo.baum) {
      final sw = lebendig
          ? math.sin(ms / 1300 + b.ph) * .36 * (4 - b.tiefe)
          : 0.0;
      final end = b.b.translate(sw, 0);
      stamm.strokeWidth = b.w;
      canvas.drawLine(b.a, end, stamm);
      if (b.tiefe != 0) continue;
      // More days in a row: fuller, bigger leaves.
      for (var k = 0; k < 3; k++) {
        if (blatt++ % 3 >= blaetter) continue;
        final ang =
            -1.2 +
            k * 1.2 +
            b.ph +
            (lebendig ? math.sin(ms / 900 + b.ph + k) * .12 : 0);
        final g = b.s * (.75 + blaetter * .12);
        canvas.save();
        canvas.translate(end.dx, end.dy);
        canvas.rotate(ang);
        final rect = Rect.fromCenter(
          center: Offset(6 * g, 0),
          width: 14 * g,
          height: 6.8 * g,
        );
        canvas.drawOval(
          rect,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFFF5DFAE), Color(0xFFB8894A)],
            ).createShader(rect),
        );
        canvas.restore();
      }
    }
    // Motes rising through the soil.
    if (lebendig) {
      final m = Paint();
      final tiefe = size.height - geo.boden;
      for (var i = 0; i < 26; i++) {
        final r = _Rnd(100 + i * 7);
        final x0 = r.next() * size.width, v = .012 + r.next() * .03;
        final y = size.height - ((ms * v + r.next() * tiefe) % tiefe);
        m.color = Color.fromRGBO(240, 207, 138, .3 * (y - geo.boden) / tiefe);
        canvas.drawCircle(
          Offset(x0 + math.sin(y / 28) * 3, y),
          .5 + r.next() * 1.4,
          m,
        );
      }
    }
    // Sparks when an area bursts open or a cheer happens.
    final f = funken(), wo = funkenWo();
    if (wo != null && f > 0 && f < 1) {
      final r = _Rnd(5);
      final p = Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);
      for (var i = 0; i < 60; i++) {
        final a = r.next() * math.pi * 2, v = 60 + r.next() * 150;
        final t = Curves.easeOutCubic.transform(f);
        final pos =
            wo +
            Offset(math.cos(a) * v * t, math.sin(a) * v * t - 30 * t) +
            Offset(0, 60 * f * f);
        p.color = Color.fromRGBO(245, 215, 150, (1 - f) * .95);
        canvas.drawCircle(pos, (1 + r.next() * 2.4) * (1 - f * .6), p);
      }
    }
  }

  @override
  bool shouldRepaint(_Maler old) =>
      old.geo != geo ||
      old.licht != licht ||
      old.blaetter != blaetter ||
      old.bereit != bereit;
}

/// The root system with the four areas. [onOpen] gets the area and the
/// node's centre on screen once the light reached it; when its future
/// completes, the light goes out again.
class Wurzelwerk extends StatefulWidget {
  const Wurzelwerk({
    super.key,
    required this.bereiche,
    required this.onOpen,
    this.streak = 0,
    this.wurzeln = 0,
    this.jubelTick = 0,
    this.hoehe = 600,
    this.gross = false,
    this.lebensziele,
    this.zeige,
  });

  /// Set to an area id to scroll to its capsule and let its root light up
  /// once without opening it (numbers on the Fundament tile).
  final ValueNotifier<String?>? zeige;

  final List<WurzelBereich> bereiche;
  final Future<void> Function(String id, Offset mitte) onOpen;

  /// The card at the end of the tap root (big version).
  final Widget? lebensziele;
  final int streak;
  final int wurzeln;
  final int jubelTick;
  final double hoehe;

  /// Big version on Heute (2026-10-25): no tree (a small sprout instead,
  /// the days in a row have their own field above), thicker roots and big
  /// areas with the coach's line why each stands where it does.
  final bool gross;

  @override
  State<Wurzelwerk> createState() => _WurzelwerkState();
}

final _geoSpeicher = <String, _Geo>{};

class _WurzelwerkState extends State<Wurzelwerk> with TickerProviderStateMixin {
  // Ambient motion runs forever, so it is off in widget tests (they wait for
  // all animations to end) and for people who turned motion off.
  late final bool _lebendig = !WidgetsBinding.instance.runtimeType
      .toString()
      .contains('Test');
  late final _zeit = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  );
  late final _licht = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 640),
  );
  late final _funken = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final _jubel = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  int _wahl = -1;
  bool _offen = false;

  /// The light runs only to show where an area sits, nothing opens.
  bool _nurZeigen = false;
  final _kapseln = <int, GlobalKey>{};
  GlobalKey _kapsel(int i) => _kapseln.putIfAbsent(i, GlobalKey.new);
  Offset? _funkenWo;
  _Geo? _geo;
  final _box = GlobalKey();

  double get _boden => widget.gross ? 40.0 : 112.0;
  double get _r => widget.gross ? _rGross : 33.0;

  @override
  void initState() {
    super.initState();
    if (_lebendig) _zeit.taktRepeat();
    _licht.addListener(() {
      if (_wahl >= 0 && !_offen && _licht.value > .75 && !_funken.isAnimating) {
        if (_funken.value == 0) {
          _funkenWo = _geo?.ziele[_wahl];
          _funken.forward(from: 0);
        }
      }
    });
    widget.zeige?.addListener(_zeigeBereich);
    _licht.addStatusListener((s) async {
      if (s != AnimationStatus.completed || _wahl < 0 || _offen) return;
      if (_nurZeigen) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;
        _funken.value = 0;
        await _licht.reverse();
        if (!mounted) return;
        setState(() {
          _wahl = -1;
          _nurZeigen = false;
        });
        return;
      }
      _offen = true;
      final i = _wahl;
      final box = _box.currentContext?.findRenderObject() as RenderBox?;
      final z = _geo!.ziele[i];
      final mitte = box?.localToGlobal(z) ?? z;
      await widget.onOpen(widget.bereiche[i].id, mitte);
      if (!mounted) return;
      _funken.value = 0;
      await _licht.reverse();
      if (!mounted) return;
      setState(() {
        _wahl = -1;
        _offen = false;
      });
    });
  }

  @override
  void didUpdateWidget(Wurzelwerk old) {
    super.didUpdateWidget(old);
    if (old.wurzeln != widget.wurzeln) _geo = null;
    if (old.zeige != widget.zeige) {
      old.zeige?.removeListener(_zeigeBereich);
      widget.zeige?.addListener(_zeigeBereich);
    }
    if (widget.jubelTick > old.jubelTick) {
      _funkenWo = _geo == null
          ? null
          : Offset(_geo!.size.width / 2, _boden - 40);
      _funken.forward(from: 0);
      _jubel.forward(from: 0);
    }
  }

  Future<void> _zeigeBereich() async {
    final id = widget.zeige?.value;
    if (id == null) return;
    widget.zeige!.value = null;
    final i = widget.bereiche.indexWhere((b) => b.id == id);
    final ctx = _kapsel(i).currentContext;
    if (i < 0 || ctx == null || _wahl >= 0) return;
    await Scrollable.ensureVisible(
      ctx,
      alignment: .5,
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOutCubic,
    );
    if (!mounted || _wahl >= 0) return;
    setState(() {
      _wahl = i;
      _nurZeigen = true;
    });
    _licht.forward(from: 0);
  }

  @override
  void dispose() {
    widget.zeige?.removeListener(_zeigeBereich);
    _zeit.taktDispose();
    _licht.dispose();
    _funken.dispose();
    _jubel.dispose();
    super.dispose();
  }

  void _tippen(int i) {
    if (_wahl >= 0) return;
    setState(() => _wahl = i);
    _licht.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final n = widget.bereiche.length;
        final mitZielen = widget.gross && widget.lebensziele != null;
        final size = Size(
          c.maxWidth,
          widget.gross
              ? _boden +
                    330 +
                    _abstandGross * math.max(1, n - 1) +
                    (mitZielen ? _zieleHoehe : 0)
              : widget.hoehe,
        );
        if (_geo == null || _geo!.size != size) {
          // Kept across visits: opening Fundament again reuses the roots
          // already drawn.
          final schluessel =
              '$size|$_boden|${widget.wurzeln}|${widget.gross}|$n|$mitZielen';
          _geo = _geoSpeicher[schluessel] ??= _baue(
            size,
            _boden,
            widget.wurzeln,
            gross: widget.gross,
            n: n,
            lebensziele: mitZielen,
          );
          if (_geoSpeicher.length > 6) {
            _geoSpeicher.remove(_geoSpeicher.keys.first);
          }
          if (kIsWeb && !_geo!.vorbereitet) {
            final g = _geo!;
            Future<void>.delayed(const Duration(milliseconds: 3400), () {
              if (!mounted || _geo != g) return;
              setState(g.vorbereiten);
            });
          }
        }
        final geo = _geo!;
        final s = widget.streak;
        final blaetter = (1 + s ~/ 3).clamp(1, 3);
        final schwach = _schwaechster();
        return SizedBox(
          key: _box,
          width: size.width,
          height: size.height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _Maler(
                      geo: geo,
                      zeit: () => _zeit.value * 60000,
                      lebendig: _lebendig,
                      licht: _wahl,
                      lichtWert: () => _licht.value,
                      funken: () => _funken.value,
                      funkenWo: () => _funkenWo,
                      jubel: () => _jubel.value,
                      blaetter: blaetter,
                      bereit: geo.vorbereitet,
                      repaint: Listenable.merge([
                        _zeit,
                        _licht,
                        _funken,
                        _jubel,
                      ]),
                    ),
                  ),
                ),
              ),
              // Days in a row next to the tree.
              if (!widget.gross) ...[
                Positioned(
                  left: size.width / 2 - 60,
                  top: 0,
                  width: 120,
                  height: _boden,
                  child: const SizedBox(key: ValueKey('spross')),
                ),
                Positioned(
                  left: size.width / 2 + 54,
                  top: _boden - 58,
                  child: IgnorePointer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s == 1 ? 'TAG AM STÜCK' : 'TAGE AM STÜCK',
                          style: CoachStyle.goldLabel.copyWith(
                            fontFamily: 'Sora',
                            fontSize: 9.5,
                            letterSpacing: 1.2,
                            color: CoachStyle.gold,
                          ),
                        ),
                        Text(
                          '$s',
                          key: const ValueKey('spross-tage'),
                          style: CoachStyle.title.copyWith(
                            fontSize: 18,
                            height: 1.1,
                            color: const Color(0xFFF5DFAE),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              for (var i = 0; i < geo.ziele.length; i++)
                ...(widget.gross
                    ? _knotenGross(i, geo.ziele[i], i == schwach)
                    : _knoten(i, geo.ziele[i], i == schwach)),
              if (mitZielen)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 18,
                  height: _zieleHoehe - 40,
                  child: Center(child: widget.lebensziele),
                ),
            ],
          ),
        );
      },
    );
  }

  /// The area the coach would point at: the lowest score, if it is 5 or
  /// less. Only there a small speech bubble shows.
  int _schwaechster() {
    var best = -1;
    for (var i = 0; i < widget.bereiche.length; i++) {
      final w = widget.bereiche[i].wert;
      if (w == null || w > 5) continue;
      if (best < 0 || w < widget.bereiche[best].wert!) best = i;
    }
    return best;
  }

  /// Big version since the Umbau (draft 9, Phillip 2026-11-12): at each
  /// root end one round glass capsule. Its ring fills in gold while the
  /// number counts up; beside it the name, the change to yesterday and one
  /// line of detail. The coach's sentence lives on the area page.
  List<Widget> _knotenGross(int i, Offset z, bool sagt) {
    final b = widget.bereiche[i];
    final dim = _wahl >= 0 && _wahl != i;
    final w = _geo!.size.width;
    final links = z.dx < w / 2;
    final trend = switch (b.diff) {
      null => '',
      0 => 'wie gestern',
      > 0 => '+${b.diff} zu gestern',
      _ => '−${-b.diff!} zu gestern',
    };
    final detail = b.teile.isNotEmpty
        ? b.teile.join(' · ')
        : b.infos.isNotEmpty
        // Only the first info, so the line fits (Rundgang 2026-11-26).
        ? '${b.infos.first.$1} ${b.infos.first.$2}'
        : (b.grund ?? '');
    // The capsule springs open when the growing roots reach it.
    final warte = _lebendig ? 350 + 2600 * z.dy / _geo!.size.height : 0.0;
    final ganz = warte + 800;
    final ring = SizedBox.square(
      dimension: 72,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: _lebendig ? 0 : 1, end: 1),
        duration: Duration(milliseconds: (ganz + 1400).round()),
        curve: Interval(ganz / (ganz + 1400), 1, curve: Curves.easeInOut),
        builder: (context, v, child) => CustomPaint(
          painter: _KapselRing(
            (b.wert ?? 0) / 10 * v,
            puls: _lebendig ? _zeit : null,
            phase: i * .25,
          ),
          child: child,
        ),
        child: Center(
          child: ZaehlZahl(
            wert: (b.wert ?? 0).toDouble(),
            leer: b.wert == null ? '–' : null,
            textKey: ValueKey('knoten-wert-${b.id}'),
            style: const TextStyle(
              fontFamily: 'Sora',
              fontWeight: FontWeight.w700,
              fontSize: 26,
              height: 1,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
    final text = Expanded(
      child: Padding(
        key: ValueKey('info-${b.id}'),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: links
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.end,
          children: [
            Text(
              b.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Sora',
                fontWeight: FontWeight.w600,
                fontSize: 16,
                height: 1.2,
                color: Umbau.text,
              ),
            ),
            if (trend.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  trend,
                  style: const TextStyle(
                    fontFamily: 'Figtree',
                    fontSize: 12,
                    height: 1.2,
                    color: Umbau.hell,
                  ),
                ),
              ),
            if (sagt || detail.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  sagt ? 'Hier hängt es gerade.' : detail,
                  key: sagt ? ValueKey('knoten-sagt-${b.id}') : null,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Figtree',
                    fontWeight: sagt ? FontWeight.w600 : FontWeight.w500,
                    fontSize: 10.5,
                    height: 1.2,
                    color: sagt ? Umbau.gold : const Color(0xFFA8977D),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    return [
      Positioned(
        left: links ? z.dx - 46 : null,
        right: links ? null : w - z.dx - 46,
        top: z.dy - 46,
        width: w * .7,
        height: 92,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: _lebendig ? 0 : 1, end: 1),
          duration: Duration(milliseconds: ganz.round()),
          curve: Interval(warte / ganz, 1, curve: Curves.easeOutBack),
          builder: (context, v, child) => Opacity(
            opacity: v.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: (.8 + .2 * v) * (_wahl == i ? 1.04 : (dim ? .96 : 1)),
              alignment: Alignment(links ? -.7 : .7, 0),
              child: child,
            ),
          ),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            opacity: dim ? .45 : 1,
            child: Semantics(
              button: true,
              label: b.name,
              child: GestureDetector(
                key: ValueKey('wurzel-${b.id}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _tippen(i),
                child: ClipRRect(
                  key: _kapsel(i),
                  borderRadius: BorderRadius.circular(46),
                  child: GlasFilter(
                    sigma: 20,
                    grund: const Color(0xEB1E1712),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0x12FFF5E6),
                        borderRadius: BorderRadius.circular(46),
                        border: Border.all(color: const Color(0x0FFFF5E6)),
                      ),
                      child: Row(
                        children: links
                            ? [ring, const SizedBox(width: 6), text]
                            : [text, const SizedBox(width: 6), ring],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _knoten(int i, Offset z, bool sagt) {
    final b = widget.bereiche[i];
    final dim = _wahl >= 0 && _wahl != i;
    final (pfeil, farbe) = switch (b.diff) {
      null || 0 => ('', CoachStyle.inkSoft),
      > 0 => ('↑', const Color(0xFF9BCB8A)),
      _ => ('↓', const Color(0xFFE39A7E)),
    };
    return [
      Positioned(
        left: z.dx - _r,
        top: z.dy - _r,
        width: _r * 2,
        height: _r * 2,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 600 + i * 180),
          curve: Curves.easeOutBack,
          builder: (context, v, child) => Transform.scale(
            scale: (0.3 + 0.7 * v) * (_wahl == i ? 1.12 : (dim ? .9 : 1)),
            child: Opacity(opacity: v.clamp(0.0, 1.0), child: child),
          ),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            opacity: dim ? .45 : 1,
            child: Semantics(
              button: true,
              label: b.name,
              child: GestureDetector(
                key: ValueKey('wurzel-${b.id}'),
                onTap: () => _tippen(i),
                child: CustomPaint(
                  painter: _Ring(b.wert),
                  child: Center(
                    child: ShaderMask(
                      shaderCallback: (r) =>
                          CoachStyle.goldGradient.createShader(r),
                      child: Icon(
                        b.icon,
                        size: widget.gross ? 42 : 28,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: widget.gross
            ? (z.dx - 100).clamp(6.0, _geo!.size.width - 206)
            : z.dx - 90,
        top: z.dy + _r + 6,
        width: widget.gross ? 200 : 180,
        child: IgnorePointer(
          child: Column(
            children: [
              Text(
                b.name,
                textAlign: TextAlign.center,
                style: CoachStyle.title.copyWith(
                  fontSize: widget.gross ? 17 : 14,
                  color: CoachStyle.ink,
                  shadows: const [Shadow(blurRadius: 8)],
                ),
              ),
              Text.rich(
                key: ValueKey('knoten-wert-${b.id}'),
                TextSpan(
                  children: [
                    TextSpan(
                      text: b.wert?.toString() ?? '–',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: CoachStyle.ink,
                      ),
                    ),
                    if (b.wert != null) const TextSpan(text: '/10 '),
                    TextSpan(
                      text: pfeil,
                      style: TextStyle(color: farbe),
                    ),
                  ],
                ),
                style: CoachStyle.body.copyWith(
                  fontSize: widget.gross ? 13.5 : 12,
                  color: CoachStyle.beigeLabel,
                  shadows: const [Shadow(blurRadius: 8)],
                ),
              ),
              if (widget.gross && (sagt || b.grund != null))
                Container(
                  key: sagt ? ValueKey('knoten-sagt-${b.id}') : null,
                  margin: const EdgeInsets.only(top: 7),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    gradient: sagt ? CoachStyle.goldGradient : null,
                    color: sagt ? null : const Color(0xE61A140E),
                    border: sagt ? null : Border.all(color: CoachStyle.line),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    [if (sagt) 'Hier hängt es gerade.', ?b.grund].join(' '),
                    textAlign: TextAlign.center,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: CoachStyle.body.copyWith(
                      fontSize: 12.5,
                      height: 1.35,
                      fontWeight: sagt ? FontWeight.w600 : FontWeight.w400,
                      color: sagt
                          ? const Color(0xFF1A140E)
                          : const Color(0xFFD9CCB1),
                    ),
                  ),
                ),
              if (sagt && !widget.gross)
                Container(
                  key: ValueKey('knoten-sagt-${b.id}'),
                  margin: const EdgeInsets.only(top: 5),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFE3C8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Hier hängt es gerade',
                    style: CoachStyle.body.copyWith(
                      fontSize: 11.5,
                      color: const Color(0xFF1A140E),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ];
  }
}

/// Dark round node with the score as a gold ring.
class _Ring extends CustomPainter {
  _Ring(this.wert);
  final int? wert;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
      c,
      r + 10,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x47F0C878), Color(0x00F0C878)],
        ).createShader(Rect.fromCircle(center: c, radius: r + 10)),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.3, -.4),
          colors: [Color(0xFF3A2D1F), Color(0xFF18120D)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0xFF2E251B)
        ..strokeWidth = 3,
    );
    final w = wert;
    if (w == null) return;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * (w / 10).clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3
        ..shader = CoachStyle.goldGradient.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Ring old) => old.wert != wert;
}

/// The ring of an area capsule: dark ground, a gold arc for the score and
/// a fine ring that widens and fades now and then.
class _KapselRing extends CustomPainter {
  _KapselRing(this.anteil, {this.puls, this.phase = 0}) : super(repaint: puls);
  final double anteil;
  final Animation<double>? puls;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(c, r, Paint()..color = const Color(0x8C15110D));
    final strich = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * .12;
    final rect = Rect.fromCircle(center: c, radius: r * .84);
    canvas.drawCircle(c, r * .84, strich..color = const Color(0x1AFFF5E6));
    if (anteil > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * anteil.clamp(0.0, 1.0),
        false,
        strich
          ..color = Colors.white
          ..shader = Umbau.grad.createShader(rect),
      );
    }
    if (puls case final p?) {
      final t = (p.value * 60 / 3.2 + phase) % 1;
      if (t < .7) {
        final v = t / .7;
        canvas.drawCircle(
          c,
          (r + 5) * (.92 + .36 * v),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = Color.fromRGBO(240, 215, 158, .55 * (1 - v)),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_KapselRing old) => old.anteil != anteil;
}

/// Opens [builder]'s page growing as a circle out of [mitte] (a point on
/// screen), with a short gold flash.
Future<void> oeffneMitKreis(
  BuildContext context,
  Offset mitte,
  WidgetBuilder builder,
) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 750),
      reverseTransitionDuration: const Duration(milliseconds: 550),
      pageBuilder: (context, a, b) => builder(context),
      transitionsBuilder: (context, a, b, child) {
        final kurve = CurvedAnimation(
          parent: a,
          curve: const Cubic(.7, 0, .2, 1),
        );
        return AnimatedBuilder(
          animation: kurve,
          child: child,
          builder: (context, child) {
            final s = MediaQuery.sizeOf(context);
            final maxR =
                [
                  mitte,
                  mitte - Offset(s.width, 0),
                  mitte - Offset(0, s.height),
                  mitte - Offset(s.width, s.height),
                ].map((o) => o.distance).reduce(math.max) +
                20;
            final v = kurve.value;
            return ClipPath(
              clipper: _Kreis(mitte, 30 + (maxR - 30) * v),
              child: Stack(
                children: [
                  child!,
                  if (v < 1)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: (1 - v).clamp(0.0, 1.0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: Alignment(
                                  mitte.dx / s.width * 2 - 1,
                                  mitte.dy / s.height * 2 - 1,
                                ),
                                radius: 1.1,
                                colors: const [
                                  Color(0x8CF5D796),
                                  Color(0x26D6AA5E),
                                  Color(0x00000000),
                                ],
                                stops: const [0, .4, .75],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    ),
  );
}

class _Kreis extends CustomClipper<Path> {
  _Kreis(this.mitte, this.r);
  final Offset mitte;
  final double r;

  @override
  Path getClip(Size size) =>
      Path()..addOval(Rect.fromCircle(center: mitte, radius: r));

  @override
  bool shouldReclip(_Kreis old) => old.r != r || old.mitte != mitte;
}
