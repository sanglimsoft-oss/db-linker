import 'package:hive/hive.dart';
import 'saved_filter_service.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/app_constants.dart';
import '../models/db_connection.dart';
import 'secure_storage_service.dart';

class ConnectionRepository {
  final Box<DbConnection> _box;
  final SecureStorageService _secureStorage;
  static const _uuid = Uuid();

  ConnectionRepository(this._box, this._secureStorage);

  static Future<ConnectionRepository> create(
    SecureStorageService secureStorage,
  ) async {
    final encryptionKey = await secureStorage.getHiveEncryptionKey();
    final box = await Hive.openBox<DbConnection>(
      AppConstants.hiveBoxName,
      encryptionCipher: HiveAesCipher(encryptionKey),
    );
    return ConnectionRepository(box, secureStorage);
  }

  List<DbConnection> getAll() {
    return _box.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  DbConnection? getById(String id) {
    return _box.get(id);
  }

  Future<DbConnection> add({
    required String name,
    required DbType dbType,
    required String hostUrl,
    required String apiKey,
  }) async {
    final id = _uuid.v4();
    final connection = DbConnection(
      id: id,
      name: name,
      dbType: dbType,
      hostUrl: hostUrl,
    );
    await _box.put(id, connection);
    await _secureStorage.saveApiKey(id, apiKey);
    return connection;
  }

  Future<void> update({
    required String id,
    String? name,
    String? hostUrl,
    String? apiKey,
  }) async {
    final connection = getById(id);
    if (connection == null) return;
    if (name != null) connection.name = name;
    if (hostUrl != null) connection.hostUrl = hostUrl;
    await connection.save();
    if (apiKey != null) {
      await _secureStorage.saveApiKey(id, apiKey);
    }
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
    await _secureStorage.deleteApiKey(id);
    if (Hive.isBoxOpen(SavedFilterService.boxName)) {
      await SavedFilterService().deleteConnection(id);
    }
  }

  Future<String?> getApiKey(String connectionId) {
    return _secureStorage.getApiKey(connectionId);
  }
}
