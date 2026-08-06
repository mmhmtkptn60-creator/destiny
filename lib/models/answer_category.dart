import 'package:flutter/material.dart';

enum AnswerCategory { love, career, money, education, personalGrowth }

extension AnswerCategoryExtension on AnswerCategory {
  String get label {
    switch (this) {
      case AnswerCategory.love:
        return 'Love';
      case AnswerCategory.career:
        return 'Career';
      case AnswerCategory.money:
        return 'Money';
      case AnswerCategory.education:
        return 'Education';
      case AnswerCategory.personalGrowth:
        return 'Personal Growth';
    }
  }

  String get emoji {
    switch (this) {
      case AnswerCategory.love:
        return '❤️';
      case AnswerCategory.career:
        return '💼';
      case AnswerCategory.money:
        return '💰';
      case AnswerCategory.education:
        return '🎓';
      case AnswerCategory.personalGrowth:
        return '🌱';
    }
  }

  /// Accent colour used for selected chip background and history badges.
  Color get accentColor {
    switch (this) {
      case AnswerCategory.love:
        return const Color(0xFFE91E63);
      case AnswerCategory.career:
        return const Color(0xFF42A5F5);
      case AnswerCategory.money:
        return const Color(0xFF66BB6A);
      case AnswerCategory.education:
        return const Color(0xFFAB47BC);
      case AnswerCategory.personalGrowth:
        return const Color(0xFFFF9800);
    }
  }

  /// Serialise to the JSON string stored in SharedPreferences history.
  String toJsonValue() => name;
}

/// Deserialise a category from JSON. Returns null for missing/unknown values,
/// which ensures old history entries without a category field load safely.
AnswerCategory? answerCategoryFromJson(String? value) {
  if (value == null) return null;
  return AnswerCategory.values
      .where((e) => e.name == value)
      .firstOrNull;
}
