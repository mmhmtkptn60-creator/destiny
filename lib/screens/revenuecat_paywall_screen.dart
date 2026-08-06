import 'package:flutter/material.dart';
import 'package:purchases_ui_flutter/purchases_ui_flutter.dart';
import 'package:destiny/screens/loading_screen.dart';
import 'package:destiny/screens/paywall_screen.dart';
import 'package:destiny/screens/premium_activation_screen.dart';
import 'package:destiny/services/analytics_service.dart';
import 'package:destiny/models/answer_category.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RevenueCatPaywallScreen extends StatefulWidget {
  final String question;
  final bool showContinueFree;
  final AnswerCategory? category;

  const RevenueCatPaywallScreen({
    super.key,
    required this.question,
    this.showContinueFree = false,
    this.category,
  });

  @override
  State<RevenueCatPaywallScreen> createState() => _RevenueCatPaywallScreenState();
}

class _RevenueCatPaywallScreenState extends State<RevenueCatPaywallScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _showPaywall();
  }

  Future<void> _showPaywall() async {
    setState(() => _isLoading = true);

    AnalyticsService().logPaywallShown();

    try {
      // RevenueCat'in hazır paywall UI'ını göster
      // offering: null = default offering'i kullan
      final result = await RevenueCatUI.presentPaywall(
        displayCloseButton: true, // Kapat butonu göster
      );

      debugPrint('🎨 Paywall sonucu: $result');

      if (result == PaywallResult.purchased) {
        // Satın alma başarılı - SharedPreferences'a kaydet
        debugPrint('✅ Satın alma başarılı - Premium durumu kaydediliyor');
        AnalyticsService().logPurchaseCompleted();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_premium', true);
        await prefs.setInt('premium_timestamp', DateTime.now().millisecondsSinceEpoch);

        // Premium aktivasyon ekranına git
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const PremiumActivationScreen(),
            ),
          );
        }
      } else if (result == PaywallResult.restored) {
        // Geri yükleme yapıldı - SharedPreferences'a kaydet
        debugPrint('✅ Satın alma geri yüklendi - Premium durumu kaydediliyor');
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_premium', true);
        await prefs.setInt('premium_timestamp', DateTime.now().millisecondsSinceEpoch);
        
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const PremiumActivationScreen(),
            ),
          );
        }
      } else if (result == PaywallResult.cancelled) {
        // Kullanıcı iptal etti
        debugPrint('ℹ️ Kullanıcı paywall\'u kapattı');
        if (mounted) {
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
        }
      } else {
        // Diğer durumlar (error vb.)
        debugPrint('⚠️ Paywall beklenmeyen sonuç: $result');
        if (mounted) {
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      debugPrint('❌ Paywall gösterme hatası: $e');
      if (mounted) {
        // RevenueCat UI yüklenemezse custom paywall'a geç
        debugPrint('ℹ️ Custom paywall\'a geçiliyor...');
        _showFallbackUI();
      }
    }
    
    setState(() => _isLoading = false);
  }

  void _showFallbackUI() {
    // RevenueCat UI çalışmazsa kendi custom paywall'umuzu göster
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => PaywallScreen(
          question: widget.question,
          showContinueFree: widget.showContinueFree,
          category: widget.category,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: Color(0xFFFFD700),
                  ),
                  SizedBox(height: 20),
                  Text(
                    'Loading premium info...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

