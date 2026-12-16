import 'dart:io';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

class RevenueCatService {
  static final RevenueCatService _instance = RevenueCatService._internal();
  factory RevenueCatService() => _instance;
  RevenueCatService._internal();

  // RevenueCat API Keys - PRODUCTION
  static const String _appleApiKey = ''; // iOS için (şimdilik Android key)
  static const String _googleApiKey = 'goog_mFJKoHlONawMGXvsyZczPxBowlv'; // Android için - PRODUCTION

  bool _isInitialized = false;

  // Premium durum değişikliği için callback
  Function(bool)? _onPremiumStatusChanged;

  void setPremiumStatusListener(Function(bool isPremium) callback) {
    _onPremiumStatusChanged = callback;
  }

  /// RevenueCat'i başlatır
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Verbose SDK logs only in debug builds.
      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.warn);
      
      late PurchasesConfiguration configuration;
      
      if (Platform.isIOS) {
        configuration = PurchasesConfiguration(_appleApiKey);
      } else if (Platform.isAndroid) {
        configuration = PurchasesConfiguration(_googleApiKey);
      } else {
        debugPrint('RevenueCat: Platform desteklenmiyor');
        return;
      }

      await Purchases.configure(configuration);
      await _linkFirebaseAnalytics();
      
      // CustomerInfo değişikliklerini dinle
      Purchases.addCustomerInfoUpdateListener((customerInfo) {
        final isPremium = customerInfo.entitlements.all['premium_access']?.isActive ?? false;
        debugPrint('🔄 CustomerInfo güncellendi - Premium: $isPremium');
        
        // Callback varsa çağır
        if (_onPremiumStatusChanged != null) {
          _onPremiumStatusChanged!(isPremium);
        }
      });
      
      _isInitialized = true;
      debugPrint('✅ RevenueCat başarıyla başlatıldı');
      debugPrint('📱 Platform: ${Platform.isIOS ? "iOS" : "Android"}');
    } on PlatformException catch (e) {
      debugPrint('❌ RevenueCat Platform hatası: ${e.code} - ${e.message}');
    } catch (e) {
      debugPrint('❌ RevenueCat başlatma hatası: $e');
    }
  }

  /// Sends the Firebase app instance id to RevenueCat so that the
  /// RevenueCat → Firebase integration can attribute trial / renewal /
  /// cancellation events to this user.
  Future<void> _linkFirebaseAnalytics() async {
    try {
      final appInstanceId = await FirebaseAnalytics.instance.appInstanceId;
      if (appInstanceId != null) {
        await Purchases.setFirebaseAppInstanceId(appInstanceId);
      }
    } catch (e) {
      debugPrint('⚠️ setFirebaseAppInstanceId hatası: $e');
    }
  }

  /// Kullanıcının premium üyeliği olup olmadığını kontrol eder
  Future<bool> isPremiumUser() async {
    try {
      CustomerInfo customerInfo = await Purchases.getCustomerInfo();
      final entitlement = customerInfo.entitlements.all['premium_access'];
      
      if (entitlement != null && entitlement.isActive) {
        debugPrint('✅ Kullanıcı premium üyesi');
        return true;
      }
      
      debugPrint('ℹ️ Kullanıcı premium üyesi değil');
      return false;
    } on PlatformException catch (e) {
      debugPrint('❌ Premium durum kontrolü hatası: ${e.code} - ${e.message}');
      return false;
    } catch (e) {
      debugPrint('❌ Premium durum kontrolü hatası: $e');
      return false;
    }
  }

  /// Mevcut teklifleri getirir
  Future<Offerings?> getOfferings() async {
    try {
      Offerings offerings = await Purchases.getOfferings();
      
      if (offerings.current != null) {
        final packageCount = offerings.current!.availablePackages.length;
        debugPrint('✅ Teklifler yüklendi - $packageCount paket bulundu');
        return offerings;
      }
      
      debugPrint('⚠️ RevenueCat: Current offering bulunamadı');
      debugPrint('ℹ️ RevenueCat dashboard\'da "current" offering oluşturun');
      return null;
    } on PlatformException catch (e) {
      debugPrint('❌ Teklifler yüklenirken hata: ${e.code} - ${e.message}');
      return null;
    } catch (e) {
      debugPrint('❌ Teklifler yüklenirken hata: $e');
      return null;
    }
  }

  /// Satın alma işlemini gerçekleştirir
  Future<bool> purchasePackage(Package package) async {
    try {
      debugPrint('🛒 Satın alma başlatılıyor: ${package.storeProduct.identifier}');
      
      final purchaseResult = await Purchases.purchasePackage(package);
      final customerInfo = purchaseResult.customerInfo;
      final entitlement = customerInfo.entitlements.all['premium_access'];
      
      if (entitlement != null && entitlement.isActive) {
        debugPrint('✅ Satın alma başarılı - Premium aktif');
        return true;
      }
      
      debugPrint('⚠️ Satın alma tamamlandı ama premium aktif değil');
      return false;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      debugPrint('❌ Satın alma hatası: ${code.name} - ${e.message}');

      // Hatayı yukarı fırlat ki UI katmanında handle edilebilelsin
      rethrow;
    } catch (e) {
      debugPrint('❌ Satın alma hatası: $e');
      rethrow;
    }
  }

  /// Satın almaları geri yükler
  Future<bool> restorePurchases() async {
    try {
      debugPrint('🔄 Satın almalar geri yükleniyor...');
      
      CustomerInfo customerInfo = await Purchases.restorePurchases();
      final entitlement = customerInfo.entitlements.all['premium_access'];
      
      if (entitlement != null && entitlement.isActive) {
        debugPrint('✅ Geri yükleme başarılı - Premium aktif');
        return true;
      }
      
      debugPrint('ℹ️ Geri yüklenecek aktif abonelik bulunamadı');
      return false;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      debugPrint('❌ Geri yükleme hatası: ${code.name} - ${e.message}');

      // Hatayı yukarı fırlat
      rethrow;
    } catch (e) {
      debugPrint('❌ Geri yükleme hatası: $e');
      rethrow;
    }
  }

  /// Kullanıcı bilgilerini getirir
  Future<CustomerInfo?> getCustomerInfo() async {
    try {
      CustomerInfo customerInfo = await Purchases.getCustomerInfo();
      debugPrint('✅ Kullanıcı bilgisi alındı');
      return customerInfo;
    } on PlatformException catch (e) {
      debugPrint('❌ Kullanıcı bilgisi hatası: ${e.code} - ${e.message}');
      return null;
    } catch (e) {
      debugPrint('❌ Kullanıcı bilgisi hatası: $e');
      return null;
    }
  }

  /// Kullanıcı ID'sini ayarlar
  Future<void> setUserId(String userId) async {
    try {
      await Purchases.logIn(userId);
      debugPrint('✅ Kullanıcı ID ayarlandı: $userId');
    } on PlatformException catch (e) {
      debugPrint('❌ Kullanıcı ID ayarlama hatası: ${e.code} - ${e.message}');
    } catch (e) {
      debugPrint('❌ Kullanıcı ID ayarlama hatası: $e');
    }
  }

  /// Kullanıcı çıkışı yapar
  Future<void> logOut() async {
    try {
      await Purchases.logOut();
      debugPrint('✅ Kullanıcı çıkış yaptı');
    } on PlatformException catch (e) {
      debugPrint('❌ Çıkış yapma hatası: ${e.code} - ${e.message}');
    } catch (e) {
      debugPrint('❌ Çıkış yapma hatası: $e');
    }
  }
}

