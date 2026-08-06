import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AIService {
  static final AIService _instance = AIService._internal();
  
  // Firebase Functions URL
  static const String _functionUrl = 'https://getgeminiresponse-qy4rajhadq-uc.a.run.app';

  factory AIService() {
    return _instance;
  }

  AIService._internal();

  Future<String> generateResponse(String question) async {
    try {
      debugPrint('generateResponse çağrıldı - Firebase Functions kullanılıyor');
      
      // Soruyu hazırla - Premium AI Oracle prompt
      final prompt = '''
You are the AI Oracle - a wise, mystical fortune teller who speaks with poetic wisdom.

RULES:
1. Give responses that are 2-3 sentences long (20-40 words total)
2. Use mystical, wise, and poetic language
3. Be encouraging but mysterious
4. Speak like an ancient oracle sharing sacred wisdom
5. DO NOT start with "A:" or any prefix - just give the answer directly
6. Reference cosmic elements: stars, fate, destiny, universe, path, heart, soul

TONE EXAMPLES:
Question: "Should I take this new job?"
Answer: "Wisdom's gates open to those who seek with intention. The path you are considering may lead to growth, but only if you trust your inner voice."

Question: "Will I find love?"
Answer: "The stars have already written your story of connection. Open your heart to the unexpected, for love often arrives when the soul is ready, not when the mind demands."

Question: "Should I move abroad?"
Answer: "Distant horizons call to those brave enough to listen. Your spirit yearns for expansion, and the universe rewards those who follow their deepest calling."

Question: "Will I succeed?"
Answer: "Success awaits those who walk with purpose and patience. The cosmos align in favor of the determined soul - trust your journey and let destiny unfold."

Now provide a mystical, wise answer (2-3 sentences) for this question:
$question
''';

      debugPrint('Firebase Functions\'a istek gönderiliyor...');
      
      final response = await http.post(
        Uri.parse(_functionUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'prompt': prompt,
        }),
      );

      debugPrint('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final result = data['result'] as String?;
        
        if (result != null && result.isNotEmpty) {
          debugPrint('Başarılı yanıt alındı!');
          // "A:" veya "Answer:" gibi prefix'leri temizle
          String cleanedResult = result.trim();
          if (cleanedResult.startsWith('A:')) {
            cleanedResult = cleanedResult.substring(2).trim();
          } else if (cleanedResult.startsWith('Answer:')) {
            cleanedResult = cleanedResult.substring(7).trim();
      }
          // Tırnak işaretlerini kaldır (başta ve sonda)
          if (cleanedResult.startsWith('"') || cleanedResult.startsWith("'")) {
            cleanedResult = cleanedResult.substring(1);
          }
          if (cleanedResult.endsWith('"') || cleanedResult.endsWith("'")) {
            cleanedResult = cleanedResult.substring(0, cleanedResult.length - 1);
          }
          return cleanedResult;
        } else {
          debugPrint('UYARI: Boş yanıt döndü');
          return 'The universe remains silent. Please try again.';
        }
      } else {
        debugPrint('HATA: ${response.statusCode} - ${response.body}');
        return 'An error occurred while consulting the oracle. Please try again.';
      }
    } catch (e, stackTrace) {
      debugPrint('=== Firebase Functions HATA ===');
      debugPrint('Hata: $e');
      debugPrint('Stack trace: $stackTrace');
      debugPrint('===============================');
      
      return 'An error occurred while consulting the AI oracle. Please try again.';
    }
  }

  Future<bool> isAPIKeyValid() async {
    try {
      final response = await http.post(
        Uri.parse(_functionUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'prompt': 'Test connection',
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
