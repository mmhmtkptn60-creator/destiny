import 'package:flutter/material.dart';
import 'package:destiny/screens/loading_screen.dart';
import 'package:destiny/services/question_validator.dart';
import 'package:destiny/screens/history_screen.dart';
import 'package:destiny/screens/settings_screen.dart';
import 'package:destiny/screens/revenuecat_paywall_screen.dart';
import 'package:destiny/screens/favorites_screen.dart';
import 'package:destiny/screens/question_dna_screen.dart';
import 'package:destiny/services/revenue_cat_service.dart';
import 'package:destiny/services/analytics_service.dart';
import 'package:destiny/services/answer_pool_service.dart';
import 'package:destiny/widgets/premium_badge.dart';
import 'package:destiny/models/answer_category.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/cosmic_background.dart';

class AskScreen extends StatefulWidget {
  const AskScreen({super.key});

  @override
  State<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends State<AskScreen> with WidgetsBindingObserver {
  final TextEditingController _questionController = TextEditingController();
  final RevenueCatService _revenueCatService = RevenueCatService();
  bool _isPremium = false;
  bool _isCheckingPremium = true;
  AnswerCategory? _selectedCategory;
  final List<String> _exampleQuestions = QuestionValidator.getExampleQuestions(3);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    
    // RevenueCat listener ekle
    _revenueCatService.setPremiumStatusListener((isPremium) {
      if (mounted) {
        debugPrint('🔔 Premium durum değişti: $isPremium');
        setState(() {
          _isPremium = isPremium;
        });
      }
    });
    
    _checkPremiumStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Uygulama resumed olduğunda premium durumunu kontrol et
    if (state == AppLifecycleState.resumed) {
      debugPrint('🔄 Uygulama resumed - Premium durumu kontrol ediliyor');
      _checkPremiumStatus();
    }
  }

  Future<void> _checkPremiumStatus() async {
    setState(() => _isCheckingPremium = true);
    
    final prefs = await SharedPreferences.getInstance();
    
    // İlk önce SharedPreferences'tan kontrol et (hızlı)
    final cachedPremium = prefs.getBool('is_premium') ?? false;
    
    if (cachedPremium) {
      // Cache'de premium varsa, hemen göster
      debugPrint('💾 Cache\'de premium bulundu - UI güncelleniyor');
      if (mounted) {
        setState(() {
          _isPremium = true;
          _isCheckingPremium = false;
        });
      }
    }
    
    // Arka planda RevenueCat'ten de kontrol et
    await _revenueCatService.getCustomerInfo();
    final isPremiumFromRC = await _revenueCatService.isPremiumUser();
    
    // RevenueCat sonucunu kaydet
    await prefs.setBool('is_premium', isPremiumFromRC);
    AnalyticsService().setPremiumProperty(isPremiumFromRC);
    AnalyticsService().setProfileProperties(
      hasName: (prefs.getString('user_name') ?? '').trim().isNotEmpty,
      hasZodiac: AnswerPoolService.deriveZodiac(
              prefs.getString('user_birthday')) !=
          null,
    );
    
    if (mounted) {
      setState(() {
        _isPremium = isPremiumFromRC;
        _isCheckingPremium = false;
      });
      
      if (isPremiumFromRC) {
        debugPrint('✅ Ana sayfa - Premium durumu: ACTIVE (RevenueCat)');
      } else {
        debugPrint('ℹ️ Ana sayfa - Premium durumu: FREE (RevenueCat)');
        
        // Eğer cache'de premium vardı ama RC'de yoksa, cache'i temizle
        if (cachedPremium) {
          debugPrint('⚠️ Cache premium ama RevenueCat değil - cache temizleniyor');
          await prefs.remove('is_premium');
        }
      }
    }
  }

  Future<void> _openPaywall() async {
    // Premium kontrolü yap
    final isPremium = await _revenueCatService.isPremiumUser();
    
    if (isPremium) {
      // Zaten premium - uyarı göster
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppColors.gold,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.workspace_premium,
                    color: AppColors.onGold,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Already Premium',
                  style: AppText.heading.gold,
                ),
              ],
            ),
            content: const Text(
              'You are already a Premium member! Enjoy unlimited AI-powered answers.',
              style: AppText.body,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.gold.withValues(alpha: 0.1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Got it!',
                  style: AppText.body.semiBold.gold,
                ),
              ),
            ],
          ),
        );
      }
    } else {
      // Premium değil - paywall aç
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => RevenueCatPaywallScreen(
              question: _questionController.text,
              showContinueFree: false,
              category: _selectedCategory,
            ),
          ),
        ).then((_) => _checkPremiumStatus());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _questionController.dispose();
    super.dispose();
  }

  // Widget görünür olduğunda çağrılır
  @override
  void didUpdateWidget(AskScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    debugPrint('🔄 AskScreen güncellendi - Premium durumu kontrol ediliyor');
    _checkPremiumStatus();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        leadingWidth: 130,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const HistoryScreen()),
                  );
                },
                child: const Icon(Icons.history, color: AppColors.textPrimary, size: 28),
              ),
              const SizedBox(width: 14),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const FavoritesScreen()),
                  );
                },
                child: const Icon(Icons.favorite_border, color: AppColors.textPrimary, size: 28),
              ),
              const SizedBox(width: 14),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const QuestionDnaScreen()),
                  );
                },
                child: const Icon(Icons.insights, color: AppColors.textPrimary, size: 26),
              ),
            ],
          ),
        ),
        title: _isCheckingPremium
            ? null
            : _isPremium
                ? PremiumBadge(
                    isPremium: true,
                    onTap: () {
                      // Premium badge'a tıklayınca bilgi göster
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Row(
                            children: [
                              Icon(Icons.workspace_premium, color: AppColors.onGold),
                              SizedBox(width: 8),
                              Text('✨ You are a Premium member!'),
                            ],
                          ),
                          backgroundColor: AppColors.gold,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  )
                : null,
        actions: [
          if (!_isCheckingPremium && !_isPremium)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: PremiumUpgradeButton(
                onTap: _openPaywall,
              ),
            ),
          if (_isPremium)
            const SizedBox(width: 48), // Sol tarafla simetri için boşluk
          IconButton(
            icon: const Icon(Icons.more_horiz, color: AppColors.textPrimary, size: 28),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  height: 150,
                  width: MediaQuery.of(context).size.width * 0.8,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 24),
                _buildCategorySelector(),
                const SizedBox(height: 16),
                Container(
                  decoration: AppDecorations.card,
                  child: TextFormField(
                    controller: _questionController,
                    style: AppText.body,
                    decoration: InputDecoration(
                      hintText: 'What would you like to ask?',
                      hintStyle: AppText.body.muted,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.all(20),
                    ),
                    maxLines: 3,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    final question = _questionController.text.trim();
                    if (question.isNotEmpty) {
                      final validationResult = QuestionValidator.validateQuestion(question);
                      
                      if (validationResult.isValid) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => LoadingScreen(
                              question: question,
                              category: _selectedCategory,
                            ),
                          ),
                        );
                      } else {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Invalid Question'),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(validationResult.message),
                                const SizedBox(height: 16),
                                Text(
                                  'Example:',
                                  style: AppText.bodySmall.bold,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  QuestionValidator.getExampleQuestion(),
                                  style: AppText.bodySmall.copyWith(fontStyle: FontStyle.italic),
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('OK'),
                              ),
                            ],
                          ),
                        );
                      }
                    }
                  },
                  child: Text(
                    'Ask',
                    style: AppText.title.bold.onGold,
                  ),
                ),
                const SizedBox(height: 20),
                // Premium: active card. Free: short guide + example questions
                // (the Upgrade button stays in the app bar).
                if (!_isCheckingPremium)
                  _isPremium ? _buildPremiumActiveCard() : _buildFirstStepsGuide(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategorySelector() {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: AnswerCategory.values.map((cat) {
          final isSelected = _selectedCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedCategory = isSelected ? null : cat;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? cat.accentColor
                      : AppColors.card,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isSelected
                        ? cat.accentColor
                        : AppColors.cardBorder,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(cat.emoji, style: const TextStyle(fontSize: 15)),
                    const SizedBox(width: 6),
                    Text(
                      cat.label,
                      style: AppText.caption.copyWith(color: isSelected
                            ? AppColors.textPrimary
                            : AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFirstStepsGuide() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Hold a question in your mind, type it above and tap Ask. '
          'Not sure where to start? Try one of these:',
          textAlign: TextAlign.center,
          style: AppText.bodySmall.copyWith(height: 1.5),
        ),
        const SizedBox(height: 14),
        ..._exampleQuestions.map(
          (example) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.card),
              onTap: () {
                _questionController.text = example;
                _questionController.selection = TextSelection.collapsed(
                  offset: example.length,
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: AppDecorations.card,
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      color: AppColors.gold,
                      size: 18,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        example,
                        style: AppText.body.medium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPremiumActiveCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.gold,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.3),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.onGold.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium,
                  color: AppColors.onGold,
                  size: 32,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Premium Active',
                    style: AppText.screenTitle.onGold,
                  ),
                  Text(
                    'Unlimited AI-powered answers',
                    style: AppText.bodySmall.onGold,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.onGold.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _PremiumFeatureItem(
                  icon: Icons.all_inclusive,
                  label: 'Unlimited',
                ),
                _PremiumFeatureItem(
                  icon: Icons.psychology,
                  label: 'AI Powered',
                ),
                _PremiumFeatureItem(
                  icon: Icons.auto_awesome,
                  label: 'Personal',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.check_circle,
                color: AppColors.onGold,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Thank you for supporting Destiny! ✨',
                style: AppText.caption.onGold.copyWith(fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PremiumFeatureItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _PremiumFeatureItem({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          icon,
          color: AppColors.onGold,
          size: 28,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppText.caption.bold.onGold,
        ),
      ],
    );
  }
}