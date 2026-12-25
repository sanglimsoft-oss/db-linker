import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/db_colors.dart';
import '../../core/widgets/sql_highlight.dart';
import '../../providers/query_provider.dart';
import '../../services/shell_command_service.dart';
import '../../services/shell_history_service.dart';
import '../../core/theme/app_sizes.dart';

/// A terminal entry: either user input or command output.
class _ShellEntry {
  final String? prompt;
  final String text;
  final bool isError;
  final List<Map<String, dynamic>>? tableData;
  final Duration? elapsed;
  final bool isSql;

  _ShellEntry({
    this.prompt,
    required this.text,
    this.isError = false,
    this.tableData,
    this.elapsed,
    this.isSql = false,
  });
}

/// A saved shell shortcut command.
class _ShellShortcut {
  final String label;
  final String command;
  final bool isDefault;

  const _ShellShortcut({
    required this.label,
    required this.command,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {'label': label, 'command': command};

  factory _ShellShortcut.fromJson(Map<String, dynamic> json) => _ShellShortcut(
    label: json['label'] as String,
    command: json['command'] as String,
  );
}

const _defaultShortcuts = [
  _ShellShortcut(label: '\\dt', command: '\\dt', isDefault: true),
  _ShellShortcut(label: '\\df', command: '\\df', isDefault: true),
  _ShellShortcut(
    label: 'SELECT *',
    command: 'SELECT * FROM  LIMIT 20',
    isDefault: true,
  ),
  _ShellShortcut(label: 'help', command: 'help', isDefault: true),
  _ShellShortcut(label: 'clear', command: 'clear', isDefault: true),
];

class ShellScreen extends ConsumerStatefulWidget {
  final String connectionId;

  const ShellScreen({super.key, required this.connectionId});

  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();
  final _keyboardFocusNode = FocusNode();
  final _entries = <_ShellEntry>[];
  final _history = <String>[];
  int _historyIndex = -1;

  static const _maxEntries = 500;
  static const _maxHistory = 200;
  bool _isExecuting = false;
  ShellCommandService? _shellService;
  late List<_ShellShortcut> _shortcuts;

  static const _hiveKey = 'shell_shortcuts';

  bool _isSqlCommand(String input) {
    final upper = input.trim().toUpperCase();
    const sqlPrefixes = [
      'SELECT',
      'INSERT',
      'UPDATE',
      'DELETE',
      'CREATE',
      'DROP',
      'ALTER',
      'WITH',
      'EXPLAIN',
      'ANALYZE',
    ];
    return sqlPrefixes.any((p) => upper.startsWith(p));
  }

  @override
  void initState() {
    super.initState();
    _entries.add(
      _ShellEntry(
        text:
            'DB Linker Shell v1.5.0\n'
            'Type "help" for available commands, "\\?" for meta-commands.\n'
            '─────────────────────────────────────────',
      ),
    );
    _loadShortcuts();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final saved = await ShellHistoryService.load();
    if (mounted) setState(() => _history.addAll(saved));
  }

  void _loadShortcuts() {
    final box = Hive.box('settings');
    final saved = box.get(_hiveKey) as List?;
    final userShortcuts =
        saved
            ?.map(
              (e) =>
                  _ShellShortcut.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList() ??
        [];
    _shortcuts = [..._defaultShortcuts, ...userShortcuts];
  }

  void _saveUserShortcuts() {
    final box = Hive.box('settings');
    final userOnly = _shortcuts.where((s) => !s.isDefault).toList();
    box.put(_hiveKey, userOnly.map((s) => s.toJson()).toList());
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _keyboardFocusNode.dispose();
    _shellService?.clearCache();
    super.dispose();
  }

  void _trimEntries() {
    if (_entries.length > _maxEntries) {
      _entries.removeRange(0, _entries.length - _maxEntries);
    }
  }

  void _trimHistory() {
    if (_history.length > _maxHistory) {
      _history.removeRange(0, _history.length - _maxHistory);
    }
  }

  Future<ShellCommandService> _getService() async {
    if (_shellService != null) return _shellService!;
    final supabaseService = await ref.read(
      supabaseServiceProvider(widget.connectionId).future,
    );
    _shellService = ShellCommandService(supabaseService);
    return _shellService!;
  }

  Future<void> _executeCommand(String input) async {
    if (input.trim().isEmpty) return;

    if (_history.isEmpty || _history.last != input) {
      _history.add(input);
      _trimHistory();
      ShellHistoryService.append(input);
    }
    _historyIndex = -1;

    if (input.trim().toLowerCase() == 'clear') {
      setState(() => _entries.clear());
      _inputController.clear();
      return;
    }

    final isSql = _isSqlCommand(input);
    setState(() {
      _entries.add(_ShellEntry(prompt: 'db>', text: input, isSql: isSql));
      _isExecuting = true;
    });
    _inputController.clear();
    _scrollToBottom();

    try {
      final service = await _getService();
      final result = await service.execute(input);

      if (result.output.isNotEmpty) {
        setState(() {
          _entries.add(
            _ShellEntry(
              text: result.output,
              isError: result.isError,
              tableData: result.tableData,
              elapsed: result.elapsed,
            ),
          );
        });
      }
    } catch (e) {
      setState(() {
        _entries.add(_ShellEntry(text: 'Error: $e', isError: true));
      });
    } finally {
      _trimEntries();
      setState(() => _isExecuting = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleHistoryUp() {
    if (_history.isEmpty) return;
    if (_historyIndex == -1) {
      _historyIndex = _history.length - 1;
    } else if (_historyIndex > 0) {
      _historyIndex--;
    }
    _inputController.text = _history[_historyIndex];
    _inputController.selection = TextSelection.fromPosition(
      TextPosition(offset: _inputController.text.length),
    );
  }

  void _handleHistoryDown() {
    if (_history.isEmpty || _historyIndex == -1) return;
    if (_historyIndex < _history.length - 1) {
      _historyIndex++;
      _inputController.text = _history[_historyIndex];
    } else {
      _historyIndex = -1;
      _inputController.clear();
    }
    _inputController.selection = TextSelection.fromPosition(
      TextPosition(offset: _inputController.text.length),
    );
  }

  void _onShortcutTap(_ShellShortcut shortcut) {
    final cmd = shortcut.command;
    if (cmd.endsWith(' ')) {
      _inputController.text = cmd;
      _inputController.selection = TextSelection.fromPosition(
        TextPosition(offset: cmd.length),
      );
      _focusNode.requestFocus();
    } else {
      _executeCommand(cmd);
      _focusNode.requestFocus();
    }
  }

  void _showAddShortcutDialog() {
    final labelCtrl = TextEditingController();
    final cmdCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('add_shortcut')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: labelCtrl,
              decoration: InputDecoration(
                labelText: tr('label_field'),
                hintText: tr('label_hint'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: cmdCtrl,
              decoration: InputDecoration(
                labelText: tr('command_field'),
                hintText: tr('command_hint'),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('cancel')),
          ),
          FilledButton(
            onPressed: () {
              final label = labelCtrl.text.trim();
              final cmd = cmdCtrl.text.trim();
              if (label.isNotEmpty && cmd.isNotEmpty) {
                setState(() {
                  _shortcuts.add(_ShellShortcut(label: label, command: cmd));
                });
                _saveUserShortcuts();
              }
              Navigator.pop(ctx);
            },
            child: Text(tr('add')),
          ),
        ],
      ),
    ).then((_) {
      labelCtrl.dispose();
      cmdCtrl.dispose();
    });
  }

  void _showDeleteShortcutDialog(_ShellShortcut shortcut, int index) {
    if (shortcut.isDefault) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('delete_shortcut')),
        content: Text(
          trArgs('delete_shortcut_confirm', {'name': shortcut.label}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('cancel')),
          ),
          FilledButton(
            onPressed: () {
              setState(() => _shortcuts.removeAt(index));
              _saveUserShortcuts();
              Navigator.pop(ctx);
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            child: Text(tr('delete')),
          ),
        ],
      ),
    );
  }

  void _showHistorySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.5,
        maxChildSize: 0.85,
        builder: (ctx, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    tr('shell_history'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  TextButton(
                    onPressed: () async {
                      await ShellHistoryService.clear();
                      setState(() => _history.clear());
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(
                      tr('clear'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _history.isEmpty
                  ? Center(child: Text(tr('no_data')))
                  : ListView.builder(
                      controller: scrollCtrl,
                      itemCount: _history.length,
                      itemBuilder: (ctx, index) {
                        final cmd = _history[_history.length - 1 - index];
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.history, size: 16),
                          title: Text(
                            cmd,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: AppSizes.text13,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () {
                            Navigator.pop(ctx);
                            _inputController.text = cmd;
                            _inputController.selection =
                                TextSelection.fromPosition(
                                  TextPosition(
                                    offset: _inputController.text.length,
                                  ),
                                );
                            _focusNode.requestFocus();
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark ? DbColors.terminalBgDark : DbColors.terminalBgLight;
    const textColor = DbColors.terminalText;
    const promptColor = DbColors.terminalPrompt;
    const errorColor = DbColors.terminalError;
    const dimColor = DbColors.terminalDim;
    final chipBg = isDark
        ? DbColors.terminalChipBgDark
        : DbColors.terminalChipBgLight;
    final chipBorder = isDark
        ? DbColors.terminalChipBorderDark
        : DbColors.terminalChipBorderLight;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('shell')),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: tr('shell_history'),
            onPressed: _showHistorySheet,
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Clear',
            onPressed: () => setState(() => _entries.clear()),
          ),
          if (_shellService != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh cache',
              onPressed: () {
                _shellService!.clearCache();
                setState(() {
                  _entries.add(_ShellEntry(text: 'Cache cleared.'));
                });
                _scrollToBottom();
              },
            ),
        ],
      ),
      body: Container(
        color: bgColor,
        child: Column(
          children: [
            // Output area
            Expanded(
              child: GestureDetector(
                onTap: () => _focusNode.requestFocus(),
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: _entries.length,
                  itemBuilder: (context, index) {
                    final entry = _entries[index];

                    if (entry.prompt != null) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: entry.isSql
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${entry.prompt} ',
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: AppSizes.text14,
                                      color: promptColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Expanded(
                                    child: SqlHighlightText(
                                      sql: entry.text,
                                      fontSize: AppSizes.text14,
                                    ),
                                  ),
                                ],
                              )
                            : SelectableText.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '${entry.prompt} ',
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: AppSizes.text14,
                                        color: promptColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(
                                      text: entry.text,
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: AppSizes.text14,
                                        color: textColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText(
                            entry.text,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: AppSizes.text13,
                              color: entry.isError ? errorColor : textColor,
                              height: 1.4,
                            ),
                          ),
                          if (entry.elapsed != null &&
                              entry.elapsed!.inMilliseconds > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                'Time: ${entry.elapsed!.inMilliseconds}ms',
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: AppSizes.text11,
                                  color: dimColor,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            if (_isExecuting)
              LinearProgressIndicator(
                backgroundColor: bgColor,
                color: promptColor,
                minHeight: 2,
              ),

            // Input area
            Container(
              decoration: BoxDecoration(
                color: bgColor,
                border: Border(
                  top: BorderSide(color: dimColor.withValues(alpha: 0.3)),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Text(
                    'db> ',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: AppSizes.text14,
                      color: promptColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Expanded(
                    child: KeyboardListener(
                      focusNode: _keyboardFocusNode,
                      onKeyEvent: (event) {
                        if (event is KeyDownEvent) {
                          if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                            _handleHistoryUp();
                          } else if (event.logicalKey ==
                              LogicalKeyboardKey.arrowDown) {
                            _handleHistoryDown();
                          }
                        }
                      },
                      child: TextField(
                        controller: _inputController,
                        focusNode: _focusNode,
                        autofocus: true,
                        enabled: !_isExecuting,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: AppSizes.text14,
                          color: textColor,
                        ),
                        cursorColor: promptColor,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          hintText: _isExecuting
                              ? tr('shell_executing')
                              : tr('shell_hint'),
                          hintStyle: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: AppSizes.text14,
                            color: dimColor,
                          ),
                        ),
                        onSubmitted: (value) {
                          _executeCommand(value);
                          _focusNode.requestFocus();
                        },
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.send,
                      size: 20,
                      color: _isExecuting ? dimColor : promptColor,
                    ),
                    onPressed: _isExecuting
                        ? null
                        : () {
                            _executeCommand(_inputController.text);
                            _focusNode.requestFocus();
                          },
                  ),
                ],
              ),
            ),

            // Shortcuts bar
            Container(
              color: bgColor,
              padding: const EdgeInsets.only(
                left: 12,
                right: 4,
                bottom: 12,
                top: 2,
              ),
              child: SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _shortcuts.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, index) {
                    if (index == _shortcuts.length) {
                      return GestureDetector(
                        onTap: _showAddShortcutDialog,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: dimColor.withValues(alpha: 0.4),
                            ),
                            borderRadius: BorderRadius.circular(
                              AppSizes.corner8,
                            ),
                          ),
                          child: Icon(Icons.add, size: 16, color: dimColor),
                        ),
                      );
                    }

                    final shortcut = _shortcuts[index];
                    return GestureDetector(
                      onTap: () => _onShortcutTap(shortcut),
                      onLongPress: () =>
                          _showDeleteShortcutDialog(shortcut, index),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: chipBg,
                          border: Border.all(color: chipBorder),
                          borderRadius: BorderRadius.circular(AppSizes.corner8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!shortcut.isDefault)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: Icon(
                                  Icons.bookmark,
                                  size: 12,
                                  color: promptColor,
                                ),
                              ),
                            Text(
                              shortcut.label,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: AppSizes.text12,
                                color: shortcut.isDefault
                                    ? dimColor
                                    : textColor,
                                fontWeight: shortcut.isDefault
                                    ? FontWeight.normal
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
