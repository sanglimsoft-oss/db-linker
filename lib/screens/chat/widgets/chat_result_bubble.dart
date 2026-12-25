import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ChatResultBubble extends StatelessWidget {
  final String content;
  final List<Map<String, dynamic>>? tableData;

  const ChatResultBubble({
    super.key,
    required this.content,
    this.tableData,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(Icons.table_chart, size: 14, color: theme.colorScheme.primary),
              const SizedBox(width: 4),
              Text(content,
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: theme.colorScheme.primary)),
              const Spacer(),
              if (tableData != null)
                IconButton(
                  icon: const Icon(Icons.copy, size: 14),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(
                      text: const JsonEncoder.withIndent('  ').convert(tableData),
                    ));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Copied'),
                          duration: Duration(seconds: 1)),
                    );
                  },
                ),
            ],
          ),
          // Table
          if (tableData != null && tableData!.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: theme.dividerColor),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 16,
                  headingRowHeight: 36,
                  dataRowMinHeight: 30,
                  dataRowMaxHeight: 48,
                  columns: tableData!.first.keys
                      .map((k) => DataColumn(
                            label: Text(k,
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold)),
                          ))
                      .toList(),
                  rows: tableData!.take(20).map((row) {
                    return DataRow(
                      cells: row.values.map((v) {
                        return DataCell(ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 200),
                          child: Text(
                            v?.toString() ?? 'null',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: v == null
                                  ? theme.colorScheme.outline
                                  : null,
                            ),
                          ),
                        ));
                      }).toList(),
                    );
                  }).toList(),
                ),
              ),
            )
          else if (tableData == null)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                content,
                style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
              ),
            ),
        ],
      ),
    );
  }
}
