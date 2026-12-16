import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:destiny/services/analytics_service.dart';

/// Asks for a store rating at a happy moment (after a favourite or a share),
/// at most once per install.
class ReviewService {
  static const String _requestedKey = 'in_app_review_requested';

  static Future<void> requestReviewOnce({required String trigger}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_requestedKey) ?? false) return;

      final inAppReview = InAppReview.instance;
      if (!await inAppReview.isAvailable()) return;

      await prefs.setBool(_requestedKey, true);
      AnalyticsService().logReviewRequested(trigger: trigger);
      await inAppReview.requestReview();
    } catch (e) {
      debugPrint('⚠️ In-app review error: $e');
    }
  }
}
