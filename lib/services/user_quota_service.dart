import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

/// Kullanıcı soru kotasını cihaz bazlı yönetir
/// Uygulama silinse bile Firestore'da veriler kalır
class UserQuotaService {
  static final UserQuotaService _instance = UserQuotaService._internal();
  factory UserQuotaService() => _instance;
  UserQuotaService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
  
  String? _cachedDeviceId;
  static const int dailyQuestionLimit = 2;
  static const String _migrationKey = 'quota_migration_v1';

  /// Cihaz ID'sini al (benzersiz)
  Future<String> getDeviceId() async {
    if (_cachedDeviceId != null) return _cachedDeviceId!;

    try {
      String deviceId;
      
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        // Android ID kullan (factory reset'e kadar sabit)
        deviceId = androidInfo.id;
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        // identifierForVendor kullan
        deviceId = iosInfo.identifierForVendor ?? 'unknown_ios';
      } else {
        deviceId = 'unknown_platform';
      }

      // Hash oluştur (gizlilik için)
      _cachedDeviceId = _hashDeviceId(deviceId);
      
      // Local'e de kaydet (offline fallback için)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('device_id', _cachedDeviceId!);
      
      debugPrint('🔑 Device ID: ${_cachedDeviceId!.substring(0, 10)}...');
      return _cachedDeviceId!;
    } catch (e) {
      debugPrint('❌ Device ID hatası: $e');
      // Fallback: SharedPreferences'tan al veya UUID oluştur
      final prefs = await SharedPreferences.getInstance();
      _cachedDeviceId = prefs.getString('device_id') ?? _generateFallbackId();
      await prefs.setString('device_id', _cachedDeviceId!);
      return _cachedDeviceId!;
    }
  }

  /// Device ID'yi hash'le
  String _hashDeviceId(String id) {
    // Basit hash (production'da daha güçlü hash kullanılabilir)
    int hash = 0;
    for (int i = 0; i < id.length; i++) {
      hash = ((hash << 5) - hash) + id.codeUnitAt(i);
      hash = hash & 0xFFFFFFFF;
    }
    return 'dev_${hash.toRadixString(16)}';
  }

  /// Fallback ID oluştur
  String _generateFallbackId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return 'fallback_${timestamp.toRadixString(16)}';
  }

  /// Bugünün tarih stringi
  String _getTodayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  /// Firestore'dan kullanıcı verisini al
  Future<Map<String, dynamic>?> _getUserData() async {
    try {
      final deviceId = await getDeviceId();
      final doc = await _firestore.collection('user_quotas').doc(deviceId).get();
      return doc.data();
    } catch (e) {
      debugPrint('❌ Firestore okuma hatası: $e');
      return null;
    }
  }

  /// Eski local veriyi temizle (migration)
  Future<void> _migrateOldData() async {
    final prefs = await SharedPreferences.getInstance();
    final migrated = prefs.getBool(_migrationKey) ?? false;
    
    if (!migrated) {
      // Eski local kota verilerini temizle
      await prefs.remove('daily_question_count');
      await prefs.remove('last_question_date');
      await prefs.setBool(_migrationKey, true);
      debugPrint('🔄 Eski kota verileri temizlendi (migration tamamlandı)');
    }
  }

  /// Günlük soru sayısını kontrol et
  Future<int> getDailyQuestionCount() async {
    // Önce eski veriyi temizle
    await _migrateOldData();
    
    final today = _getTodayString();
    
    try {
      final userData = await _getUserData();
      
      if (userData == null) {
        return 0;
      }

      final lastDate = userData['last_question_date'] as String? ?? '';
      final dailyCount = userData['daily_question_count'] as int? ?? 0;

      // Yeni gün mü?
      if (lastDate != today) {
        return 0; // Yeni gün, sayaç sıfır
      }

      return dailyCount;
    } catch (e) {
      debugPrint('❌ Kota kontrol hatası: $e');
      // Firestore erişilemezse 0 dön (güvenli taraf)
      return 0;
    }
  }

  /// Kullanıcı soru sorabilir mi?
  Future<bool> canAskQuestion() async {
    final count = await getDailyQuestionCount();
    return count < dailyQuestionLimit;
  }

  /// Kalan soru hakkı
  Future<int> getRemainingQuestions() async {
    final count = await getDailyQuestionCount();
    return (dailyQuestionLimit - count).clamp(0, dailyQuestionLimit);
  }

  /// Soru sayısını artır (Firestore + Local)
  Future<void> incrementQuestionCount() async {
    final deviceId = await getDeviceId();
    final today = _getTodayString();

    try {
      // Firestore'a yaz
      final docRef = _firestore.collection('user_quotas').doc(deviceId);
      final doc = await docRef.get();

      if (doc.exists) {
        final data = doc.data()!;
        final lastDate = data['last_question_date'] as String? ?? '';
        int currentCount = data['daily_question_count'] as int? ?? 0;

        if (lastDate != today) {
          // Yeni gün - sıfırla
          currentCount = 0;
        }

        await docRef.update({
          'daily_question_count': currentCount + 1,
          'last_question_date': today,
          'total_questions': FieldValue.increment(1),
          'last_activity': FieldValue.serverTimestamp(),
        });
      } else {
        // Yeni kullanıcı
        await docRef.set({
          'device_id': deviceId,
          'daily_question_count': 1,
          'last_question_date': today,
          'total_questions': 1,
          'created_at': FieldValue.serverTimestamp(),
          'last_activity': FieldValue.serverTimestamp(),
          'is_premium': false,
        });
      }

      debugPrint('✅ Firestore kota güncellendi');
    } catch (e) {
      debugPrint('❌ Firestore yazma hatası: $e');
    }

    // Local'e de yaz (offline durumlar için)
    await _updateLocalCount(today);
  }

  /// Local sayacı güncelle
  Future<void> _updateLocalCount(String today) async {
    final prefs = await SharedPreferences.getInstance();
    final lastDate = prefs.getString('last_question_date') ?? '';
    int currentCount = prefs.getInt('daily_question_count') ?? 0;

    if (lastDate != today) {
      currentCount = 0;
    }

    await prefs.setString('last_question_date', today);
    await prefs.setInt('daily_question_count', currentCount + 1);
  }

  /// Premium durumunu Firestore'a kaydet
  Future<void> setPremiumStatus(bool isPremium) async {
    try {
      final deviceId = await getDeviceId();
      await _firestore.collection('user_quotas').doc(deviceId).set({
        'is_premium': isPremium,
        'premium_updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('✅ Premium durumu Firestore\'a kaydedildi: $isPremium');
    } catch (e) {
      debugPrint('❌ Premium durumu kaydetme hatası: $e');
    }
  }

  /// Gece yarısına kalan süre
  Duration getTimeUntilMidnight() {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    return midnight.difference(now);
  }
}
