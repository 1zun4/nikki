import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

/// @agent claude-opus-5-6
class PeriodSwitcher extends StatelessWidget {
  final String title;
  final Key previousKey;
  final String previousTooltip;
  final VoidCallback? onPrevious;
  final Key nextKey;
  final String nextTooltip;
  final VoidCallback? onNext;

  const PeriodSwitcher({
    super.key,
    required this.title,
    required this.previousKey,
    required this.previousTooltip,
    required this.onPrevious,
    required this.nextKey,
    required this.nextTooltip,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          key: previousKey,
          tooltip: previousTooltip,
          icon: const Icon(Symbols.chevron_left_rounded),
          onPressed: onPrevious,
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        IconButton(
          key: nextKey,
          tooltip: nextTooltip,
          icon: const Icon(Symbols.chevron_right_rounded),
          onPressed: onNext,
        ),
      ],
    );
  }
}
