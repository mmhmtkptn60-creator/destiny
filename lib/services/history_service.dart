import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:destiny/models/question_model.dart';

class HistoryService {
  static const String _key = 'question_history';

  static Future<List<Question>> getHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? historyJson = prefs.getString(_key);
      
      if (historyJson == null || historyJson.isEmpty) {
        return [];
      }
      
      final List<dynamic> decoded = json.decode(historyJson);
      return decoded
          .map((item) => Question.fromJson(Map<String, dynamic>.from(item)))
          .toList()
          .cast<Question>();
    } catch (e) {
      debugPrint('Error loading history: $e');
      return [];
    }
  }

  static Future<List<Question>> getFavorites() async {
    final history = await getHistory();
    return history.where((question) => question.isFavorite).toList();
  }

  static Future<void> addQuestion(Question question) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<Question> history = await getHistory();
      
      history.insert(0, question);
      
      final String encoded = json.encode(
        history.map((q) => q.toJson()).toList(),
      );
      await prefs.setString(_key, encoded);
    } catch (e) {
      debugPrint('Error adding question: $e');
    }
  }

  static Future<void> updateQuestion(int index, Question question) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<Question> history = await getHistory();
      
      if (index >= 0 && index < history.length) {
        history[index] = question;
        
        final String encoded = json.encode(
          history.map((q) => q.toJson()).toList(),
        );
        await prefs.setString(_key, encoded);
      }
    } catch (e) {
      debugPrint('Error updating question: $e');
    }
  }

  static Future<void> deleteQuestion(int index) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<Question> history = await getHistory();
      
      if (index >= 0 && index < history.length) {
        history.removeAt(index);
        
        final String encoded = json.encode(
          history.map((q) => q.toJson()).toList(),
        );
        await prefs.setString(_key, encoded);
      }
    } catch (e) {
      debugPrint('Error deleting question: $e');
    }
  }
}