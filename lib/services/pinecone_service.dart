import '../core/utils/secure_url.dart';
import 'package:dio/dio.dart';

class PineconeMatch {
  final String id;
  final double score;
  final Map<String, dynamic>? metadata;
  final List<double>? values;

  PineconeMatch({
    required this.id,
    required this.score,
    this.metadata,
    this.values,
  });

  factory PineconeMatch.fromJson(Map<String, dynamic> json) {
    return PineconeMatch(
      id: json['id'] as String,
      score: (json['score'] as num).toDouble(),
      metadata: json['metadata'] as Map<String, dynamic>?,
      values: (json['values'] as List?)
          ?.map((v) => (v as num).toDouble())
          .toList(),
    );
  }
}

class PineconeQueryResult {
  final List<PineconeMatch> matches;
  final String? namespace;

  PineconeQueryResult({required this.matches, this.namespace});

  factory PineconeQueryResult.fromJson(Map<String, dynamic> json) {
    return PineconeQueryResult(
      matches:
          (json['matches'] as List?)
              ?.map((m) => PineconeMatch.fromJson(m))
              .toList() ??
          [],
      namespace: json['namespace'] as String?,
    );
  }
}

class PineconeIndexStats {
  final int totalVectorCount;
  final int? dimension;
  final Map<String, int> namespaces;

  PineconeIndexStats({
    required this.totalVectorCount,
    this.dimension,
    required this.namespaces,
  });

  factory PineconeIndexStats.fromJson(Map<String, dynamic> json) {
    final ns = json['namespaces'] as Map<String, dynamic>? ?? {};
    return PineconeIndexStats(
      totalVectorCount: json['totalVectorCount'] as int? ?? 0,
      dimension: json['dimension'] as int?,
      namespaces: ns.map(
        (k, v) => MapEntry(k, (v['vectorCount'] as int?) ?? 0),
      ),
    );
  }
}

class PineconeService {
  final Dio _dio;

  PineconeService({required String indexHost, required String apiKey})
    : _dio = Dio(
        BaseOptions(
          baseUrl: secureUrl(
            indexHost.startsWith('http') ? indexHost : 'https://$indexHost',
          ),
          headers: {'Api-Key': apiKey, 'Content-Type': 'application/json'},
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );

  Future<PineconeQueryResult> query({
    required List<double> vector,
    int topK = 10,
    String? namespace,
    Map<String, dynamic>? filter,
    bool includeMetadata = true,
    bool includeValues = false,
  }) async {
    final data = <String, dynamic>{
      'vector': vector,
      'topK': topK,
      'includeMetadata': includeMetadata,
      'includeValues': includeValues,
    };
    if (namespace != null) data['namespace'] = namespace;
    if (filter != null) data['filter'] = filter;
    final response = await _dio.post('/query', data: data);
    return PineconeQueryResult.fromJson(response.data);
  }

  Future<PineconeIndexStats> describeIndexStats() async {
    final response = await _dio.post('/describe_index_stats', data: {});
    return PineconeIndexStats.fromJson(response.data);
  }

  /// Pings the Pinecone index.
  Future<bool> ping() async {
    try {
      await describeIndexStats();
      return true;
    } catch (_) {
      return false;
    }
  }

  void dispose() => _dio.close();
}
