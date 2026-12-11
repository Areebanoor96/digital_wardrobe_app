import 'package:flutter/material.dart';

/// Shared feedback helpers for Wear/Save style actions.
///
/// Option 1 (inline state) is owned by the individual widgets. This helper
/// implements Option 2: a short, theme-matched floating pill that confirms the
/// action instead of the legacy dark snackbar.
abstract final class AppFeedback {
  static const Color cream = Color(0xFFF8F7F2);
  static const Color sage = Color(0xFFDCE8CF);
  static const Color ink = Color(0xFF1C1C1E);
  static const Color border = Color(0xFF3B4D3C);

  static void show(
    BuildContext context,
    String message, {
    IconData? icon,
    bool success = true,
  }) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: success ? sage : cream,
        elevation: 0,
        duration: const Duration(seconds: 2),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        margin: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: const BorderSide(color: border),
        ),
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 18, color: ink),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                message,
                style: const TextStyle(
                  color: ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void wornToday(BuildContext context) => show(
    context,
    'Worn today',
    icon: Icons.check_circle_rounded,
  );

  static void saved(BuildContext context) =>
      show(context, 'Saved', icon: Icons.bookmark_rounded);

  static void removed(BuildContext context) =>
      show(context, 'Removed', icon: Icons.bookmark_outline);
}
