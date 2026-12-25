import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../providers/query_provider.dart';
import '../../services/supabase_query_service.dart';

class RpcScreen extends ConsumerStatefulWidget {
  final String connectionId;

  const RpcScreen({super.key, required this.connectionId});

  @override
  ConsumerState<RpcScreen> createState() => _RpcScreenState();
}

class _RpcScreenState extends ConsumerState<RpcScreen> {
  List<RpcFunctionInfo>? _functions;
  bool _isLoadingFunctions = true;
  String? _loadError;

  RpcFunctionInfo? _selectedFunction;
  final Map<String, TextEditingController> _paramControllers = {};
  bool _isExecuting = false;
  dynamic _result;
  String? _execError;

  @override
  void initState() {
    super.initState();
    _loadFunctions();
  }

  Future<void> _loadFunctions() async {
    try {
      final service =
          await ref.read(supabaseServiceProvider(widget.connectionId).future);
      final functions = await service.listRpcFunctions();
      setState(() {
        _functions = functions;
        _isLoadingFunctions = false;
      });
    } catch (e) {
      setState(() {
        _loadError = e.toString();
        _isLoadingFunctions = false;
      });
    }
  }

  void _selectFunction(RpcFunctionInfo func) {
    // Dispose old controllers
    for (final c in _paramControllers.values) {
      c.dispose();
    }
    _paramControllers.clear();

    // Create new controllers for each param
    for (final param in func.params) {
      _paramControllers[param.name] = TextEditingController();
    }

    setState(() {
      _selectedFunction = func;
      _result = null;
      _execError = null;
    });
  }

  Future<void> _execute() async {
    if (_selectedFunction == null) return;

    setState(() {
      _isExecuting = true;
      _execError = null;
      _result = null;
    });

    try {
      final service =
          await ref.read(supabaseServiceProvider(widget.connectionId).future);

      // Build params map
      final params = <String, dynamic>{};
      for (final param in _selectedFunction!.params) {
        final value = _paramControllers[param.name]?.text.trim() ?? '';
        if (value.isEmpty) continue;

        // Try to parse based on type
        params[param.name] = _parseValue(value, param.type);
      }

      final result = await service.callRpc(_selectedFunction!.name, params);
      setState(() {
        _result = result;
        _isExecuting = false;
      });
    } catch (e) {
      setState(() {
        _execError = e.toString();
        _isExecuting = false;
      });
    }
  }

  dynamic _parseValue(String value, String type) {
    return switch (type) {
      'integer' => int.tryParse(value) ?? value,
      'number' => double.tryParse(value) ?? value,
      'boolean' => value.toLowerCase() == 'true',
      'array' || 'object' => () {
          try {
            return jsonDecode(value);
          } catch (_) {
            return value;
          }
        }(),
      _ => value,
    };
  }

  @override
  void dispose() {
    for (final c in _paramControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('rpc_title'))),
      body: _isLoadingFunctions
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 48),
                      const SizedBox(height: 8),
                      Text(_loadError!),
                      const SizedBox(height: 8),
                      TextButton(
                          onPressed: _loadFunctions,
                          child: Text(tr('retry'))),
                    ],
                  ),
                )
              : _functions!.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.functions, size: 48, color: Colors.grey),
                          SizedBox(height: 8),
                          Text('No RPC functions found'),
                          SizedBox(height: 4),
                          Text(
                            'Create Postgres functions in your Supabase project\nto see them here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  : Row(
                      children: [
                        // Function list
                        SizedBox(
                          width: 220,
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                width: double.infinity,
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest
                                    .withValues(alpha: 0.3),
                                child: Text(
                                    'Functions (${_functions!.length})',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge),
                              ),
                              Expanded(
                                child: ListView.builder(
                                  itemCount: _functions!.length,
                                  itemBuilder: (context, index) {
                                    final func = _functions![index];
                                    final isSelected =
                                        func.name == _selectedFunction?.name;
                                    return ListTile(
                                      dense: true,
                                      selected: isSelected,
                                      selectedTileColor: Theme.of(context)
                                          .colorScheme
                                          .primaryContainer
                                          .withValues(alpha: 0.3),
                                      leading: const Icon(Icons.functions,
                                          size: 18),
                                      title: Text(func.name,
                                          style:
                                              const TextStyle(fontSize: 13)),
                                      subtitle: Text(
                                        '${func.params.length} param(s)',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      onTap: () => _selectFunction(func),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        const VerticalDivider(width: 1),
                        // Function detail
                        Expanded(
                          child: _selectedFunction == null
                              ? const Center(
                                  child:
                                      Text('Select a function from the left'))
                              : _buildFunctionDetail(),
                        ),
                      ],
                    ),
    );
  }

  Widget _buildFunctionDetail() {
    final func = _selectedFunction!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Function name header
          Row(
            children: [
              Icon(Icons.functions,
                  color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text(func.name,
                  style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
          if (func.description != null) ...[
            const SizedBox(height: 4),
            Text(func.description!,
                style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 20),

          // Parameters
          if (func.params.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest
                    .withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(tr('no_params'),
                  style: const TextStyle(color: Colors.grey)),
            )
          else ...[
            Text('Parameters',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            ...func.params.map((param) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextFormField(
                  controller: _paramControllers[param.name],
                  decoration: InputDecoration(
                    labelText: param.name,
                    helperText: param.displayType +
                        (param.required ? ' (required)' : ' (optional)'),
                    hintText: _hintForType(param.type),
                    prefixIcon: Icon(_iconForType(param.type), size: 18),
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: 16),

          // Execute button
          FilledButton.icon(
            onPressed: _isExecuting ? null : _execute,
            icon: _isExecuting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.play_arrow),
            label: Text(tr('execute')),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 20),

          // Result
          if (_execError != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Error',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color:
                            Theme.of(context).colorScheme.onErrorContainer,
                      )),
                  const SizedBox(height: 4),
                  SelectableText(_execError!,
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            Theme.of(context).colorScheme.onErrorContainer,
                      )),
                ],
              ),
            ),
          if (_result != null) _buildResult(),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final resultText = _result is String
        ? _result as String
        : const JsonEncoder.withIndent('  ').convert(_result);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Result', style: Theme.of(context).textTheme.titleSmall),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.copy, size: 18),
              tooltip: 'Copy',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: resultText));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Copied'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
          child: SelectableText(
            resultText,
            style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
          ),
        ),

        // If result is a list, show as table
        if (_result is List && (_result as List).isNotEmpty && (_result as List).first is Map)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: _buildResultTable(_result as List),
          ),
      ],
    );
  }

  Widget _buildResultTable(List rows) {
    final typedRows = rows.cast<Map<String, dynamic>>();
    final columns = typedRows.first.keys.toList();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 20,
        headingRowHeight: 40,
        dataRowMinHeight: 32,
        dataRowMaxHeight: 56,
        columns: columns
            .map((c) => DataColumn(
                  label: Text(c,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 12)),
                ))
            .toList(),
        rows: typedRows.map((row) {
          return DataRow(
            cells: columns.map((col) {
              final value = row[col];
              return DataCell(
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 250),
                  child: Text(
                    value?.toString() ?? 'null',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                    style: TextStyle(
                      fontSize: 12,
                      color: value == null
                          ? Theme.of(context).colorScheme.outline
                          : null,
                    ),
                  ),
                ),
              );
            }).toList(),
          );
        }).toList(),
      ),
    );
  }

  String _hintForType(String type) {
    return switch (type) {
      'integer' => 'e.g., 42',
      'number' => 'e.g., 3.14',
      'boolean' => 'true or false',
      'array' => 'e.g., [1, 2, 3]',
      'object' => 'e.g., {"key": "value"}',
      _ => 'Enter value',
    };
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
