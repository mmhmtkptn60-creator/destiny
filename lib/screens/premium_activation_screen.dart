import 'package:flutter/material.dart';
import 'package:destiny/screens/ask_screen.dart';
import 'package:destiny/services/revenue_cat_service.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'dart:async';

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
    return Scaffold(
      backgroundColor: Colors.black,
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.0,
            colors: [
              const Color(0xFFFFD700).withOpacity(0.2),
              Colors.black,
              Colors.black,
            ],
            stops: const [0.0, 0.5, 1.0],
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
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFFD700).withOpacity(0.5),
                                blurRadius: 40,
                                spreadRadius: 10,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.workspace_premium,
                            color: Colors.black,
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
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                            ).createShader(bounds),
                            child: const Text(
                              'Welcome to Premium!',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // Alt başlık
                          Text(
                            'Your premium features are now active',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          
                          const SizedBox(height: 40),
                          
                          // Özellikler
                          _buildFeatureRow(Icons.all_inclusive, 'Unlimited AI Answers'),
                          const SizedBox(height: 12),
                          _buildFeatureRow(Icons.psychology, 'Personalized Guidance'),
                          const SizedBox(height: 12),
                          _buildFeatureRow(Icons.bolt, 'Priority Support'),
                          
                          const SizedBox(height: 40),
                          
                          // Loading indicator
                          SizedBox(
                            width: 40,
                            height: 40,
                            child: CircularProgressIndicator(
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFFFD700),
                              ),
                              strokeWidth: 3,
                            ),
                          ),
                          
                          const SizedBox(height: 16),
                          
                          Text(
                            'Setting up your premium experience...',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 14,
                            ),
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
            color: const Color(0xFFFFD700).withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: const Color(0xFFFFD700),
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

