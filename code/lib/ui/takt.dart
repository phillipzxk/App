import 'dart:async';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// One slow shared clock for the calm, endless background motion (drifting
/// light, rotating circles, breathing glow, the sun's countdown).
///
/// On a phone every frame redraws the whole screen, glass blur included.
/// Driving the slow motion at 60 frames a second kept the phone busy all
/// the time and made tapping and typing lag (Phillip 2026-11-29). These
/// loops move so slowly that 15 steps a second look the same, and all of
/// them step together in one frame.
class Takt extends ChangeNotifier {
  Takt._();

  static final instance = Takt._();

  /// Steps per second of the slow motion.
  static const schritte = 15;

  final _uhr = Stopwatch();
  Timer? _timer;
  bool _horcht = false;

  /// While a finger is on the screen, shortly after it, and while a text
  /// field is open, the slow motion holds still, so the phone has all its
  /// power for the tap or the typing. It goes on where it stopped.
  static const ruheNachEingabe = Duration(milliseconds: 1200);
  final _seitEingabe = Stopwatch();
  int _finger = 0;

  bool get _ruht {
    if (_finger > 0) return true;
    if (_seitEingabe.isRunning && _seitEingabe.elapsed < ruheNachEingabe) {
      return true;
    }
    final f = FocusManager.instance.primaryFocus?.context;
    return f != null && f.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  void _eingabe(PointerEvent e) {
    if (e is PointerDownEvent) _finger++;
    if (e is PointerUpEvent || e is PointerCancelEvent) {
      _finger = _finger > 0 ? _finger - 1 : 0;
    }
    if (e is PointerDownEvent ||
        e is PointerUpEvent ||
        e is PointerMoveEvent ||
        e is PointerScrollEvent) {
      _seitEingabe
        ..reset()
        ..start();
      _anstoss();
    }
  }

  /// In the web app (iPhone) the calm motion plays for a while after the
  /// page opens or after a touch, then stands still, so the phone is not
  /// drawing the whole screen all the time (Phillip 2026-11-29: "laggt
  /// maximal"). The real app keeps moving.
  static const bewegtNachEingabe = Duration(seconds: 8);
  static bool spart = kIsWeb;

  final _seitAnstoss = Stopwatch();
  void _anstoss() => _seitAnstoss
    ..reset()
    ..start();

  bool get _steht => spart && _seitAnstoss.elapsed > bewegtNachEingabe;

  int _zaehler = 0;

  void _schlag() {
    if (_ruht) {
      _uhr.stop();
      return;
    }
    if (_steht) {
      // Standing still: the motion holds ([zeit] stops), but clocks such as
      // the sun's countdown still step once a second.
      _uhr.stop();
      if (++_zaehler % schritte == 0) notifyListeners();
      return;
    }
    _uhr.start();
    notifyListeners();
  }

  /// Time since the clock first started; keeps running while nobody
  /// listens, so the motion continues where it was.
  Duration get zeit => _uhr.elapsed;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    // Something new on screen: let it move again for a while.
    _anstoss();
    _uhr.start();
    if (!_horcht) {
      _horcht = true;
      GestureBinding.instance.pointerRouter.addGlobalRoute(_eingabe);
    }
    _timer ??= Timer.periodic(
      const Duration(microseconds: 1000000 ~/ schritte),
      (_) => _schlag(),
    );
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  // ignore: must_call_super
  void dispose() {
    // Shared for the whole app, never disposed.
  }
}

/// Runs [c] endlessly like `repeat`, but on the slow [Takt]. Returns the
/// function that stops it; call it in `dispose` before disposing [c].
VoidCallback taktWiederholen(AnimationController c, {bool hinUndHer = false}) {
  final periode = c.duration!.inMicroseconds;
  void schritt() {
    final p = hinUndHer ? 2 * periode : periode;
    var x = (Takt.instance.zeit.inMicroseconds % p) / periode;
    if (x > 1) x = 2 - x;
    c.value = x;
  }

  schritt();
  Takt.instance.addListener(schritt);
  return () => Takt.instance.removeListener(schritt);
}

final _aus = <AnimationController, VoidCallback>{};

/// `repeat` on the slow [Takt]; pair with [TaktController.taktDispose].
extension TaktController on AnimationController {
  void taktRepeat({bool reverse = false}) {
    _aus.remove(this)?.call();
    _aus[this] = taktWiederholen(this, hinUndHer: reverse);
  }

  /// Stops a [taktRepeat] (also safe without one).
  void taktStop() => _aus.remove(this)?.call();

  /// Stops the slow motion and disposes the controller.
  void taktDispose() {
    taktStop();
    dispose();
  }
}

/// For pictures driven by their own [Ticker]: smooth frames only while
/// something moves fast (opening, sparks, dragging, a wave), otherwise the
/// slow [Takt]. The time passed to [taktTick] runs on without jumps.
mixin TaktTickerMixin<T extends StatefulWidget> on State<T>, TickerProvider {
  Ticker? _schnell;
  final _laeuft = Stopwatch();
  bool _amTakt = false;

  /// Called with the time since [taktStarten], fast or slow.
  void taktTick(Duration seit);

  /// True while the picture needs smooth frames.
  bool get brauchtSchnell;

  void taktStarten() {
    _laeuft.start();
    _schnell ??= createTicker((_) => _schritt());
    taktSchnell();
  }

  /// Back to smooth frames, e.g. when sparks start or a finger drags.
  void taktSchnell() {
    if (!_laeuft.isRunning) return;
    if (_amTakt) {
      Takt.instance.removeListener(_schritt);
      _amTakt = false;
    }
    if (!(_schnell?.isActive ?? true)) _schnell!.start();
  }

  void _schritt() {
    taktTick(_laeuft.elapsed);
    if (!_amTakt && !brauchtSchnell) {
      _schnell?.stop();
      Takt.instance.addListener(_schritt);
      _amTakt = true;
    }
  }

  @override
  void dispose() {
    if (_amTakt) Takt.instance.removeListener(_schritt);
    _schnell?.dispose();
    super.dispose();
  }
}
