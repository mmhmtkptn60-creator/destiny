import 'dart:math';
import 'package:flutter/material.dart';
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/ornaments.dart';

/// Gold glow gathering sparkles, shown while the answer is prepared.
/// One cycle lasts 1.8 s; it repeats if the answer takes longer.
class SparkleAnimation extends StatefulWidget {
  final double size;

  const SparkleAnimation({super.key, this.size = 240});

  @override
  State<SparkleAnimation> createState() => _SparkleAnimationState();
}

class _SparkleAnimationState extends State<SparkleAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _SparklePainter(_controller),
      ),
    );
  }
}

class _Sparkle {
  final double angle, distance, size, offset;
  const _Sparkle(this.angle, this.distance, this.size, this.offset);
}

class _SparklePainter extends CustomPainter {
  final Animation<double> animation;

  _SparklePainter(this.animation) : super(repaint: animation);

  static final List<_Sparkle> _sparkles = () {
    final rng = Random(7);
    return List.generate(
      22,
      (i) => _Sparkle(
        i * 2 * pi / 22 + rng.nextDouble() * 0.3,
        0.55 + rng.nextDouble() * 0.45,
        2.5 + rng.nextDouble() * 4.5,
        rng.nextDouble(),
      ),
    );
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final pulse = 0.5 + 0.5 * sin(t * 2 * pi);

    // Breathing glow
    final glow = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(colors: [
          AppColors.gold.withValues(alpha: 0.16 + 0.12 * pulse),
          AppColors.gold.withValues(alpha: 0),
        ]).createShader(glow),
    );

    // Sparkles drawn in towards the centre, each on its own phase
    final paint = Paint();
    for (final s in _sparkles) {
      final p = (t + s.offset) % 1;
      final distance = radius * s.distance * (1 - Curves.easeIn.transform(p) * 0.85);
      final angle = s.angle + p * 0.9;
      paint.color = Color.lerp(AppColors.goldLight, AppColors.gold, p)!
          .withValues(alpha: sin(p * pi));
      canvas.drawPath(
        sparklePath(
          center + Offset(cos(angle), sin(angle)) * distance,
          s.size * (1 - p * 0.4),
        ),
        paint,
      );
    }

    // Central star
    paint.color = AppColors.gold;
    canvas.drawPath(sparklePath(center, 20 + 5 * pulse), paint);
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.animation != animation;
}
