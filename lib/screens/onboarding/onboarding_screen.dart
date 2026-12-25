import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/l10n/app_strings.dart';
import '../../providers/api_key_provider.dart';
import 'widgets/onboarding_pages.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final VoidCallback onComplete;
  final bool showTerms;

  const OnboardingScreen({
    super.key,
    required this.onComplete,
    this.showTerms = true,
  });

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _currentPage = 0;
  bool _agreedToTerms = false;

  int get _totalPages => widget.showTerms ? 7 : 6;
  // Terms page index is 1 when shown
  int get _termsPageIndex => widget.showTerms ? 1 : -1;

  void _next() {
    if (_currentPage == _termsPageIndex && !_agreedToTerms) return;

    if (_currentPage < _totalPages - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      widget.onComplete();
    }
  }

  void _skip() => widget.onComplete();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Skip button (hide on Welcome + Terms pages)
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: (_currentPage <= (widget.showTerms ? 1 : 0)) ? null : _skip,
                child: Text(
                  (_currentPage > (widget.showTerms ? 1 : 0) && _currentPage < _totalPages - 1)
                      ? tr('skip')
                      : '',
                  style: TextStyle(color: theme.colorScheme.outline),
                ),
              ),
            ),

            // Pages
            Expanded(
              child: PageView(
                controller: _controller,
                physics: _currentPage == _termsPageIndex && !_agreedToTerms
                    ? const NeverScrollableScrollPhysics()
                    : null,
                onPageChanged: (i) => setState(() => _currentPage = i),
                children: [
                  WelcomePage(theme: theme),
                  if (widget.showTerms)
                    TermsPage(
                      theme: theme,
                      agreed: _agreedToTerms,
                      onChanged: (v) => setState(() => _agreedToTerms = v),
                    ),
                  HowItWorksPage(theme: theme),
                  SupabasePage(theme: theme),
                  PineconePage(theme: theme),
                  EmbeddingSetupPage(theme: theme),
                  LlmSetupPage(theme: theme),
                ],
              ),
            ),

            // Dots + Button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              child: Row(
                children: [
                  // Page dots
                  Row(
                    children: List.generate(_totalPages, (i) {
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 6),
                        width: _currentPage == i ? 20 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: _currentPage == i
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outline.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    }),
                  ),
                  const Spacer(),
                  // Next / Start button
                  FilledButton(
                    onPressed: (_currentPage == _termsPageIndex && !_agreedToTerms) ? null : _next,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 14),
                    ),
                    child: Text(
                      _currentPage < _totalPages - 1 ? tr('next') : tr('get_started'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Page 5: Embedding API Setup ───

class EmbeddingSetupPage extends ConsumerStatefulWidget {
  final ThemeData? theme;
  const EmbeddingSetupPage({super.key, this.theme});

  @override
  ConsumerState<EmbeddingSetupPage> createState() => _EmbeddingSetupPageState();
}

class _EmbeddingSetupPageState extends ConsumerState<EmbeddingSetupPage> {
  final _keyCtl = TextEditingController();
  final _urlCtl = TextEditingController();
  final _modelCtl = TextEditingController();
  bool _obscure = true;
  EmbeddingProviderType _provider = EmbeddingProviderType.custom;

  @override
  void initState() {
    super.initState();
    _provider = ref.read(embeddingProviderProvider);
    _urlCtl.text = ref.read(embeddingBaseUrlProvider);
    _modelCtl.text = ref.read(embeddingModelProvider);
    final key = ref.read(embeddingKeyProvider);
    if (key != null) _keyCtl.text = key;
  }

  @override
  void dispose() {
    _keyCtl.dispose();
    _urlCtl.dispose();
    _modelCtl.dispose();
    super.dispose();
  }

  void _setProvider(EmbeddingProviderType provider) {
    setState(() => _provider = provider);
    Hive.box('settings').put('embedding_provider',
        provider == EmbeddingProviderType.huggingface ? 'huggingface' : 'custom');
    ref.read(embeddingProviderProvider.notifier).state = provider;
    _modelCtl.clear();
    _urlCtl.clear();
    ref.read(embeddingBaseUrlProvider.notifier).set('');
    ref.read(embeddingModelProvider.notifier).set('');
    if (provider == EmbeddingProviderType.huggingface) {
      _modelCtl.text = hfEmbeddingModels.first.id;
      ref.read(embeddingModelProvider.notifier).set(hfEmbeddingModels.first.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme ?? Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Icon(Icons.data_array, size: 40, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(tr('embedding_setup_title'),
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            tr('embedding_setup_desc'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.outline),
          ),
          const SizedBox(height: 20),

          SegmentedButton<EmbeddingProviderType>(
            segments: [
              ButtonSegment(
                value: EmbeddingProviderType.custom,
                label: Text(tr('custom_api')),
                icon: const Icon(Icons.cloud, size: 18),
              ),
              ButtonSegment(
                value: EmbeddingProviderType.huggingface,
                label: const Text('HuggingFace'),
                icon: const Icon(Icons.hub, size: 18),
              ),
            ],
            selected: {_provider},
            onSelectionChanged: (v) => _setProvider(v.first),
          ),
          const SizedBox(height: 16),

          TextFormField(
            controller: _keyCtl,
            decoration: InputDecoration(
              labelText: _provider == EmbeddingProviderType.huggingface
                  ? 'HuggingFace Token'
                  : 'API Key',
              hintText: _provider == EmbeddingProviderType.huggingface
                  ? 'hf_...'
                  : 'sk-...',
              prefixIcon: const Icon(Icons.key, size: 20),
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off, size: 20),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            obscureText: _obscure,
            onChanged: (v) {
              if (v.trim().isNotEmpty) {
                ref.read(embeddingKeyProvider.notifier).set(v.trim());
              }
            },
          ),
          const SizedBox(height: 16),

          if (_provider == EmbeddingProviderType.huggingface) ...[
            DropdownButtonFormField<String>(
              initialValue: hfEmbeddingModels.any((m) => m.id == _modelCtl.text)
                  ? _modelCtl.text
                  : hfEmbeddingModels.first.id,
              decoration: InputDecoration(
                labelText: tr('model'),
                prefixIcon: const Icon(Icons.data_array, size: 20),
              ),
              isExpanded: true,
              items: hfEmbeddingModels.map((m) {
                return DropdownMenuItem(value: m.id, child: Text(m.label, overflow: TextOverflow.ellipsis));
              }).toList(),
              onChanged: (v) {
                if (v != null) {
                  _modelCtl.text = v;
                  ref.read(embeddingModelProvider.notifier).set(v);
                }
              },
            ),
          ] else ...[
            TextFormField(
              controller: _urlCtl,
              decoration: const InputDecoration(
                labelText: 'Base URL',
                hintText: 'https://api.openai.com/v1',
                prefixIcon: Icon(Icons.link, size: 20),
                helperText: 'OpenAI, Azure, Ollama, etc.',
              ),
              keyboardType: TextInputType.url,
              onChanged: (v) {
                if (v.trim().isNotEmpty) {
                  ref.read(embeddingBaseUrlProvider.notifier).set(v.trim());
                }
              },
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _modelCtl,
              decoration: InputDecoration(
                labelText: tr('model'),
                hintText: 'text-embedding-3-small',
                prefixIcon: const Icon(Icons.memory, size: 20),
                helperText: 'text-embedding-3-small, text-embedding-3-large, ...',
              ),
              onChanged: (v) {
                if (v.trim().isNotEmpty) {
                  ref.read(embeddingModelProvider.notifier).set(v.trim());
                }
              },
            ),
          ],
          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: theme.colorScheme.outline),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr('optional_skip_note'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Page 6: LLM API Setup ───

class LlmSetupPage extends ConsumerStatefulWidget {
  final ThemeData? theme;
  const LlmSetupPage({super.key, this.theme});

  @override
  ConsumerState<LlmSetupPage> createState() => _LlmSetupPageState();
}

class _LlmSetupPageState extends ConsumerState<LlmSetupPage> {
  final _keyCtl = TextEditingController();
  final _urlCtl = TextEditingController();
  final _modelCtl = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _urlCtl.text = ref.read(llmBaseUrlProvider);
    _modelCtl.text = ref.read(llmModelProvider);
    final key = ref.read(llmKeyProvider);
    if (key != null) _keyCtl.text = key;
  }

  @override
  void dispose() {
    _keyCtl.dispose();
    _urlCtl.dispose();
    _modelCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme ?? Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Icon(Icons.chat, size: 40, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(tr('llm_setup_title'),
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            tr('llm_setup_desc'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.outline),
          ),
          const SizedBox(height: 24),

          TextFormField(
            controller: _keyCtl,
            decoration: InputDecoration(
              labelText: 'API Key',
              hintText: 'sk-...',
              prefixIcon: const Icon(Icons.key, size: 20),
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off, size: 20),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            obscureText: _obscure,
            onChanged: (v) {
              if (v.trim().isNotEmpty) {
                ref.read(llmKeyProvider.notifier).set(v.trim());
              }
            },
          ),
          const SizedBox(height: 16),

          TextFormField(
            controller: _urlCtl,
            decoration: const InputDecoration(
              labelText: 'Base URL',
              hintText: 'https://api.openai.com/v1',
              prefixIcon: Icon(Icons.link, size: 20),
              helperText: 'OpenAI, Anthropic, Groq, Ollama, etc.',
            ),
            keyboardType: TextInputType.url,
            onChanged: (v) {
              if (v.trim().isNotEmpty) {
                ref.read(llmBaseUrlProvider.notifier).set(v.trim());
              }
            },
          ),
          const SizedBox(height: 16),

          TextFormField(
            controller: _modelCtl,
            decoration: InputDecoration(
              labelText: tr('model'),
              hintText: 'gpt-4o-mini',
              prefixIcon: const Icon(Icons.memory, size: 20),
              helperText: 'gpt-4o-mini, gpt-4o, claude-3-haiku, llama3, ...',
            ),
            onChanged: (v) {
              if (v.trim().isNotEmpty) {
                ref.read(llmModelProvider.notifier).set(v.trim());
              }
            },
          ),
          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: theme.colorScheme.outline),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr('optional_skip_note'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
