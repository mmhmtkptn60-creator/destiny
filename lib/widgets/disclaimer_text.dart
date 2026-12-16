import 'package:flutter/material.dart';
import 'package:destiny/theme/app_theme.dart';

/// Shown at the bottom of Settings and on the last onboarding slide.
class DisclaimerText extends StatelessWidget {
  static const String text =
      'For entertainment and self-reflection purposes only. '
      'Not professional, financial, medical or legal advice.';

  const DisclaimerText({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: AppText.caption.copyWith(height: 1.45),
    );
  }
}
