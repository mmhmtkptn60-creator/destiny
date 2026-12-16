import 'package:flutter/material.dart';
import 'package:destiny/theme/app_theme.dart';
import 'package:destiny/widgets/cosmic_background.dart';

class PremiumLoadingScreen extends StatelessWidget {
  final Widget child;
  
  const PremiumLoadingScreen({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Future.delayed(const Duration(seconds: 2)),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          return child;
        }
        return AppScaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.workspace_premium,
                  color: AppColors.gold,
                  size: 60,
                ),
                const SizedBox(height: 40),
                const Text(
                  'Preparing Premium Features',
                  style: AppText.screenTitle,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Text(
                  'Discover the power of AI',
                  style: AppText.body.muted,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 60),
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.gold, width: 2),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(15.0),
                    child: CircularProgressIndicator(
                      color: AppColors.gold,
                      strokeWidth: 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

