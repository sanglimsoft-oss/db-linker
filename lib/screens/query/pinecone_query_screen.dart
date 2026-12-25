import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'widgets/ai_consent.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/db_colors.dart';
import '../../core/utils/debouncer.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/error_dialog.dart'
    show showErrorDialog, ErrorRetryWidget;
import '../../providers/query_provider.dart';
import '../../providers/api_key_provider.dart';
import '../../services/pinecone_service.dart';
import '../../services/embedding_service.dart';
import '../../core/theme/app_sizes.dart';

class PineconeQueryScreen extends ConsumerStatefulWidget {
  final String connectionId;

  const PineconeQueryScreen({super.key, required this.connectionId});

  @override
  ConsumerState<PineconeQueryScreen> createState() =>
      _PineconeQueryScreenState();
}

class _PineconeQueryScreenState extends ConsumerState<PineconeQueryScreen> {
  final _vectorController = TextEditingController();
  final _filterController = TextEditingController();
  final _debouncer = Debouncer();
  String? _selectedNamespace;
  int _topK = 10;
  bool _isLoading = false;
  PineconeQueryResult? _result;
  PineconeIndexStats? _stats;
  String? _error;
  bool _textMode = true; // default to text mode if embedding available

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final service = await ref.read(
        pineconeServiceProvider(widget.connectionId).future,
      );
      final stats = await service.describeIndexStats();
      if (mounted) setState(() => _stats = stats);
    } catch (e) {
      debugPrint('Failed to load Pinecone stats: $e');
    }
  }

  Future<void> _search() async {
    final text = _vectorController.text.trim();
    if (text.isEmpty) {
      setState(
        () => _error = _textMode
            ? 'Please enter search text.'
            : 'Please enter a query vector.',
      );
      return;
    }

    List<double> vector;

    if (_textMode) {
      // Text mode: convert text → embedding via OpenAI
      final embeddingService = ref.read(embeddingServiceProvider);
      if (embeddingService == null) {
        showErrorDialog(
          context,
          'OpenAI API key not set. Go to Settings to add it.',
        );
        return;
      }

      setState(() {
        _isLoading = true;
        _error = null;
        _result = null;
      });

      try {
        if (!mounted || !await ensureAiConsent(context)) {
          if (mounted) setState(() => _isLoading = false);
          return;
        }
        vector = await embeddingService.embed(text);
      } on EmbeddingError catch (e) {
        if (!mounted) return;
        showErrorDialog(context, e.message);
        setState(() => _isLoading = false);
        return;
      } catch (e) {
        if (!mounted) return;
        showErrorDialog(context, e.toString());
        setState(() => _isLoading = false);
        return;
      }
    } else {
      // Vector mode: parse raw vector
      try {
        final parsed = jsonDecode(text);
        if (parsed is List) {
          vector = parsed.map((v) => (v as num).toDouble()).toList();
        } else {
          throw const FormatException('Expected a JSON array');
        }
      } catch (_) {
        try {
          vector = text.split(',').map((s) => double.parse(s.trim())).toList();
        } catch (_) {
          setState(
            () => _error =
                'Invalid vector format. Use JSON array [1.0, 2.0, ...] or comma-separated values.',
          );
          return;
        }
      }

      // Validate dimension
      if (_stats?.dimension != null && vector.length != _stats!.dimension) {
        setState(
          () => _error =
              'Vector dimension mismatch: expected ${_stats!.dimension}, got ${vector.length}',
        );
        return;
      }

      setState(() {
        _isLoading = true;
        _error = null;
        _result = null;
      });
    }

    // Parse filter
    Map<String, dynamic>? filter;
    final filterText = _filterController.text.trim();
    if (filterText.isNotEmpty) {
      try {
        filter = jsonDecode(filterText) as Map<String, dynamic>;
      } catch (_) {
        setState(() {
          _error = 'Invalid filter JSON.';
          _isLoading = false;
        });
        return;
      }
    }

    try {
      final service = await ref.read(
        pineconeServiceProvider(widget.connectionId).future,
      );
      final result = await service.query(
        vector: vector,
        topK: _topK,
        namespace: _selectedNamespace,
        filter: filter,
      );
      setState(() {
        _result = result;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _vectorController.dispose();
    _filterController.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('vector_search_title'))),
      body: Column(
        children: [
          // Input area
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Stats chips
                if (_stats != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Chip(
                          avatar: const Icon(Icons.storage, size: 16),
                          label: Text('${_stats!.totalVectorCount} vectors'),
                          visualDensity: VisualDensity.compact,
                        ),
                        if (_stats!.dimension != null)
                          Chip(
                            avatar: const Icon(Icons.straighten, size: 16),
                            label: Text('${_stats!.dimension}D'),
                            visualDensity: VisualDensity.compact,
                          ),
                        if (_stats!.namespaces.isNotEmpty)
                          Chip(
                            avatar: const Icon(Icons.folder, size: 16),
                            label: Text(
                              '${_stats!.namespaces.length} namespace(s)',
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                  ),

                // Text / Vector mode toggle
                Builder(
                  builder: (context) {
                    final hasEmbedding =
                        ref.watch(embeddingServiceProvider) != null;
                    final isTextMode = _textMode && hasEmbedding;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SegmentedButton<bool>(
                          showSelectedIcon: false,
                          segments: [
                            ButtonSegment(
                              value: true,
                              label: Text(tr('text_search')),
                              enabled: hasEmbedding,
                            ),
                            const ButtonSegment(
                              value: false,
                              label: Text('Vector'),
                            ),
                          ],
                          selected: {isTextMode},
                          onSelectionChanged: (s) =>
                              setState(() => _textMode = s.first),
                        ),
                        const SizedBox(height: 12),

                        // Input field (text or vector)
                        TextFormField(
                          controller: _vectorController,
                          decoration: InputDecoration(
                            labelText: isTextMode
                                ? 'Search Text'
                                : 'Query Vector',
                            hintText: isTextMode
                                ? 'e.g., "machine learning basics"'
                                : '[0.1, 0.2, 0.3, ...] or 0.1, 0.2, 0.3',
                            prefixIcon: Icon(
                              isTextMode ? Icons.text_fields : Icons.data_array,
                            ),
                            helperText: isTextMode
                                ? 'Text will be converted to vector via OpenAI Embedding'
                                : _stats?.dimension != null
                                ? 'Expected dimension: ${_stats!.dimension}'
                                : null,
                          ),
                          maxLines: isTextMode ? 1 : 3,
                          minLines: 1,
                          textInputAction: isTextMode
                              ? TextInputAction.search
                              : null,
                          onFieldSubmitted: isTextMode
                              ? (_) => _search()
                              : null,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    // Namespace dropdown
                    Expanded(
                      child: _stats != null && _stats!.namespaces.isNotEmpty
                          ? DropdownButtonFormField<String?>(
                              initialValue: _selectedNamespace,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Namespace',
                                prefixIcon: Icon(Icons.folder_outlined),
                              ),
                              items: [
                                const DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text(
                                    'All namespaces',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                ..._stats!.namespaces.entries.map(
                                  (e) => DropdownMenuItem<String?>(
                                    value: e.key,
                                    child: Text(
                                      '${e.key} (${e.value})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (v) =>
                                  setState(() => _selectedNamespace = v),
                            )
                          : TextFormField(
                              decoration: const InputDecoration(
                                labelText: 'Namespace (optional)',
                                prefixIcon: Icon(Icons.folder_outlined),
                              ),
                              onChanged: (v) => _debouncer.call(() {
                                setState(
                                  () => _selectedNamespace = v.trim().isEmpty
                                      ? null
                                      : v.trim(),
                                );
                              }),
                            ),
                    ),
                    const SizedBox(width: 12),
                    // TopK
                    SizedBox(
                      width: 100,
                      child: DropdownButtonFormField<int>(
                        initialValue: _topK,
                        decoration: const InputDecoration(labelText: 'Top K'),
                        items: [5, 10, 20, 50, 100]
                            .map(
                              (v) =>
                                  DropdownMenuItem(value: v, child: Text('$v')),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _topK = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Filter JSON
                TextFormField(
                  controller: _filterController,
                  decoration: InputDecoration(
                    labelText: 'Metadata Filter (optional JSON)',
                    hintText: '{"genre": {"\$eq": "comedy"}}',
                    prefixIcon: const Icon(Icons.filter_alt_outlined),
                  ),
                  maxLines: 2,
                  minLines: 1,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: AppSizes.text13,
                  ),
                ),
                const SizedBox(height: 12),

                FilledButton.icon(
                  onPressed: _isLoading ? null : _search,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  label: Text(tr('search')),
                ),
              ],
            ),
          ),

          // Results area
          Expanded(child: _buildResults()),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_error != null) {
      return ErrorRetryWidget(message: _error!, onRetry: _search);
    }

    if (_result == null) {
      return const Center(child: Text('Enter a vector and search'));
    }

    if (_result!.matches.isEmpty) {
      return const Center(child: Text('No matches found'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _result!.matches.length,
      itemBuilder: (context, index) {
        final match = _result!.matches[index];
        final scoreColor = _scoreColor(match.score);

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ExpansionTile(
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: scoreColor.withValues(alpha: 0.15),
              child: Text(
                '${index + 1}',
                style: TextStyle(fontSize: AppSizes.text12, color: scoreColor),
              ),
            ),
            title: Text(
              match.id,
              style: const TextStyle(
                fontSize: AppSizes.text13,
                fontWeight: FontWeight.w500,
              ),
            ),
            subtitle: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: scoreColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppSizes.corner4),
                  ),
                  child: Text(
                    'Score: ${match.score.toStringAsFixed(4)}',
                    style: TextStyle(
                      fontSize: AppSizes.text11,
                      fontWeight: FontWeight.w600,
                      color: scoreColor,
                    ),
                  ),
                ),
                if (match.metadata != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    '${match.metadata!.length} fields',
                    style: const TextStyle(fontSize: AppSizes.text11),
                  ),
                ],
              ],
            ),
            children: [
              if (match.metadata != null && match.metadata!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Metadata',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.copy, size: 16),
                            tooltip: 'Copy metadata',
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(
                                  text: const JsonEncoder.withIndent(
                                    '  ',
                                  ).convert(match.metadata),
                                ),
                              );
                              showAppSnackBar(context, 'Copied to clipboard');
                            },
                          ),
                        ],
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(AppSizes.corner8),
                        ),
                        child: SelectableText(
                          const JsonEncoder.withIndent(
                            '  ',
                          ).convert(match.metadata),
                          style: const TextStyle(
                            fontSize: AppSizes.text12,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Color _scoreColor(double score) => DbColors.scoreColor(score);
}
