import 'package:destiny/models/answer_category.dart';

class Question {
  final String question;
  final String answer;
  final DateTime timestamp;
  bool isFavorite;
  final AnswerCategory? category;

  Question({
    required this.question,
    required this.answer,
    required this.timestamp,
    this.isFavorite = false,
    this.category,
  });

  Map<String, dynamic> toJson() {
    return {
      'question': question,
      'answer': answer,
      'timestamp': timestamp.toIso8601String(),
      'isFavorite': isFavorite,
      'category': category?.toJsonValue(),
    };
  }

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      question: json['question'],
      answer: json['answer'],
      timestamp: DateTime.parse(json['timestamp']),
      isFavorite: json['isFavorite'] ?? false,
      category: answerCategoryFromJson(json['category'] as String?),
    );
  }
}
