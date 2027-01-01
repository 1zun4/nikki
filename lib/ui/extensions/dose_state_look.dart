import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/dose_history.dart';

/// @agent claude-opus-5-6
extension DoseStateLook on DoseState {
  IconData get icon => switch (this) {
        DoseState.taken => Symbols.check_rounded,
        DoseState.skipped => Symbols.skip_next_rounded,
        DoseState.missed => Symbols.close_rounded,
        DoseState.open => Symbols.schedule_rounded,
        DoseState.planned => Symbols.circle_rounded,
      };

  (Color background, Color foreground) colors(ColorScheme scheme) =>
      switch (this) {
        DoseState.taken => (
            scheme.tertiaryContainer,
            scheme.onTertiaryContainer
          ),
        DoseState.skipped => (
            scheme.secondaryContainer,
            scheme.onSecondaryContainer
          ),
        DoseState.missed => (scheme.errorContainer, scheme.onErrorContainer),
        DoseState.open => (scheme.primaryContainer, scheme.onPrimaryContainer),
        DoseState.planned => (
            scheme.surfaceContainerHighest,
            scheme.onSurfaceVariant
          ),
      };

  Color markColor(ColorScheme scheme) => switch (this) {
        DoseState.taken => scheme.tertiary,
        DoseState.skipped => scheme.secondary,
        DoseState.missed => scheme.error,
        DoseState.open => scheme.primary,
        DoseState.planned => scheme.outline,
      };
}

/// @agent claude-opus-5-6
class DoseStateAvatar extends StatelessWidget {
  final DoseState state;
  final double? radius;

  const DoseStateAvatar(this.state, {super.key, this.radius});

  @override
  Widget build(BuildContext context) {
    final (background, foreground) =
        state.colors(Theme.of(context).colorScheme);
    return CircleAvatar(
      radius: radius,
      backgroundColor: background,
      child: Icon(state.icon, color: foreground),
    );
  }
}

/// @agent claude-opus-5-6
class DoseStateMark extends StatelessWidget {
  final DoseState state;

  const DoseStateMark(this.state, {super.key});

  @override
  Widget build(BuildContext context) {
    return Icon(
      state.icon,
      size: 16,
      weight: 700,
      color: state.markColor(Theme.of(context).colorScheme),
    );
  }
}
