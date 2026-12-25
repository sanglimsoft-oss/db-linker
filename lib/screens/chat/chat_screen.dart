import 'widgets/ai_consent.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../models/db_connection.dart';
import '../../providers/api_key_provider.dart';
import '../../providers/connection_provider.dart';
import '../../providers/query_provider.dart';
import '../../core/widgets/error_dialog.dart'
    show showErrorDialog, ErrorRetryWidget;
import '../../services/llm_service.dart';
import '../../services/chat_history_service.dart';
import '../../services/supabase_query_service.dart';
import 'widgets/chat_message_bubble.dart';
import 'widgets/chat_result_bubble.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String connectionId;

  const ChatScreen({super.key, required this.connectionId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatMessage {
  final String role; // 'user', 'assistant', 'system', 'result'
  final String content;
  final List<Map<String, dynamic>>? tableData;

  _ChatMessage({required this.role, required this.content, this.tableData});

  PersistedChatMessage toPersisted() =>
      PersistedChatMessage(role: role, content: content, tableData: tableData);

  static _ChatMessage fromPersisted(PersistedChatMessage p) =>
      _ChatMessage(role: p.role, content: p.content, tableData: p.tableData);
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  static const _maxMessages = 200;
  bool _isLoading = false;
  bool _isHistoryLoaded = false;

  // Streaming assistant reply: updated without setState so only the
  // last bubble rebuilds per token instead of the whole screen.
  final _streamBuffer = ValueNotifier<String>('');
  _ChatMessage? _streamingMessage;

  // Supabase-specific
  List<String>? _tables;
  Map<String, List<ColumnInfo>>? _schemas;
  String? _schemaError;

  // Connection type
  DbType? _dbType;

  @override
  void initState() {
    super.initState();
    _detectConnectionType();
  }

  void _detectConnectionType() {
    final connections = ref.read(connectionsProvider);
    final conn = connections
        .where((c) => c.id == widget.connectionId)
        .firstOrNull;
    _dbType = conn?.dbType;

    if (_dbType == DbType.supabase) {
      _loadSchema();
    } else {
      _loadHistory();
    }
  }

  Future<void> _loadHistory() async {
    if (_isHistoryLoaded) return;
    final saved = await ChatHistoryService.load(widget.connectionId);
    if (mounted) {
      setState(() {
        _messages.addAll(saved.map(_ChatMessage.fromPersisted));
        _isHistoryLoaded = true;
      });
    }
  }

  Future<void> _loadSchema() async {
    setState(() => _schemaError = null);
    try {
      final service = await ref.read(
        supabaseServiceProvider(widget.connectionId).future,
      );
      final tables = await service.listTables();
      final schemaResults = await Future.wait(
        tables.map((table) => service.getTableSchema(table)),
      );
      final schemas = <String, List<ColumnInfo>>{
        for (var i = 0; i < tables.length; i++) tables[i]: schemaResults[i],
      };
      if (mounted) {
        setState(() {
          _tables = tables;
          _schemas = schemas;
        });
        await _loadHistory();
      }
    } catch (e) {
      if (mounted) setState(() => _schemaError = e.toString());
    }
  }

  String _buildSupabaseSystemPrompt() {
    if (_tables == null || _schemas == null) {
      return 'You are a database assistant. The schema is still loading.';
    }
    final sb = StringBuffer();
    sb.writeln(
      'You are a database query assistant for a Supabase (PostgreSQL) database.',
    );
    sb.writeln('Available tables and their columns:');
    sb.writeln();
    for (final table in _tables!) {
      final cols = _schemas![table] ?? [];
      final colStr = cols.map((c) => '${c.name} (${c.displayType})').join(', ');
      sb.writeln('- $table: $colStr');
    }
    sb.writeln();
    sb.writeln(
      'When the user asks a question about data, respond with a JSON object like:',
    );
    sb.writeln(
      '{"action":"query","table":"table_name","filters":[{"column":"col","operator":"eq","value":"val"}],"orderBy":"col","ascending":false,"limit":20}',
    );
    sb.writeln('Operators: eq, neq, gt, gte, lt, lte, like, ilike');
    sb.writeln();
    sb.writeln(
      'When the user asks a question that doesn\'t need a query, respond normally with text.',
    );
    sb.writeln(
      'If the user asks to call an RPC function: {"action":"rpc","function":"func_name","params":{"key":"value"}}',
    );
    sb.writeln('Always respond in the same language the user uses.');
    return sb.toString();
  }

  String _buildPineconeSystemPrompt() {
    return '''You are a vector search assistant for a Pinecone database.
The user will ask natural-language questions. Your job is to:
1. Understand what the user is looking for
2. Confirm or paraphrase the search intent in a helpful way

The system will automatically convert the user's query to a vector and search Pinecone.
Always respond in the same language the user uses.''';
  }

  Future<void> _send() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    final llm = ref.read(llmServiceProvider);

    // Pinecone search also sends the question to the embedding API.
    if ((llm != null || _dbType == DbType.pinecone) &&
        !await ensureAiConsent(context)) {
      return;
    }
    if (!mounted) return;

    if (_dbType == DbType.pinecone) {
      await _sendPineconeQuery(text, llm);
    } else {
      await _sendSupabaseQuery(text, llm);
    }
  }

  Future<void> _sendPineconeQuery(String text, BaseLlmService? llm) async {
    final embeddingService = ref.read(embeddingServiceProvider);
    if (embeddingService == null) {
      showErrorDialog(context, tr('pinecone_no_embedding'));
      return;
    }

    _inputController.clear();
    setState(() {
      _messages.add(_ChatMessage(role: 'user', content: text));
      _trimMessages();
      _isLoading = true;
    });
    _scrollToBottom();

    try {
      // Embed the query
      final vector = await embeddingService.embed(text);

      // Search Pinecone
      final pineconeService = await ref.read(
        pineconeServiceProvider(widget.connectionId).future,
      );
      final result = await pineconeService.query(
        vector: vector,
        topK: 5,
        includeMetadata: true,
      );

      // Build result summary
      final matches = result.matches;
      if (matches.isEmpty) {
        setState(() {
          _messages.add(
            _ChatMessage(role: 'assistant', content: tr('no_matches')),
          );
        });
      } else {
        // LLM summary (optional)
        String summary = trArgs('top_results', {
          'k': matches.length.toString(),
        });

        if (llm != null) {
          try {
            final matchSummary = matches
                .map(
                  (m) =>
                      'Score: ${m.score.toStringAsFixed(3)}, Metadata: ${jsonEncode(m.metadata)}',
                )
                .join('\n');
            final llmMessages = [
              LlmMessage(role: 'system', content: _buildPineconeSystemPrompt()),
              ..._messages
                  .where((m) => m.role == 'user' || m.role == 'assistant')
                  .map((m) => LlmMessage(role: m.role, content: m.content)),
              LlmMessage(
                role: 'user',
                content:
                    'Search results:\n$matchSummary\n\nUser asked: "$text"\nProvide a brief, helpful summary in 1-2 sentences.',
              ),
            ];
            summary = await llm.chat(llmMessages);
          } catch (_) {
            // Fallback to simple summary
          }
        }

        final tableData = matches
            .map((m) => {'id': m.id, 'score': m.score, ...?m.metadata})
            .toList();

        setState(() {
          _messages.add(_ChatMessage(role: 'assistant', content: summary));
          _messages.add(
            _ChatMessage(
              role: 'result',
              content: '${matches.length} vectors found',
              tableData: tableData,
            ),
          );
        });
      }

      await _saveHistory();
    } catch (e) {
      if (mounted) showErrorDialog(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
      _scrollToBottom();
    }
  }

  Future<void> _sendSupabaseQuery(String text, BaseLlmService? llm) async {
    if (llm == null) {
      showErrorDialog(
        context,
        'LLM API key not set. Go to Settings > LLM API Setup.',
      );
      return;
    }

    _inputController.clear();
    setState(() {
      _messages.add(_ChatMessage(role: 'user', content: text));
      _trimMessages();
      _isLoading = true;
    });
    _scrollToBottom();

    final llmMessages = [
      LlmMessage(role: 'system', content: _buildSupabaseSystemPrompt()),
      ..._messages
          .where((m) => m.role == 'user' || m.role == 'assistant')
          .map((m) => LlmMessage(role: m.role, content: m.content)),
    ];

    final streamMsg = _ChatMessage(role: 'assistant', content: '');
    final buffer = StringBuffer();
    _streamBuffer.value = '';
    setState(() {
      _messages.add(streamMsg);
      _streamingMessage = streamMsg;
    });

    void commitBuffer() {
      final idx = _messages.indexOf(streamMsg);
      if (idx != -1) {
        _messages[idx] = _ChatMessage(
          role: 'assistant',
          content: buffer.toString(),
        );
      }
    }

    try {
      await for (final token in llm.chatStream(llmMessages)) {
        buffer.write(token);
        _streamBuffer.value = buffer.toString();
        _scrollToBottom();
      }

      commitBuffer();
      final action = _tryParseAction(buffer.toString());
      if (action != null) {
        await _executeAction(action);
      }

      await _saveHistory();
    } on LlmError catch (e) {
      commitBuffer();
      if (mounted) showErrorDialog(context, e.message);
    } catch (e) {
      commitBuffer();
      if (mounted) showErrorDialog(context, e.toString());
    } finally {
      _streamingMessage = null;
      if (mounted) setState(() => _isLoading = false);
      _scrollToBottom();
    }
  }

  Future<void> _saveHistory() async {
    await ChatHistoryService.save(
      widget.connectionId,
      _messages.map((m) => m.toPersisted()).toList(),
    );
  }

  Map<String, dynamic>? _tryParseAction(String response) {
    var json = response.trim();
    if (json.contains('```')) {
      final match = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(json);
      if (match != null) json = match.group(1)!.trim();
    }
    try {
      final parsed = jsonDecode(json);
      if (parsed is Map<String, dynamic> && parsed.containsKey('action')) {
        return parsed;
      }
    } catch (_) {}
    return null;
  }

  Future<void> _executeAction(Map<String, dynamic> action) async {
    try {
      final service = await ref.read(
        supabaseServiceProvider(widget.connectionId).future,
      );

      if (action['action'] == 'query') {
        final table = action['table'] as String;

        if (_tables != null && !_tables!.contains(table)) {
          setState(() {
            _messages.add(
              _ChatMessage(role: 'result', content: 'Unknown table: "$table"'),
            );
          });
          return;
        }

        final filters =
            (action['filters'] as List?)
                ?.map(
                  (f) => QueryFilter(
                    column: f['column'] as String,
                    operator: f['operator'] as String,
                    value: f['value'].toString(),
                  ),
                )
                .toList() ??
            [];
        final orderBy = action['orderBy'] as String?;
        final ascending = action['ascending'] as bool? ?? true;
        final limit = action['limit'] as int? ?? 20;

        final data = await service.queryTable(
          table,
          filters: filters,
          orderBy: orderBy,
          ascending: ascending,
          limit: limit,
        );

        setState(() {
          _messages.add(
            _ChatMessage(
              role: 'result',
              content: '${data.length} rows from "$table"',
              tableData: data,
            ),
          );
        });
      } else if (action['action'] == 'rpc') {
        final funcName = action['function'] as String;
        final params = (action['params'] as Map<String, dynamic>?) ?? {};

        final confirmed = await _confirmRpcExecution(funcName, params);
        if (!confirmed) {
          setState(() {
            _messages.add(
              _ChatMessage(
                role: 'result',
                content: 'RPC "$funcName" cancelled.',
              ),
            );
          });
          return;
        }

        final result = await service.callRpc(funcName, params);
        final resultStr = const JsonEncoder.withIndent('  ').convert(result);
        setState(() {
          _messages.add(
            _ChatMessage(
              role: 'result',
              content: resultStr,
              tableData: result is List
                  ? List<Map<String, dynamic>>.from(
                      result.whereType<Map<String, dynamic>>(),
                    )
                  : null,
            ),
          );
        });
      }
    } catch (e) {
      setState(() {
        _messages.add(_ChatMessage(role: 'result', content: 'Query error: $e'));
      });
    }
    _scrollToBottom();
  }

  Future<bool> _confirmRpcExecution(
    String funcName,
    Map<String, dynamic> params,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.functions),
        title: Text(trArgs('run_func_confirm', {'name': funcName})),
        content: params.isEmpty
            ? Text(tr('no_params_dot'))
            : Text(
                '${tr('parameters')}:\n${params.entries.map((e) => '  ${e.key}: ${e.value}').join('\n')}',
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('run')),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _trimMessages() {
    if (_messages.length > _maxMessages) {
      _messages.removeRange(0, _messages.length - _maxMessages);
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _streamBuffer.dispose();
    super.dispose();
  }

  String get _hintText {
    if (_dbType == DbType.pinecone) {
      return tr('pinecone_chat_hint');
    }
    return 'e.g., "Show me the latest 10 users"';
  }

  String get _emptyStateText {
    if (_dbType == DbType.pinecone) {
      return tr('pinecone_chat_title');
    }
    return 'Ask a question about your data';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPinecone = _dbType == DbType.pinecone;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('chat')),
        actions: [
          if (_messages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: tr('chat_history_cleared'),
              onPressed: () async {
                await ChatHistoryService.clear(widget.connectionId);
                setState(() => _messages.clear());
              },
            ),
        ],
      ),
      body: Column(
        children: [
          // Schema loading indicator (Supabase only)
          if (!isPinecone && _tables == null && _schemaError == null)
            const LinearProgressIndicator(),

          Expanded(
            child: !isPinecone && _schemaError != null && _messages.isEmpty
                ? ErrorRetryWidget(
                    message: 'Failed to load schema: $_schemaError',
                    onRetry: _loadSchema,
                  )
                : _messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPinecone ? Icons.hub_outlined : Icons.chat_outlined,
                          size: 48,
                          color: theme.colorScheme.outline,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _emptyStateText,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (!isPinecone)
                          Text(
                            _tables != null
                                ? '${_tables!.length} tables loaded'
                                : 'Loading schema...',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        if (isPinecone)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              tr('pinecone_chat_desc'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) =>
                        _buildMessage(_messages[index]),
                  ),
          ),

          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: LinearProgressIndicator(),
            ),

          // Input bar
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: theme.dividerColor)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      decoration: InputDecoration(
                        hintText: _hintText,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      maxLines: 3,
                      minLines: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _isLoading ? null : _send,
                    icon: const Icon(Icons.send, size: 20),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessage(_ChatMessage msg) {
    if (msg.role == 'result') {
      return ChatResultBubble(content: msg.content, tableData: msg.tableData);
    }
    if (identical(msg, _streamingMessage)) {
      return ValueListenableBuilder<String>(
        valueListenable: _streamBuffer,
        builder: (context, content, _) =>
            ChatMessageBubble(content: content, isUser: false),
      );
    }
    return ChatMessageBubble(content: msg.content, isUser: msg.role == 'user');
  }
}
