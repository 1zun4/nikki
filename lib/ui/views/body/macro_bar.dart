import 'package:flutter/material.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';

/// @agent claude-opus-5-6
class MacroBar extends StatelessWidget {
  final double? Function(MeasurementKind kind) valueOf;

  const MacroBar(this.valueOf, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final locale = context.intlLanguageTag;
    final shares = macroSharesOf(
      carbsG: valueOf(MeasurementKind.carbs),
      proteinG: valueOf(MeasurementKind.protein),
      fatG: valueOf(MeasurementKind.fat),
    );
    final macros = [
      (MeasurementKind.carbs, shares?.carbs, colorScheme.primary),
      (MeasurementKind.protein, shares?.protein, colorScheme.tertiary),
      (MeasurementKind.fat, shares?.fat, colorScheme.secondaryFixedDim),
    ];
    if (macros.every((macro) => valueOf(macro.$1) == null)) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (shares != null)
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 16,
                child: Row(
                  spacing: 3,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (_, share, color) in macros)
                      if (share != null && share > 0)
                        Expanded(flex: share, child: ColoredBox(color: color)),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            for (final (kind, share, color) in macros)
              if (valueOf(kind) case final grams?)
                MergeSemantics(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Container(
                            width: 12,
                            height: 12,
                            margin: const EdgeInsetsDirectional.only(end: 6),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        TextSpan(
                          text: [
                            '${kind.localizedName} '
                                '${kind.formatTotal(grams, locale)}',
                            if (share != null) formatPercent(share, locale),
                          ].join(' · '),
                        ),
                      ],
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
          ],
        ),
      ],
    );
  }
}
