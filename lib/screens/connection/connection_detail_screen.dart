import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';
import '../../models/db_connection.dart';
import '../../providers/connection_provider.dart';
import '../../providers/query_provider.dart';

class ConnectionDetailScreen extends ConsumerStatefulWidget {
  final String connectionId;

  const ConnectionDetailScreen({super.key, required this.connectionId});

  @override
  ConsumerState<ConnectionDetailScreen> createState() =>
      _ConnectionDetailScreenState();
}

class _ConnectionDetailScreenState
    extends ConsumerState<ConnectionDetailScreen> {
  bool _isChecking = false;
  bool? _isOnline;

  Future<void> _checkConnection(DbConnection connection) async {
    if (_isChecking) return;
    setState(() {
      _isChecking = true;
      _isOnline = null;
    });

    try {
      final repo = ref.read(connectionRepositoryProvider);
      final apiKey = await repo.getApiKey(connection.id);

      bool online = false;
      if (apiKey != null) {
        if (connection.dbType == DbType.supabase) {
          final svc =
              await ref.read(supabaseServiceProvider(connection.id).future);
          online = await svc.ping();
        } else {
          final svc =
              await ref.read(pineconeServiceProvider(connection.id).future);
          online = await svc.ping();
        }
      }

      if (mounted) setState(() => _isOnline = online);
    } catch (_) {
      if (mounted) setState(() => _isOnline = false);
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final connections = ref.watch(connectionsProvider);
    final connection =
        connections.where((c) => c.id == widget.connectionId).firstOrNull;

    if (connection == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(tr('connection_not_found'))),
      );
    }

    final isSupabase = connection.dbType == DbType.supabase;

    return Scaffold(
      appBar: AppBar(
        title: Text(connection.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () =>
                context.push('/connections/${widget.connectionId}/edit'),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, ref, connection),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Info card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isSupabase ? Icons.cloud : Icons.hub,
                          color: isSupabase
                              ? const Color(0xFF34D399)
                              : Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Chip(
                          label: Text(isSupabase ? 'Supabase' : 'Pinecone'),
                          visualDensity: VisualDensity.compact,
                        ),
                        const Spacer(),
                        // Status chip
                        if (_isOnline != null)
                          Chip(
                            label: Text(
                              _isOnline!
                                  ? tr('connection_online')
                                  : tr('connection_offline'),
                              style: const TextStyle(fontSize: 11),
                            ),
                            avatar: Icon(
                              _isOnline!
                                  ? Icons.circle
                                  : Icons.circle_outlined,
                              size: 10,
                              color: _isOnline! ? Colors.green : Colors.red,
                            ),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _InfoRow(label: 'URL', value: connection.hostUrl),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: tr('created'),
                      value: _formatDate(connection.createdAt),
                    ),
                    const SizedBox(height: 12),
                    // Ping button
                    OutlinedButton.icon(
                      onPressed: _isChecking
                          ? null
                          : () => _checkConnection(connection),
                      icon: _isChecking
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.wifi_tethering, size: 16),
                      label: Text(
                        _isChecking
                            ? tr('checking')
                            : tr('check_connection'),
                        style: const TextStyle(fontSize: 13),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Query / Search button
            FilledButton.icon(
              onPressed: () {
                final path = isSupabase
                    ? '/connections/${widget.connectionId}/query/supabase'
                    : '/connections/${widget.connectionId}/query/pinecone';
                context.push(path);
              },
              icon: Icon(isSupabase ? Icons.table_chart : Icons.search),
              label: Text(isSupabase ? tr('browse_tables') : tr('vector_search')),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),

            // Shell button (Supabase only)
            if (isSupabase) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () =>
                    context.push('/connections/${widget.connectionId}/shell'),
                icon: const Icon(Icons.terminal),
                label: Text(tr('shell')),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor:
                      Theme.of(context).colorScheme.secondaryContainer,
                  foregroundColor:
                      Theme.of(context).colorScheme.onSecondaryContainer,
                ),
              ),
            ],

            // Chat button (both Supabase and Pinecone)
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () =>
                  context.push('/connections/${widget.connectionId}/chat'),
              icon: const Icon(Icons.chat_outlined),
              label: Text(tr('chat_with_db')),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  void _confirmDelete(
      BuildContext context, WidgetRef ref, DbConnection connection) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('delete_connection')),
        content:
            Text(trArgs('delete_confirm', {'name': connection.name})),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('cancel')),
          ),
          FilledButton(
            onPressed: () {
              ref.read(connectionsProvider.notifier).delete(connection.id);
              Navigator.pop(ctx);
              context.go('/');
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(tr('delete')),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 70,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.outline,
                ),
          ),
        ),
        Expanded(
          child:
              Text(value, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}
