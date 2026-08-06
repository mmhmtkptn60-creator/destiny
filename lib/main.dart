import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:destiny/screens/ask_screen.dart';
import 'package:destiny/screens/splash_screen.dart';
import 'package:destiny/services/revenue_cat_service.dart';
import 'package:destiny/services/notification_service.dart';
import 'package:destiny/services/ad_service.dart';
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

    await NotificationService().initialize();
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
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        primaryColor: const Color(0xFFFFD700),
        fontFamily: 'Nunito',
        textTheme: const TextTheme(
          // Büyük başlıklar (Splash, Ana ekran başlıkları)
          displayLarge: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 32),
          displayMedium: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 28),
          displaySmall: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 24),

          // Orta başlıklar (Kart başlıkları, Section başlıkları)
          headlineLarge: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 22),
          headlineMedium: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600, fontSize: 20),
          headlineSmall: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600, fontSize: 18),

          // Küçük başlıklar (Buton metinleri, Liste başlıkları)
          titleLarge: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600, fontSize: 18),
          titleMedium: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600, fontSize: 16),
          titleSmall: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w500, fontSize: 14),

          // Gövde metinleri (Normal içerik)
          bodyLarge: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w500, fontSize: 16),
          bodyMedium: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w400, fontSize: 14),
          bodySmall: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w400, fontSize: 12),

          // Etiketler (Küçük bilgi metinleri)
          labelLarge: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600, fontSize: 14),
          labelMedium: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w500, fontSize: 12),
          labelSmall: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w400, fontSize: 10),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
