import '../core/utils/secure_url.dart';
import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'api_error_handler.dart';

class LlmMessage {
  final String role; // 'user', 'assistant', 'system'
  final String content;

  const LlmMessage({required this.role, required this.content});

  Map<String, String> toJson() => {'role': role, 'content': content};
}

/// Abstract base class for LLM service providers.
abstract class BaseLlmService {
  Future<String> chat(List<LlmMessage> messages);
  Stream<String> chatStream(List<LlmMessage> messages);
  void dispose();
}

/// OpenAI-compatible LLM service (OpenAI, Groq, Ollama, etc.)
class LlmService extends BaseLlmService {
  final Dio _dio;
  final String model;

  LlmService({required String apiKey, String baseUrl = '', String model = ''})
    : model = model.isNotEmpty ? model : 'gpt-4o-mini',
      _dio = Dio(
        BaseOptions(
          baseUrl: secureUrl(
            baseUrl.isNotEmpty ? baseUrl : 'https://api.openai.com/v1',
          ),
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 60),
        ),
      );

  @override
  Future<String> chat(List<LlmMessage> messages) async {
    try {
      final response = await _dio.post(
        '/chat/completions',
        data: {
          'model': model,
          'messages': messages.map((m) => m.toJson()).toList(),
          'temperature': 0,
        },
      );
      return response.data['choices'][0]['message']['content'] as String;
    } on DioException catch (e) {
      throw handleDioError(e, serviceName: 'LLM');
    }
  }

  @override
  Stream<String> chatStream(List<LlmMessage> messages) async* {
    try {
      final response = await _dio.post<ResponseBody>(
        '/chat/completions',
        data: {
          'model': model,
          'messages': messages.map((m) => m.toJson()).toList(),
          'temperature': 0,
          'stream': true,
        },
        options: Options(responseType: ResponseType.stream),
      );

      final stream = response.data!.stream;
      String buffer = '';

      await for (final chunk in stream) {
        buffer += utf8.decode(chunk);
        final lines = buffer.split('\n');
        buffer = lines.removeLast();

        for (final line in lines) {
          final trimmed = line.trim();
          if (trimmed.isEmpty || !trimmed.startsWith('data: ')) continue;
          final data = trimmed.substring(6);
          if (data == '[DONE]') return;

          try {
            final json = jsonDecode(data) as Map<String, dynamic>;
            final delta =
                json['choices']?[0]?['delta'] as Map<String, dynamic>?;
            final content = delta?['content'] as String?;
            if (content != null) yield content;
          } catch (_) {}
        }
      }
    } on DioException catch (e) {
      throw handleDioError(e, serviceName: 'LLM');
    }
  }

  @override
  void dispose() => _dio.close();
}

/// Anthropic Claude LLM service using the Messages API.
class AnthropicLlmService extends BaseLlmService {
  final Dio _dio;
  final String model;

  AnthropicLlmService({required String apiKey, String model = ''})
    : model = model.isNotEmpty ? model : 'claude-sonnet-4-6',
      _dio = Dio(
        BaseOptions(
          baseUrl: 'https://api.anthropic.com/v1',
          headers: {
            'x-api-key': apiKey,
            'anthropic-version': '2023-06-01',
            'Content-Type': 'application/json',
          },
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 120),
        ),
      );

  Map<String, dynamic> _buildRequest(
    List<LlmMessage> messages, {
    bool stream = false,
  }) {
    // Extract system message (Anthropic uses top-level 'system' field)
    final systemMsg = messages.where((m) => m.role == 'system').firstOrNull;
    final chatMessages = messages
        .where((m) => m.role != 'system')
        .map((m) => m.toJson())
        .toList();

    final body = <String, dynamic>{
      'model': model,
      'messages': chatMessages,
      'max_tokens': 4096,
    };
    if (systemMsg != null) body['system'] = systemMsg.content;
    if (stream) body['stream'] = true;
    return body;
  }

  @override
  Future<String> chat(List<LlmMessage> messages) async {
    try {
      final response = await _dio.post(
        '/messages',
        data: _buildRequest(messages),
      );
      final content = response.data['content'] as List;
      final textBlocks = content.where((b) => b['type'] == 'text').toList();
      if (textBlocks.isEmpty) return '';
      return textBlocks.first['text'] as String;
    } on DioException catch (e) {
      throw handleDioError(e, serviceName: 'Anthropic');
    }
  }

  @override
  Stream<String> chatStream(List<LlmMessage> messages) async* {
    try {
      final response = await _dio.post<ResponseBody>(
        '/messages',
        data: _buildRequest(messages, stream: true),
        options: Options(responseType: ResponseType.stream),
      );

      final stream = response.data!.stream;
      String buffer = '';
      String? currentEvent;

      await for (final chunk in stream) {
        buffer += utf8.decode(chunk);
        final lines = buffer.split('\n');
        buffer = lines.removeLast();

        for (final line in lines) {
          final trimmed = line.trim();
          if (trimmed.isEmpty) {
            currentEvent = null;
            continue;
          }
          if (trimmed.startsWith('event: ')) {
            currentEvent = trimmed.substring(7);
            continue;
          }
          if (trimmed.startsWith('data: ') &&
              currentEvent == 'content_block_delta') {
            final data = trimmed.substring(6);
            try {
              final json = jsonDecode(data) as Map<String, dynamic>;
              final delta = json['delta'] as Map<String, dynamic>?;
              if (delta?['type'] == 'text_delta') {
                final text = delta?['text'] as String?;
                if (text != null && text.isNotEmpty) yield text;
              }
            } catch (_) {}
          }
        }
      }
    } on DioException catch (e) {
      throw handleDioError(e, serviceName: 'Anthropic');
    }
  }

  @override
  void dispose() => _dio.close();
}

/// Backward-compatible alias for ApiError.
typedef LlmError = ApiError;
