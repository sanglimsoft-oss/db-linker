import 'package:flutter/material.dart';
import '../../../services/supabase_query_service.dart';
import '../../../core/theme/app_sizes.dart';

class SchemaDrawer extends StatelessWidget {
  final String tableName;
  final List<ColumnInfo> columns;

  const SchemaDrawer({
    super.key,
    required this.tableName,
    required this.columns,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.85,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.outline.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(AppSizes.corner2),
              ),
            ),
            // Title
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.schema_outlined, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '$tableName schema',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Spacer(),
                  Text(
                    '${columns.length} columns',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Column list
            Expanded(
              child: ListView.separated(
                controller: scrollController,
                itemCount: columns.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final col = columns[index];
                  return ListTile(
                    dense: true,
                    leading: Icon(
                      _iconForType(col.type),
                      size: 18,
                      color: col.isPrimaryKey
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outline,
                    ),
                    title: Row(
                      children: [
                        Text(
                          col.name,
                          style: TextStyle(
                            fontSize: AppSizes.text13,
                            fontWeight: col.isPrimaryKey
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        if (col.isPrimaryKey) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(
                                AppSizes.corner4,
                              ),
                            ),
                            child: Text(
                              'PK',
                              style: TextStyle(
                                fontSize: AppSizes.text9,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      col.displayType,
                      style: TextStyle(
                        fontSize: AppSizes.text11,
                        color: Theme.of(context).colorScheme.outline,
                        fontFamily: 'monospace',
                      ),
                    ),
                    trailing: col.description != null
                        ? Tooltip(
                            message: col.description!,
                            child: const Icon(Icons.info_outline, size: 16),
                          )
                        : null,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  IconData _iconForType(String type) {
    return switch (type) {
      'integer' || 'number' => Icons.tag,
      'boolean' => Icons.toggle_on_outlined,
      'array' => Icons.data_array,
      'object' => Icons.data_object,
      _ => Icons.text_fields,
    };
  }
}
