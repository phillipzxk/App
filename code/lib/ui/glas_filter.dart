import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// In the web app (iPhone) the live blur behind every glass tile is drawn
/// again on every frame while scrolling, which made the phone lag
/// (Phillip 2026-11-29). There the glass gets a calm tinted base instead,
/// which looks almost the same on the dark background. The real app keeps
/// the blur.
const bool ohneUnschaerfe = kIsWeb || bool.fromEnvironment('OHNE_BLUR');

/// What the glass lies on instead of the blur.
const glasGrund = Color(0xC21E1712);

/// The frosted-glass blur behind a tile.
class GlasFilter extends StatelessWidget {
  const GlasFilter({
    super.key,
    required this.sigma,
    required this.child,
    this.grund = glasGrund,
  });
  final double sigma;

  /// The base used instead of the blur; denser where bright roots lie
  /// behind.
  final Color grund;
  final Widget child;

  @override
  Widget build(BuildContext context) => ohneUnschaerfe
      ? DecoratedBox(
          decoration: BoxDecoration(color: grund),
          child: child,
        )
      : BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: child,
        );
}
