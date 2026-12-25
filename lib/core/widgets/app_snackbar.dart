import 'package:flutter/material.dart';

/// Shows a consistent snackbar across the app.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
  Duration duration = const Duration(seconds: 3),
  String? actionLabel,
  VoidCallback? onAction,
}) {
  ScaffoldMessenger.of(context).clearSnackBars();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          if (isError)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.error_outline, color: Colors.white, size: 20),
            ),
          Expanded(child: Text(message)),
        ],
      ),
      backgroundColor: isError
          ? Theme.of(context).colorScheme.error
          : null,
      duration: duration,
      action: actionLabel != null
          ? SnackBarAction(
              label: actionLabel,
              textColor: Colors.white,
              onPressed: onAction ?? () {},
            )
          : null,
    ),
  );
}
