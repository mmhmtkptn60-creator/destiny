import 'package:flutter/material.dart';
import 'package:destiny/screens/ask_screen.dart';
import 'package:destiny/services/revenue_cat_service.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'dart:async';
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/cosmic_background.dart';

class PremiumActivationScreen extends StatefulWidget {
  const PremiumActivationScreen({super.key});

  @override
  State<PremiumActivationScreen> createState() => _PremiumActivationScreenState();
}

class _PremiumActivationScreenState extends State<PremiumActivationScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _rotateAnimation;

  @override
  void initState() {
    super.initState();
    
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.elasticOut),
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 0.8, curve: Curves.easeIn),
      ),
    );

    _rotateAnimation = Tween<double>(begin: 0.0, end: 2.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    _controller.forward();

    // 3 saniye sonra ana sayfaya dön
    Timer(const Duration(seconds: 3), () async {
      if (mounted) {
        // Premium durumunu birkaç kez kontrol et (RevenueCat bazen geç güncellenir)
        debugPrint('🔄 Premium durumu kontrol ediliyor...');
        
        CustomerInfo? customerInfo;
        bool isPremium = false;
        
        // Maksimum 5 deneme, her biri 500ms arayla
        for (int i = 0; i < 5; i++) {
          customerInfo = await RevenueCatService().getCustomerInfo();
          isPremium = customerInfo?.entitlements.all['premium_access']?.isActive ?? false;
          
          debugPrint('🔍 Deneme ${i + 1}/5 - Premium: $isPremium');
          
          if (isPremium) {
            debugPrint('✅ Premium durumu doğrulandı!');
            break;
          }
          
          // Premium değilse biraz bekle ve tekrar dene
          if (i < 4) {
            await Future.delayed(const Duration(milliseconds: 500));
          }
        }
        
        if (!isPremium) {
          debugPrint('⚠️ Premium durumu henüz güncellenmedi, ama devam ediyoruz...');
        }
        
        // Yeni bir AskScreen instance'ı oluştur
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (context) => AskScreen(key: UniqueKey()),
            ),
            (route) => false,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.0,
            colors: [
              AppColors.gold.withValues(alpha: 0.2),
              AppColors.gold.withValues(alpha: 0),
            ],
            stops: const [0.0, 0.5],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Premium icon animasyonu
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _scaleAnimation.value,
                      child: Transform.rotate(
                        angle: _rotateAnimation.value * 3.14159,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.gold.withValues(alpha: 0.5),
                                blurRadius: 40,
                                spreadRadius: 10,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.workspace_premium,
                            color: AppColors.onGold,
                            size: 60,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                
                const SizedBox(height: 40),
                
                // Başarı mesajı
                AnimatedBuilder(
                  animation: _fadeAnimation,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _fadeAnimation.value,
                      child: Column(
                        children: [
                          // Başlık
                          ShaderMask(
                            shaderCallback: AppGradients.goldText.createShader,
                            child: const Text(
                              'Welcome to Premium!',
                              style: AppText.hero,
                              textAlign: TextAlign.center,
                            ),
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // Alt başlık
                          Text(
                            'Your premium features are now active',
                            style: AppText.body.muted,
                            textAlign: TextAlign.center,
                          ),
                          
                          const SizedBox(height: 40),
                          
                          // Özellikler
                          _buildFeatureRow(Icons.all_inclusive, 'Unlimited AI Answers'),
                          const SizedBox(height: 12),
                          _buildFeatureRow(Icons.psychology, 'Personalized Guidance'),
                          const SizedBox(height: 12),
                          _buildFeatureRow(Icons.translate, 'Readings in Your Language'),
                          
                          const SizedBox(height: 40),
                          
                          // Loading indicator
                          const SizedBox(
                            width: 40,
                            height: 40,
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.gold,
                              ),
                              strokeWidth: 3,
                            ),
                          ),
                          
                          const SizedBox(height: 16),
                          
                          const Text(
                            'Setting up your premium experience...',
                            style: AppText.bodySmall,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureRow(IconData icon, String text) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.gold.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: AppColors.gold,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          text,
          style: AppText.body.medium,
        ),
      ],
    );
  }
}

