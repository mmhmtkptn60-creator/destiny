import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdService {
  static final AdService _instance = AdService._internal();
  factory AdService() => _instance;
  AdService._internal();

  // Test Ad Unit ID (Geliştirme için)
  static const String _testRewardedAdUnitId = 'ca-app-pub-3940256099942544/5224354917';
  
  // Production Ad Unit ID
  static const String _productionRewardedAdUnitId = 'ca-app-pub-3015342979950548/3706223245';
  
  // Test modunda mı? (Yayınlarken false yap!)
  static const bool _isTestMode = false; // ✅ PRODUCTION MODE
  
  String get _rewardedAdUnitId => _isTestMode ? _testRewardedAdUnitId : _productionRewardedAdUnitId;

  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;
  
  // Günlük maksimum reklam izleme sayısı
  static const int maxDailyAds = 2;

  /// AdMob'u başlat
  Future<void> initialize() async {
    try {
      await MobileAds.instance.initialize();
      debugPrint('✅ AdMob initialized');
      // İlk reklamı yükle
      await loadRewardedAd();
    } catch (e) {
      debugPrint('❌ AdMob initialization error: $e');
    }
  }

  /// Rewarded Ad yükle
  Future<void> loadRewardedAd() async {
    if (_isAdLoaded) return;

    await RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isAdLoaded = true;
          debugPrint('✅ Rewarded Ad loaded');
        },
        onAdFailedToLoad: (error) {
          _isAdLoaded = false;
          debugPrint('❌ Rewarded Ad failed to load: ${error.message}');
        },
      ),
    );
  }

  /// Reklam hazır mı?
  bool get isAdReady => _isAdLoaded && _rewardedAd != null;

  /// Bugün kaç reklam izlendi?
  Future<int> getTodayAdCount() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _getTodayString();
    final lastAdDate = prefs.getString('last_ad_date') ?? '';
    
    if (lastAdDate != today) {
      // Yeni gün - sayacı sıfırla
      await prefs.setString('last_ad_date', today);
      await prefs.setInt('daily_ad_count', 0);
      return 0;
    }
    
    return prefs.getInt('daily_ad_count') ?? 0;
  }

  /// Bugün daha reklam izleyebilir mi?
  Future<bool> canWatchAd() async {
    final count = await getTodayAdCount();
    return count < maxDailyAds;
  }

  /// Kalan reklam hakkı
  Future<int> getRemainingAdCount() async {
    final count = await getTodayAdCount();
    return maxDailyAds - count;
  }

  /// Rewarded Ad göster
  Future<bool> showRewardedAd({
    required Function onRewardEarned,
    Function? onAdDismissed,
  }) async {
    if (!isAdReady) {
      debugPrint('⚠️ Ad not ready, loading...');
      await loadRewardedAd();
      return false;
    }

    final canWatch = await canWatchAd();
    if (!canWatch) {
      debugPrint('⚠️ Daily ad limit reached');
      return false;
    }

    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('🎬 Ad dismissed');
        ad.dispose();
        _rewardedAd = null;
        _isAdLoaded = false;
        // Yeni reklam yükle
        loadRewardedAd();
        onAdDismissed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('❌ Ad failed to show: ${error.message}');
        ad.dispose();
        _rewardedAd = null;
        _isAdLoaded = false;
        loadRewardedAd();
      },
    );

    _rewardedAd!.show(
      onUserEarnedReward: (ad, reward) async {
        debugPrint('🎁 User earned reward: ${reward.amount} ${reward.type}');
        
        // Reklam sayısını artır
        final prefs = await SharedPreferences.getInstance();
        final currentCount = await getTodayAdCount();
        await prefs.setInt('daily_ad_count', currentCount + 1);
        
        // Ödülü ver
        onRewardEarned();
      },
    );

    return true;
  }

  /// Bugünün tarihini string olarak al (UserQuotaService ile aynı format)
  String _getTodayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  /// Dispose
  void dispose() {
    _rewardedAd?.dispose();
  }
}
