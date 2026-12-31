import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
class TitledCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final List<Widget> children;

  const TitledCard({
    super.key,
    required this.title,
    this.subtitle,
    this.onTap,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = this.subtitle;
    final onTap = this.onTap;
    final card = M3ESegmentedColumn(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: theme.colorScheme.surface,
      onTap: onTap == null ? null : (_) => onTap(),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            if (subtitle != null)
              Text(
                subtitle,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ],
    );
    return onTap == null
        ? card
        : MergeSemantics(child: Semantics(button: true, child: card));
  }
}

/// @agent claude-opus-5-6
class MissingCard extends StatelessWidget {
  final String title;
  final List<String> missing;

  const MissingCard({super.key, required this.title, required this.missing});

  @override
  Widget build(BuildContext context) => TitledCard(
        title: title,
        children: [
          for (final it in missing)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Symbols.radio_button_unchecked_rounded, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(it)),
                ],
              ),
            ),
        ],
      );
}

/// @agent claude-opus-5-6
class ValueRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;
  final TextStyle? style;

  const ValueRow(
    this.label,
    this.value, {
    super.key,
    this.icon,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final icon = this.icon;
    return MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text.rich(
            TextSpan(
              children: [
                if (icon != null)
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Icon(icon, size: 20),
                    ),
                  ),
                TextSpan(text: label),
              ],
            ),
            style: style ?? textTheme.bodyMedium,
          ),
          Text(value, style: style ?? textTheme.titleSmall),
        ],
      ),
    );
  }
}

/// @agent claude-opus-5-6
class ValueTile extends StatelessWidget {
  final IconData? icon;
  final String title;
  final String? subtitle;
  final String? value;
  final VoidCallback? onTap;

  const ValueTile({
    super.key,
    this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    final value = this.value;
    final isBelow = MediaQuery.textScalerOf(context).scale(10) > 14;
    final details = [
      if (isBelow && value != null) value,
      if (subtitle case final subtitle? when subtitle.isNotEmpty) subtitle,
    ];
    return TappableListTile(
      leading: icon == null ? null : Icon(icon),
      title: title,
      subtitle: details.isEmpty ? null : details.join('\n'),
      trailing: isBelow || value == null
          ? null
          : Text(value, style: Theme.of(context).textTheme.titleSmall),
      onTap: onTap,
    );
  }
}

/// @agent claude-opus-5-6
class ShareRow extends StatelessWidget {
  final String label;
  final String value;
  final String? detail;
  final double fraction;

  const ShareRow({
    super.key,
    required this.label,
    required this.value,
    this.detail,
    required this.fraction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final detail = this.detail;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ValueRow(label, value),
            const SizedBox(height: 4),
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: fraction.clamp(0.0, 1.0),
                  minHeight: 8,
                ),
              ),
            ),
            if (detail != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  detail,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
