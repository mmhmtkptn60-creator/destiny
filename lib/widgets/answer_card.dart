import 'package:flutter/material.dart';
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/ornaments.dart';

/// The oracle's answer, centred in a serif face inside a gold-trimmed card.
class AnswerCard extends StatelessWidget {
  final String title;
  final String answer;

  const AnswerCard({super.key, required this.title, required this.answer});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: AppDecorations.card.copyWith(
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.08),
            blurRadius: 30,
            spreadRadius: 2,
          ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: const OrnateFramePainter(),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 36),
          child: Column(
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppText.bodySmall.semiBold.gold.copyWith(letterSpacing: 1),
              ),
              const SizedBox(height: 16),
              const GoldDivider(),
              const SizedBox(height: 22),
              Text(answer, textAlign: TextAlign.center, style: AppText.answer),
              const SizedBox(height: 22),
              const GoldDivider(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fades its child in while it slides up slightly.
class FadeSlideIn extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;

  const FadeSlideIn({super.key, required this.animation, required this.child});

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 24 * (1 - animation.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }
}
