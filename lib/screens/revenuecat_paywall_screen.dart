import 'package:flutter/material.dart';
import 'package:purchases_ui_flutter/purchases_ui_flutter.dart';
import 'package:destiny/screens/loading_screen.dart';
import 'package:destiny/screens/paywall_screen.dart';
import 'package:destiny/screens/premium_activation_screen.dart';
import 'package:destiny/services/analytics_service.dart';
import 'package:destiny/models/answer_category.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/cosmic_background.dart';

/// Where a paywall was opened from. Sent as the `placement` analytics param.
class PaywallPlacement {
  static const String dailyLimit = 'daily_limit';
  static const String answerUnlock = 'answer_unlock';
  static const String upgradeButton = 'upgrade_button';
  static const String questionDna = 'question_dna';
  static const String settings = 'settings';
}

class RevenueCatPaywallScreen extends StatefulWidget {
  final String question;
  final bool showContinueFree;
  final AnswerCategory? category;
  final String placement;

  const RevenueCatPaywallScreen({
    super.key,
    required this.question,
    this.showContinueFree = false,
    this.category,
    this.placement = PaywallPlacement.upgradeButton,
  });

  @override
  State<RevenueCatPaywallScreen> createState() => _RevenueCatPaywallScreenState();
}

class _RevenueCatPaywallScreenState extends State<RevenueCatPaywallScreen> {
  @override
  void initState() {
    super.initState();
    _showPaywall();
  }

  Future<void> _showPaywall() async {
    // Single source of `paywall_shown`: the fallback PaywallScreen does not
    // log it again when it replaces this screen.
    AnalyticsService().logPaywallShown(placement: widget.placement);

    PaywallResult result;
    try {
      // RevenueCat'in hazır paywall UI'ı (default offering)
      result = await RevenueCatUI.presentPaywall(displayCloseButton: true);
    } catch (e) {
      debugPrint('❌ Paywall gösterme hatası: $e');
      result = PaywallResult.error;
    }

    debugPrint('🎨 Paywall sonucu: $result');
    if (!mounted) return;

    switch (result) {
      case PaywallResult.purchased:
      case PaywallResult.restored:
        if (result == PaywallResult.purchased) {
          AnalyticsService().logPurchaseCompleted(placement: widget.placement);
        }
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_premium', true);
        await prefs.setInt(
            'premium_timestamp', DateTime.now().millisecondsSinceEpoch);
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const PremiumActivationScreen()),
        );
        break;

      case PaywallResult.cancelled:
        AnalyticsService().logPaywallDismissed(placement: widget.placement);
        if (widget.showContinueFree) {
          // alreadyProcessed: true → kota tekrar düşürülmez
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => LoadingScreen(
                question: widget.question,
                alreadyProcessed: true,
                category: widget.category,
              ),
            ),
          );
        } else {
          Navigator.of(context).pop();
        }
        break;

      case PaywallResult.error:
      case PaywallResult.notPresented:
        // RevenueCat UI could not be shown. Do not drop the user (and their
        // question): fall back to our own paywall, which keeps the question
        // and offers the same close / continue options.
        AnalyticsService().logPaywallError(
          placement: widget.placement,
          reason: result.name,
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => PaywallScreen(
              question: widget.question,
              showContinueFree: widget.showContinueFree,
              category: widget.category,
              placement: widget.placement,
            ),
          ),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Shown only while the native paywall is being presented.
    return const AppScaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColors.gold),
            SizedBox(height: 20),
            Text(
              'Loading premium info...',
              style: AppText.body,
            ),
          ],
        ),
      ),
    );
  }
}
