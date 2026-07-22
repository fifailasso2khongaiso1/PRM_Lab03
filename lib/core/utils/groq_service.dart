import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// Groq (OpenAI-compatible) chat completions — used to summarize and
/// translate a publication's abstract into Vietnamese.
class GroqService {
  const GroqService();

  static const _endpoint = 'https://api.groq.com/openai/v1/chat/completions';
  static const _model = 'llama-3.3-70b-versatile';

  bool get isConfigured =>
      (dotenv.env['GROQ_API_KEY']?.trim().isNotEmpty ?? false);

  Future<String> summarizeAndTranslate({
    required String title,
    required String abstractText,
  }) async {
    final apiKey = dotenv.env['GROQ_API_KEY']?.trim();
    if (apiKey == null || apiKey.isEmpty) {
      throw StateError('Groq API key is not configured (see .env).');
    }

    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': _model,
        'temperature': 0.3,
        'messages': [
          {
            'role': 'system',
            'content':
                'Bạn là trợ lý học thuật. Hãy tóm tắt ngắn gọn (khoảng 4-6 câu) '
                'nội dung bài báo khoa học sau bằng tiếng Việt, giữ đúng các '
                'thuật ngữ chuyên ngành quan trọng (có thể giữ nguyên tiếng Anh '
                'nếu không có từ tương đương rõ ràng). Chỉ trả về đoạn tóm tắt '
                'tiếng Việt, không thêm lời dẫn hay tiêu đề.',
          },
          {
            'role': 'user',
            'content': 'Tiêu đề: $title\n\nAbstract:\n$abstractText',
          },
        ],
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Groq API error ${response.statusCode}: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = data['choices'] as List?;
    if (choices == null || choices.isEmpty) {
      throw Exception('Groq returned an empty response.');
    }
    final message = (choices.first as Map<String, dynamic>)['message']
        as Map<String, dynamic>?;
    final content = message?['content'] as String?;
    if (content == null || content.trim().isEmpty) {
      throw Exception('Groq returned an empty response.');
    }
    return content.trim();
  }
}
