import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:destiny/screens/ask_screen.dart';
import 'package:destiny/screens/splash_screen.dart';
import 'package:destiny/services/revenue_cat_service.dart';
import 'package:destiny/services/notification_service.dart';
import 'package:destiny/services/ad_service.dart';
import 'package:destiny/theme/app_theme.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Global navigator key — passed to MaterialApp so that NotificationService
/// can push routes from outside the widget tree (e.g. daily notification tap).
final GlobalKey<NavigatorState> destinyNavigatorKey =
    GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    debugPrint('✅ Firebase başarıyla başlatıldı');

    // Wire the navigation callback BEFORE initialize() so that the first
    // scheduleDailyNotifications() call can already register tap routing.
    NotificationService.onDailyNotificationTap = () {
      destinyNavigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AskScreen()),
        (route) => false,
      );
    };

    // Notification permission is asked after the first answer
    // (AnswerScreen), not on first launch.
    await NotificationService().initialize(requestPermission: false);
  } catch (e) {
    debugPrint('❌ Firebase/Notification hatası: $e');
  }

 
  try {
    await dotenv.load(fileName: ".env");
    debugPrint('✅ .env dosyası yüklendi');
  } catch (e) {
    debugPrint('❌ .env dosyası yüklenemedi: $e');
  }

  try {
    await RevenueCatService().initialize();
    debugPrint('✅ RevenueCat başarıyla başlatıldı');
  } catch (e) {
    debugPrint('❌ RevenueCat başlatma hatası: $e');
  }

  try {
    await AdService().initialize();
    debugPrint('✅ AdMob başarıyla başlatıldı');
  } catch (e) {
    debugPrint('❌ AdMob başlatma hatası: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Destiny',
      debugShowCheckedModeBanner: false,
      navigatorKey: destinyNavigatorKey,
      theme: AppTheme.dark,
      home: const SplashScreen(),
    );
  }
}
