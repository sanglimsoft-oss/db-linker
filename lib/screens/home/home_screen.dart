import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/db_colors.dart';
import '../../models/db_connection.dart';
import '../../providers/connection_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/query_provider.dart';

/// Hive-backed connection group provider.
final connectionGroupsProvider =
    StateNotifierProvider<ConnectionGroupsNotifier, Map<String, String>>((ref) {
      final raw = Hive.box(
        'settings',
      ).get('connection_groups', defaultValue: <String, String>{});
      final map = Map<String, String>.from(raw as Map? ?? {});
      return ConnectionGroupsNotifier(map);
    });

class ConnectionGroupsNotifier extends StateNotifier<Map<String, String>> {
  ConnectionGroupsNotifier(super.initial);

  void setGroup(String connectionId, String groupName) {
    final next = Map<String, String>.from(state)..[connectionId] = groupName;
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
final connectionStatusProvider = StateProvider.family<bool?, String>(
  (ref, id) => null,
);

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

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/app_logo.png', height: 28),
            const SizedBox(width: SlGap.s),
            Flexible(
              child: Text(tr('home_title'), overflow: TextOverflow.ellipsis),
            ),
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
              child: Padding(
                padding: const EdgeInsets.all(SlGap.l),
                child: Text(
                  tr('no_connections'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            )
          : CustomScrollView(
              slivers: [
                for (final groupName in sortedGroups) ...[
                  if (groupName.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        SlGap.m,
                        SlGap.m,
                        SlGap.m,
                        0,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Text(
                          groupName,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      SlGap.m,
                      SlGap.s,
                      SlGap.m,
                      0,
                    ),
                    sliver: SliverGrid.builder(
                      gridDelegate: tileGrid(context, captions: true),
                      itemCount: grouped[groupName]!.length,
                      itemBuilder: (context, index) {
                        final connection = grouped[groupName]![index];
                        return _ConnectionCard(
                          key: ValueKey(connection.id),
                          connection: connection,
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
      bottomNavigationBar: ActionDock(
        action: ActionDot(
          icon: Icons.add,
          tooltip: tr('add_connection'),
          onPressed: () => context.push('/connections/add'),
        ),
        title: tr('add_connection'),
        onTap: () => context.push('/connections/add'),
      ),
    );
  }
}

class _ConnectionCard extends ConsumerStatefulWidget {
  final DbConnection connection;
  const _ConnectionCard({super.key, required this.connection});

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
            supabaseServiceProvider(widget.connection.id).future,
          );
          online = await svc.ping();
        } else {
          final svc = await ref.read(
            pineconeServiceProvider(widget.connection.id).future,
          );
          online = await svc.ping();
        }
      }

      if (mounted) {
        ref
                .read(connectionStatusProvider(widget.connection.id).notifier)
                .state =
            online;
      }
    } catch (_) {
      if (mounted) {
        ref
                .read(connectionStatusProvider(widget.connection.id).notifier)
                .state =
            false;
      }
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  void _showGroupDialog() {
    final ctrl = TextEditingController(
      text: ref.read(connectionGroupsProvider)[widget.connection.id] ?? '',
    );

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
          if ((ref.read(connectionGroupsProvider)[widget.connection.id] ?? '')
              .isNotEmpty)
            TextButton(
              onPressed: () {
                ref
                    .read(connectionGroupsProvider.notifier)
                    .removeGroup(widget.connection.id);
                Navigator.pop(ctx);
              },
              child: Text(
                tr('remove_from_group'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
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
    final isSupabase = widget.connection.dbType == DbType.supabase;
    final status = ref.watch(connectionStatusProvider(widget.connection.id));

    final type = isSupabase ? 'Supabase' : 'Pinecone';
    final icon = isSupabase ? Icons.cloud : Icons.hub;

    return Stack(
      fit: StackFit.expand,
      children: [
        SlTile(
          icon: icon,
          label: widget.connection.name,
          caption: '$type · ${widget.connection.hostUrl}',
          onTap: () => context.push('/connections/${widget.connection.id}'),
          onLongPress: _showGroupDialog,
        ),
        // Drawn over the tile's own icon to keep the database type color.
        PositionedDirectional(
          start: 12,
          top: 12,
          child: IgnorePointer(
            child: Icon(
              icon,
              size: 22,
              color: isSupabase ? DbColors.supabase : DbColors.pinecone,
            ),
          ),
        ),
        PositionedDirectional(
          end: 0,
          top: 0,
          child: _isChecking
              ? const Padding(
                  padding: EdgeInsets.all(SlGap.m),
                  child: SizedBox.square(
                    dimension: SlGap.m,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : IconButton(
                  // Green or red after a check, as the last known state.
                  icon: Icon(
                    Icons.wifi_tethering,
                    size: 18,
                    color: switch (status) {
                      true => Colors.green,
                      false => Colors.red,
                      null => null,
                    },
                  ),
                  tooltip: tr('check_connection'),
                  onPressed: _pingConnection,
                ),
        ),
      ],
    );
  }
}
