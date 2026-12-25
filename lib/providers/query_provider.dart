import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/supabase_query_service.dart';
import '../services/pinecone_service.dart';
import 'connection_provider.dart';

/// Creates a SupabaseQueryService for a given connection ID.
final supabaseServiceProvider =
    FutureProvider.family<SupabaseQueryService, String>((
      ref,
      connectionId,
    ) async {
      final repo = ref.watch(connectionRepositoryProvider);
      final connection = repo.getById(connectionId);
      if (connection == null) throw Exception('Connection not found');

      final apiKey = await repo.getApiKey(connectionId);
      if (apiKey == null) throw Exception('API key not found');

      final service = SupabaseQueryService(
        url: connection.hostUrl,
        anonKey: apiKey,
      );
      ref.onDispose(() => service.dispose());
      return service;
    });

/// Creates a PineconeService for a given connection ID.
final pineconeServiceProvider = FutureProvider.family<PineconeService, String>((
  ref,
  connectionId,
) async {
  final repo = ref.watch(connectionRepositoryProvider);
  final connection = repo.getById(connectionId);
  if (connection == null) throw Exception('Connection not found');

  final apiKey = await repo.getApiKey(connectionId);
  if (apiKey == null) throw Exception('API key not found');

  final service = PineconeService(
    indexHost: connection.hostUrl,
    apiKey: apiKey,
  );
  ref.onDispose(() => service.dispose());
  return service;
});

/// Table list for a Supabase connection.
final tableListProvider = FutureProvider.family<List<String>, String>((
  ref,
  connectionId,
) async {
  final service = await ref.watch(supabaseServiceProvider(connectionId).future);
  return service.listTables();
});
