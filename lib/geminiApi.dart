import 'package:flutter_gemini/flutter_gemini.dart';

class GeminiApiService {
  final Gemini _gemini = Gemini.instance;
  final List<Content> _chatHistory = [];

  Stream<String> sendMessage(String userMessage) async* {
    if (userMessage.trim().isEmpty) return;

    _chatHistory.add(
      Content(
        role: 'user',
        parts: [Part.text(userMessage)],
      ),
    );

    // Try primary model with retry, then fallback to flash-lite if 503 persists
    final modelsToTry = [
      'models/gemini-2.5-flash',
      'models/gemini-2.5-flash',
      'models/gemini-2.5-flash-lite',
    ];

    for (int i = 0; i < modelsToTry.length; i++) {
      final fullReply = StringBuffer();

      try {
        final responseStream = _gemini.promptStream(
          parts: [Part.text(userMessage)],
          model: modelsToTry[i], // Changed from 'modelName' to 'model'
        );

        await for (final value in responseStream) {
          final text = value?.output;
          if (text != null && text.isNotEmpty) {
            fullReply.write(text);
            yield text;
          }
        }

        final finalText = fullReply.isNotEmpty
            ? fullReply.toString()
            : 'No response from Gemini.';

        if (fullReply.isEmpty) {
          yield finalText;
        }

        _chatHistory.add(
          Content(
            role: 'model',
            parts: [Part.text(finalText)],
          ),
        );

        return;
      } catch (e) {
        final is503 = e.toString().contains('503');

        if (is503 && i < modelsToTry.length - 1 && fullReply.isEmpty) {
          await Future.delayed(const Duration(seconds: 2));
          continue;
        }

        _chatHistory.removeLast();
        if (is503) {
          throw Exception(
            'Gemini servers are temporarily busy (503). Please try again in a few seconds.',
          );
        }
        throw Exception('Gemini API error: $e');
      }
    }

    _chatHistory.removeLast();
    throw Exception('Failed to get a response.');
  }

  void clearHistory() {
    _chatHistory.clear();
  }
}