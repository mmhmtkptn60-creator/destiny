import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:destiny/models/answer_category.dart';

/// Centralised analytics wrapper around FirebaseAnalytics.
///
/// Design rules:
/// - Singleton: one instance for the whole app lifetime.
/// - All methods are void — callers never await, so no async chain is extended.
/// - Every Firebase call has .catchError((_) {}) — analytics failure is always
///   silent and can never affect business logic or user-visible behaviour.
/// - No existing service (RevenueCat, AdMob, quota, AI) is touched.
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  // ─── App lifecycle ────────────────────────────────────────────────────────

  /// Fired from SplashScreen.initState — marks every app launch.
  /// Firebase also auto-collects app_open; this explicit call lets us
  /// confirm the splash screen was reached after full initialisation.
  void logAppOpen() {
    _analytics.logAppOpen().catchError((_) {});
  }

  // ─── Core question flow ───────────────────────────────────────────────────

  /// Fired in AskScreen after validation passes, before navigation to
  /// LoadingScreen. [isPremium] distinguishes free vs premium sessions.
  void logQuestionAsked({required bool isPremium}) {
    _analytics
        .logEvent(
          name: 'question_asked',
          parameters: <String, Object>{
            'is_premium': isPremium ? 'true' : 'false',
          },
        )
        .catchError((_) {});
  }

  /// Fired in LoadingScreen immediately before navigating to AnswerScreen,
  /// covering all three code paths: premium AI answer, free answer, and
  /// free answer after watching a rewarded ad.
  void logAnswerReceived({required bool isPremium}) {
    _analytics
        .logEvent(
          name: 'answer_received',
          parameters: <String, Object>{
            'is_premium': isPremium ? 'true' : 'false',
          },
        )
        .catchError((_) {});
  }

  /// Fired in HistoryScreen when the user taps the heart icon to mark an
  /// answer as a favourite (not when un-favouriting).
  void logAnswerFavorited() {
    _analytics
        .logEvent(name: 'answer_favorited')
        .catchError((_) {});
  }

  // ─── Monetisation ─────────────────────────────────────────────────────────

  /// Fired at the moment the paywall UI becomes visible — in both
  /// RevenueCatPaywallScreen (primary) and PaywallScreen (fallback).
  void logPaywallShown() {
    _analytics
        .logEvent(name: 'paywall_shown')
        .catchError((_) {});
  }

  /// Fired when a subscription purchase is confirmed as successful in either
  /// paywall screen. Does not fire for restores.
  void logPurchaseCompleted() {
    _analytics
        .logEvent(name: 'purchase_completed')
        .catchError((_) {});
  }

  /// Fired inside the onRewardEarned callback of AdService.showRewardedAd,
  /// confirming the user watched the full ad and earned the bonus question.
  void logRewardedAdWatched() {
    _analytics
        .logEvent(name: 'rewarded_ad_watched')
        .catchError((_) {});
  }

  // ─── Navigation ───────────────────────────────────────────────────────────

  /// Fired in SettingsScreen.initState — every time the settings screen opens.
  void logSettingsOpened() {
    _analytics
        .logEvent(name: 'settings_opened')
        .catchError((_) {});
  }

  // ─── Social / Virality ────────────────────────────────────────────────────

  /// Fired when the Question DNA screen loads with enough data to show
  /// oracle insights. Fires for all users (premium gate is visual only).
  /// [dominantCategory] is null for balanced seekers or uncategorized history.
  void logDnaInsightViewed({
    AnswerCategory? dominantCategory,
    required int totalQuestions,
  }) {
    _analytics
        .logEvent(
          name: 'dna_insight_viewed',
          parameters: <String, Object>{
            'dominant_category': dominantCategory?.toJsonValue() ?? 'balanced',
            'total_questions': totalQuestions,
          },
        )
        .catchError((_) {});
  }

  /// Fired after the native share sheet is opened from any share surface
  /// (AnswerScreen, HistoryScreen, FavoritesScreen).
  /// [category] is null when the entry has no category (old history entries).
  /// [answerLength] lets us understand whether short answers share more.
  void logAnswerShared({AnswerCategory? category, required int answerLength}) {
    _analytics
        .logEvent(
          name: 'answer_shared',
          parameters: <String, Object>{
            'category': category?.toJsonValue() ?? 'none',
            'answer_length': answerLength,
          },
        )
        .catchError((_) {});
  }
}
