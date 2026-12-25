import 'package:supabase/supabase.dart';
import 'package:dio/dio.dart';

/// Column info parsed from OpenAPI spec.
class ColumnInfo {
  final String name;
  final String
  type; // e.g. "string", "integer", "number", "boolean", "array", "object"
  final String? format; // e.g. "uuid", "timestamp with time zone", "bigint"
  final String? description;
  final bool isPrimaryKey;

  const ColumnInfo({
    required this.name,
    required this.type,
    this.format,
    this.description,
    this.isPrimaryKey = false,
  });

  /// Human-readable display type.
  String get displayType {
    if (format != null && format!.isNotEmpty) return format!;
    return type;
  }
}

/// RPC function info parsed from OpenAPI spec.
class RpcFunctionInfo {
  final String name;
  final List<RpcParam> params;
  final String? description;

  const RpcFunctionInfo({
    required this.name,
    required this.params,
    this.description,
  });
}

class RpcParam {
  final String name;
  final String type;
  final String? format;
  final bool required;

  const RpcParam({
    required this.name,
    required this.type,
    this.format,
    this.required = true,
  });

  String get displayType {
    if (format != null && format!.isNotEmpty) return format!;
    return type;
  }
}

/// Filter for querying.
class QueryFilter {
  final String column;
  final String operator; // eq, neq, gt, gte, lt, lte, like, ilike, is
  final String value;

  const QueryFilter({
    required this.column,
    required this.operator,
    required this.value,
  });
}

class SupabaseQueryService {
  final SupabaseClient _client;
  final String _url;
  final String _anonKey;
  Map<String, dynamic>? _cachedSpec;
  DateTime? _specCacheTime;
  static const _specCacheTtl = Duration(minutes: 10);

  SupabaseQueryService({required String url, required String anonKey})
    : _url = url,
      _anonKey = anonKey,
      _client = SupabaseClient(
        url,
        anonKey,
        // Nobody signs in here, so there is no token to keep refreshing.
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );

  Options get _authHeaders => Options(
    headers: {'apikey': _anonKey, 'Authorization': 'Bearer $_anonKey'},
  );

  bool get _isSpecCacheExpired =>
      _specCacheTime == null ||
      DateTime.now().difference(_specCacheTime!) > _specCacheTtl;

  /// Fetches and caches the OpenAPI spec with TTL-based invalidation.
  Future<Map<String, dynamic>> _getSpec() async {
    if (_cachedSpec != null && !_isSpecCacheExpired) return _cachedSpec!;
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
      ),
    );
    try {
      final response = await dio.get('$_url/rest/v1/', options: _authHeaders);
      _cachedSpec = response.data as Map<String, dynamic>? ?? {};
      _specCacheTime = DateTime.now();
      return _cachedSpec!;
    } finally {
      dio.close();
    }
  }

  /// Fetches table names from PostgREST OpenAPI spec.
  Future<List<String>> listTables() async {
    final spec = await _getSpec();
    final paths = (spec['paths'] as Map?)?.keys ?? [];
    return paths
        .map((p) => p.toString().replaceFirst('/', ''))
        .where((name) => name.isNotEmpty && !name.startsWith('rpc/'))
        .toList()
      ..sort();
  }

  /// Fetches column info for a table from the OpenAPI spec.
  Future<List<ColumnInfo>> getTableSchema(String tableName) async {
    final spec = await _getSpec();
    final definitions = spec['definitions'] as Map<String, dynamic>? ?? {};
    final tableDef = definitions[tableName] as Map<String, dynamic>?;
    if (tableDef == null) return [];

    final properties = tableDef['properties'] as Map<String, dynamic>? ?? {};
    // Try to find primary key columns from the path parameters
    final pathDef = (spec['paths'] as Map?)?['/$tableName'] as Map?;
    final pkColumns = <String>{};
    if (pathDef != null) {
      // GET path often has parameters with "in: query" for primary keys
      final getOp = pathDef['get'] as Map?;
      if (getOp != null) {
        final params = getOp['parameters'] as List? ?? [];
        for (final p in params) {
          final param = p as Map;
          final name = param['name'] as String? ?? '';
          final description = param['description'] as String? ?? '';
          if (description.contains('Primary Key')) {
            pkColumns.add(name);
          }
        }
      }
    }

    return properties.entries.map((entry) {
      final colName = entry.key;
      final colDef = entry.value as Map<String, dynamic>;
      return ColumnInfo(
        name: colName,
        type: colDef['type'] as String? ?? 'string',
        format: colDef['format'] as String?,
        description: colDef['description'] as String?,
        isPrimaryKey: pkColumns.contains(colName),
      );
    }).toList();
  }

  /// Lists RPC functions from the OpenAPI spec.
  Future<List<RpcFunctionInfo>> listRpcFunctions() async {
    final spec = await _getSpec();
    final paths = spec['paths'] as Map<String, dynamic>? ?? {};
    final functions = <RpcFunctionInfo>[];

    for (final entry in paths.entries) {
      final path = entry.key;
      if (!path.startsWith('/rpc/')) continue;

      final funcName = path.replaceFirst('/rpc/', '');
      final pathDef = entry.value as Map<String, dynamic>;
      final postOp = pathDef['post'] as Map<String, dynamic>?;

      final params = <RpcParam>[];
      if (postOp != null) {
        final parameters = postOp['parameters'] as List? ?? [];
        for (final p in parameters) {
          final param = p as Map<String, dynamic>;
          // Body parameter contains the schema
          if (param['in'] == 'body') {
            final schema = param['schema'] as Map<String, dynamic>? ?? {};
            final props = schema['properties'] as Map<String, dynamic>? ?? {};
            final required =
                (schema['required'] as List?)?.cast<String>() ?? [];
            for (final propEntry in props.entries) {
              final propDef = propEntry.value as Map<String, dynamic>;
              params.add(
                RpcParam(
                  name: propEntry.key,
                  type: propDef['type'] as String? ?? 'string',
                  format: propDef['format'] as String?,
                  required: required.contains(propEntry.key),
                ),
              );
            }
          }
        }
      }

      functions.add(
        RpcFunctionInfo(
          name: funcName,
          params: params,
          description: postOp?['description'] as String?,
        ),
      );
    }

    functions.sort((a, b) => a.name.compareTo(b.name));
    return functions;
  }

  /// Queries a table with filters, ordering, and pagination.
  Future<List<Map<String, dynamic>>> queryTable(
    String tableName, {
    int limit = 50,
    int offset = 0,
    String? orderBy,
    bool ascending = true,
    List<QueryFilter> filters = const [],
  }) async {
    var query = _client.from(tableName).select();

    // Apply filters
    for (final f in filters) {
      switch (f.operator) {
        case 'eq':
          query = query.eq(f.column, f.value);
        case 'neq':
          query = query.neq(f.column, f.value);
        case 'gt':
          query = query.gt(f.column, f.value);
        case 'gte':
          query = query.gte(f.column, f.value);
        case 'lt':
          query = query.lt(f.column, f.value);
        case 'lte':
          query = query.lte(f.column, f.value);
        case 'like':
          query = query.like(f.column, '%${f.value}%');
        case 'ilike':
          query = query.ilike(f.column, '%${f.value}%');
        case 'is_null':
          query = query.isFilter(f.column, null);
        case 'not_null':
          query = query.not(f.column, 'is', null);
      }
    }

    final List<dynamic> data;
    if (orderBy != null) {
      data = await query
          .order(orderBy, ascending: ascending)
          .range(offset, offset + limit - 1);
    } else {
      data = await query.range(offset, offset + limit - 1);
    }
    return List<Map<String, dynamic>>.from(data);
  }

  /// Gets the row count for a table.
  Future<int> getRowCount(String tableName) async {
    final result = await _client
        .from(tableName)
        .select()
        .count(CountOption.exact);
    return result.count;
  }

  /// Calls an RPC function with the given parameters.
  Future<dynamic> callRpc(
    String functionName,
    Map<String, dynamic> params,
  ) async {
    final result = await _client.rpc(functionName, params: params);
    return result;
  }

  /// Inserts a new row into a table.
  Future<void> insertRow(String tableName, Map<String, dynamic> data) async {
    await _client.from(tableName).insert(data);
  }

  /// Updates a row identified by its primary key column.
  Future<void> updateRow(
    String tableName,
    String pkColumn,
    dynamic pkValue,
    Map<String, dynamic> data,
  ) async {
    await _client.from(tableName).update(data).eq(pkColumn, pkValue);
  }

  /// Deletes a row identified by its primary key column.
  Future<void> deleteRow(
    String tableName,
    String pkColumn,
    dynamic pkValue,
  ) async {
    await _client.from(tableName).delete().eq(pkColumn, pkValue);
  }

  /// Pings the Supabase connection by fetching the OpenAPI spec.
  Future<bool> ping() async {
    try {
      await _getSpec();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Clears the cached OpenAPI spec, forcing a re-fetch on next request.
  void clearSpecCache() {
    _cachedSpec = null;
    _specCacheTime = null;
  }

  void dispose() {
    _cachedSpec = null;
    _specCacheTime = null;
    _client.dispose();
  }
}
