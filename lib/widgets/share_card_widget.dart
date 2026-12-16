import 'package:flutter/material.dart';
import 'package:destiny/models/answer_category.dart';
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/cosmic_background.dart';
import 'package:destiny/widgets/ornaments.dart';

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

  static const double _size = 540;
  static const double _padding = 52;

  // Frozen star field: every card shows the same sky.
  static final ValueNotifier<double> _stillSky = ValueNotifier(0);

  double get _answerFontSize {
    if (answer.length < 80) return 32;
    if (answer.length < 150) return 27;
    if (answer.length < 230) return 23;
    return 19;
  }

  bool get _hasQuestion => question != null && question!.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _size,
      height: _size,
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppGradients.background),
        child: CustomPaint(
          painter: StarFieldPainter(seconds: _stillSky),
          foregroundPainter: const OrnateFramePainter(inset: 18),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: _padding,
              vertical: 42,
            ),
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 14),
                const GoldDivider(width: 260),
                if (_hasQuestion) ...[
                  const SizedBox(height: 18),
                  _buildQuestion(),
                ],
                const SizedBox(height: 18),
                Expanded(child: _buildAnswer()),
                const SizedBox(height: 18),
                if (category != null) ...[
                  _buildCategoryBadge(category!),
                  const SizedBox(height: 14),
                ],
                const GoldDivider(width: 260),
                const SizedBox(height: 12),
                Text(
                  'Shared from Destiny',
                  style: AppText.label.copyWith(letterSpacing: 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: AppGradients.goldText.createShader,
          child: Text(
            'D E S T I N Y',
            style: AppText.screenTitle.heavy.primary.copyWith(letterSpacing: 5),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'O R A C L E   R E A D I N G',
          style: AppText.label.copyWith(fontSize: 9, letterSpacing: 4),
        ),
      ],
    );
  }

  Widget _buildQuestion() {
    return Text(
      '“${question!.trim()}”',
      style: AppText.body.muted.copyWith(
        fontStyle: FontStyle.italic,
        height: 1.4,
      ),
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildAnswer() {
    // Long answers shrink to fit instead of overflowing the fixed-size card.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: _size - _padding * 2,
        child: Text(
          answer,
          style: AppText.answer.copyWith(fontSize: _answerFontSize),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildCategoryBadge(AnswerCategory cat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: cat.accentColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cat.accentColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(cat.emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 6),
          Text(
            cat.label.toUpperCase(),
            style: AppText.label.bold.copyWith(
              color: cat.accentColor,
              letterSpacing: 1.8,
            ),
          ),
        ],
      ),
    );
  }
}
