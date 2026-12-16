import 'package:flutter/material.dart';
import 'package:destiny/theme/app_theme.dart';

/// Thin gold rule with a small four-pointed star in the middle.
class GoldDivider extends StatelessWidget {
  final double width;

  const GoldDivider({super.key, this.width = 160});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size(width, 12), painter: const _DividerPainter());
  }
}

class _DividerPainter extends CustomPainter {
  const _DividerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    const gap = 12.0;

    void line(double from, double to) {
      final rect = Rect.fromLTRB(
          from < to ? from : to, center.dy, from < to ? to : from, center.dy + 1);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: from < to ? Alignment.centerLeft : Alignment.centerRight,
            end: from < to ? Alignment.centerRight : Alignment.centerLeft,
            colors: [
              AppColors.gold.withValues(alpha: 0),
              AppColors.gold.withValues(alpha: 0.7),
            ],
          ).createShader(rect),
      );
    }

    line(0, center.dx - gap);
    line(size.width, center.dx + gap);
    canvas.drawPath(
        sparklePath(center + const Offset(0, 0.5), 6), Paint()..color = AppColors.gold);
  }

  @override
  bool shouldRepaint(_DividerPainter old) => false;
}

/// Four-pointed star, the same shape as in the Destiny logo.
Path sparklePath(Offset c, double r) {
  final path = Path()..moveTo(c.dx, c.dy - r);
  for (final p in [Offset(r, 0), Offset(0, r), Offset(-r, 0), Offset(0, -r)]) {
    path.quadraticBezierTo(c.dx, c.dy, c.dx + p.dx, c.dy + p.dy);
  }
  return path..close();
}

/// Fine inner gold frame with curled-in corners, drawn over a card.
class OrnateFramePainter extends CustomPainter {
  final double inset;

  const OrnateFramePainter({this.inset = 10});

  @override
  void paint(Canvas canvas, Size size) {
    const notch = 14.0;
    final r = (Offset.zero & size).deflate(inset);
    const corner = Radius.circular(notch);

    final frame = Path()
      ..moveTo(r.left + notch, r.top)
      ..lineTo(r.right - notch, r.top)
      ..arcToPoint(Offset(r.right, r.top + notch), radius: corner, clockwise: false)
      ..lineTo(r.right, r.bottom - notch)
      ..arcToPoint(Offset(r.right - notch, r.bottom), radius: corner, clockwise: false)
      ..lineTo(r.left + notch, r.bottom)
      ..arcToPoint(Offset(r.left, r.bottom - notch), radius: corner, clockwise: false)
      ..lineTo(r.left, r.top + notch)
      ..arcToPoint(Offset(r.left + notch, r.top), radius: corner, clockwise: false);

    canvas.drawPath(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = AppColors.gold.withValues(alpha: 0.5),
    );

    final star = Paint()..color = AppColors.gold.withValues(alpha: 0.85);
    for (final c in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
      final toCenter = Offset(
        c.dx < size.width / 2 ? 3 : -3,
        c.dy < size.height / 2 ? 3 : -3,
      );
      canvas.drawPath(sparklePath(c + toCenter, 4), star);
    }
  }

  @override
  bool shouldRepaint(OrnateFramePainter old) => old.inset != inset;
}
