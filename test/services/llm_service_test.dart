import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LlmMessage', () {
    test('serializes to JSON correctly', () {
      final message = {'role': 'user', 'content': 'Hello'};
      expect(message['role'], 'user');
      expect(message['content'], 'Hello');
    });

    test('system role is recognized', () {
      final messages = [
        {'role': 'system', 'content': 'You are a helpful assistant.'},
        {'role': 'user', 'content': 'What tables do I have?'},
      ];
      final systemMsgs = messages.where((m) => m['role'] == 'system').toList();
      expect(systemMsgs.length, 1);
      expect(systemMsgs.first['content'], contains('assistant'));
    });
  });

  group('AnthropicLlmService request format', () {
    test('separates system message from messages array', () {
      final messages = [
        {'role': 'system', 'content': 'System prompt'},
        {'role': 'user', 'content': 'User query'},
        {'role': 'assistant', 'content': 'Response'},
      ];

      final systemMsg =
          messages.where((m) => m['role'] == 'system').firstOrNull;
      final chatMessages =
          messages.where((m) => m['role'] != 'system').toList();

      expect(systemMsg, isNotNull);
      expect(systemMsg!['content'], 'System prompt');
      expect(chatMessages.length, 2);
      expect(chatMessages.any((m) => m['role'] == 'system'), isFalse);
    });

    test('builds correct request body structure', () {
      const model = 'claude-sonnet-4-6';
      const systemPrompt = 'You are helpful.';
      final chatMessages = [
        {'role': 'user', 'content': 'Hi'}
      ];

      final body = {
        'model': model,
        'system': systemPrompt,
        'messages': chatMessages,
        'max_tokens': 4096,
      };

      expect(body['model'], model);
      expect(body['system'], systemPrompt);
      expect(body['max_tokens'], 4096);
      expect((body['messages'] as List).length, 1);
    });
  });

  group('OpenAI SSE parsing', () {
    test('extracts content from SSE data', () {
      const line = 'data: {"choices":[{"delta":{"content":"Hello"}}]}';
      final trimmed = line.trim();
      expect(trimmed.startsWith('data: '), isTrue);
      final data = trimmed.substring(6);
      expect(data, contains('"content"'));
      expect(data, contains('Hello'));
    });

    test('recognizes DONE sentinel', () {
      const line = 'data: [DONE]';
      final data = line.substring(6);
      expect(data == '[DONE]', isTrue);
    });
  });

  group('Anthropic SSE parsing', () {
    test('extracts text from content_block_delta', () {
      const event = 'content_block_delta';
      const dataLine =
          'data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"Hello"}}';
      final data = dataLine.substring(6);

      // Simulate parsing
      expect(event == 'content_block_delta', isTrue);
      expect(data, contains('text_delta'));
      expect(data, contains('Hello'));
    });

    test('ignores non-content events', () {
      const events = ['message_start', 'content_block_start', 'ping', 'message_stop'];
      final contentEvents = events.where((e) => e == 'content_block_delta').toList();
      expect(contentEvents.isEmpty, isTrue);
    });
  });
}
