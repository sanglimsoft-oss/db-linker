import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../providers/api_key_provider.dart';
import '../onboarding/onboarding_screen.dart';

enum ApiSetupType { embedding, llm }

class ApiSetupScreen extends ConsumerWidget {
  final ApiSetupType type;
  const ApiSetupScreen({super.key, required this.type});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = type == ApiSetupType.embedding
        ? tr('embedding_api_setup')
        : tr('llm_api_setup');

    final hasInput = type == ApiSetupType.embedding
        ? (ref.watch(embeddingKeyProvider) ?? '').isNotEmpty
        : ((ref.watch(llmKeyProvider) ?? '').isNotEmpty ||
            (ref.watch(anthropicKeyProvider) ?? '').isNotEmpty);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: hasInput ? () => Navigator.of(context).pop() : null,
            child: Text(
              tr('save'),
              style: TextStyle(
                color: hasInput
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context)
                        .colorScheme
                        .outline
                        .withValues(alpha: 0.5),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: type == ApiSetupType.embedding
          ? const EmbeddingSetupPage()
          : const LlmSetupPage(),
    );
  }
}

// ─── LLM Setup Page (with Anthropic support) ───

class LlmSetupPage extends ConsumerStatefulWidget {
  const LlmSetupPage({super.key});

  @override
  ConsumerState<LlmSetupPage> createState() => _LlmSetupPageState();
}

class _LlmSetupPageState extends ConsumerState<LlmSetupPage> {
  final _llmKeyCtrl = TextEditingController();
  final _llmBaseUrlCtrl = TextEditingController();
  final _llmModelCtrl = TextEditingController();
  final _anthropicKeyCtrl = TextEditingController();
  final _anthropicModelCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _llmBaseUrlCtrl.text = ref.read(llmBaseUrlProvider);
    _llmModelCtrl.text = ref.read(llmModelProvider);
    _anthropicModelCtrl.text = ref.read(anthropicModelProvider);
  }

  @override
  void dispose() {
    _llmKeyCtrl.dispose();
    _llmBaseUrlCtrl.dispose();
    _llmModelCtrl.dispose();
    _anthropicKeyCtrl.dispose();
    _anthropicModelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final providerType = ref.watch(llmProviderTypeProvider);
    final isAnthropic = providerType == LlmProviderType.anthropic;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(tr('llm_setup_desc'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.outline,
                )),
        const SizedBox(height: 24),

        // Provider selector
        Text(tr('llm_provider'),
            style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        SegmentedButton<LlmProviderType>(
          segments: [
            ButtonSegment(
              value: LlmProviderType.openaiCompatible,
              label: Text(tr('openai_compatible')),
              icon: const Icon(Icons.api, size: 16),
            ),
            ButtonSegment(
              value: LlmProviderType.anthropic,
              label: Text(tr('anthropic')),
              icon: const Icon(Icons.auto_awesome, size: 16),
            ),
          ],
          selected: {providerType},
          onSelectionChanged: (s) =>
              ref.read(llmProviderTypeProvider.notifier).set(s.first),
        ),
        const SizedBox(height: 24),

        // ── Anthropic fields ──
        if (isAnthropic) ...[
          _ApiKeyField(
            label: tr('anthropic_api_key'),
            hint: 'sk-ant-...',
            initialValue: ref.read(anthropicKeyProvider) ?? '',
            controller: _anthropicKeyCtrl,
            onSaved: (v) =>
                ref.read(anthropicKeyProvider.notifier).set(v),
            onCleared: () =>
                ref.read(anthropicKeyProvider.notifier).clear(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _anthropicModelCtrl,
            decoration: InputDecoration(
              labelText: tr('anthropic_model'),
              hintText: 'claude-sonnet-4-6',
            ),
            onChanged: (v) =>
                ref.read(anthropicModelProvider.notifier).set(v),
          ),
          const SizedBox(height: 12),
          _ModelChips(
            models: const [
              'claude-opus-4-6',
              'claude-sonnet-4-6',
              'claude-haiku-4-5-20251001',
            ],
            onSelected: (m) {
              _anthropicModelCtrl.text = m;
              ref.read(anthropicModelProvider.notifier).set(m);
            },
          ),
        ],

        // ── OpenAI-compatible fields ──
        if (!isAnthropic) ...[
          _ApiKeyField(
            label: 'API Key',
            hint: 'sk-...',
            initialValue: ref.read(llmKeyProvider) ?? '',
            controller: _llmKeyCtrl,
            onSaved: (v) => ref.read(llmKeyProvider.notifier).set(v),
            onCleared: () => ref.read(llmKeyProvider.notifier).clear(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _llmBaseUrlCtrl,
            decoration: InputDecoration(
              labelText: 'Base URL',
              hintText: 'https://api.openai.com/v1',
            ),
            onChanged: (v) =>
                ref.read(llmBaseUrlProvider.notifier).set(v),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _llmModelCtrl,
            decoration: InputDecoration(
              labelText: tr('model'),
              hintText: 'gpt-4o-mini',
            ),
            onChanged: (v) =>
                ref.read(llmModelProvider.notifier).set(v),
          ),
          const SizedBox(height: 12),
          _ModelChips(
            models: const [
              'gpt-4o',
              'gpt-4o-mini',
              'gpt-4-turbo',
            ],
            onSelected: (m) {
              _llmModelCtrl.text = m;
              ref.read(llmModelProvider.notifier).set(m);
            },
          ),
        ],

        const SizedBox(height: 20),
        Text(
          tr('optional_skip_note'),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
        ),
      ],
    );
  }
}

// ─── Shared components ───

class _ApiKeyField extends ConsumerStatefulWidget {
  final String label;
  final String hint;
  final String initialValue;
  final TextEditingController controller;
  final void Function(String) onSaved;
  final VoidCallback onCleared;

  const _ApiKeyField({
    required this.label,
    required this.hint,
    required this.initialValue,
    required this.controller,
    required this.onSaved,
    required this.onCleared,
  });

  @override
  ConsumerState<_ApiKeyField> createState() => _ApiKeyFieldState();
}

class _ApiKeyFieldState extends ConsumerState<_ApiKeyField> {
  bool _obscure = true;
  bool _hasValue = false;

  @override
  void initState() {
    super.initState();
    _hasValue = widget.initialValue.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: _obscure,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: _hasValue ? '••••••••' : widget.hint,
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(_obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
            if (_hasValue)
              IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  widget.controller.clear();
                  widget.onCleared();
                  setState(() => _hasValue = false);
                },
              ),
          ],
        ),
      ),
      onChanged: (v) {
        if (v.isNotEmpty) {
          widget.onSaved(v);
          setState(() => _hasValue = true);
        }
      },
    );
  }
}

class _ModelChips extends StatelessWidget {
  final List<String> models;
  final void Function(String) onSelected;

  const _ModelChips({required this.models, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: models.map((m) {
        return ActionChip(
          label: Text(m, style: const TextStyle(fontSize: 11)),
          onPressed: () => onSelected(m),
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 4),
        );
      }).toList(),
    );
  }
}
