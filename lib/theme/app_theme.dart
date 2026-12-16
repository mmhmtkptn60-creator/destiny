import 'package:flutter/material.dart';

/// Single source of truth for the app's look: colours, gradients, text styles
/// and shared decorations. Screens must not define their own colour codes.
abstract final class AppColors {
  // Background gradient
  static const Color backgroundTop = Color(0xFF0D0A1F);
  static const Color backgroundBottom = Color(0xFF1E0F3D);

  // Cards & inputs
  static const Color cardSolid = Color(0xFF2A1B4E);
  static const Color card = Color(0xB32A1B4E); // cardSolid at 70%
  static const Color cardBorder = Color(0x33F5C431); // gold at 20%

  // Accent
  static const Color gold = Color(0xFFF5C431);
  static const Color goldLight = Color(0xFFFFE9A8);
  static const Color goldSoft = Color(0x1FF5C431); // gold at 12%
  static const Color onGold = Color(0xFF1A1030);

  // Text
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB8A9D9);

  // Status
  static const Color danger = Color(0xFFFF6B7A);
  static const Color dangerSurface = Color(0xFFB3293B);
  static const Color success = Color(0xFF2E9E6B);
  static const Color growth = Color(0xFF9BE5B4);
  static const Color disabled = Color(0xFF4A3D6B);

  // Dark veil over blurred (locked) content
  static const Color veil = Color(0x990D0A1F);

  // Question categories
  static const Color categoryLove = Color(0xFFE91E63);
  static const Color categoryCareer = Color(0xFF42A5F5);
  static const Color categoryMoney = Color(0xFF66BB6A);
  static const Color categoryEducation = Color(0xFFAB47BC);
  static const Color categoryGrowth = Color(0xFFFF9800);
}

abstract final class AppGradients {
  static const LinearGradient background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.backgroundTop, AppColors.backgroundBottom],
  );

  /// Gold sheen for headline text (used through a ShaderMask).
  static const LinearGradient goldText = LinearGradient(
    colors: [AppColors.gold, AppColors.goldLight, AppColors.gold],
  );
}

abstract final class AppRadius {
  static const double card = 20;
  static const double button = 30;
}

abstract final class AppDecorations {
  /// Standard card / input surface.
  static const BoxDecoration card = BoxDecoration(
    color: AppColors.card,
    borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
    border: Border.fromBorderSide(BorderSide(color: AppColors.cardBorder)),
  );

  /// Bar docked to the bottom of a screen (chat inputs).
  static const BoxDecoration bottomBar = BoxDecoration(
    color: AppColors.card,
    border: Border(top: BorderSide(color: AppColors.cardBorder)),
  );

  /// Soft gold glow behind highlighted elements.
  static List<BoxShadow> goldGlow({double blur = 16, double spread = 1}) => [
        BoxShadow(
          color: AppColors.gold.withValues(alpha: 0.35),
          blurRadius: blur,
          spreadRadius: spread,
        ),
      ];
}

abstract final class AppText {
  static const String _sans = 'Nunito';
  static const String _serif = 'PlayfairDisplay';

  static const TextStyle hero = TextStyle(
    fontFamily: _sans,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );
  static const TextStyle display = TextStyle(
    fontFamily: _sans,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );

  /// App bar and section headlines.
  static const TextStyle screenTitle = TextStyle(
    fontFamily: _sans,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.gold,
  );
  static const TextStyle heading = TextStyle(
    fontFamily: _sans,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );
  static const TextStyle title = TextStyle(
    fontFamily: _sans,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const TextStyle body = TextStyle(
    fontFamily: _sans,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );
  static const TextStyle bodySmall = TextStyle(
    fontFamily: _sans,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: _sans,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static const TextStyle label = TextStyle(
    fontFamily: _sans,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
  );

  /// The oracle's answer. The variable font needs the explicit `wght` axis.
  /// Scripts it does not cover (e.g. Greek) fall back to the system serif.
  static const TextStyle answer = TextStyle(
    fontFamily: _serif,
    fontFamilyFallback: ['serif'],
    fontSize: 23,
    height: 1.5,
    letterSpacing: 0.2,
    fontWeight: FontWeight.w500,
    fontVariations: [FontVariation('wght', 500)],
    color: AppColors.textPrimary,
  );
}

extension AppTextTone on TextStyle {
  TextStyle get primary => copyWith(color: AppColors.textPrimary);
  TextStyle get muted => copyWith(color: AppColors.textSecondary);
  TextStyle get gold => copyWith(color: AppColors.gold);
  TextStyle get onGold => copyWith(color: AppColors.onGold);

  TextStyle get medium => copyWith(fontWeight: FontWeight.w500);
  TextStyle get semiBold => copyWith(fontWeight: FontWeight.w600);
  TextStyle get bold => copyWith(fontWeight: FontWeight.w700);
  TextStyle get heavy => copyWith(fontWeight: FontWeight.w800);
}

abstract final class AppTheme {
  static final ThemeData dark = ThemeData(
    brightness: Brightness.dark,
    fontFamily: 'Nunito',
    primaryColor: AppColors.gold,
    scaffoldBackgroundColor: AppColors.backgroundTop,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.gold,
      onPrimary: AppColors.onGold,
      secondary: AppColors.gold,
      onSecondary: AppColors.onGold,
      surface: AppColors.backgroundTop,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      error: AppColors.danger,
      outline: AppColors.cardBorder,
    ),
    textTheme: const TextTheme(
      displayLarge: AppText.hero,
      displayMedium: AppText.display,
      displaySmall: AppText.screenTitle,
      headlineMedium: AppText.heading,
      titleLarge: AppText.title,
      titleMedium: AppText.body,
      bodyLarge: AppText.body,
      bodyMedium: AppText.bodySmall,
      bodySmall: AppText.caption,
      labelSmall: AppText.label,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: AppColors.gold),
      titleTextStyle: AppText.screenTitle,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.onGold,
        disabledBackgroundColor: AppColors.disabled,
        disabledForegroundColor: AppColors.textSecondary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.cardSolid,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: AppText.heading,
      contentTextStyle: AppText.body.muted,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.cardSolid,
      contentTextStyle: AppText.bodySmall.primary,
    ),
    progressIndicatorTheme:
        const ProgressIndicatorThemeData(color: AppColors.gold),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.gold,
      selectionHandleColor: AppColors.gold,
      selectionColor: AppColors.cardBorder,
    ),
  );
}
