import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/lab_l10n.dart';
import 'package:mona/ui/extensions/narrow_screen.dart';
import 'package:mona/ui/views/levels/lab_values/lab_chart.dart';
import 'package:mona/ui/views/levels/lab_values/lab_marker_page.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class LabMarkersCard extends StatelessWidget {
  const LabMarkersCard({super.key});

  @override
  Widget build(BuildContext context) {
    final markers = context.watch<BloodTestProvider>().labEntriesSortedDesc;
    if (markers.isEmpty) return const SizedBox.shrink();
    final keys = markers.keys.toList();
    return M3ESegmentedColumn(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: Theme.of(context).colorScheme.surface,
      onTap: (index) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => LabMarkerPage(keys[index])),
      ),
      children: [
        for (final MapEntry(:key, value: entries) in markers.entries)
          _MarkerTile(key: ValueKey('labMarker_$key'), entries: entries),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _MarkerTile extends StatelessWidget {
  final List<LabEntry> entries;

  const _MarkerTile({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurface;
    final (:test, :result) = entries.first;
    final sameUnit =
        entries.where((it) => it.result.unitKey == result.unitKey).take(5);
    final isNarrow = context.isNarrow;
    final date = Text(
      test.localDate.format(DateFormat.MMMd(context.intlLanguageTag)),
      style: theme.textTheme.bodyMedium,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Symbols.water_drop_rounded, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittingText(
                    result.localizedMarker,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (isNarrow) date,
                ],
              ),
            ),
            if (!isNarrow) ...[const SizedBox(width: 8), date],
            const SizedBox(width: 8),
            Icon(Symbols.chevron_right_rounded, color: color),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 16,
          runSpacing: 8,
          children: [
            Text.rich(
              TextSpan(
                text: result.localizedNumberWithBound,
                style: theme.textTheme.headlineSmall,
                children: [
                  TextSpan(
                    text: ' ${result.unit}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 96,
              height: 48,
              child: LabChart(
                entries: sameUnit.toList().reversed.toList(),
                isSmall: true,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
