import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:destiny/models/answer_category.dart';
import 'package:destiny/services/answer_pool_service.dart';
import 'package:destiny/services/analytics_service.dart';

/// Calls the `getOracleAnswer` Cloud Function.
///
/// The prompt lives on the server. The app only sends structured data:
/// `{v, question, locale, name?, zodiac?, category?}`.
class AIService {
  static final AIService _instance = AIService._internal();
  factory AIService() => _instance;
  AIService._internal();

  /// v2 endpoint (structured input). Cloud Run URL of the `getOracleAnswer`
  /// function in us-central1 — verify after the first deploy.
  static const String _functionUrl =
      'https://getoracleanswer-qy4rajhadq-uc.a.run.app';

  static const int _apiVersion = 2;
  static const Duration _timeout = Duration(seconds: 20);

  static const String errorAnswer =
      'An error occurred while consulting the AI oracle. Please try again.';

  Future<String> generateResponse(
    String question, {
    AnswerCategory? category,
  }) async {
    final stopwatch = Stopwatch()..start();
    void fail(String type) => AnalyticsService().logAiError(
          errorType: type,
          latencyMs: stopwatch.elapsedMilliseconds,
        );

    try {
      final prefs = await SharedPreferences.getInstance();
      final name = prefs.getString('user_name')?.trim();
      final zodiac =
          AnswerPoolService.deriveZodiac(prefs.getString('user_birthday'));

      final body = <String, Object>{
        'v': _apiVersion,
        'question': question.trim(),
        'locale': PlatformDispatcher.instance.locale.toLanguageTag(),
        if (name != null && name.isNotEmpty) 'name': name.split(' ').first,
        if (zodiac != null) 'zodiac': zodiac,
        if (category != null) 'category': category.toJsonValue(),
      };

      final response = await http
          .post(
            Uri.parse(_functionUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final result = (data['result'] as String?)?.trim();
        if (result != null && result.isNotEmpty) {
          AnalyticsService()
              .logAiLatency(latencyMs: stopwatch.elapsedMilliseconds);
          return _clean(result);
        }
        debugPrint('AIService: empty result');
        fail('empty');
        return errorAnswer;
      }

      debugPrint('AIService HTTP ${response.statusCode}: ${response.body}');
      fail('http_${response.statusCode}');
      return errorAnswer;
    } on TimeoutException {
      debugPrint('AIService timeout');
      fail('timeout');
      return errorAnswer;
    } catch (e) {
      debugPrint('AIService error: $e');
      fail('exception');
      return errorAnswer;
    }
  }

  /// Defensive cleanup; the server already strips prefixes and quotes.
  String _clean(String text) {
    var result = text;
    if (result.startsWith('A:')) {
      result = result.substring(2).trim();
    } else if (result.startsWith('Answer:')) {
      result = result.substring(7).trim();
    }
    if (result.startsWith('"') || result.startsWith("'")) {
      result = result.substring(1);
    }
    if (result.endsWith('"') || result.endsWith("'")) {
      result = result.substring(0, result.length - 1);
    }
    return result.trim();
  }
}
