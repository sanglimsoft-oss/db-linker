import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/l10n/app_strings.dart';

/// Asks once before anything is sent to the AI providers the user configured.
Future<bool> ensureAiConsent(BuildContext context) async {
  final settings = Hive.box('settings');
  if (settings.get('ai_consent') == true) return true;
  final agreed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tr('ai_consent_title')),
      content: SingleChildScrollView(child: Text(tr('ai_consent_body'))),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(tr('ai_consent_agree')),
        ),
      ],
    ),
  );
  if (agreed != true) return false;
  await settings.put('ai_consent', true);
  return true;
}
