import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:destiny/screens/ask_screen.dart';
import 'package:destiny/screens/revenuecat_paywall_screen.dart';
import 'package:destiny/models/question_model.dart';
import 'package:destiny/models/answer_category.dart';
import 'package:destiny/services/history_service.dart';
import 'package:destiny/services/share_service.dart';
import 'package:destiny/services/notification_service.dart';
import 'package:destiny/widgets/answer_card.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/cosmic_background.dart';

class AnswerScreen extends StatefulWidget {
  final String question;
  final String answer;
  final AnswerCategory? category;

  const AnswerScreen({
    super.key,
    required this.question,
    required this.answer,
    this.category,
  });

  @override
  State<AnswerScreen> createState() => _AnswerScreenState();
}

class _AnswerScreenState extends State<AnswerScreen> with SingleTickerProviderStateMixin {
  bool _isPremium = false;
  bool _isSharing = false;

  // Reveal: the answer fades and slides in first, the rest follows.
  late final AnimationController _revealController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final Animation<double> _answerReveal = CurvedAnimation(
    parent: _revealController,
    curve: const Interval(0.1, 0.8, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _previewReveal = CurvedAnimation(
    parent: _revealController,
    curve: const Interval(0.6, 1, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    _revealController.forward();
    HapticFeedback.lightImpact();

    _loadPremiumStatus();
    _saveAnswer();
    _askNotificationPermissionOnce();
  }

  /// Notification permission is requested once, after the user has read
  /// their first answer (the reveal animation needs a few seconds).
  Future<void> _askNotificationPermissionOnce() async {
    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    await NotificationService().requestPermissionAfterFirstAnswer();
  }

  @override
  void dispose() {
    _revealController.dispose();
    super.dispose();
  }

  Future<void> _loadPremiumStatus() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isPremium = prefs.getBool('is_premium') ?? false;
    });
  }

  Future<void> _shareAnswer() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    await ShareService.shareAnswer(
      context: context,
      answer: widget.answer,
      question: widget.question,
      category: widget.category,
    );
    if (mounted) setState(() => _isSharing = false);
  }

  Future<void> _saveAnswer() async {
    // Save to history
    await HistoryService.addQuestion(
      Question(
        question: widget.question,
        answer: widget.answer,
        timestamp: DateTime.now(),
        category: widget.category,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Üst bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: AppColors.gold,
                      size: 20,
                    ),
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (context) => const AskScreen()),
                      );
                    },
                  ),
                  Flexible(
                    child: _isPremium
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.gold.withValues(alpha: 0.4),
                                blurRadius: 10,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.workspace_premium,
                                color: AppColors.onGold,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Premium Oracle',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.bodySmall.bold.onGold,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_outline,
                                color: AppColors.gold,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Destiny\'s Answer',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.bodySmall.semiBold.gold,
                                ),
                              ),
                            ],
                          ),
                        ),
                  ),
                ],
              ),
            ),
            // Soru ve cevap bölümü
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  // Extra bottom space so the last card never sits flush
                  // against the fixed Share / Ask Another Question bar.
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Soru bölümü
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: AppDecorations.card,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your Question',
                              style: AppText.bodySmall.medium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              widget.question,
                              style: AppText.title,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 30),
                      FadeSlideIn(
                        animation: _answerReveal,
                        child: AnswerCard(
                          title: _isPremium
                              ? 'Destiny Speaks'
                              : 'The Universe Says',
                          answer: widget.answer,
                        ),
                      ),
                      if (!_isPremium) ...[
                        const SizedBox(height: 20),
                        FadeTransition(
                          opacity: _previewReveal,
                          child: _buildLockedAiPreview(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            // Alt butonlar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Row(
                children: [
                  // Share button
                  _buildShareButton(),
                  const SizedBox(width: 12),
                  // Ask Another Question button
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (context) => const AskScreen()),
                        );
                      },
                      child: Text(
                        'Ask Another Question',
                        style: AppText.body.bold.onGold,
                      ),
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

  Widget _buildShareButton() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: AppColors.cardBorder,
          width: 1,
        ),
      ),
      child: IconButton(
        icon: _isSharing
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: AppColors.textPrimary,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.share_outlined, color: AppColors.textPrimary, size: 22),
        onPressed: _isSharing ? null : _shareAnswer,
        tooltip: 'Share Reading',
        padding: const EdgeInsets.all(12),
      ),
    );
  }

  void _openAiUnlockPaywall() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => RevenueCatPaywallScreen(
          question: widget.question,
          showContinueFree: false,
          category: widget.category,
          placement: PaywallPlacement.answerUnlock,
        ),
      ),
    );
  }

  // Free kullanıcılar için bulanık AI yorumu önizlemesi.
  // The text under the blur is a decorative placeholder: no AI call is made
  // for free users, so the preview costs nothing.
  //
  // The card's height comes from the lock, caption and button (the only
  // non-positioned child), not from the placeholder text. Otherwise, on small
  // screens or with large system fonts, the card grew taller than the visible
  // area and its centred button ended up off screen.
  Widget _buildLockedAiPreview() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Stack(
        children: [
          // Placeholder reading, cut off at the card edge.
          Positioned.fill(
            child: DecoratedBox(
              decoration: AppDecorations.card,
              child: OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.all(25),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '🔮 AI Interpretation',
                        style: AppText.body.bold.gold,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'The path you are asking about is already turning toward you. '
                        'What you have been carrying quietly will soon find its answer, '
                        'and the choice in front of you asks for courage more than certainty. '
                        'Listen closely to what returns to your mind tonight.',
                        style: AppText.title.copyWith(height: 1.6, fontWeight: FontWeight.w400),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 7, sigmaY: 7),
              child: const DecoratedBox(
                decoration: BoxDecoration(color: AppColors.veil),
              ),
            ),
          ),
          // Sizes the card.
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      shape: BoxShape.circle,
                      boxShadow: AppDecorations.goldGlow(),
                    ),
                    child: const Icon(
                      Icons.lock_outline_rounded,
                      color: AppColors.onGold,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'An AI reading written for your exact question',
                    textAlign: TextAlign.center,
                    style: AppText.bodySmall.semiBold.primary,
                  ),
                  const SizedBox(height: 14),
                  // Shrinks on narrow screens / large system fonts.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: GestureDetector(
                      onTap: _openAiUnlockPaywall,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold,
                          borderRadius: BorderRadius.circular(AppRadius.button),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.auto_awesome, color: AppColors.onGold, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'Unlock AI interpretation',
                              style: AppText.body.heavy.onGold,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
