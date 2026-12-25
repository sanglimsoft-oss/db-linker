import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/db_colors.dart';
import '../../models/db_connection.dart';
import '../../providers/connection_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/query_provider.dart';

/// Hive-backed connection group provider.
final connectionGroupsProvider =
    StateNotifierProvider<ConnectionGroupsNotifier, Map<String, String>>((ref) {
  final raw = Hive.box('settings')
      .get('connection_groups', defaultValue: <String, String>{});
  final map = Map<String, String>.from(raw as Map? ?? {});
  return ConnectionGroupsNotifier(map);
});

class ConnectionGroupsNotifier extends StateNotifier<Map<String, String>> {
  ConnectionGroupsNotifier(super.initial);

  void setGroup(String connectionId, String groupName) {
    final next = Map<String, String>.from(state)
      ..[connectionId] = groupName;
    Hive.box('settings').put('connection_groups', next);
    state = next;
  }

  void removeGroup(String connectionId) {
    final next = Map<String, String>.from(state)..remove(connectionId);
    Hive.box('settings').put('connection_groups', next);
    state = next;
  }
}

/// Per-connection online status provider.
final connectionStatusProvider =
    StateProvider.family<bool?, String>((ref, id) => null);

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(localeProvider);
    final connections = ref.watch(connectionsProvider);
    final groups = ref.watch(connectionGroupsProvider);

    // Group connections
    final grouped = <String, List<DbConnection>>{};
    for (final conn in connections) {
      final group = groups[conn.id] ?? '';
      grouped.putIfAbsent(group, () => []).add(conn);
    }

    // Sort: ungrouped first, then alphabetical groups
    final sortedGroups = grouped.keys.toList()
      ..sort((a, b) {
        if (a.isEmpty) return -1;
        if (b.isEmpty) return 1;
        return a.compareTo(b);
      });

    // Flatten into a single list (group header or connection) so
    // ListView.builder can lazily build only the visible rows.
    final items = <Object>[];
    for (final groupName in sortedGroups) {
      if (groupName.isNotEmpty) items.add(groupName);
      items.addAll(grouped[groupName]!);
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/app_logo.png', height: 28),
            const SizedBox(width: 8),
            Text(tr('home_title')),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: tr('settings'),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: connections.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/app_logo.png',
                      width: 130, height: 130),
                  const SizedBox(height: 12),
                  Text(
                    tr('no_connections'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('no_connections_sub'),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                if (item is String) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 4, left: 4),
                    child: Row(
                      children: [
                        Icon(Icons.folder_outlined,
                            size: 14,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 6),
                        Text(
                          item,
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  );
                }
                return _ConnectionCard(connection: item as DbConnection);
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/connections/add'),
        icon: const Icon(Icons.add),
        label: Text(tr('add_connection')),
      ),
    );
  }
}

class _ConnectionCard extends ConsumerStatefulWidget {
  final DbConnection connection;
  const _ConnectionCard({required this.connection});

  @override
  ConsumerState<_ConnectionCard> createState() => _ConnectionCardState();
}

class _ConnectionCardState extends ConsumerState<_ConnectionCard> {
  bool _isChecking = false;

  Future<void> _pingConnection() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);

    try {
      final repo = ref.read(connectionRepositoryProvider);
      final apiKey = await repo.getApiKey(widget.connection.id);

      bool online = false;
      if (apiKey != null) {
        if (widget.connection.dbType == DbType.supabase) {
          final svc = await ref.read(
              supabaseServiceProvider(widget.connection.id).future);
          online = await svc.ping();
        } else {
          final svc = await ref.read(
              pineconeServiceProvider(widget.connection.id).future);
          online = await svc.ping();
        }
      }

      if (mounted) {
        ref
            .read(connectionStatusProvider(widget.connection.id).notifier)
            .state = online;
      }
    } catch (_) {
      if (mounted) {
        ref
            .read(connectionStatusProvider(widget.connection.id).notifier)
            .state = false;
      }
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  void _showGroupDialog() {
    final ctrl = TextEditingController(
        text: ref
            .read(connectionGroupsProvider)[widget.connection.id] ??
            '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('set_group')),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(
            labelText: tr('group'),
            hintText: tr('group_name_hint'),
          ),
          autofocus: true,
        ),
        actions: [
          if ((ref.read(connectionGroupsProvider)[widget.connection.id] ??
                  '')
              .isNotEmpty)
            TextButton(
              onPressed: () {
                ref
                    .read(connectionGroupsProvider.notifier)
                    .removeGroup(widget.connection.id);
                Navigator.pop(ctx);
              },
              child: Text(tr('remove_from_group'),
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('cancel')),
          ),
          FilledButton(
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                ref
                    .read(connectionGroupsProvider.notifier)
                    .setGroup(widget.connection.id, name);
              } else {
                ref
                    .read(connectionGroupsProvider.notifier)
                    .removeGroup(widget.connection.id);
              }
              Navigator.pop(ctx);
            },
            child: Text(tr('save')),
          ),
        ],
      ),
    ).then((_) => ctrl.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final isSupabase =
        widget.connection.dbType == DbType.supabase;
    final status =
        ref.watch(connectionStatusProvider(widget.connection.id));

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Stack(
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              backgroundColor: isSupabase
                  ? DbColors.supabase.withValues(alpha: 0.12)
                  : DbColors.pinecone.withValues(alpha: 0.12),
              child: Icon(
                isSupabase ? Icons.cloud : Icons.hub,
                color: isSupabase ? DbColors.supabase : DbColors.pinecone,
                size: 22,
              ),
            ),
            // Status dot
            if (status != null)
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: status ? Colors.green : Colors.red,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.surface,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
        title: Text(widget.connection.name),
        subtitle: Text(
          widget.connection.hostUrl,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isChecking)
              const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
            else
              IconButton(
                icon: const Icon(Icons.wifi_tethering, size: 18),
                tooltip: tr('check_connection'),
                onPressed: _pingConnection,
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            Chip(
              label: Text(
                isSupabase ? 'Supabase' : 'Pinecone',
                style: const TextStyle(fontSize: 11),
              ),
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        onTap: () => context.push('/connections/${widget.connection.id}'),
        onLongPress: _showGroupDialog,
      ),
    );
  }
}
