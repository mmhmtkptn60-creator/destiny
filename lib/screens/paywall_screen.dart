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
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/cosmic_background.dart';

class PaywallScreen extends StatefulWidget {
  final String question;
  final bool showContinueFree;
  final AnswerCategory? category;
  final String placement;

  const PaywallScreen({
    super.key,
    required this.question,
    this.showContinueFree = false,
    this.category,
    this.placement = 'upgrade_button',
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
    // paywall_shown is logged once by RevenueCatPaywallScreen, which opens
    // this screen only as a fallback.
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
        AnalyticsService().logPurchaseCompleted(placement: widget.placement);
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
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        // User closed the store sheet: not an error, stay on the paywall.
        AnalyticsService().logPurchaseCancelled(placement: widget.placement);
      } else {
        AnalyticsService().logPurchaseFailed(
          placement: widget.placement,
          errorCode: code.name,
        );
        if (mounted) {
          _showError(code == PurchasesErrorCode.operationAlreadyInProgressError
              ? 'Please wait, a purchase is already in progress.'
              : 'The purchase could not be completed. Please try again.');
        }
      }
    } catch (e) {
      AnalyticsService().logPurchaseFailed(
        placement: widget.placement,
        errorCode: 'unknown',
      );
      if (mounted) {
        _showError('Something went wrong. Please try again.');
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
      AnalyticsService().logRestoreResult(restored: success);
      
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
        if (PurchasesErrorHelper.getErrorCode(e) ==
            PurchasesErrorCode.operationAlreadyInProgressError) {
          _showError('Please wait, an operation is already in progress.');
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
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: success ? AppColors.gold : AppColors.danger.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                success ? Icons.check : Icons.error_outline,
                color: success ? AppColors.onGold : AppColors.danger,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: AppText.title.bold.copyWith(color: success ? AppColors.gold : AppColors.danger),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: AppText.body.muted,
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
                  ? AppColors.gold.withValues(alpha: 0.1)
                  : AppColors.cardBorder,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'OK',
              style: AppText.body.semiBold.copyWith(color: success ? AppColors.gold : AppColors.textPrimary),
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
        backgroundColor: AppColors.dangerSurface,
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
      child: AppScaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            icon: Icon(
              Icons.close, 
              color: _isPurchasing ? AppColors.textSecondary : AppColors.textPrimary,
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
                  color: AppColors.gold,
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
            color: AppColors.gold,
            size: 40,
          ),
          const SizedBox(height: 16),
          Text(
            'Hello, ${_userName ?? 'there'}!',
            style: AppText.screenTitle.semiBold.primary,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Unlock AI Power',
            style: AppText.display.bold.gold,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Text(
            'Get personalized, detailed answers with advanced AI',
            style: AppText.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          
          // Özellikler
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppDecorations.card,
            child: Column(
              children: [
                _buildFeature(
                  icon: Icons.auto_awesome,
                  title: 'AI answers written for your exact question',
                  description: 'Not a random card: a reading about what you asked',
                ),
                const SizedBox(height: 12),
                _buildFeature(
                  icon: Icons.all_inclusive,
                  title: 'Unlimited questions',
                  description: 'No daily limit, ask whenever you need',
                ),
                const SizedBox(height: 12),
                _buildFeature(
                  icon: Icons.psychology,
                  title: 'Personal to you',
                  description: 'Readings that use your name and zodiac sign',
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Paket seçenekleri
          if (_offerings?.current?.availablePackages != null)
            ..._offerings!.current!.availablePackages.map((package) {
              final isSelected = package == _selectedPackage;
              final intro = package.storeProduct.introductoryPrice;
              final hasFreeTrial = intro != null && intro.price == 0;
              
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
                          ? AppColors.gold.withValues(alpha: 0.1)
                          : AppColors.card,
                      border: Border.all(
                        color: isSelected 
                            ? AppColors.gold
                            : AppColors.cardBorder,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.card),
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
                                  style: AppText.title.bold.copyWith(color: isSelected 
                                        ? AppColors.gold
                                        : AppColors.textPrimary),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _getPackageDescription(package),
                                  style: AppText.bodySmall,
                                ),
                              ],
                            ),
                            Text(
                              _formatPrice(package),
                              style: AppText.screenTitle.copyWith(color: isSelected 
                                    ? AppColors.gold
                                    : AppColors.textPrimary),
                            ),
                          ],
                        ),
                        if (hasFreeTrial)
                          Positioned(
                            top: -8,
                            right: -8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.gold,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Free trial',
                                style: AppText.label.bold.onGold,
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
            child: _isPurchasing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.onGold),
                    ),
                  )
                : Text(
                    'Get Premium',
                    style: AppText.title.bold.onGold,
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
              child: const Text(
                'Continue with Free Version',
                style: AppText.bodySmall,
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
                child: const Text(
                  'Terms',
                  style: AppText.bodySmall,
                ),
              ),
              const SizedBox(width: 24),
              TextButton(
                onPressed: () {
                  _launchURL('https://destiny-app-privacy-policy.notion.site/Privacy-Policy-7c370a76cc224300a1fe330a1675ec3d?pvs=74');
                },
                child: const Text(
                  'Privacy',
                  style: AppText.bodySmall,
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
          decoration: const BoxDecoration(
            color: AppColors.gold,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: AppColors.onGold,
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
                style: AppText.bodySmall.semiBold.gold,
              ),
              Text(
                description,
                style: AppText.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

