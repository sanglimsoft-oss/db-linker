import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../services/saved_filter_service.dart';
import 'widgets/saved_filter_sheet.dart';
import '../../core/utils/csv_exporter.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/error_dialog.dart';
import '../../providers/query_provider.dart';
import '../../services/supabase_query_service.dart';
import 'widgets/filter_builder.dart';
import 'widgets/data_table_view.dart';
import 'widgets/schema_drawer.dart';
import 'rpc_screen.dart';
import '../../core/theme/app_sizes.dart';

class SupabaseQueryScreen extends ConsumerStatefulWidget {
  final String connectionId;

  const SupabaseQueryScreen({super.key, required this.connectionId});

  @override
  ConsumerState<SupabaseQueryScreen> createState() =>
      _SupabaseQueryScreenState();
}

class _SupabaseQueryScreenState extends ConsumerState<SupabaseQueryScreen> {
  String? _selectedTable;
  List<ColumnInfo> _columns = [];
  List<Map<String, dynamic>> _rows = [];
  List<QueryFilter> _filters = [];
  bool _isLoadingSchema = false;
  bool _isLoadingRows = false;
  String? _error;
  int _offset = 0;
  String? _orderBy;
  bool _ascending = true;
  // Rebuilds the filter editor after a preset replaces its rows.
  int _presetRevision = 0;
  int? _totalCount;
  static const _limit = 50;
  static const _maxRows = 2000;

  Future<void> _selectTable(String tableName) async {
    setState(() {
      _selectedTable = tableName;
      _isLoadingSchema = true;
      _columns = [];
      _rows = [];
      _filters = [];
      _error = null;
      _offset = 0;
      _orderBy = null;
      _totalCount = null;
    });

    try {
      final service = await ref.read(
        supabaseServiceProvider(widget.connectionId).future,
      );
      final columns = await service.getTableSchema(tableName);
      setState(() {
        _columns = columns;
        _isLoadingSchema = false;
      });
      await _loadRows();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoadingSchema = false;
      });
    }
  }

  Future<void> _loadRows({bool append = false}) async {
    if (_selectedTable == null) return;
    setState(() {
      _isLoadingRows = true;
      _error = null;
      if (!append) {
        _rows = [];
        _offset = 0;
      }
    });

    try {
      final service = await ref.read(
        supabaseServiceProvider(widget.connectionId).future,
      );
      final data = await service.queryTable(
        _selectedTable!,
        limit: _limit,
        offset: _offset,
        orderBy: _orderBy,
        ascending: _ascending,
        filters: _filters,
      );

      if (!append) {
        try {
          _totalCount = await service.getRowCount(_selectedTable!);
        } catch (_) {
          _totalCount = null;
        }
      }

      setState(() {
        if (append) {
          _rows.addAll(data);
        } else {
          _rows = data;
        }
        _isLoadingRows = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoadingRows = false;
      });
    }
  }

  void _loadMore() {
    if (_rows.length >= _maxRows) return;
    _offset += _limit;
    _loadRows(append: true);
  }

  void _applyFilters(List<QueryFilter> filters) {
    _filters = filters;
    _loadRows();
  }

  void _sortBy(String column) {
    setState(() {
      if (_orderBy == column) {
        _ascending = !_ascending;
      } else {
        _orderBy = column;
        _ascending = true;
      }
    });
    _loadRows();
  }

  // ─── CRUD ───

  // Editing by one column of a composite key could change several rows.
  ColumnInfo? get _primaryKeyColumn {
    final keys = _columns.where((c) => c.isPrimaryKey).toList();
    return keys.length == 1 ? keys.first : null;
  }

  void _showInsertDialog() {
    _showRowDialog(
      title: tr('insert_row'),
      initialData: {},
      onConfirm: (data) async {
        final service = await ref.read(
          supabaseServiceProvider(widget.connectionId).future,
        );
        await service.insertRow(_selectedTable!, data);
        if (mounted) {
          showAppSnackBar(context, tr('insert_success'));
          _loadRows();
        }
      },
    );
  }

  void _showEditDialog(Map<String, dynamic> row) {
    _showRowDialog(
      title: tr('edit_row'),
      initialData: row,
      onConfirm: (data) async {
        final pk = _primaryKeyColumn;
        if (pk == null) throw Exception('No primary key found');
        final service = await ref.read(
          supabaseServiceProvider(widget.connectionId).future,
        );
        await service.updateRow(_selectedTable!, pk.name, row[pk.name], data);
        if (mounted) {
          showAppSnackBar(context, tr('update_success'));
          _loadRows();
        }
      },
    );
  }

  void _showDeleteDialog(Map<String, dynamic> row) async {
    final pk = _primaryKeyColumn;
    if (pk == null) {
      showErrorDialog(context, 'No primary key detected for this table.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('delete_row_title')),
        content: Text(tr('delete_row')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(tr('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final service = await ref.read(
        supabaseServiceProvider(widget.connectionId).future,
      );
      await service.deleteRow(_selectedTable!, pk.name, row[pk.name]);
      if (mounted) {
        showAppSnackBar(context, tr('delete_success'));
        _loadRows();
      }
    } catch (e) {
      if (mounted) showErrorDialog(context, e.toString());
    }
  }

  void _showRowDialog({
    required String title,
    required Map<String, dynamic> initialData,
    required Future<void> Function(Map<String, dynamic>) onConfirm,
  }) {
    final controllers = <String, TextEditingController>{};
    final editableColumns = _columns
        .where((c) => !c.isPrimaryKey || initialData.isEmpty)
        .toList();
    // For insert, skip auto-generated primary key columns
    final insertColumns = initialData.isEmpty
        ? _columns.where((c) => !c.isPrimaryKey).toList()
        : _columns;

    final targetColumns = initialData.isEmpty ? insertColumns : editableColumns;

    for (final col in targetColumns) {
      controllers[col.name] = TextEditingController(
        text: initialData[col.name]?.toString() ?? '',
      );
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: targetColumns.map((col) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextField(
                      controller: controllers[col.name],
                      decoration: InputDecoration(
                        labelText:
                            '${col.name}${col.isPrimaryKey ? ' (PK)' : ''}',
                        hintText: col.displayType,
                        isDense: true,
                      ),
                      maxLines: col.type == 'object' || col.type == 'array'
                          ? 4
                          : 1,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                for (final c in controllers.values) {
                  c.dispose();
                }
                Navigator.pop(ctx);
              },
              child: Text(tr('cancel')),
            ),
            FilledButton(
              onPressed: () async {
                final data = <String, dynamic>{};
                for (final col in targetColumns) {
                  final raw = controllers[col.name]!.text.trim();
                  if (raw.isEmpty) {
                    continue;
                  }
                  data[col.name] = raw;
                }
                for (final c in controllers.values) {
                  c.dispose();
                }
                Navigator.pop(ctx);
                try {
                  await onConfirm(data);
                } catch (e) {
                  if (mounted) showErrorDialog(context, e.toString());
                }
              },
              child: Text(initialData.isEmpty ? tr('insert') : tr('update')),
            ),
          ],
        ),
      ),
    );
  }

  void _applyPreset(SavedFilter preset) {
    // The schema may have changed since the preset was saved.
    final names = {for (final c in _columns) c.name};
    setState(() {
      _orderBy = names.contains(preset.orderBy) ? preset.orderBy : null;
      _ascending = preset.ascending;
      _presetRevision++;
    });
    _applyFilters([
      for (final f in preset.filters)
        if (names.contains(f.column)) f,
    ]);
  }

  Future<void> _showSavedFilters() async {
    final table = _selectedTable;
    if (table == null) return;
    final preset = await showModalBottomSheet<SavedFilter>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SavedFilterSheet(
        service: SavedFilterService(),
        connectionId: widget.connectionId,
        table: table,
        filters: _filters,
        orderBy: _orderBy,
        ascending: _ascending,
      ),
    );
    if (preset != null && mounted && _selectedTable == table) {
      _applyPreset(preset);
    }
  }

  // ─── UI ───

  Widget _buildTableList(BuildContext context, List<String> tables) {
    return tables.isEmpty
        ? const Center(child: Text('No tables found'))
        : ListView.builder(
            itemCount: tables.length,
            itemBuilder: (context, index) {
              final table = tables[index];
              final isSelected = table == _selectedTable;
              return ListTile(
                dense: true,
                selected: isSelected,
                selectedTileColor: Theme.of(
                  context,
                ).colorScheme.primaryContainer.withValues(alpha: 0.3),
                leading: const Icon(Icons.table_chart_outlined, size: 18),
                title: Text(
                  table,
                  style: const TextStyle(fontSize: AppSizes.text13),
                ),
                onTap: () => _selectTable(table),
              );
            },
          );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_selectedTable ?? 'Supabase Query'),
        actions: [
          if (_columns.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.info_outline),
              tooltip: 'Table Schema',
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => SchemaDrawer(
                    tableName: _selectedTable!,
                    columns: _columns,
                  ),
                );
              },
            ),
          if (_selectedTable != null)
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              tooltip: tr('insert_row'),
              onPressed: _showInsertDialog,
            ),
          if (_columns.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.bookmarks_outlined),
              tooltip: tr('saved_filters'),
              onPressed: _showSavedFilters,
            ),
          if (_rows.isNotEmpty)
            PopupMenuButton<String>(
              icon: const Icon(Icons.download_outlined),
              tooltip: tr('export'),
              onSelected: (value) async {
                switch (value) {
                  case 'csv':
                    await CsvExporter.copyToClipboard(_rows);
                    if (context.mounted) {
                      showAppSnackBar(
                        context,
                        'CSV copied to clipboard (${_rows.length} rows)',
                      );
                    }
                  case 'json':
                    await CsvExporter.copyAsJson(_rows);
                    if (context.mounted) {
                      showAppSnackBar(
                        context,
                        'JSON copied to clipboard (${_rows.length} rows)',
                      );
                    }
                  case 'markdown':
                    await CsvExporter.copyAsMarkdown(_rows);
                    if (context.mounted) {
                      showAppSnackBar(
                        context,
                        'Markdown copied to clipboard (${_rows.length} rows)',
                      );
                    }
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'csv', child: Text('Copy as CSV')),
                const PopupMenuItem(value: 'json', child: Text('Copy as JSON')),
                PopupMenuItem(
                  value: 'markdown',
                  child: Text(tr('export_markdown')),
                ),
              ],
            ),
          IconButton(
            icon: const Icon(Icons.functions),
            tooltip: 'RPC Functions',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RpcScreen(connectionId: widget.connectionId),
                ),
              );
            },
          ),
        ],
      ),
      body: Row(
        children: [
          SizedBox(
            width: 200,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  width: double.infinity,
                  color: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                  child: Text(
                    'Tables',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                Expanded(
                  child: ref
                      .watch(tableListProvider(widget.connectionId))
                      .when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.error_outline, size: 32),
                                const SizedBox(height: 8),
                                Text(
                                  e.toString(),
                                  style: Theme.of(context).textTheme.bodySmall,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: () => ref.invalidate(
                                    tableListProvider(widget.connectionId),
                                  ),
                                  child: Text(tr('retry')),
                                ),
                              ],
                            ),
                          ),
                        ),
                        data: (tables) => _buildTableList(context, tables),
                      ),
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: _selectedTable == null
                ? Center(child: Text(tr('select_table')))
                : _buildDataArea(),
          ),
        ],
      ),
    );
  }

  Widget _buildDataArea() {
    if (_isLoadingSchema) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        if (_columns.isNotEmpty)
          FilterBuilder(
            key: ValueKey(_presetRevision),
            columns: _columns,
            initial: _presetRevision == 0 ? const [] : _filters,
            onApply: _applyFilters,
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Theme.of(context).dividerColor),
            ),
          ),
          child: Row(
            children: [
              Flexible(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      if (_totalCount != null)
                        Text(
                          'Total: $_totalCount rows',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        'Showing: ${_rows.length}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (_filters.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Chip(
                          label: Text('${_filters.length} filter(s)'),
                          onDeleted: () => _applyFilters([]),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          labelStyle: const TextStyle(
                            fontSize: AppSizes.text11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (_rows.length >= _offset + _limit && _rows.length < _maxRows)
                TextButton.icon(
                  onPressed: _isLoadingRows ? null : _loadMore,
                  icon: const Icon(Icons.arrow_downward, size: 14),
                  label: Text(
                    tr('load_more'),
                    style: const TextStyle(fontSize: AppSizes.text12),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: _error != null && _rows.isEmpty
              ? ErrorRetryWidget(message: _error!, onRetry: () => _loadRows())
              : _isLoadingRows && _rows.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : _rows.isEmpty
              ? const Center(child: Text('No data'))
              : DataTableView(
                  columns: _columns,
                  rows: _rows,
                  orderBy: _orderBy,
                  ascending: _ascending,
                  onSort: _sortBy,
                  onRowEdit: _columns.any((c) => c.isPrimaryKey)
                      ? _showEditDialog
                      : null,
                  onRowDelete: _columns.any((c) => c.isPrimaryKey)
                      ? _showDeleteDialog
                      : null,
                ),
        ),
      ],
    );
  }
}
