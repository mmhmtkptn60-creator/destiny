import 'package:flutter/material.dart';
import 'package:destiny/theme/app_theme.dart';

class PremiumBadge extends StatelessWidget {
  final bool isPremium;
  final VoidCallback? onTap;

  const PremiumBadge({
    super.key,
    required this.isPremium,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (!isPremium) return const SizedBox.shrink();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.gold,
          borderRadius: BorderRadius.circular(AppRadius.card),
          boxShadow: AppDecorations.goldGlow(blur: 8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.workspace_premium,
              color: AppColors.onGold,
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(
              'PREMIUM',
              style: AppText.caption.bold.onGold.copyWith(letterSpacing: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small "Upgrade" pill shown in the app bar.
class PremiumUpgradeButton extends StatelessWidget {
  final VoidCallback onTap;

  const PremiumUpgradeButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.goldSoft,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.gold),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star, color: AppColors.gold, size: 16),
            const SizedBox(width: 4),
            Text('Upgrade', style: AppText.caption.semiBold.gold),
          ],
        ),
      ),
    );
  }
}
