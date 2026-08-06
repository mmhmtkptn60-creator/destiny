import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:destiny/services/revenue_cat_service.dart';
import 'package:destiny/services/analytics_service.dart';
import 'package:destiny/screens/loading_screen.dart';
import 'package:destiny/screens/premium_activation_screen.dart';
import 'package:destiny/models/answer_category.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PaywallScreen extends StatefulWidget {
  final String question;
  final bool showContinueFree;
  final AnswerCategory? category;

  const PaywallScreen({
    super.key,
    required this.question,
    this.showContinueFree = false,
    this.category,
  });

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  final RevenueCatService _revenueCatService = RevenueCatService();
  
  String? _userName;
  Offerings? _offerings;
  Package? _selectedPackage;
  bool _isLoading = true;
  bool _isPurchasing = false;

  @override
  void initState() {
    super.initState();
    AnalyticsService().logPaywallShown();
    _loadUserName();
    _loadOfferings();
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = prefs.getString('user_name') ?? 'User';
    });
  }

  Future<void> _loadOfferings() async {
    setState(() => _isLoading = true);
    
    try {
      final offerings = await _revenueCatService.getOfferings();
      
      if (offerings != null && offerings.current != null) {
        final packages = offerings.current!.availablePackages;
        setState(() {
          _offerings = offerings;
          // İlk paketi varsayılan seçili yap
          _selectedPackage = packages.isNotEmpty ? packages.first : null;
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
        if (mounted) {
          _showError(
            'RevenueCat Dashboard configuration required:\n\n'
            '1. Entitlements: Create "premium"\n'
            '2. Products: Add your products\n'
            '3. Offerings: Create "current" offering\n'
            '4. Packages: Add your packages'
          );
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        _showError('An error occurred: $e');
      }
    }
  }

  Future<void> _purchase() async {
    if (_selectedPackage == null || _isPurchasing) {
      debugPrint('ℹ️ Satın alma zaten devam ediyor veya paket seçilmedi');
      return;
    }

    setState(() => _isPurchasing = true);

    try {
      // Küçük bir gecikme ekle - önceki işlemin bitmesini bekle
      await Future.delayed(const Duration(milliseconds: 300));
      
      final success = await _revenueCatService.purchasePackage(_selectedPackage!);
      
      if (success) {
        // Premium durumunu SharedPreferences'a kaydet
        AnalyticsService().logPurchaseCompleted();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_premium', true);
        await prefs.setInt('premium_timestamp', DateTime.now().millisecondsSinceEpoch);
        debugPrint('✅ Premium durumu kaydedildi (Custom Paywall)');

        if (mounted) {
          // Premium satın alındı, aktivasyon ekranına geç
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const PremiumActivationScreen(),
            ),
          );
        }
      } else {
        if (mounted) {
          _showError('Purchase could not be completed.');
        }
      }
    } on PlatformException catch (e) {
      if (mounted) {
        // Özel hata mesajları
        if (e.code == '15' || e.message?.contains('already in progress') == true) {
          _showError('Lütfen bekleyin, işlem devam ediyor...');
          // Biraz bekle ve tekrar dene
          await Future.delayed(const Duration(seconds: 2));
          setState(() => _isPurchasing = false);
        } else if (e.code == 'purchase_cancelled') {
          _showError('Purchase was cancelled.');
        } else {
          _showError('Purchase error: ${e.message}');
        }
      }
    } catch (e) {
      if (mounted) {
        _showError('Beklenmeyen hata: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isPurchasing = false);
      }
    }
  }

  Future<void> _restore() async {
    if (_isPurchasing) {
      debugPrint('ℹ️ İşlem zaten devam ediyor');
      return;
    }

    setState(() => _isPurchasing = true);

    try {
      // Küçük bir gecikme ekle
      await Future.delayed(const Duration(milliseconds: 300));
      
      final success = await _revenueCatService.restorePurchases();
      
      if (mounted) {
        setState(() => _isPurchasing = false);
      
      if (success) {
        // Premium durumunu SharedPreferences'a kaydet
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_premium', true);
        await prefs.setInt('premium_timestamp', DateTime.now().millisecondsSinceEpoch);
        debugPrint('✅ Premium durumu kaydedildi (Restore)');
        
          _showRestoreResultDialog(
            success: true,
            title: 'Purchase Restored! 🎉',
            message: 'Your Premium subscription has been restored successfully. Enjoy unlimited AI-powered answers!',
          );
        } else {
          _showRestoreResultDialog(
            success: false,
            title: 'No Purchase Found',
            message: 'We couldn\'t find any previous purchases linked to your Google Play account.',
          );
        }
      }
    } on PlatformException catch (e) {
      if (mounted) {
        setState(() => _isPurchasing = false);
        if (e.code == '15' || e.message?.contains('already in progress') == true) {
          _showError('Please wait, operation in progress...');
        } else {
          _showRestoreResultDialog(
            success: false,
            title: 'Error',
            message: 'Restore error: ${e.message}',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPurchasing = false);
        _showRestoreResultDialog(
          success: false,
          title: 'Error',
          message: 'Something went wrong while restoring your purchase.',
        );
      }
    }
  }

  void _showRestoreResultDialog({
    required bool success,
    required String title,
    required String message,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: success ? const Color(0xFFFFD700) : Colors.red.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                success ? Icons.check : Icons.error_outline,
                color: success ? Colors.black : Colors.red,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: success ? const Color(0xFFFFD700) : Colors.red,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 15,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Dialog'u kapat
              if (success) {
                // Başarılıysa paywall'ı kapat ve ana ekrana dön
                Navigator.of(this.context).pop();
              }
            },
            style: TextButton.styleFrom(
              backgroundColor: success 
                  ? const Color(0xFFFFD700).withOpacity(0.1)
                  : Colors.white.withOpacity(0.1),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'OK',
              style: TextStyle(
                color: success ? const Color(0xFFFFD700) : Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  String _formatPrice(Package package) {
    return package.storeProduct.priceString;
  }

  String _getPackageTitle(Package package) {
    switch (package.packageType) {
      case PackageType.weekly:
        return 'Weekly';
      case PackageType.monthly:
        return 'Monthly';
      case PackageType.annual:
        return 'Yearly';
      case PackageType.lifetime:
        return 'Lifetime';
      default:
        return package.storeProduct.title;
    }
  }

  String _getPackageDescription(Package package) {
    final duration = package.storeProduct.subscriptionPeriod;
    if (duration != null) {
      return 'Every ${_formatPrice(package)}';
    }
    return _formatPrice(package);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isPurchasing,  // İşlem devam ederken geri tuşunu engelle
      child: Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              Icons.close, 
              color: _isPurchasing ? Colors.grey : Colors.white,
            ),
            onPressed: _isPurchasing 
                ? null  // İşlem devam ederken kapatma
                : () {
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFFFFD700),
                ),
              )
            : _buildContent(),
        ),
      ),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          const Icon(
            Icons.auto_awesome,
            color: Color(0xFFFFD700),
            size: 40,
          ),
          const SizedBox(height: 16),
          Text(
            'Merhaba, ${_userName ?? 'User'}!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Unlock AI Power',
            style: TextStyle(
              color: Color(0xFFFFD700),
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'Get personalized, detailed answers with advanced AI',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          
          // Özellikler
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A1A),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _buildFeature(
                  icon: Icons.star,
                  title: 'Unlimited AI Answers',
                  description: 'Unlimited access to all your questions',
                ),
                const SizedBox(height: 12),
                _buildFeature(
                  icon: Icons.psychology,
                  title: 'Personalized Guidance',
                  description: 'AI-powered guidance tailored for you',
                ),
                const SizedBox(height: 12),
                _buildFeature(
                  icon: Icons.workspace_premium,
                  title: 'Priority Support',
                  description: 'Dedicated premium support team',
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Paket seçenekleri
          if (_offerings?.current?.availablePackages != null)
            ..._offerings!.current!.availablePackages.map((package) {
              final isSelected = package == _selectedPackage;
              final isWeekly = package.packageType == PackageType.weekly;
              
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedPackage = package;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isSelected 
                          ? const Color(0xFFFFD700).withOpacity(0.1)
                          : const Color(0xFF1A1A1A),
                      border: Border.all(
                        color: isSelected 
                            ? const Color(0xFFFFD700)
                            : Colors.white.withOpacity(0.2),
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Stack(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _getPackageTitle(package),
                                  style: TextStyle(
                                    color: isSelected 
                                        ? const Color(0xFFFFD700)
                                        : Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _getPackageDescription(package),
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.7),
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              _formatPrice(package),
                              style: TextStyle(
                                color: isSelected 
                                    ? const Color(0xFFFFD700)
                                    : Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        if (isWeekly)
                          Positioned(
                            top: -8,
                            right: -8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFD700),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                '3 Gün Ücretsiz',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          
            const SizedBox(height: 24),
          
          // Satın alma butonu
          ElevatedButton(
            onPressed: _isPurchasing ? null : _purchase,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFD700),
              disabledBackgroundColor: Colors.grey,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: _isPurchasing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                    ),
                  )
                : const Text(
                    'Get Premium',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
          
          if (widget.showContinueFree) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (context) => LoadingScreen(question: widget.question, category: widget.category),
                  ),
                );
              },
              child: Text(
                'Continue with Free Version',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 14,
                ),
              ),
            ),
          ],
          
          const SizedBox(height: 16),
          
          // Alt butonlar
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () {
                  _launchURL('https://destiny-app-privacy-policy.notion.site/Terms-of-Service-2a1b4dd49e36804294abf32b7e9ff34b');
                },
                child: Text(
                  'Terms',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              TextButton(
                onPressed: () {
                  _launchURL('https://destiny-app-privacy-policy.notion.site/Privacy-Policy-7c370a76cc224300a1fe330a1675ec3d?pvs=74');
                },
                child: Text(
                  'Privacy',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ],
        ),
      ),
    );
  }

  Widget _buildFeature({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFFFD700),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: Colors.black,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFFFD700),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

