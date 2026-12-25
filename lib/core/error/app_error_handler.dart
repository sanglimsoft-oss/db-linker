import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../../services/api_error_handler.dart';

/// Centralized error handling for the app.
class AppErrorHandler {
  AppErrorHandler._();

  /// Returns a user-friendly message for any error type.
  static String messageFor(Object error) {
    if (error is ApiError) return error.message;
    final msg = error.toString();
    if (msg.startsWith('Exception: ')) {
      return msg.substring('Exception: '.length);
    }
    return msg;
  }

  /// Shows an error snackbar.
  static void showSnackBar(BuildContext context, Object error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(messageFor(error)),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: tr('close'),
          textColor: Theme.of(context).colorScheme.onError,
          onPressed: () =>
              ScaffoldMessenger.of(context).hideCurrentSnackBar(),
        ),
      ),
    );
  }

  /// Shows an error dialog.
  static void showErrorDialog(BuildContext context, Object error,
      {VoidCallback? onRetry}) {
    if (!context.mounted) return;
    showAdaptiveDialog(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: Text(tr('error')),
        content: Text(messageFor(error)),
        actions: [
          if (onRetry != null)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                onRetry();
              },
              child: Text(tr('retry')),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('close')),
          ),
        ],
      ),
    );
  }
}
