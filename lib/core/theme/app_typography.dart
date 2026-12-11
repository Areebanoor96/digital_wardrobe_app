import 'package:flutter/material.dart';

/// Instagram-inspired label typography used on the primary tab surfaces.
///
/// These helpers keep headers, chips and action labels crisp, tightly spaced
/// and lightly weighted without changing layouts or the colour language.
abstract final class AppTypography {
  static TextStyle screenTitle(BuildContext context, {Color? color}) {
    final TextTheme text = Theme.of(context).textTheme;
    return (text.titleLarge ?? const TextStyle()).copyWith(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.6,
      height: 1.1,
      color: color ?? Theme.of(context).colorScheme.onSurface,
    );
  }

  static TextStyle sectionLabel(BuildContext context, {Color? color}) {
    final TextTheme text = Theme.of(context).textTheme;
    return (text.labelLarge ?? const TextStyle()).copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.1,
      color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }

  static TextStyle cardTitle(BuildContext context, {Color? color}) {
    final TextTheme text = Theme.of(context).textTheme;
    return (text.titleSmall ?? const TextStyle()).copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.2,
      color: color ?? Theme.of(context).colorScheme.onSurface,
    );
  }

  static TextStyle label(BuildContext context, {Color? color}) {
    final TextTheme text = Theme.of(context).textTheme;
    return (text.labelMedium ?? const TextStyle()).copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }

  static TextStyle chip(
    BuildContext context, {
    required bool selected,
    Color? color,
  }) {
    return TextStyle(
      fontSize: 13,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      letterSpacing: -0.1,
      color: color,
    );
  }

  static TextStyle action(BuildContext context, {Color? color}) {
    final TextTheme text = Theme.of(context).textTheme;
    return (text.labelLarge ?? const TextStyle()).copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      color: color,
    );
  }
}
