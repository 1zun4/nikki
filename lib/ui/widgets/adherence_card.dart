import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/i18n/helpers/dose_history_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/narrow_screen.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
class AdherenceCard extends StatelessWidget {
  final List<(String period, Adherence adherence)> periods;

  const AdherenceCard(this.periods, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isNarrow = context.isNarrow;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: contentInset, vertical: 4),
          child: Text(t.adherence, style: theme.textTheme.titleSmall),
        ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            for (final (period, adherence) in periods)
              TappableListTile(
                title: switch (adherence.percent) {
                  final percent? when isNarrow => '$period: $percent %',
                  _ => period,
                },
                subtitle: adherence.localizedCounts,
                trailing: switch (adherence.percent) {
                  final percent? when !isNarrow => Text(
                      '$percent %',
                      style: theme.textTheme.titleLarge,
                    ),
                  _ => null,
                },
              ),
          ],
        ),
      ],
    );
  }
}
