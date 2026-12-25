import '../services/chat_history_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/db_connection.dart';
import '../services/connection_repository.dart';

final connectionRepositoryProvider = Provider<ConnectionRepository>((ref) {
  throw UnimplementedError('Must be overridden at startup');
});

final connectionsProvider =
    StateNotifierProvider<ConnectionsNotifier, List<DbConnection>>((ref) {
      final repo = ref.watch(connectionRepositoryProvider);
      return ConnectionsNotifier(repo);
    });

class ConnectionsNotifier extends StateNotifier<List<DbConnection>> {
  final ConnectionRepository _repo;

  ConnectionsNotifier(this._repo) : super([]) {
    refresh();
  }

  void refresh() {
    state = _repo.getAll();
  }

  Future<DbConnection> add({
    required String name,
    required DbType dbType,
    required String hostUrl,
    required String apiKey,
  }) async {
    final connection = await _repo.add(
      name: name,
      dbType: dbType,
      hostUrl: hostUrl,
      apiKey: apiKey,
    );
    refresh();
    return connection;
  }

  Future<void> update({
    required String id,
    String? name,
    String? hostUrl,
    String? apiKey,
  }) async {
    await _repo.update(id: id, name: name, hostUrl: hostUrl, apiKey: apiKey);
    refresh();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await ChatHistoryService.clear(id);
    refresh();
  }
}
