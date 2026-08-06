import 'package:flutter/material.dart';
import 'dart:math' show pi;

class AnimatedGlowingBorder extends StatefulWidget {
  final Widget child;

  const AnimatedGlowingBorder({
    super.key,
    required this.child,
  });

  @override
  State<AnimatedGlowingBorder> createState() => _AnimatedGlowingBorderState();
}

class _AnimatedGlowingBorderState extends State<AnimatedGlowingBorder>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Ana içerik
        widget.child,
        
        // Animasyonlu kenar efekti
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                painter: GlowingBorderPainter(
                  progress: _controller.value,
                  glowColor: const Color(0xFFFFD700),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class GlowingBorderPainter extends CustomPainter {
  final double progress;
  final Color glowColor;

  GlowingBorderPainter({
    required this.progress,
    required this.glowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = SweepGradient(
        colors: [
          glowColor.withOpacity(0),
          glowColor.withOpacity(0.5),
          glowColor.withOpacity(0.8),
          glowColor.withOpacity(0.5),
          glowColor.withOpacity(0),
        ],
        stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
        startAngle: 0,
        endAngle: 2 * pi,
        transform: GradientRotation(2 * pi * progress),
      ).createShader(rect);

    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        rect,
        const Radius.circular(15),
      ));

    // Glow efekti için
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 3;
    paint.maskFilter = const MaskFilter.blur(BlurStyle.outer, 5);
    
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(GlowingBorderPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}