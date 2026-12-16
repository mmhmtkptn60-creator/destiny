import 'dart:math';

class QuestionValidator {
  static const int _minLength = 3; // Tek kelimeyi engelle
  static const int _maxLength = 200;

  // Küfür ve uygunsuz kelimeler listesi (örnek olarak basit tutuldu)
  static const List<String> _bannedWords = [
    'fuck', 'shit', 'damn', 'bitch', 'ass', 'dick', 'bastard',
    // Türkçe küfürler de eklenebilir
  ];

  static ValidationResult validateQuestion(String question) {
    // Trim and convert to lowercase for consistent checking
    question = question.trim().toLowerCase();

    // Check minimum length and word count
    if (question.length < _minLength || question.split(' ').length < 2) {
      return ValidationResult(
        isValid: false,
        message: 'Please ask a proper question with at least two words.'
      );
    }

    // Check maximum length
    if (question.length > _maxLength) {
      return ValidationResult(
        isValid: false,
        message: 'Your question is too long. Please keep it shorter.'
      );
    }

    // Split into words and check each word
    List<String> words = question.split(RegExp(r'[,\s!?.]+'));
    for (var word in words) {
      // Check for banned words
      if (_bannedWords.contains(word)) {
        return ValidationResult(
          isValid: false,
          message: 'Please keep your questions appropriate.'
        );
      }
    }

    // Check for repetitive characters (like "aaaaaa" or "!!!!!!!")
    RegExp repetitive = RegExp(r'(.)\1{4,}');
    if (repetitive.hasMatch(question)) {
      return ValidationResult(
        isValid: false,
        message: 'Please avoid repetitive characters.'
      );
    }

    // If all checks pass
    return ValidationResult(
      isValid: true,
      message: ''
    );
  }

  static const List<String> _examples = [
      "Should I take this new job opportunity?",
      "Will I find love this year?",
      "Should I move to a different city?",
      "Is this the right time to start a business?",
      "Should I pursue higher education?",
      "Will my relationship lead to marriage?",
      "Should I make this important investment?",
      "Is this the right path for my career?",
    ];

  /// Returns a random example question.
  static String getExampleQuestion() {
    return _examples[Random().nextInt(_examples.length)];
  }

  /// Returns [count] distinct random example questions.
  static List<String> getExampleQuestions(int count) {
    final shuffled = List<String>.of(_examples)..shuffle();
    return shuffled.take(count).toList();
  }
}

class ValidationResult {
  final bool isValid;
  final String message;

  ValidationResult({
    required this.isValid,
    required this.message,
  });
}
