import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/widgets/chart_view.dart';
import '../../../services/supabase_query_service.dart';
import '../../../core/theme/app_sizes.dart';

enum DataViewMode { table, chart }

class DataTableView extends StatefulWidget {
  final List<ColumnInfo> columns;
  final List<Map<String, dynamic>> rows;
  final String? orderBy;
  final bool ascending;
  final void Function(String column) onSort;
  final void Function(Map<String, dynamic> row)? onRowEdit;
  final void Function(Map<String, dynamic> row)? onRowDelete;

  const DataTableView({
    super.key,
    required this.columns,
    required this.rows,
    required this.orderBy,
    required this.ascending,
    required this.onSort,
    this.onRowEdit,
    this.onRowDelete,
  });

  @override
  State<DataTableView> createState() => _DataTableViewState();
}

class _DataTableViewState extends State<DataTableView> {
  DataViewMode _mode = DataViewMode.table;

  List<String> get _numericColumns => widget.columns
      .where(
        (c) =>
            [
              'integer',
              'number',
              'bigint',
              'float',
              'double',
              'numeric',
              'int4',
              'int8',
              'float4',
              'float8',
            ].contains(c.type.toLowerCase()) ||
            (c.format != null &&
                [
                  'integer',
                  'bigint',
                  'float',
                  'double precision',
                  'numeric',
                  'real',
                ].contains(c.format!.toLowerCase())),
      )
      .map((c) => c.name)
      .where((name) => widget.rows.any((r) => r[name] is num))
      .toList();

  @override
  Widget build(BuildContext context) {
    // Walks every row, so work it out once per build.
    final numericColumns = _numericColumns;
    final hasNumeric = numericColumns.isNotEmpty;

    return Column(
      children: [
        // View mode toggle
        if (hasNumeric)
          Container(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: SegmentedButton<DataViewMode>(
                    segments: [
                      ButtonSegment(
                        value: DataViewMode.table,
                        label: Text(
                          tr('table_view'),
                          style: const TextStyle(fontSize: AppSizes.text12),
                        ),
                        icon: const Icon(Icons.table_chart_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: DataViewMode.chart,
                        label: Text(
                          tr('chart_view'),
                          style: const TextStyle(fontSize: AppSizes.text12),
                        ),
                        icon: const Icon(Icons.bar_chart, size: 16),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (s) => setState(() => _mode = s.first),
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: _mode == DataViewMode.chart && hasNumeric
              ? ChartView(rows: widget.rows, numericColumns: numericColumns)
              : _buildTable(context),
        ),
      ],
    );
  }

  Widget _buildTable(BuildContext context) {
    final columnNames = widget.columns.isNotEmpty
        ? widget.columns.map((c) => c.name).toList()
        : <String>[];

    final displayColumns = columnNames.isNotEmpty && widget.rows.isNotEmpty
        ? columnNames
        : (widget.rows.isNotEmpty
              ? widget.rows.first.keys.toList()
              : <String>[]);

    final hasCrud = widget.onRowEdit != null || widget.onRowDelete != null;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          columnSpacing: 20,
          headingRowHeight: 44,
          dataRowMinHeight: 36,
          dataRowMaxHeight: 64,
          sortColumnIndex:
              widget.orderBy != null && displayColumns.contains(widget.orderBy)
              ? displayColumns.indexOf(widget.orderBy!) + (hasCrud ? 1 : 0)
              : null,
          sortAscending: widget.ascending,
          columns: [
            if (hasCrud)
              DataColumn(
                label: Icon(
                  Icons.edit_note,
                  size: 16,
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
            ...displayColumns.map((col) {
              final colInfo = widget.columns
                  .where((c) => c.name == col)
                  .firstOrNull;
              return DataColumn(
                label: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      col,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: AppSizes.text12,
                      ),
                    ),
                    if (colInfo != null)
                      Text(
                        colInfo.displayType,
                        style: TextStyle(
                          fontSize: AppSizes.text9,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                  ],
                ),
                onSort: (colIdx, asc) => widget.onSort(col),
              );
            }),
          ],
          rows: widget.rows.map((row) {
            return DataRow(
              cells: [
                if (hasCrud)
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.onRowEdit != null)
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            tooltip: tr('edit_row'),
                            onPressed: () => widget.onRowEdit!(row),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                          ),
                        if (widget.onRowDelete != null)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 16),
                            tooltip: tr('delete_row_title'),
                            onPressed: () => widget.onRowDelete!(row),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            color: Theme.of(context).colorScheme.error,
                          ),
                      ],
                    ),
                  ),
                ...displayColumns.map((col) {
                  final value = row[col];
                  return DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Text(
                        _formatValue(value),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 2,
                        style: TextStyle(
                          fontSize: AppSizes.text12,
                          fontFamily: value is Map || value is List
                              ? 'monospace'
                              : null,
                          color: value == null
                              ? Theme.of(context).colorScheme.outline
                              : null,
                          fontStyle: value == null ? FontStyle.italic : null,
                        ),
                      ),
                    ),
                    onTap: () => _showCellDetail(context, col, value),
                  );
                }),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  String _formatValue(dynamic value) {
    if (value == null) return 'null';
    if (value is Map || value is List) {
      return const JsonEncoder.withIndent(null).convert(value);
    }
    return value.toString();
  }

  void _showCellDetail(BuildContext context, String column, dynamic value) {
    final text = value == null
        ? 'null'
        : value is Map || value is List
        ? const JsonEncoder.withIndent('  ').convert(value)
        : value.toString();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(column, style: const TextStyle(fontSize: AppSizes.text14)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              text,
              style: const TextStyle(
                fontSize: AppSizes.text13,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Copied to clipboard'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
            child: Text(tr('copy')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('close')),
          ),
        ],
      ),
    );
  }
}
