import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:destiny/theme/app_theme.dart';

/// Scaffold used by every screen: gradient + drifting stars behind the body.
class AppScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;

  const AppScaffold({super.key, this.appBar, required this.body});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CosmicBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: appBar,
          body: body,
        ),
      ),
    );
  }
}

/// Background gradient with small, slowly drifting stars.
///
/// Cheap by design: the stars repaint in their own layer at ~20 fps (not on
/// every display frame) without rebuilding any widget, and the timer stops
/// when the route is covered, the app is in the background, or the user has
/// turned animations off.
class CosmicBackground extends StatefulWidget {
  final Widget child;

  const CosmicBackground({super.key, required this.child});

  @override
  State<CosmicBackground> createState() => _CosmicBackgroundState();
}

class _CosmicBackgroundState extends State<CosmicBackground> {
  static const Duration _frame = Duration(milliseconds: 50);

  /// Shared clock, so the stars do not jump when the screen changes.
  static final Stopwatch _clock = Stopwatch()..start();

  final ValueNotifier<double> _seconds = ValueNotifier(_now());
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  bool _animate = true;
  bool _appVisible = true;

  static double _now() => _clock.elapsedMilliseconds / 1000;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: () => _setAppVisible(true),
      onHide: () => _setAppVisible(false),
    );
  }

  void _setAppVisible(bool visible) {
    _appVisible = visible;
    _updateTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate = TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    _updateTimer();
  }

  void _updateTimer() {
    if (_animate && _appVisible) {
      _timer ??= Timer.periodic(_frame, (_) => _seconds.value = _now());
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppGradients.background),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: StarFieldPainter(seconds: _seconds)),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _Star {
  final double x, y, radius, alpha, speed, phase;
  final bool isGold;

  const _Star(this.x, this.y, this.radius, this.alpha, this.speed, this.phase,
      this.isGold);
}

/// Paints the star field at a point in time. Also used, frozen, by the
/// share card.
class StarFieldPainter extends CustomPainter {
  final ValueNotifier<double> seconds;

  StarFieldPainter({required this.seconds}) : super(repaint: seconds);

  // Fixed seed: the same sky on every screen and every share card.
  static final List<_Star> _stars = () {
    final rng = Random(42);
    return List.generate(48, (i) {
      return _Star(
        rng.nextDouble(),
        rng.nextDouble(),
        0.5 + rng.nextDouble() * 1.1,
        0.12 + rng.nextDouble() * 0.38,
        1.5 + rng.nextDouble() * 3.5, // logical px per second
        rng.nextDouble() * 2 * pi,
        i % 6 == 0,
      );
    });
  }();

  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final t = seconds.value;
    for (final star in _stars) {
      final y = (star.y * size.height - t * star.speed) % size.height;
      final x = star.x * size.width + sin(t * 0.12 + star.phase) * 6;
      final twinkle = 0.7 + 0.3 * sin(t * 0.8 + star.phase);
      _paint.color = (star.isGold ? AppColors.gold : AppColors.textPrimary)
          .withValues(alpha: star.alpha * twinkle);
      canvas.drawCircle(Offset(x, y), star.radius, _paint);
    }
  }

  @override
  bool shouldRepaint(StarFieldPainter old) => old.seconds != seconds;
}
