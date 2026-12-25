import 'dart:convert';
import 'supabase_query_service.dart';

/// Result of a shell command execution.
class ShellResult {
  final String command;
  final String output;
  final bool isError;
  final List<Map<String, dynamic>>? tableData;
  final Duration elapsed;

  const ShellResult({
    required this.command,
    required this.output,
    this.isError = false,
    this.tableData,
    required this.elapsed,
  });
}

/// Parses and executes shell commands against a Supabase connection.
class ShellCommandService {
  final SupabaseQueryService _service;
  List<String>? _cachedTables;
  List<RpcFunctionInfo>? _cachedFunctions;
  DateTime? _cacheTime;
  static const _cacheTtl = Duration(minutes: 5);

  // Pre-compiled regexes for performance
  static final _rpcParenRegex = RegExp(
    r'^rpc\s+(\w+)\s*\((.*)\)\s*$',
    caseSensitive: false,
  );
  static final _rpcJsonRegex = RegExp(
    r'^rpc\s+(\w+)\s*(.*)',
    caseSensitive: false,
  );
  static final _selectRegex = RegExp(
    r'^select\s+(.*?)\s+from\s+(\w+)(.*)',
    caseSensitive: false,
  );
  static final _whereRegex = RegExp(
    r'where\s+(.+?)(?=\s+order|\s+limit|\s+offset|$)',
    caseSensitive: false,
  );
  static final _orderByRegex = RegExp(
    r'order\s+by\s+(\w+)(?:\s+(asc|desc))?',
    caseSensitive: false,
  );
  static final _limitRegex = RegExp(r'limit\s+(\d+)', caseSensitive: false);
  static final _offsetRegex = RegExp(r'offset\s+(\d+)', caseSensitive: false);
  static final _andSplitRegex = RegExp(r'\s+and\s+', caseSensitive: false);
  static final _conditionRegex = RegExp(
    r'''(\w+)\s*(!=|<>|>=|<=|>|<|=|like|ilike|is\s+not\s+null|is\s+null)\s*['"]?([^'"]*?)['"]?\s*$''',
    caseSensitive: false,
  );

  ShellCommandService(this._service);

  /// Execute a command string and return the result.
  Future<ShellResult> execute(String input) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return ShellResult(command: input, output: '', elapsed: Duration.zero);
    }

    final sw = Stopwatch()..start();
    try {
      final result = await _dispatch(trimmed);
      sw.stop();
      return ShellResult(
        command: input,
        output: result.output,
        tableData: result.tableData,
        elapsed: sw.elapsed,
      );
    } catch (e) {
      sw.stop();
      return ShellResult(
        command: input,
        output: e.toString(),
        isError: true,
        elapsed: sw.elapsed,
      );
    }
  }

  Future<({String output, List<Map<String, dynamic>>? tableData})> _dispatch(
    String input,
  ) async {
    // Meta-commands start with backslash
    if (input.startsWith('\\')) {
      return _handleMetaCommand(input);
    }

    // RPC call: rpc function_name(args)
    final rpcMatch = _rpcParenRegex.firstMatch(input);
    if (rpcMatch != null) {
      return _handleRpc(rpcMatch.group(1)!, rpcMatch.group(2)!.trim());
    }

    // RPC call without parens: rpc function_name {json}
    final rpcJsonMatch = _rpcJsonRegex.firstMatch(input);
    if (rpcJsonMatch != null) {
      return _handleRpc(rpcJsonMatch.group(1)!, rpcJsonMatch.group(2)!.trim());
    }

    // SQL-like SELECT: select ... from table ...
    final selectMatch = _selectRegex.firstMatch(input);
    if (selectMatch != null) {
      return _handleSelect(
        selectMatch.group(1)!.trim(),
        selectMatch.group(2)!.trim(),
        selectMatch.group(3)!.trim(),
      );
    }

    // help
    if (input.toLowerCase() == 'help' || input == '?') {
      return (output: _helpText(), tableData: null);
    }

    // clear is handled in the UI layer
    if (input.toLowerCase() == 'clear') {
      return (output: '', tableData: null);
    }

    return (
      output:
          'Unknown command: $input\nType "help" or "?" for available commands.',
      tableData: null,
    );
  }

  // ─── Meta Commands ───

  Future<({String output, List<Map<String, dynamic>>? tableData})>
  _handleMetaCommand(String input) async {
    final parts = input.split(RegExp(r'\s+'));
    final cmd = parts[0].toLowerCase();
    final arg = parts.length > 1 ? parts.sublist(1).join(' ') : null;

    switch (cmd) {
      case '\\dt':
        return _listTables();
      case '\\d':
        if (arg == null) {
          return _listTables();
        }
        return _describeTable(arg);
      case '\\df':
        if (arg == null) {
          return _listFunctions();
        }
        return _describeFunction(arg);
      case '\\x':
        return (
          output: 'Expanded display is always on for single-row results.',
          tableData: null,
        );
      case '\\?':
        return (output: _metaHelp(), tableData: null);
      case '\\conninfo':
        return (
          output: 'Connected via Supabase PostgREST API',
          tableData: null,
        );
      default:
        return (
          output: 'Unknown meta-command: $cmd\nType "\\?" for help.',
          tableData: null,
        );
    }
  }

  Future<({String output, List<Map<String, dynamic>>? tableData})>
  _listTables() async {
    final tables = await _getTables();
    if (tables.isEmpty) {
      return (output: 'No tables found.', tableData: null);
    }
    final rows = tables.map((t) => {'table_name': t}).toList();
    final buf = StringBuffer('Found ${tables.length} table(s):\n');
    for (final t in tables) {
      buf.writeln('  $t');
    }
    return (output: buf.toString().trimRight(), tableData: rows);
  }

  Future<({String output, List<Map<String, dynamic>>? tableData})>
  _describeTable(String tableName) async {
    final columns = await _service.getTableSchema(tableName);
    if (columns.isEmpty) {
      return (
        output: 'Table "$tableName" not found or has no columns.',
        tableData: null,
      );
    }

    final rows = columns
        .map(
          (c) => {
            'column': c.name,
            'type': c.displayType,
            'pk': c.isPrimaryKey ? 'YES' : '',
            'description': c.description ?? '',
          },
        )
        .toList();

    final buf = StringBuffer('Table: $tableName (${columns.length} columns)\n');
    final maxName = columns.fold<int>(
      6,
      (m, c) => c.name.length > m ? c.name.length : m,
    );
    final maxType = columns.fold<int>(
      4,
      (m, c) => c.displayType.length > m ? c.displayType.length : m,
    );

    buf.writeln(
      '${'Column'.padRight(maxName)}  ${'Type'.padRight(maxType)}  PK',
    );
    buf.writeln('${'─' * maxName}  ${'─' * maxType}  ──');
    for (final c in columns) {
      buf.writeln(
        '${c.name.padRight(maxName)}  ${c.displayType.padRight(maxType)}  ${c.isPrimaryKey ? '✓' : ''}',
      );
    }

    return (output: buf.toString().trimRight(), tableData: rows);
  }

  Future<({String output, List<Map<String, dynamic>>? tableData})>
  _listFunctions() async {
    final functions = await _getFunctions();
    if (functions.isEmpty) {
      return (output: 'No RPC functions found.', tableData: null);
    }

    final rows = functions
        .map(
          (f) => {
            'function': f.name,
            'params': f.params
                .map((p) => '${p.name} ${p.displayType}')
                .join(', '),
          },
        )
        .toList();

    final buf = StringBuffer('Found ${functions.length} function(s):\n');
    for (final f in functions) {
      final params = f.params
          .map((p) => '${p.name} ${p.displayType}')
          .join(', ');
      buf.writeln('  ${f.name}($params)');
    }
    return (output: buf.toString().trimRight(), tableData: rows);
  }

  Future<({String output, List<Map<String, dynamic>>? tableData})>
  _describeFunction(String funcName) async {
    final functions = await _getFunctions();
    final func = functions.where((f) => f.name == funcName).firstOrNull;
    if (func == null) {
      return (output: 'Function "$funcName" not found.', tableData: null);
    }

    final buf = StringBuffer('Function: ${func.name}\n');
    if (func.description != null) {
      buf.writeln('Description: ${func.description}');
    }
    if (func.params.isEmpty) {
      buf.writeln('Parameters: (none)');
    } else {
      buf.writeln('Parameters:');
      for (final p in func.params) {
        final req = p.required ? 'required' : 'optional';
        buf.writeln('  ${p.name}  ${p.displayType}  ($req)');
      }
    }
    buf.writeln(
      '\nUsage: rpc ${func.name}(${func.params.map((p) => '"${p.name}": value').join(', ')})',
    );
    return (output: buf.toString().trimRight(), tableData: null);
  }

  // ─── SQL-like SELECT ───

  Future<({String output, List<Map<String, dynamic>>? tableData})>
  _handleSelect(String columns, String table, String rest) async {
    // Validate table name against known tables
    final tables = await _getTables();
    if (!tables.contains(table)) {
      return (
        output:
            'Unknown table: "$table"\nAvailable tables: ${tables.join(', ')}',
        tableData: null,
      );
    }

    // Parse optional clauses
    int limit = 50;
    int offset = 0;
    String? orderBy;
    bool ascending = true;
    final filters = <QueryFilter>[];

    // Parse WHERE clause
    final whereMatch = _whereRegex.firstMatch(rest);
    if (whereMatch != null) {
      _parseWhere(whereMatch.group(1)!.trim(), filters);
    }

    // Parse ORDER BY
    final orderMatch = _orderByRegex.firstMatch(rest);
    if (orderMatch != null) {
      orderBy = orderMatch.group(1)!;
      ascending = (orderMatch.group(2) ?? 'asc').toLowerCase() == 'asc';
    }

    // Parse LIMIT
    final limitMatch = _limitRegex.firstMatch(rest);
    if (limitMatch != null) {
      limit = int.parse(limitMatch.group(1)!);
    }

    // Parse OFFSET
    final offsetMatch = _offsetRegex.firstMatch(rest);
    if (offsetMatch != null) {
      offset = int.parse(offsetMatch.group(1)!);
    }

    final rows = await _service.queryTable(
      table,
      limit: limit,
      offset: offset,
      orderBy: orderBy,
      ascending: ascending,
      filters: filters,
    );

    if (rows.isEmpty) {
      return (output: '(0 rows)', tableData: null);
    }

    // If specific columns requested (not *), filter
    List<Map<String, dynamic>> displayRows = rows;
    if (columns != '*') {
      final cols = columns.split(',').map((c) => c.trim()).toList();
      displayRows = rows.map((row) {
        final filtered = <String, dynamic>{};
        for (final col in cols) {
          if (row.containsKey(col)) {
            filtered[col] = row[col];
          }
        }
        return filtered;
      }).toList();
    }

    final buf = StringBuffer();
    buf.writeln(_formatTable(displayRows));
    buf.write('(${rows.length} row${rows.length == 1 ? '' : 's'})');

    return (output: buf.toString(), tableData: displayRows);
  }

  void _parseWhere(String whereClause, List<QueryFilter> filters) {
    // Support: column = value, column != value, column > value, etc.
    // Split on AND
    final conditions = whereClause.split(_andSplitRegex);
    for (final cond in conditions) {
      final match = _conditionRegex.firstMatch(cond.trim());
      if (match != null) {
        final col = match.group(1)!;
        final op = match.group(2)!.toLowerCase().trim();
        final val = match.group(3)!.trim();

        final mappedOp = switch (op) {
          '=' => 'eq',
          '!=' || '<>' => 'neq',
          '>' => 'gt',
          '>=' => 'gte',
          '<' => 'lt',
          '<=' => 'lte',
          'like' => 'like',
          'ilike' => 'ilike',
          _ when op.contains('not null') => 'not_null',
          _ when op.contains('null') => 'is_null',
          _ => 'eq',
        };

        filters.add(QueryFilter(column: col, operator: mappedOp, value: val));
      }
    }
  }

  // ─── RPC ───

  Future<({String output, List<Map<String, dynamic>>? tableData})> _handleRpc(
    String funcName,
    String argsStr,
  ) async {
    // Validate function name against known functions
    final functions = await _getFunctions();
    final func = functions.where((f) => f.name == funcName).firstOrNull;
    if (func == null) {
      return (
        output:
            'Unknown function: "$funcName"\nType "\\df" to list available functions.',
        tableData: null,
      );
    }

    Map<String, dynamic> params = {};
    if (argsStr.isNotEmpty) {
      // Try parsing as JSON object
      try {
        final parsed = jsonDecode(
          argsStr.startsWith('{') ? argsStr : '{$argsStr}',
        );
        if (parsed is Map<String, dynamic>) {
          params = parsed;
        }
      } catch (_) {
        // fallback to key=value parsing
        // Try key=value pairs
        final pairs = argsStr.split(',');
        for (final pair in pairs) {
          final kv = pair.split('=');
          if (kv.length == 2) {
            final key = kv[0].trim().replaceAll('"', '').replaceAll("'", '');
            var value = kv[1].trim().replaceAll('"', '').replaceAll("'", '');
            // Try to parse numbers/booleans
            params[key] = _tryParse(value);
          }
        }
      }
    }

    final result = await _service.callRpc(funcName, params);

    if (result is List && result.isNotEmpty && result.first is Map) {
      final rows = List<Map<String, dynamic>>.from(
        result.map((r) => Map<String, dynamic>.from(r as Map)),
      );
      final buf = StringBuffer();
      buf.writeln(_formatTable(rows));
      buf.write('(${rows.length} row${rows.length == 1 ? '' : 's'})');
      return (output: buf.toString(), tableData: rows);
    }

    final pretty = result is Map || result is List
        ? const JsonEncoder.withIndent('  ').convert(result)
        : result.toString();
    return (output: pretty, tableData: null);
  }

  dynamic _tryParse(String value) {
    if (value.toLowerCase() == 'true') return true;
    if (value.toLowerCase() == 'false') return false;
    if (value.toLowerCase() == 'null') return null;
    final asInt = int.tryParse(value);
    if (asInt != null) return asInt;
    final asDouble = double.tryParse(value);
    if (asDouble != null) return asDouble;
    return value;
  }

  // ─── Formatting ───

  String _formatTable(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) return '(0 rows)';
    final cols = rows.first.keys.toList();

    // Calculate column widths
    final widths = <String, int>{};
    for (final col in cols) {
      widths[col] = col.length;
      for (final row in rows) {
        final valLen = (row[col]?.toString() ?? 'null').length;
        if (valLen > widths[col]!) widths[col] = valLen;
      }
      // Cap at 40
      if (widths[col]! > 40) widths[col] = 40;
    }

    final buf = StringBuffer();
    // Header
    buf.writeln(cols.map((c) => c.padRight(widths[c]!)).join(' | '));
    buf.writeln(cols.map((c) => '─' * widths[c]!).join('─┼─'));
    // Rows
    for (final row in rows) {
      buf.writeln(
        cols
            .map((c) {
              final val = (row[c]?.toString() ?? 'null');
              final display = val.length > 40
                  ? '${val.substring(0, 37)}...'
                  : val;
              return display.padRight(widths[c]!);
            })
            .join(' | '),
      );
    }
    return buf.toString();
  }

  // ─── Caching ───

  bool get _isCacheExpired =>
      _cacheTime == null || DateTime.now().difference(_cacheTime!) > _cacheTtl;

  Future<List<String>> _getTables() async {
    if (_cachedTables == null || _isCacheExpired) {
      _cachedTables = await _service.listTables();
      _cacheTime = DateTime.now();
    }
    return _cachedTables!;
  }

  Future<List<RpcFunctionInfo>> _getFunctions() async {
    if (_cachedFunctions == null || _isCacheExpired) {
      _cachedFunctions = await _service.listRpcFunctions();
      _cacheTime = DateTime.now();
    }
    return _cachedFunctions!;
  }

  /// Clear cached metadata (useful after schema changes).
  void clearCache() {
    _cachedTables = null;
    _cachedFunctions = null;
    _cacheTime = null;
  }

  // ─── Help Text ───

  String _helpText() {
    return '''
DB Linker Shell — Available Commands

  Meta-commands (psql-style):
    \\dt              List all tables
    \\d <table>       Describe table schema
    \\df              List all RPC functions
    \\df <func>       Describe RPC function
    \\?               Show meta-command help
    \\conninfo        Show connection info

  SQL queries:
    SELECT * FROM <table>
    SELECT col1, col2 FROM <table> WHERE col = 'val'
    SELECT * FROM <table> WHERE col > 10 ORDER BY col DESC LIMIT 20
    SELECT * FROM <table> WHERE col LIKE 'pattern' AND col2 = 5

  RPC calls:
    rpc <function>("key": value, "key2": value)
    rpc <function>(key=value, key2=value)
    rpc <function> {"key": "value"}

  Other:
    help / ?          Show this help
    clear             Clear the screen''';
  }

  String _metaHelp() {
    return '''
Meta-commands:
  \\dt              List all tables
  \\d <table>       Describe table columns & types
  \\df              List all RPC functions
  \\df <func>       Describe function parameters
  \\conninfo        Show connection info
  \\?               Show this help''';
  }
}
