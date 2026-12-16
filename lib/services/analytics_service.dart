import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:destiny/models/answer_category.dart';

/// Centralised analytics wrapper around FirebaseAnalytics.
///
/// Design rules:
/// - Singleton: one instance for the whole app lifetime.
/// - All methods are void — callers never await, so no async chain is extended.
/// - Every Firebase call has .catchError((_) {}) — analytics failure is always
///   silent and can never affect business logic or user-visible behaviour.
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  void _log(String name, [Map<String, Object>? parameters]) {
    _analytics
        .logEvent(name: name, parameters: parameters)
        .catchError((_) {});
  }

  void _setProperty(String name, String value) {
    _analytics.setUserProperty(name: name, value: value).catchError((_) {});
  }

  // ─── User properties ──────────────────────────────────────────────────────

  void setPremiumProperty(bool isPremium) =>
      _setProperty('is_premium', isPremium ? 'true' : 'false');

  void setProfileProperties({required bool hasName, required bool hasZodiac}) {
    _setProperty('has_name', hasName ? 'true' : 'false');
    _setProperty('has_zodiac', hasZodiac ? 'true' : 'false');
  }

  void setNotificationsProperty(bool enabled) =>
      _setProperty('notifications_enabled', enabled ? 'true' : 'false');

  // ─── App lifecycle ────────────────────────────────────────────────────────

  /// Fired from SplashScreen.initState — marks every app launch.
  void logAppOpen() {
    _analytics.logAppOpen().catchError((_) {});
  }

  // ─── Onboarding ───────────────────────────────────────────────────────────

  /// Fired when an onboarding slide becomes visible (index is 0-based).
  void logOnboardingStep({required int index, required String title}) {
    _log('onboarding_step', {'step_index': index, 'step_title': title});
  }

  /// Fired when the user leaves the onboarding slides ([skipped] = via Skip).
  void logOnboardingCompleted({required bool skipped, required int lastIndex}) {
    _log('onboarding_completed', {
      'skipped': skipped ? 'true' : 'false',
      'last_step_index': lastIndex,
    });
  }

  /// Fired when the name/birthday setup chat finishes.
  void logSetupCompleted({required bool hasName, required bool hasBirthday}) {
    _log('setup_completed', {
      'has_name': hasName ? 'true' : 'false',
      'has_birthday': hasBirthday ? 'true' : 'false',
    });
  }

  // ─── Core question flow ───────────────────────────────────────────────────

  /// Fired only for questions that will actually be answered (not for
  /// attempts blocked by the daily limit).
  void logQuestionAsked({
    required bool isPremium,
    AnswerCategory? category,
    required int questionLength,
    String source = 'quota',
  }) {
    _log('question_asked', {
      'is_premium': isPremium ? 'true' : 'false',
      'category': category?.toJsonValue() ?? 'none',
      'question_length': questionLength,
      'source': source, // quota | premium | rewarded_ad
    });
  }

  /// Fired right before navigating to AnswerScreen.
  void logAnswerReceived({required bool isPremium}) {
    _log('answer_received', {'is_premium': isPremium ? 'true' : 'false'});
  }

  /// Fired when a free user hits the daily question limit.
  void logDailyLimitReached({required int dailyCount}) {
    _log('daily_limit_reached', {'daily_count': dailyCount});
  }

  /// Fired in HistoryScreen when the user marks an answer as a favourite.
  void logAnswerFavorited() {
    _log('answer_favorited');
  }

  // ─── AI ───────────────────────────────────────────────────────────────────

  /// Successful AI answer with its round-trip latency.
  void logAiLatency({required int latencyMs}) {
    _log('ai_latency', {'latency_ms': latencyMs});
  }

  /// Failed AI call. [errorType]: timeout | http_<code> | empty | exception.
  void logAiError({required String errorType, required int latencyMs}) {
    _log('ai_error', {'error_type': errorType, 'latency_ms': latencyMs});
  }

  // ─── Monetisation ─────────────────────────────────────────────────────────

  /// Fired once per paywall presentation, from RevenueCatPaywallScreen only.
  /// [placement]: daily_limit | answer_unlock | upgrade_button | question_dna.
  void logPaywallShown({required String placement}) {
    _log('paywall_shown', {'placement': placement});
  }

  /// The user closed the paywall without buying.
  void logPaywallDismissed({required String placement}) {
    _log('paywall_dismissed', {'placement': placement});
  }

  /// RevenueCat paywall returned error / notPresented (fallback shown).
  void logPaywallError({required String placement, required String reason}) {
    _log('paywall_error', {'placement': placement, 'reason': reason});
  }

  void logPurchaseCompleted({required String placement}) {
    _log('purchase_completed', {'placement': placement});
  }

  void logPurchaseCancelled({required String placement}) {
    _log('purchase_cancelled', {'placement': placement});
  }

  void logPurchaseFailed({required String placement, required String errorCode}) {
    _log('purchase_failed', {'placement': placement, 'error_code': errorCode});
  }

  void logRestoreResult({required bool restored}) {
    _log('restore_result', {'restored': restored ? 'true' : 'false'});
  }

  /// The user watched the full rewarded ad and earned the bonus question.
  void logRewardedAdWatched() {
    _log('rewarded_ad_watched');
  }

  // ─── Engagement ───────────────────────────────────────────────────────────

  void logNotificationPermission({required bool granted}) {
    _log('notification_permission', {'granted': granted ? 'true' : 'false'});
    setNotificationsProperty(granted);
  }

  void logReviewRequested({required String trigger}) {
    _log('review_requested', {'trigger': trigger});
  }

  // ─── Navigation ───────────────────────────────────────────────────────────

  void logSettingsOpened() {
    _log('settings_opened');
  }

  // ─── Social / Virality ────────────────────────────────────────────────────

  /// Fired when the Question DNA screen loads with enough data to show
  /// oracle insights. [dominantCategory] is null for balanced seekers.
  void logDnaInsightViewed({
    AnswerCategory? dominantCategory,
    required int totalQuestions,
  }) {
    _log('dna_insight_viewed', {
      'dominant_category': dominantCategory?.toJsonValue() ?? 'balanced',
      'total_questions': totalQuestions,
    });
  }

  /// Fired after the native share sheet is closed.
  void logAnswerShared({AnswerCategory? category, required int answerLength}) {
    _log('answer_shared', {
      'category': category?.toJsonValue() ?? 'none',
      'answer_length': answerLength,
    });
  }
}
