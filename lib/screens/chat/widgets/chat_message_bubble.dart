import 'package:flutter/material.dart';

class ChatMessageBubble extends StatelessWidget {
  final String content;
  final bool isUser;

  const ChatMessageBubble({
    super.key,
    required this.content,
    required this.isUser,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16).copyWith(
            bottomRight: isUser ? const Radius.circular(4) : null,
            bottomLeft: !isUser ? const Radius.circular(4) : null,
          ),
        ),
        child: SelectableText(
          _cleanResponse(content),
          style: theme.textTheme.bodyMedium,
        ),
      ),
    );
  }

  static final _codeBlockActionPattern =
      RegExp(r'```(?:json)?\s*\{[\s\S]*?\}\s*```');
  static final _inlineActionPattern = RegExp(r'\{"action"[\s\S]*?\}');

  /// Remove JSON action blocks from display.
  String _cleanResponse(String text) {
    text = text.replaceAll(_codeBlockActionPattern, '').trim();
    text = text.replaceAll(_inlineActionPattern, '').trim();
    return text.isEmpty ? '(Querying...)' : text;
  }
}
