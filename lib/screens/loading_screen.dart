import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:destiny/screens/answer_screen.dart';
import 'package:destiny/screens/ask_screen.dart';
import 'package:destiny/screens/revenuecat_paywall_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:destiny/services/ai_service.dart';
import 'package:destiny/services/revenue_cat_service.dart';
import 'package:destiny/services/ad_service.dart';
import 'package:destiny/services/user_quota_service.dart';
import 'package:destiny/services/analytics_service.dart';
import 'package:destiny/services/answer_pool_service.dart';
import 'package:destiny/models/answer_category.dart';
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/cosmic_background.dart';
import 'package:destiny/widgets/fade_route.dart';
import 'package:destiny/widgets/sparkle_animation.dart';

class LoadingScreen extends StatefulWidget {
  final String question;
  final AnswerCategory? category;
  // Paywall'dan "ücretsiz devam et" ile gelindiğinde kota tekrar düşürülmez
  final bool alreadyProcessed;

  const LoadingScreen({
    super.key,
    required this.question,
    this.category,
    this.alreadyProcessed = false,
  });

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  final UserQuotaService _quotaService = UserQuotaService();

  @override
  void initState() {
    super.initState();
    _startLoadingProcess();
  }

  Duration _getTimeUntilMidnight() {
    return _quotaService.getTimeUntilMidnight();
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _startLoadingProcess() async {
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    // Paywall'dan "ücretsiz devam et" ile gelindiyse kota/sayaç mantığını atla
    if (widget.alreadyProcessed) {
      final answer = await AnswerPoolService().getAnswer(category: widget.category);
      if (!mounted) return;
      AnalyticsService().logAnswerReceived(isPremium: false);
      Navigator.of(context).pushReplacement(
        FadeRoute(
          builder: (context) => AnswerScreen(
            question: widget.question,
            answer: answer,
            category: widget.category,
          ),
        ),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final cachedPremium = prefs.getBool('is_premium') ?? false;
    await RevenueCatService().getCustomerInfo();
    final isPremiumFromRC = await RevenueCatService().isPremiumUser();
    final isPremium = cachedPremium || isPremiumFromRC;
    await prefs.setBool('is_premium', isPremium);

    debugPrint('🎯 Loading Screen - Premium: $isPremium');

    if (!isPremium) {
      final canAsk = await _quotaService.canAskQuestion();
      final dailyCount = await _quotaService.getDailyQuestionCount();

      if (!canAsk) {
        debugPrint('⚠️ Günlük limit aşıldı ($dailyCount/${UserQuotaService.dailyQuestionLimit})');
        AnalyticsService().logDailyLimitReached(dailyCount: dailyCount);
        if (mounted) {
          _showLimitReachedDialog();
        }
        return;
      }

      await _quotaService.incrementQuestionCount();
      debugPrint('✅ Günlük soru sayısı: ${dailyCount + 1}/${UserQuotaService.dailyQuestionLimit}');
    }

    // No paywall before an answer: every question gets answered first.
    // The paywall only opens when the daily limit is reached, from the
    // "Unlock AI interpretation" button on the answer screen, or from the
    // Upgrade button.
    AnalyticsService().logQuestionAsked(
      isPremium: isPremium,
      category: widget.category,
      questionLength: widget.question.length,
      source: isPremium ? 'premium' : 'quota',
    );

    String answer;
    if (isPremium) {
      debugPrint('✨ Premium - AI yanıtı oluşturuluyor...');
      answer = await AIService().generateResponse(
        widget.question,
        category: widget.category,
      );
    } else {
      debugPrint('ℹ️ Free - Kişiselleştirilmiş yanıt gösteriliyor');
      answer = await AnswerPoolService().getAnswer(category: widget.category);
    }

    if (!mounted) return;
    AnalyticsService().logAnswerReceived(isPremium: isPremium);
    Navigator.of(context).pushReplacement(
      FadeRoute(
        builder: (context) => AnswerScreen(
          question: widget.question,
          answer: answer,
          category: widget.category,
        ),
      ),
    );
  }

  /// Reklam izlendikten SONRA (ödül kazanıldığında) cevabı göster
  Future<void> _processQuestionAfterAd() async {
    if (!mounted) return;
    AnalyticsService().logQuestionAsked(
      isPremium: false,
      category: widget.category,
      questionLength: widget.question.length,
      source: 'rewarded_ad',
    );
    final answer = await AnswerPoolService().getAnswer(category: widget.category);
    if (!mounted) return;
    AnalyticsService().logAnswerReceived(isPremium: false);
    Navigator.of(context).pushReplacement(
      FadeRoute(
        builder: (context) => AnswerScreen(
          question: widget.question,
          answer: answer,
          category: widget.category,
        ),
      ),
    );
  }

  void _showLimitReachedDialog() {
    Timer? countdownTimer;
    bool navigatedByButton = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            countdownTimer ??= Timer.periodic(const Duration(seconds: 1), (timer) {
              setModalState(() {});
            });

            final timeUntilMidnight = _getTimeUntilMidnight();
            final progress = 1 - (timeUntilMidnight.inSeconds / 86400);

            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.cardSolid, AppColors.backgroundTop],
                ),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.disabled,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.gold.withValues(alpha: 0.2),
                                  AppColors.gold.withValues(alpha: 0.1),
                                ],
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.3),
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.hourglass_empty_rounded,
                              color: AppColors.gold,
                              size: 50,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Daily Limit Reached',
                            style: AppText.screenTitle.heavy.primary,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'You\'ve used all your free questions for today.',
                            style: AppText.body.medium.muted,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          // Geri sayım kartı
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: AppDecorations.card,
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.access_time_rounded,
                                      color: AppColors.gold,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Questions reset in',
                                      style: AppText.bodySmall.medium,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _formatDuration(timeUntilMidnight),
                                  style: AppText.hero.heavy.gold.copyWith(letterSpacing: 4, fontFeatures: [const FontFeature.tabularFigures()], fontSize: 42),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _buildTimeLabel('Hours'),
                                    const SizedBox(width: 28),
                                    _buildTimeLabel('Minutes'),
                                    const SizedBox(width: 20),
                                    _buildTimeLabel('Seconds'),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    backgroundColor: AppColors.cardBorder,
                                    valueColor: const AlwaysStoppedAnimation<Color>(
                                        AppColors.gold),
                                    minHeight: 8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Premium avantajları kartı
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.gold.withValues(alpha: 0.15),
                                  AppColors.gold.withValues(alpha: 0.05),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.3),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.gold,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.workspace_premium,
                                        color: AppColors.onGold,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Go Premium',
                                          style: AppText.heading.gold,
                                        ),
                                        const Text(
                                          'Unlock all features',
                                          style: AppText.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                _buildBenefitRow(
                                    Icons.all_inclusive, 'Unlimited questions every day'),
                                const SizedBox(height: 12),
                                _buildBenefitRow(
                                    Icons.psychology, 'Deep AI-powered personal readings'),
                                const SizedBox(height: 12),
                                _buildBenefitRow(
                                    Icons.auto_awesome, 'Answers that know your name and sign'),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Reklam butonu
                          FutureBuilder<int>(
                            future: AdService().getRemainingAdCount(),
                            builder: (context, snapshot) {
                              final remaining = snapshot.data ?? 0;
                              final canWatch = remaining > 0;

                              return SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: canWatch
                                      ? () async {
                                          final adService = AdService();
                                          bool rewardEarned = false;
                                          final shown = await adService.showRewardedAd(
                                            onRewardEarned: () async {
                                              // Ödül kazanıldı → cevabı göster
                                              rewardEarned = true;
                                              debugPrint('🎁 Ödül kazanıldı, cevap hazırlanıyor');
                                              AnalyticsService().logRewardedAdWatched();
                                              navigatedByButton = true;
                                              countdownTimer?.cancel();
                                              Navigator.of(context).pop();
                                              await _processQuestionAfterAd();
                                            },
                                            onAdDismissed: () {
                                              // Reklam kapandı ama ödül kazanılmadıysa sadece kapat
                                              if (!rewardEarned) {
                                                debugPrint('ℹ️ Reklam kapatıldı, ödül kazanılmadı');
                                              }
                                            },
                                          );

                                          if (!shown) {
                                            if (mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(
                                                  content: Text('Ad not ready, please try again.'),
                                                  backgroundColor: AppColors.cardSolid,
                                                ),
                                              );
                                            }
                                          }
                                        }
                                      : null,
                                  style: ElevatedButton.styleFrom(backgroundColor: canWatch
                                        ? AppColors.success
                                        : AppColors.disabled),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.play_circle_fill,
                                        color: canWatch ? AppColors.textPrimary : AppColors.textSecondary,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        canWatch
                                            ? 'Watch Ad for +1 Question ($remaining left)'
                                            : 'No Ads Remaining Today',
                                        style: AppText.body.semiBold.copyWith(color: canWatch ? AppColors.textPrimary : AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          // Premium butonu
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                navigatedByButton = true;
                                countdownTimer?.cancel();
                                Navigator.of(context).pop();
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (context) => RevenueCatPaywallScreen(
                                      question: widget.question,
                                      showContinueFree: false,
                                      category: widget.category,
                                      placement: PaywallPlacement.dailyLimit,
                                    ),
                                  ),
                                );
                              },
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.star, color: AppColors.onGold, size: 22),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Unlock Premium',
                                    style: AppText.body.bold.onGold,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () {
                              navigatedByButton = true;
                              countdownTimer?.cancel();
                              Navigator.of(context).pop();
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (context) => const AskScreen(),
                                ),
                              );
                            },
                            child: Text(
                              'I\'ll wait until tomorrow',
                              style: AppText.body.medium.muted,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      countdownTimer?.cancel();
      if (mounted && !navigatedByButton) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const AskScreen()),
        );
      }
    });
  }

  Widget _buildBenefitRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: AppColors.gold, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: AppText.body.medium,
          ),
        ),
      ],
    );
  }

  Widget _buildTimeLabel(String label) {
    return Text(
      label,
      style: AppText.label.medium,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SharedPreferences>(
      future: SharedPreferences.getInstance(),
      builder: (context, snapshot) {
        final isPremium = snapshot.data?.getBool('is_premium') ?? false;
        return LoadingWidget(isPremium: isPremium);
      },
    );
  }
}

class LoadingWidget extends StatelessWidget {
  final bool isPremium;
  const LoadingWidget({super.key, this.isPremium = false});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Ask Destiny',
              style: AppText.hero.gold,
            ),
            const SizedBox(height: 32),
            const SparkleAnimation(),
            const SizedBox(height: 32),
            Text(
              isPremium ? 'AI is reading your destiny...' : 'Consulting the stars...',
              style: AppText.title.medium.gold,
            ),
          ],
        ),
      ),
    );
  }
}
