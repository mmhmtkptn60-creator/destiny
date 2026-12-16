import 'package:flutter/material.dart';
import 'package:destiny/screens/onboarding_screen.dart';
import 'package:destiny/screens/ask_screen.dart';
import 'package:destiny/services/analytics_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/cosmic_background.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    AnalyticsService().logAppOpen();
    _checkSetupStatus();
  }

  Future<void> _checkSetupStatus() async {
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;

    final prefs = await SharedPreferences.getInstance();
    final hasCompletedSetup = prefs.getBool('has_completed_setup') ?? false;

    if (!mounted) return;
    
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => hasCompletedSetup 
          ? const AskScreen() 
          : const OnboardingScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: Center(
        child: Image.asset(
          'assets/images/logo.png',
          width: MediaQuery.sizeOf(context).width * 0.85,
          errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.auto_awesome,
            size: 150,
            color: AppColors.gold,
          ),
        ),
      ),
    );
  }
}
