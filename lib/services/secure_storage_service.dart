import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  final FlutterSecureStorage _storage;

  SecureStorageService()
      : _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(encryptedSharedPreferences: true),
        );

  String _apiKeyKey(String connectionId) => 'api_key_$connectionId';

  Future<void> saveApiKey(String connectionId, String apiKey) async {
    await _storage.write(key: _apiKeyKey(connectionId), value: apiKey);
  }

  Future<String?> getApiKey(String connectionId) async {
    return _storage.read(key: _apiKeyKey(connectionId));
  }

  Future<void> deleteApiKey(String connectionId) async {
    await _storage.delete(key: _apiKeyKey(connectionId));
  }

  /// Generates or retrieves the Hive encryption key.
  /// The key is stored in secure storage so Hive data is encrypted at rest.
  Future<List<int>> getHiveEncryptionKey() async {
    const storageKey = 'hive_encryption_key';
    final existing = await _storage.read(key: storageKey);
    if (existing != null) {
      return base64Url.decode(existing);
    }
    final key = List<int>.generate(32, (_) => Random.secure().nextInt(256));
    await _storage.write(key: storageKey, value: base64Url.encode(key));
    return key;
  }
}
