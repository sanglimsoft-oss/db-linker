import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../services/secure_storage_service.dart';
import '../services/embedding_service.dart';

final _secureStorage = SecureStorageService();

// ─── Embedding Provider Presets ───

enum EmbeddingProviderType { custom, huggingface }

class EmbeddingModelPreset {
  final String id;
  final String label;
  final int dimensions;
  const EmbeddingModelPreset({
    required this.id,
    required this.label,
    required this.dimensions,
  });
}

const hfEmbeddingModels = [
  EmbeddingModelPreset(
    id: 'BAAI/bge-m3',
    label: 'BGE-M3 (1024d, multilingual)',
    dimensions: 1024,
  ),
  EmbeddingModelPreset(
    id: 'intfloat/multilingual-e5-large',
    label: 'E5-Large (1024d, multilingual)',
    dimensions: 1024,
  ),
  EmbeddingModelPreset(
    id: 'sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2',
    label: 'MiniLM-L12 (384d, lightweight)',
    dimensions: 384,
  ),
];

// ─── Embedding ───

final embeddingProviderProvider = StateProvider<EmbeddingProviderType>((ref) {
  final raw =
      Hive.box('settings').get('embedding_provider', defaultValue: 'custom')
          as String;
  return raw == 'huggingface'
      ? EmbeddingProviderType.huggingface
      : EmbeddingProviderType.custom;
});

final embeddingKeyProvider = StateNotifierProvider<_SecureKeyNotifier, String?>(
  (ref) {
    return _SecureKeyNotifier('embedding_api_key');
  },
);

final embeddingBaseUrlProvider =
    StateNotifierProvider<_HiveStringNotifier, String>((ref) {
      return _HiveStringNotifier('embedding_base_url');
    });

final embeddingModelProvider =
    StateNotifierProvider<_HiveStringNotifier, String>((ref) {
      return _HiveStringNotifier('embedding_model');
    });

// ─── Services ───

final embeddingServiceProvider = Provider<EmbeddingService?>((ref) {
  final key = ref.watch(embeddingKeyProvider);
  if (key == null || key.isEmpty) return null;
  final provider = ref.watch(embeddingProviderProvider);
  final baseUrl = ref.watch(embeddingBaseUrlProvider);
  final model = ref.watch(embeddingModelProvider);
  final service = EmbeddingService(
    apiKey: key,
    baseUrl: baseUrl,
    model: model,
    isHuggingFace: provider == EmbeddingProviderType.huggingface,
  );
  ref.onDispose(() => service.dispose());
  return service;
});

// ─── Hive-backed string notifier ───

class _HiveStringNotifier extends StateNotifier<String> {
  final String _key;

  _HiveStringNotifier(this._key)
    : super(Hive.box('settings').get(_key, defaultValue: '') as String);

  void set(String value) {
    Hive.box('settings').put(_key, value);
    state = value;
  }
}

// ─── Shared notifier for secure key storage ───

class _SecureKeyNotifier extends StateNotifier<String?> {
  final String _storageKey;

  _SecureKeyNotifier(this._storageKey) : super(null) {
    _load();
  }

  Future<void> _load() async {
    state = await _secureStorage.getApiKey(_storageKey);
  }

  Future<void> set(String key) async {
    await _secureStorage.saveApiKey(_storageKey, key);
    state = key;
  }

  Future<void> clear() async {
    await _secureStorage.deleteApiKey(_storageKey);
    state = null;
  }
}
