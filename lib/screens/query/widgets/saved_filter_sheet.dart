import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../services/saved_filter_service.dart';
import '../../../services/supabase_query_service.dart';

/// Saves the applied filters under a name, or picks a saved preset.
class SavedFilterSheet extends StatefulWidget {
  final SavedFilterService service;
  final String connectionId;
  final String table;
  final List<QueryFilter> filters;
  final String? orderBy;
  final bool ascending;

  const SavedFilterSheet({
    super.key,
    required this.service,
    required this.connectionId,
    required this.table,
    required this.filters,
    required this.orderBy,
    required this.ascending,
  });

  @override
  State<SavedFilterSheet> createState() => _SavedFilterSheetState();
}

class _SavedFilterSheetState extends State<SavedFilterSheet> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    await widget.service.save(
      widget.connectionId,
      widget.table,
      SavedFilter(
        name: name,
        filters: widget.filters,
        orderBy: widget.orderBy,
        ascending: widget.ascending,
      ),
    );
    if (mounted) setState(_name.clear);
  }

  @override
  Widget build(BuildContext context) {
    final presets = widget.service.list(widget.connectionId, widget.table);
    final canSave = widget.filters.isNotEmpty || widget.orderBy != null;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(
              tr('saved_filters'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _name,
              enabled: canSave,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(
                labelText: tr('preset_name'),
                helperText: canSave ? null : tr('preset_needs_filter'),
                helperMaxLines: 2,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.save_outlined),
                  tooltip: tr('save'),
                  onPressed: canSave ? _save : null,
                ),
              ),
            ),
            if (presets.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(tr('no_saved_filters')),
              ),
            for (final preset in presets)
              ListTile(
                title: Text(preset.name, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  [
                    for (final f in preset.filters)
                      '${f.column} ${f.operator} ${f.value}'.trim(),
                    if (preset.orderBy != null)
                      '${preset.orderBy} ${preset.ascending ? '↑' : '↓'}',
                  ].join(', '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => Navigator.pop(context, preset),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: tr('delete'),
                  onPressed: () async {
                    await widget.service.delete(
                      widget.connectionId,
                      widget.table,
                      preset.name,
                    );
                    if (mounted) setState(() {});
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
