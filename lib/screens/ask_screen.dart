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
import 'package:destiny/widgets/premium_badge.dart';
import 'package:destiny/models/answer_category.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
            backgroundColor: const Color(0xFF1A1A1A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.workspace_premium,
                    color: Colors.black,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Already Premium',
                  style: TextStyle(
                    color: Color(0xFFFFD700),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: const Text(
              'You are already a Premium member! Enjoy unlimited AI-powered answers.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD700).withOpacity(0.1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Got it!',
                  style: TextStyle(
                    color: Color(0xFFFFD700),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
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
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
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
                child: const Icon(Icons.history, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 14),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const FavoritesScreen()),
                  );
                },
                child: const Icon(Icons.favorite_border, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 14),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const QuestionDnaScreen()),
                  );
                },
                child: const Icon(Icons.insights, color: Colors.white, size: 26),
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
                              Icon(Icons.workspace_premium, color: Colors.black),
                              SizedBox(width: 8),
                              Text('✨ You are a Premium member!'),
                            ],
                          ),
                          backgroundColor: Color(0xFFFFD700),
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
                compact: true,
                onTap: _openPaywall,
              ),
            ),
          if (_isPremium)
            const SizedBox(width: 48), // Sol tarafla simetri için boşluk
          IconButton(
            icon: const Icon(Icons.more_horiz, color: Colors.white, size: 28),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      resizeToAvoidBottomInset: true,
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
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: TextFormField(
                    controller: _questionController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'What would you like to ask?',
                      hintStyle: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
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
                        AnalyticsService().logQuestionAsked(isPremium: _isPremium);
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
                                const Text(
                                  'Example:',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  QuestionValidator.getExampleQuestion(),
                                  style: const TextStyle(
                                    fontStyle: FontStyle.italic,
                                    color: Colors.grey,
                                  ),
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD700),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    'Ask',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Premium duruma göre farklı widget göster
                if (!_isCheckingPremium)
                  _isPremium
                      ? _buildPremiumActiveCard()
                      : PremiumUpgradeButton(
                          compact: false,
                          onTap: _openPaywall,
                        ),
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
                      : Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isSelected
                        ? cat.accentColor
                        : Colors.white.withOpacity(0.2),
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
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withOpacity(0.6),
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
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

  Widget _buildPremiumActiveCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFD700),
            Color(0xFFFFA500),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFD700).withOpacity(0.3),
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
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium,
                  color: Colors.black,
                  size: 32,
                ),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Premium Active',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Unlimited AI-powered answers',
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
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
                  icon: Icons.bolt,
                  label: 'Priority',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check_circle,
                color: Colors.black,
                size: 18,
              ),
              SizedBox(width: 8),
              Text(
                'Thank you for supporting Destiny! ✨',
                style: TextStyle(
                  color: Colors.black87,
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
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
          color: Colors.black,
          size: 28,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.black87,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}