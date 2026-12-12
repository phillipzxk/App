import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../feed/muster.dart';
import '../ui/coach_widgets.dart';
import '../ui/umbau.dart';
import 'teilen_daten.dart';
import 'teilen_karten.dart';

/// Which card the page opens on.
enum TeilenArt { woche, serie, muster }

/// Shares one PNG. Swapped in tests.
typedef TeilenAktion = Future<void> Function(Uint8List png, String name);

Future<void> teilenUeberSystem(Uint8List png, String name) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(png, mimeType: 'image/png', name: name)],
      fileNameOverrides: [name],
      downloadFallbackEnabled: true,
    ),
  );
}

/// "Teilen" (vault Umsetzung/Teilen.md): the cards side by side to swipe,
/// one button that opens the phone's share sheet (Instagram, TikTok,
/// WhatsApp, Speichern). The picture is drawn ahead, so the tap shares at
/// once (Safari only shares straight from a tap).
class TeilenSeite extends StatefulWidget {
  const TeilenSeite({
    super.key,
    required this.woche,
    this.von,
    this.bis,
    required this.streak,
    required this.letzte7,
    this.muster,
    this.start = TeilenArt.woche,
    this.teilen = teilenUeberSystem,
  });

  final TeilenWoche woche;
  final DateTime? von;
  final DateTime? bis;
  final int streak;
  final List<bool> letzte7;
  final Muster? muster;
  final TeilenArt start;
  final TeilenAktion teilen;

  @override
  State<TeilenSeite> createState() => _TeilenSeiteState();
}

class _TeilenSeiteState extends State<TeilenSeite> {
  late final List<TeilenArt> _arten = [
    TeilenArt.woche,
    if (widget.streak > 0) TeilenArt.serie,
    if (widget.muster != null) TeilenArt.muster,
  ];
  late final _keys = {for (final a in _arten) a: GlobalKey()};
  final _bilder = <TeilenArt, Uint8List>{};
  late int _index = _arten.contains(widget.start)
      ? _arten.indexOf(widget.start)
      : 0;
  late final _seiten = PageController(
    initialPage: _index,
    viewportFraction: .82,
  );
  bool _laeuft = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _vorzeichnen());
  }

  @override
  void dispose() {
    _seiten.dispose();
    super.dispose();
  }

  Future<void> _vorzeichnen() async {
    // Fonts and the coach picture need a moment on the web.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    for (final a in _arten) {
      if (!mounted) return;
      final png = await _zeichne(a);
      if (png != null) _bilder[a] = png;
    }
    if (mounted) setState(() {});
  }

  Future<Uint8List?> _zeichne(TeilenArt a) async {
    final box =
        _keys[a]?.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (box == null) return null;
    try {
      final bild = await box.toImage(pixelRatio: 3);
      final daten = await bild.toByteData(format: ui.ImageByteFormat.png);
      bild.dispose();
      return daten?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Teilen-Bild: $e');
      return null;
    }
  }

  String get _dateiName => switch (_arten[_index]) {
    TeilenArt.woche => 'groundset-woche-${widget.woche.nummer}.png',
    TeilenArt.serie => 'groundset-${widget.streak}-tage.png',
    TeilenArt.muster => 'groundset-muster.png',
  };

  Future<void> _teilen() async {
    final a = _arten[_index];
    final png = _bilder[a] ?? await _zeichne(a);
    if (png == null) return;
    setState(() => _laeuft = true);
    try {
      await widget.teilen(png, _dateiName);
    } finally {
      if (mounted) setState(() => _laeuft = false);
    }
  }

  Widget _karte(TeilenArt a) => switch (a) {
    TeilenArt.woche => WochenKarte(
      woche: widget.woche,
      von: widget.von,
      bis: widget.bis,
    ),
    TeilenArt.serie => SerienKarte(
      tage: widget.streak,
      letzte7: widget.letzte7,
    ),
    TeilenArt.muster => MusterKarte(muster: widget.muster!),
  };

  static const _namen = {
    TeilenArt.woche: 'Deine Woche',
    TeilenArt.serie: 'Am Stück',
    TeilenArt.muster: 'Dein Muster',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF17110C),
      appBar: zurueckBar('Heute'),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 4),
            Text(
              'Teilen',
              style: Umbau.titel.copyWith(fontSize: 26),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            if (_arten.length > 1)
              Wrap(
                alignment: WrapAlignment.center,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < _arten.length; i++)
                    _Wahl(
                      key: ValueKey('teilen-wahl-${_arten[i].name}'),
                      text: _namen[_arten[i]]!,
                      an: i == _index,
                      onTap: () => _seiten.animateToPage(
                        i,
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 14),
            Expanded(
              child: PageView(
                controller: _seiten,
                onPageChanged: (i) => setState(() => _index = i),
                children: [
                  for (final a in _arten)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Center(
                        child: FittedBox(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(26),
                            child: RepaintBoundary(
                              key: _keys[a],
                              child: _karte(a),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 16, 26, 8),
              child: MainButton(
                key: const ValueKey('teilen-knopf'),
                label: _laeuft ? 'Einen Moment …' : 'Teilen',
                onPressed: _laeuft ? null : _teilen,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                'Dein Name steht nicht drauf.',
                style: Umbau.klein.copyWith(color: Umbau.weich),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Wahl extends StatelessWidget {
  const _Wahl({
    super.key,
    required this.text,
    required this.an,
    required this.onTap,
  });

  final String text;
  final bool an;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      decoration: BoxDecoration(
        color: an ? const Color(0x33F8E6BC) : const Color(0x14FFF5E6),
        borderRadius: BorderRadius.circular(40),
      ),
      child: Text(
        text,
        style: Umbau.klein.copyWith(
          color: an ? Umbau.gold : Umbau.hell,
          fontWeight: an ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    ),
  );
}

/// Small round share button for the Heute header, next to the account
/// button.
class TeilenKnopfKlein extends StatelessWidget {
  const TeilenKnopfKlein({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Teilen',
    excludeSemantics: true,
    child: GestureDetector(
      key: const ValueKey('teilen-oeffnen'),
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0x1FFFECD2),
        ),
        child: const Icon(Icons.ios_share, size: 16, color: Umbau.gold),
      ),
    ),
  );
}

/// The slim field under the coach card on Sunday or on a streak milestone.
class TeilenAnlassFeld extends StatelessWidget {
  const TeilenAnlassFeld({
    super.key,
    required this.anlass,
    required this.streak,
    required this.wocheNummer,
    required this.onTap,
  });

  final TeilenAnlass anlass;
  final int streak;
  final int wocheNummer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (oben, knopf) = switch (anlass) {
      TeilenAnlass.serie => ('$streak Tage am Stück', 'Teilen'),
      TeilenAnlass.woche => ('Woche $wocheNummer ist fertig', 'Woche teilen'),
    };
    return GestureDetector(
      key: const ValueKey('teilen-anlass'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 13, 14, 13),
        decoration: BoxDecoration(
          color: const Color(0x14FFF5E6),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0x38F5DFAE)),
        ),
        child: Row(
          children: [
            const Icon(Icons.eco_outlined, size: 18, color: Umbau.gold),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                oben,
                maxLines: 2,
                style: Umbau.klein.copyWith(color: Umbau.text, fontSize: 14),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                gradient: Umbau.grad,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.ios_share, size: 13, color: Umbau.tinte),
                  const SizedBox(width: 5),
                  Text(
                    knopf,
                    style: Umbau.klein.copyWith(
                      color: Umbau.tinte,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
