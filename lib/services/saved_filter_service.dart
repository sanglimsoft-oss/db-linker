import 'package:hive_flutter/hive_flutter.dart';

import 'supabase_query_service.dart';

/// A named set of filters and sort order for one table.
class SavedFilter {
  final String name;
  final List<QueryFilter> filters;
  final String? orderBy;
  final bool ascending;

  const SavedFilter({
    required this.name,
    required this.filters,
    this.orderBy,
    this.ascending = true,
  });

  factory SavedFilter.fromMap(Map<dynamic, dynamic> map) => SavedFilter(
    name: map['name'] as String,
    orderBy: map['orderBy'] as String?,
    ascending: map['ascending'] as bool? ?? true,
    filters: [
      for (final f in (map['filters'] as List).cast<Map<dynamic, dynamic>>())
        QueryFilter(
          column: f['column'] as String,
          operator: f['operator'] as String,
          value: f['value'] as String,
        ),
    ],
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'orderBy': orderBy,
    'ascending': ascending,
    'filters': [
      for (final f in filters)
        {'column': f.column, 'operator': f.operator, 'value': f.value},
    ],
  };
}

/// Keeps presets per connection and table. Filter values can hold query data,
/// so the box is opened encrypted at startup.
class SavedFilterService {
  static const boxName = 'saved_filters';

  final Box _box;

  SavedFilterService([Box? box]) : _box = box ?? Hive.box(boxName);

  static String _key(String connectionId, String table) =>
      '$connectionId/$table';

  List<SavedFilter> list(String connectionId, String table) => [
    for (final m
        in _box.get(_key(connectionId, table), defaultValue: const []) as List)
      SavedFilter.fromMap(m as Map),
  ];

  /// Adds [preset], replacing one with the same name.
  Future<void> save(String connectionId, String table, SavedFilter preset) =>
      _box.put(_key(connectionId, table), [
        for (final old in list(connectionId, table))
          if (old.name != preset.name) old.toMap(),
        preset.toMap(),
      ]);

  Future<void> delete(String connectionId, String table, String name) =>
      _box.put(_key(connectionId, table), [
        for (final old in list(connectionId, table))
          if (old.name != name) old.toMap(),
      ]);

  Future<void> deleteConnection(String connectionId) => _box.deleteAll(
    _box.keys.where((k) => '$k'.startsWith('$connectionId/')).toList(),
  );
}
