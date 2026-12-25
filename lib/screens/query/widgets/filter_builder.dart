import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../services/supabase_query_service.dart';
import '../../../core/theme/app_sizes.dart';

class FilterBuilder extends StatefulWidget {
  final List<ColumnInfo> columns;
  final void Function(List<QueryFilter> filters) onApply;
  final List<QueryFilter> initial;

  const FilterBuilder({
    super.key,
    this.initial = const [],
    required this.columns,
    required this.onApply,
  });

  @override
  State<FilterBuilder> createState() => _FilterBuilderState();
}

class _FilterBuilderState extends State<FilterBuilder> {
  final List<_FilterRow> _filterRows = [];
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    for (final f in widget.initial) {
      _filterRows.add(
        _FilterRow(
          column: f.column,
          operator: f.operator,
          controller: TextEditingController(text: f.value),
        ),
      );
    }
    _expanded = _filterRows.isNotEmpty;
  }

  static const _operators = {
    'eq': '=',
    'neq': '!=',
    'gt': '>',
    'gte': '>=',
    'lt': '<',
    'lte': '<=',
    'like': 'contains',
    'ilike': 'contains (case-insensitive)',
    'is_null': 'is null',
    'not_null': 'is not null',
  };

  void _addFilter() {
    setState(() {
      _filterRows.add(
        _FilterRow(
          column: widget.columns.first.name,
          operator: 'eq',
          controller: TextEditingController(),
        ),
      );
    });
  }

  void _removeFilter(int index) {
    setState(() {
      _filterRows[index].controller.dispose();
      _filterRows.removeAt(index);
    });
  }

  void _apply() {
    final filters = _filterRows
        .where(
          (r) =>
              r.operator == 'is_null' ||
              r.operator == 'not_null' ||
              r.controller.text.trim().isNotEmpty,
        )
        .map(
          (r) => QueryFilter(
            column: r.column,
            operator: r.operator,
            value: r.controller.text.trim(),
          ),
        )
        .toList();
    widget.onApply(filters);
  }

  void _clear() {
    setState(() {
      for (final row in _filterRows) {
        row.controller.dispose();
      }
      _filterRows.clear();
    });
    widget.onApply([]);
  }

  @override
  void dispose() {
    for (final row in _filterRows) {
      row.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.filter_list,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Filters',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const Spacer(),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),

          // Filter rows
          if (_expanded) ...[
            ..._filterRows.asMap().entries.map((entry) {
              final index = entry.key;
              final row = entry.value;
              final needsValue =
                  row.operator != 'is_null' && row.operator != 'not_null';

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    // Column dropdown
                    SizedBox(
                      width: 150,
                      child: DropdownButtonFormField<String>(
                        initialValue: row.column,
                        isDense: true,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        style: const TextStyle(fontSize: AppSizes.text12),
                        items: widget.columns
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.name,
                                child: Text(
                                  c.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => row.column = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Operator dropdown
                    SizedBox(
                      width: 160,
                      child: DropdownButtonFormField<String>(
                        initialValue: row.operator,
                        isDense: true,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        style: const TextStyle(fontSize: AppSizes.text12),
                        items: _operators.entries
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.key,
                                child: Text(e.value),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => row.operator = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Value input
                    if (needsValue)
                      Expanded(
                        child: TextFormField(
                          controller: row.controller,
                          decoration: const InputDecoration(
                            hintText: 'Value',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          style: const TextStyle(fontSize: AppSizes.text12),
                          onFieldSubmitted: (_) => _apply(),
                        ),
                      )
                    else
                      const Expanded(child: SizedBox()),
                    const SizedBox(width: 4),

                    // Remove button
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _removeFilter(index),
                    ),
                  ],
                ),
              );
            }),

            // Action buttons
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: _addFilter,
                    icon: const Icon(Icons.add, size: 16),
                    label: Text(
                      tr('add_filter'),
                      style: const TextStyle(fontSize: AppSizes.text12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_filterRows.isNotEmpty) ...[
                    FilledButton(
                      onPressed: _apply,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                      child: Text(
                        tr('apply'),
                        style: const TextStyle(fontSize: AppSizes.text12),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _clear,
                      child: Text(
                        tr('clear'),
                        style: const TextStyle(fontSize: AppSizes.text12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterRow {
  String column;
  String operator;
  final TextEditingController controller;

  _FilterRow({
    required this.column,
    required this.operator,
    required this.controller,
  });
}
