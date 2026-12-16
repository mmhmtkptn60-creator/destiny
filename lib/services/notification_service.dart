import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:destiny/services/analytics_service.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:destiny/theme/app_theme.dart';

// ── Top-level handlers — must live outside the class ──────────────────────────

/// FCM background handler — runs in a background isolate.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('🔔 Background FCM message: ${message.messageId}');
}

/// Local notification background response handler — runs in a background isolate.
/// Navigation is intentionally not done here; the cold-start routing in
/// SplashScreen already sends setup-complete users directly to AskScreen.
@pragma('vm:entry-point')
void _onBackgroundNotificationResponse(NotificationResponse response) {
  debugPrint('🔔 Background local notification tapped: ${response.payload}');
}

// ── Message pool ───────────────────────────────────────────────────────────────

class _NotifMessage {
  final String title;
  final String body;
  const _NotifMessage(this.title, this.body);
}

const List<_NotifMessage> _kDailyMessages = [
  _NotifMessage('✨ Your Destiny Awaits', 'A question has been waiting for you all day.'),
  _NotifMessage('🔮 The Oracle Is Listening', 'Perhaps the answer you seek is only one question away.'),
  _NotifMessage('🌙 Evening Reflection', 'What would you ask if you already knew the answer?'),
  _NotifMessage('✨ One Question Remains', 'Your next insight may be closer than you think.'),
  _NotifMessage('🌟 The Stars Are Aligned', 'Tonight\'s energy is perfect for seeking answers.'),
  _NotifMessage('🔮 Wisdom Awaits', 'The universe has something to tell you today.'),
  _NotifMessage('🌙 A Sign Has Appeared', 'Perhaps it\'s time to ask the question you\'ve been holding.'),
  _NotifMessage('✨ Your Path Is Clear', 'One question can illuminate everything.'),
  _NotifMessage('🌟 The Oracle Stirs', 'What has been on your mind today?'),
  _NotifMessage('🔮 Tonight\'s Reading', 'The cosmos has a message for you.'),
  _NotifMessage('🌙 Ask What You Fear', 'The bravest questions lead to the truest answers.'),
  _NotifMessage('✨ A Moment of Clarity', 'Something important awaits your question.'),
  _NotifMessage('🌟 Evening Oracle', 'Step inside and ask what your heart already knows.'),
  _NotifMessage('🔮 The Veil Is Thin', 'Your question will find its answer tonight.'),
  _NotifMessage('🌙 Trust the Journey', 'The right question opens every door.'),
  _NotifMessage('✨ The Stars Remember', 'Tonight, what do you need to know?'),
  _NotifMessage('🌟 Seek and You\'ll Find', 'The oracle is ready when you are.'),
  _NotifMessage('🔮 Your Daily Reading', 'Don\'t let today pass without asking.'),
  _NotifMessage('🌙 What Lies Ahead', 'One question stands between you and clarity.'),
  _NotifMessage('✨ Listen Closely', 'The universe whispers to those who ask.'),
  _NotifMessage('🌟 A Path Unfolds', 'What question has been following you today?'),
  _NotifMessage('🔮 Speak Your Truth', 'The oracle only answers those who dare to ask.'),
  _NotifMessage('🌙 Quiet the Mind', 'In stillness, the right question always appears.'),
  _NotifMessage('✨ The Answer Is Near', 'Your oracle awaits. What will you ask?'),
  _NotifMessage('🌟 Evening Whispers', 'Something in the cosmos is ready to speak.'),
  _NotifMessage('🔮 Beyond the Veil', 'Tonight\'s energy holds special significance for seekers.'),
  _NotifMessage('🌙 A Question Unanswered', 'There is still time to ask what matters most.'),
  _NotifMessage('✨ The Oracle Beckons', 'Your daily insight is one question away.'),
  _NotifMessage('🌟 Destiny Speaks', 'What guidance do you seek for tomorrow?'),
  _NotifMessage('🔮 The Final Hour', 'The day is not over. What will you ask Destiny?'),
];

// ── Service ────────────────────────────────────────────────────────────────────

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Set this from main.dart after wiring the MaterialApp navigator key.
  /// Called when a daily notification is tapped while the app is running.
  /// Example:
  ///   NotificationService.onDailyNotificationTap = () =>
  ///       navigatorKey.currentState?.pushAndRemoveUntil(...);
  static VoidCallback? onDailyNotificationTap;

  bool _isInitialized = false;

  // Daily notification IDs occupy the range [100, 129].
  static const int _dailyNotifBaseId = 100;
  static const int _dailyNotifCount = 30;
  static const int _dailyHour = 18;
  static const int _dailyMinute = 0;
  static const String _prefMessageIndex = 'notification_message_index';

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Call once from main() after Firebase.initializeApp().
  /// [navigatorKey] should be the same key passed to MaterialApp — required for
  /// navigation when a notification is tapped while the app is in the foreground
  /// or background.
  Future<void> initialize({
    bool requestPermission = true,
  }) async {
    if (_isInitialized) return;

    // ── Timezone setup ─────────────────────────────────────────────────────
    // flutter_timezone was removed (V1 Registrar API, incompatible with V2
    // embedding). We derive the local timezone name from the system UTC offset
    // via dart:core — no native plugin required.
    try {
      tzdata.initializeTimeZones();
      _setLocalTimezone();
    } catch (e) {
      debugPrint('⚠️ Timezone init error (falling back to UTC): $e');
    }

    // ── Firebase Messaging ─────────────────────────────────────────────────
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    if (requestPermission) {
      await _requestFCMPermission();
    }

    // ── Local notifications ────────────────────────────────────────────────
    await _initializeLocalNotifications();

    // ── FCM handlers ───────────────────────────────────────────────────────
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleFCMNotificationTap);

    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleFCMNotificationTap(initialMessage);
    }

    await _getAndSaveToken();
    _messaging.onTokenRefresh.listen(_saveToken);
    await subscribeToTopic('all_users');

    // ── Daily scheduled notifications ──────────────────────────────────────
    await scheduleDailyNotifications();

    _isInitialized = true;
    debugPrint('✅ NotificationService initialized');
  }

  /// Schedule the next 30 days of daily notifications at 18:00 local time.
  /// Messages rotate through the 30-entry pool.
  /// Re-scheduling is only triggered when fewer than 7 pending daily
  /// notifications remain — preventing unnecessary rescheduling on every launch.
  Future<void> scheduleDailyNotifications() async {
    try {
      // Count how many daily notifications are still pending
      final pending = await _localNotifications.pendingNotificationRequests();
      final dailyPending = pending
          .where((n) =>
              n.id >= _dailyNotifBaseId &&
              n.id < _dailyNotifBaseId + _dailyNotifCount)
          .length;

      if (dailyPending >= 7) {
        debugPrint(
            '📅 $dailyPending daily notifications already pending — skipping reschedule');
        return;
      }

      debugPrint('📅 Scheduling next $_dailyNotifCount daily notifications…');

      // Cancel any remaining old ones before rescheduling
      for (int i = _dailyNotifBaseId;
          i < _dailyNotifBaseId + _dailyNotifCount;
          i++) {
        await _localNotifications.cancel(i);
      }

      final prefs = await SharedPreferences.getInstance();
      final startIndex = prefs.getInt(_prefMessageIndex) ?? 0;
      final now = tz.TZDateTime.now(tz.local);
      int scheduled = 0;

      for (int day = 0; day < _dailyNotifCount; day++) {
        final msgIndex = (startIndex + day) % _kDailyMessages.length;
        final msg = _kDailyMessages[msgIndex];

        // Calculate the target time: today+day at 18:00 local
        var target = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day,
          _dailyHour,
          _dailyMinute,
        ).add(Duration(days: day));

        // If the slot for today has already passed, shift to tomorrow
        if (day == 0 && target.isBefore(now)) {
          target = target.add(const Duration(days: 1));
        }

        await _localNotifications.zonedSchedule(
          _dailyNotifBaseId + day,
          msg.title,
          msg.body,
          target,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'destiny_daily',
              'Daily Oracle Reminders',
              channelDescription:
                  'A daily reminder from Destiny to ask your question',
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/app_icon',
              color: AppColors.gold,
              enableLights: true,
              enableVibration: true,
            ),
            iOS: const DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: false,
              presentSound: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: 'daily_notification',
        );
        scheduled++;
      }

      // Advance the rotation index for the next scheduling cycle
      await prefs.setInt(
        _prefMessageIndex,
        (startIndex + _dailyNotifCount) % _kDailyMessages.length,
      );

      debugPrint('✅ Scheduled $scheduled daily notifications (18:00 local)');
    } catch (e) {
      debugPrint('❌ scheduleDailyNotifications error: $e');
    }
  }

  /// Cancel all scheduled daily notifications (e.g. user opts out).
  Future<void> cancelDailyNotifications() async {
    for (int i = _dailyNotifBaseId;
        i < _dailyNotifBaseId + _dailyNotifCount;
        i++) {
      await _localNotifications.cancel(i);
    }
    debugPrint('🗑 Daily notifications cancelled');
  }

  /// Returns the number of currently pending daily notifications.
  Future<int> pendingDailyNotificationCount() async {
    final pending = await _localNotifications.pendingNotificationRequests();
    return pending
        .where((n) =>
            n.id >= _dailyNotifBaseId &&
            n.id < _dailyNotifBaseId + _dailyNotifCount)
        .length;
  }

  // ── FCM public helpers ─────────────────────────────────────────────────────

  Future<void> requestPermission() async {
    await _requestFCMPermission();
    await _getAndSaveToken();
  }

  static const String _permissionAskedKey = 'notification_permission_asked';

  /// Asks for notification permission once, after the user has seen their
  /// first answer (instead of on the very first app launch).
  Future<void> requestPermissionAfterFirstAnswer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_permissionAskedKey) ?? false) return;
      await prefs.setBool(_permissionAskedKey, true);

      final status = await _requestFCMPermission();
      final granted = status == AuthorizationStatus.authorized ||
          status == AuthorizationStatus.provisional;
      AnalyticsService().logNotificationPermission(granted: granted);
      if (granted) await _getAndSaveToken();
    } catch (e) {
      debugPrint('⚠️ requestPermissionAfterFirstAnswer error: $e');
    }
  }

  Future<String?> getToken() async => await _messaging.getToken();

  Future<void> subscribeToTopic(String topic) async {
    try {
      await _messaging.subscribeToTopic(topic).timeout(
        const Duration(seconds: 5),
        onTimeout: () => debugPrint('⚠️ Topic subscription timeout: $topic'),
      );
      debugPrint('📬 Subscribed to: $topic');
    } catch (e) {
      debugPrint('⚠️ Topic subscription error: $e');
    }
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    await _messaging.unsubscribeFromTopic(topic);
    debugPrint('📭 Unsubscribed from: $topic');
  }

  Future<void> cancelAllNotifications() async {
    await _localNotifications.cancelAll();
  }

  // ── Private: Timezone detection (no external plugin) ──────────────────────

  /// Resolves the device's local timezone from the UTC offset reported by
  /// dart:core and sets [tz.local] accordingly.
  ///
  /// Uses standard POSIX `Etc/GMT±X` identifiers for whole-hour offsets and
  /// a curated map for the common non-whole-hour zones. Falls back to UTC if
  /// the offset cannot be mapped (should never happen with current tzdata).
  ///
  /// Limitation: Etc/GMT zones do not observe DST. Users on DST-observing
  /// clocks may see at most one notification off by an hour during a
  /// clock-change week within the 30-day schedule window.
  static void _setLocalTimezone() {
    final offset = DateTime.now().timeZoneOffset;
    final totalMinutes = offset.inMinutes;
    final hours = offset.inHours;
    final remainingMinutes = totalMinutes.abs() % 60;

    final String tzName;
    if (remainingMinutes == 0) {
      // Whole-hour offset — Etc/GMT signs are inverted vs. civil convention:
      //   UTC+3 (east) → Etc/GMT-3
      //   UTC-5 (west) → Etc/GMT+5
      if (hours == 0) {
        tzName = 'UTC';
      } else if (hours > 0) {
        tzName = 'Etc/GMT-$hours';
      } else {
        tzName = 'Etc/GMT+${hours.abs()}';
      }
    } else {
      tzName = _halfHourZone(hours, remainingMinutes);
    }

    try {
      tz.setLocalLocation(tz.getLocation(tzName));
      debugPrint('🕐 Timezone set to: $tzName (offset ${offset.inHours}h${remainingMinutes > 0 ? '${remainingMinutes}m' : ''})');
    } catch (e) {
      tz.setLocalLocation(tz.UTC);
      debugPrint('⚠️ Timezone lookup failed for "$tzName", using UTC: $e');
    }
  }

  /// Maps the handful of non-whole-hour UTC offsets to their canonical
  /// IANA zone name. Falls back to the nearest whole-hour Etc/GMT zone.
  static String _halfHourZone(int hours, int remainingMinutes) {
    // Key: (hoursFromUtc, extraMinutes)
    const zones = <(int, int), String>{
      (5, 30):   'Asia/Kolkata',       // India Standard Time   UTC+5:30
      (5, 45):   'Asia/Kathmandu',     // Nepal Time            UTC+5:45
      (6, 30):   'Asia/Yangon',        // Myanmar Time          UTC+6:30
      (9, 30):   'Australia/Darwin',   // ACST (no DST)         UTC+9:30
      (10, 30):  'Australia/Lord_Howe',// Lord Howe Island      UTC+10:30
      (12, 45):  'Pacific/Chatham',    // Chatham Standard Time UTC+12:45
      (-3, 30):  'America/St_Johns',   // Newfoundland Standard UTC-3:30
      (-9, 30):  'Pacific/Marquesas',  // Marquesas Time        UTC-9:30
    };

    final key = (hours, remainingMinutes);
    if (zones.containsKey(key)) return zones[key]!;

    // Unknown fractional offset: round to nearest whole hour
    final rounded = hours + (remainingMinutes >= 30 ? (hours >= 0 ? 1 : -1) : 0);
    if (rounded == 0) return 'UTC';
    return rounded > 0 ? 'Etc/GMT-$rounded' : 'Etc/GMT+${rounded.abs()}';
  }

  // ── Private: Permissions ───────────────────────────────────────────────────

  Future<AuthorizationStatus> _requestFCMPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    debugPrint('🔔 FCM permission: ${settings.authorizationStatus}');
    return settings.authorizationStatus;
  }

  // ── Private: Local notifications init ─────────────────────────────────────

  Future<void> _initializeLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/app_icon');
    const iosSettings = DarwinInitializationSettings(
      // Permission is requested after the first answer, not at launch.
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
      onDidReceiveBackgroundNotificationResponse: _onBackgroundNotificationResponse,
    );

    // Create Android notification channels
    if (Platform.isAndroid) {
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      // FCM foreground channel (existing)
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          'destiny_channel',
          'Destiny Notifications',
          description: 'Notifications from Destiny app',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );

      // Daily reminder channel (new)
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          'destiny_daily',
          'Daily Oracle Reminders',
          description: 'A daily reminder from Destiny to ask your question',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
          enableLights: true,
          ledColor: AppColors.gold,
        ),
      );
    }
  }

  // ── Private: Notification tap routing ─────────────────────────────────────

  void _onNotificationTap(NotificationResponse response) {
    debugPrint('🔔 Notification tapped: payload=${response.payload}');
    if (response.payload == 'daily_notification') {
      _navigateToAskScreen();
    }
  }

  void _navigateToAskScreen() {
    final callback = NotificationService.onDailyNotificationTap;
    if (callback != null) {
      callback();
    } else {
      // Cold start: SplashScreen already routes setup-complete users to AskScreen.
      debugPrint('ℹ️ onDailyNotificationTap not registered — cold start routing will handle it');
    }
  }

  // ── Private: FCM handlers ──────────────────────────────────────────────────

  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('🔔 Foreground FCM: ${message.notification?.title}');
    final notification = message.notification;
    if (notification != null) {
      _showFCMLocalNotification(
        title: notification.title ?? 'Destiny',
        body: notification.body ?? '',
        payload: message.data.toString(),
      );
    }
  }

  void _handleFCMNotificationTap(RemoteMessage message) {
    debugPrint('🔔 FCM notification tapped: ${message.data}');
  }

  Future<void> _showFCMLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'destiny_channel',
      'Destiny Notifications',
      channelDescription: 'Notifications from Destiny app',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      icon: '@mipmap/app_icon',
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: false,
      presentSound: true,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(android: androidDetails, iOS: iosDetails),
      payload: payload,
    );
  }

  // ── Private: FCM token ─────────────────────────────────────────────────────

  Future<void> _getAndSaveToken() async {
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await _saveToken(token);
        debugPrint('🔑 FCM Token saved');      }
    } catch (e) {
      debugPrint('❌ FCM token error: $e');
    }
  }

  Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fcm_token', token);
  }

}
