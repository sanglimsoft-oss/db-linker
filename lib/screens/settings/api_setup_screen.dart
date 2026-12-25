import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../providers/api_key_provider.dart';
import '../onboarding/onboarding_screen.dart';

class ApiSetupScreen extends ConsumerWidget {
  const ApiSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = tr('embedding_api_setup');
    final hasInput = (ref.watch(embeddingKeyProvider) ?? '').isNotEmpty;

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
                    : Theme.of(
                        context,
                      ).colorScheme.outline.withValues(alpha: 0.5),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: const EmbeddingSetupPage(),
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
              icon: Icon(
                _obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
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
