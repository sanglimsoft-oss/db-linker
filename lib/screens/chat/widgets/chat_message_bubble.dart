import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_strings.dart';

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SelectableText(
              _cleanResponse(content),
              style: theme.textTheme.bodyMedium,
            ),
            if (!isUser && content.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.flag_outlined, size: 18),
                tooltip: tr('report_answer'),
                visualDensity: VisualDensity.compact,
                onPressed: _report,
              ),
          ],
        ),
      ),
    );
  }

  // Nothing is sent until the user presses send in the mail app.
  Future<void> _report() {
    final body = content.length > 1000 ? content.substring(0, 1000) : content;
    return launchUrl(
      Uri.parse(
        'mailto:support@sanglimsoft.com?subject=DB%20Linker%20AI%20report'
        '&body=${Uri.encodeComponent(body)}',
      ),
    );
  }

  static final _codeBlockActionPattern = RegExp(
    r'```(?:json)?\s*\{[\s\S]*?\}\s*```',
  );
  static final _inlineActionPattern = RegExp(r'\{"action"[\s\S]*?\}');

  /// Remove JSON action blocks from display.
  String _cleanResponse(String text) {
    text = text.replaceAll(_codeBlockActionPattern, '').trim();
    text = text.replaceAll(_inlineActionPattern, '').trim();
    return text.isEmpty ? '(Querying...)' : text;
  }
}
