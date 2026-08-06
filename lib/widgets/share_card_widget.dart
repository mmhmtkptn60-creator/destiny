import 'dart:math';
import 'package:flutter/material.dart';
import 'package:destiny/models/answer_category.dart';

/// Renders a 540×540 logical branded card.
/// When captured with pixelRatio 2.0 it produces a 1080×1080 PNG.
class ShareCardWidget extends StatelessWidget {
  final String answer;
  final String? question;
  final AnswerCategory? category;

  const ShareCardWidget({
    super.key,
    required this.answer,
    this.question,
    this.category,
  });

  double get _answerFontSize {
    if (answer.length < 80) return 24;
    if (answer.length < 150) return 20;
    return 17;
  }

  bool get _hasQuestion => question != null && question!.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 540,
      height: 540,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0B0C20),
              Color(0xFF1A1B3A),
              Color(0xFF0B0C20),
            ],
            stops: [0.0, 0.5, 1.0],
          ),
          border: Border.all(
            color: Color(0xFFFFD700).withValues(alpha: 0.22),
            width: 1.5,
          ),
        ),
        child: Stack(
          children: [
            // ── Star field background ──────────────────────────────────────
            CustomPaint(
              size: const Size(540, 540),
              painter: _StarFieldPainter(),
            ),
            // ── Subtle centre glow ─────────────────────────────────────────
            Center(
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFFFD700).withValues(alpha: 0.035),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // ── Corner accents ─────────────────────────────────────────────
            ..._buildCorners(),
            // ── Main content ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 38),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 18),
                  _buildGoldDivider(),
                  const SizedBox(height: 22),
                  if (_hasQuestion) ...[
                    _buildQuestion(),
                    const SizedBox(height: 18),
                  ],
                  const Text('🔮', style: TextStyle(fontSize: 30)),
                  const SizedBox(height: 14),
                  Expanded(child: _buildAnswer()),
                  const SizedBox(height: 14),
                  if (category != null) ...[
                    _buildCategoryBadge(),
                    const SizedBox(height: 16),
                  ],
                  _buildGoldDivider(),
                  const SizedBox(height: 14),
                  _buildFooter(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Color(0xFFFFE066), Color(0xFFFFD700), Color(0xFFFFA500)],
          ).createShader(bounds),
          child: const Text(
            '✨  D E S T I N Y',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              letterSpacing: 5,
              fontFamily: 'Nunito',
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'O R A C L E   R E A D I N G',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.3),
            fontSize: 9,
            letterSpacing: 4,
            fontWeight: FontWeight.w600,
            fontFamily: 'Nunito',
          ),
        ),
      ],
    );
  }

  Widget _buildGoldDivider() {
    return Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            const Color(0xFFFFD700).withValues(alpha: 0.55),
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  Widget _buildQuestion() {
    return Column(
      children: [
        Text(
          'Y O U R   Q U E S T I O N',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.3),
            fontSize: 8,
            letterSpacing: 3,
            fontWeight: FontWeight.w700,
            fontFamily: 'Nunito',
          ),
        ),
        const SizedBox(height: 7),
        Text(
          '"${question!.trim()}"',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.65),
            fontSize: 14,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w500,
            height: 1.45,
            fontFamily: 'Nunito',
          ),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildAnswer() {
    return Center(
      child: Text(
        answer,
        style: TextStyle(
          color: Colors.white,
          fontSize: _answerFontSize,
          fontWeight: FontWeight.w600,
          height: 1.65,
          letterSpacing: 0.3,
          fontFamily: 'Nunito',
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildCategoryBadge() {
    final cat = category!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: cat.accentColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: cat.accentColor.withValues(alpha: 0.38),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(cat.emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 6),
          Text(
            cat.label.toUpperCase(),
            style: TextStyle(
              color: cat.accentColor,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.8,
              fontFamily: 'Nunito',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: const Color(0xFFFFD700).withValues(alpha: 0.5),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Shared from Destiny',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.38),
            fontSize: 11,
            letterSpacing: 2,
            fontWeight: FontWeight.w500,
            fontFamily: 'Nunito',
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: const Color(0xFFFFD700).withValues(alpha: 0.5),
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildCorners() {
    const double size = 18;
    const double inset = 16;
    const color = Color(0xFFFFD700);
    const opacity = 0.35;

    Widget corner(double top, double left, double rotationDeg) {
      return Positioned(
        top: top,
        left: left,
        child: Transform.rotate(
          angle: rotationDeg * 3.14159 / 180,
          child: CustomPaint(
            size: const Size(size, size),
            painter: _CornerPainter(color: color.withValues(alpha: opacity)),
          ),
        ),
      );
    }

    return [
      corner(inset, inset, 0),       // top-left
      corner(inset, 540 - inset - size, 90),   // top-right
      corner(540 - inset - size, inset, 270),  // bottom-left
      corner(540 - inset - size, 540 - inset - size, 180), // bottom-right
    ];
  }
}

// ── Painters ───────────────────────────────────────────────────────────────────

class _StarFieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(42); // Fixed seed → identical render every time

    // Dim white stars
    for (int i = 0; i < 65; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final r = rng.nextDouble() * 1.1 + 0.3;
      final a = rng.nextDouble() * 0.45 + 0.08;
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = Colors.white.withValues(alpha: a),
      );
    }

    // Brighter gold accent stars
    for (int i = 0; i < 10; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      canvas.drawCircle(
        Offset(x, y),
        1.4,
        Paint()..color = const Color(0xFFFFD700).withValues(alpha: 0.28),
      );
    }
  }

  @override
  bool shouldRepaint(_StarFieldPainter old) => false;
}

class _CornerPainter extends CustomPainter {
  final Color color;
  const _CornerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final len = size.width;
    // Two lines forming an L-corner
    canvas.drawLine(Offset(0, 0), Offset(len, 0), paint);
    canvas.drawLine(Offset(0, 0), Offset(0, len), paint);
  }

  @override
  bool shouldRepaint(_CornerPainter old) => old.color != color;
}
