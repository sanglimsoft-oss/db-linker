import 'package:dio/dio.dart';
import 'api_error_handler.dart';

class EmbeddingService {
  final Dio _dio;
  final bool isHuggingFace;
  final String model;

  EmbeddingService({
    required String apiKey,
    String baseUrl = 'https://api.openai.com/v1',
    String model = '',
    this.isHuggingFace = false,
  }) : model = model.isNotEmpty
           ? model
           : (isHuggingFace ? 'BAAI/bge-m3' : 'text-embedding-3-small'),
       _dio = Dio(
         BaseOptions(
           baseUrl: isHuggingFace && baseUrl.isEmpty
               ? 'https://api-inference.huggingface.co'
               : (baseUrl.isEmpty ? 'https://api.openai.com/v1' : baseUrl),
           headers: {
             'Authorization': 'Bearer $apiKey',
             'Content-Type': 'application/json',
           },
           connectTimeout: const Duration(seconds: 15),
           receiveTimeout: const Duration(seconds: 30),
         ),
       );

  /// Converts text to embedding vector.
  Future<List<double>> embed(String text) async {
    try {
      if (isHuggingFace) {
        return await _embedHuggingFace(text);
      }
      return await _embedOpenAI(text);
    } on DioException catch (e) {
      throw handleDioError(e, serviceName: 'Embedding');
    }
  }

  Future<List<double>> _embedOpenAI(String text) async {
    final response = await _dio.post(
      '/embeddings',
      data: {'input': text, 'model': model},
    );
    final data = response.data['data'] as List;
    final embedding = data.first['embedding'] as List;
    return embedding.map((v) => (v as num).toDouble()).toList();
  }

  Future<List<double>> _embedHuggingFace(String text) async {
    final response = await _dio.post(
      '/pipeline/feature-extraction/$model',
      data: {'inputs': text},
    );
    final data = response.data;
    // HF returns [[...]] (token-level) or [...] (sentence-level)
    if (data is List && data.isNotEmpty) {
      if (data.first is List) {
        // Sentence-level embedding: [[0.1, 0.2, ...]]
        final embedding = data.first as List;
        return embedding.map((v) => (v as num).toDouble()).toList();
      }
      // Direct embedding: [0.1, 0.2, ...]
      return data.map((v) => (v as num).toDouble()).toList();
    }
    throw ApiError('Unexpected response format from HuggingFace API');
  }

  void dispose() => _dio.close();
}

/// Backward-compatible alias for ApiError.
typedef EmbeddingError = ApiError;
