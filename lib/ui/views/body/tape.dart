import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/body/new_tape_page.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class BodyTapeSection extends StatelessWidget {
  final BodyReport report;
  final List<Measurement> measurements;
  final LengthUnit lengthUnit;
  final NavyFormulaChoice navyFormula;
  final ValueChanged<NavyFormulaChoice> onNavyFormulaChanged;

  const BodyTapeSection({
    super.key,
    required this.report,
    required this.measurements,
    required this.lengthUnit,
    required this.navyFormula,
    required this.onNavyFormulaChanged,
  });

  List<Measurement> _tapeRowsForDay(Date day) => [
        for (final m in measurements)
          if (m.kind.isTape && m.calendarDay == day) m,
      ]..sort((a, b) => a.time.compareTo(b.time));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final locale = context.intlLanguageTag;
    final fullDate = DateFormat.yMMMd(locale);
    final tape = report.tape;

    if (tape.sessions.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(vertical: 8),
            color: colorScheme.surface,
            children: [
              TappableListTile(
                leading: const Icon(Symbols.straighten_rounded),
                title: t.bodyTapeEmpty,
                subtitle: t.bodyAddTapeSubtitle,
                trailing: const Icon(Symbols.add_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => const NewTapePage(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 88),
        ],
      );
    }

    final latest = tape.sessions.last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        M3ESegmentedColumn(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.symmetric(vertical: 8),
          color: colorScheme.surface,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Symbols.straighten_rounded,
                        color: colorScheme.onSurface),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(t.bodyTape, style: theme.textTheme.titleMedium),
                          Text(
                            latest.date.format(fullDate),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final kind in MeasurementKind.tapeKinds)
                  if (latest.valuesCm[kind] case final cm?)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: Text(
                              kind.localizedName,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  lengthUnit.format(cm, locale),
                                  textAlign: TextAlign.end,
                                  style: theme.textTheme.titleSmall,
                                ),
                                if (tape.deltasCm[kind] case final delta?)
                                  Text(
                                    lengthUnit.formatSigned(delta, locale),
                                    textAlign: TextAlign.end,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ],
        ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          color: colorScheme.surface,
          children: [
            TappableListTile(
              leading: const Icon(Symbols.percent_rounded),
              title: t.bodyWhr,
              subtitle: tape.whrDate != null
                  ? tape.whrDate!.format(fullDate)
                  : t.bodyWhrMissing,
              trailing: tape.whr != null
                  ? Text(
                      formatDecimal(tape.whr!, locale, decimals: 2),
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(color: colorScheme.tertiary),
                    )
                  : null,
            ),
          ],
        ),
        const FactsCard(
          factIds: [
            'whr_measurement',
            'whr_who_definition',
            'hormones_waist_hip',
          ],
        ),
        _NavyCard(
          navy: tape.navy,
          choice: navyFormula,
          onChoiceChanged: onNavyFormulaChanged,
          locale: locale,
        ),
        const FactsCard(
          factIds: [
            'navy_body_fat_men',
            'navy_body_fat_women',
            'navy_body_fat_later_studies',
          ],
        ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          color: colorScheme.surface,
          children: [
            for (final session in tape.sessions.reversed)
              TappableListTile(
                title: session.date.format(fullDate),
                subtitle: [
                  for (final entry in session.valuesCm.entries)
                    '${entry.key.localizedName}: ${lengthUnit.format(entry.value, locale)}',
                ].join(' · '),
                trailing: const Icon(Symbols.edit_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => NewTapePage(
                      initialDate: session.date,
                      existingRows: _tapeRowsForDay(session.date),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 88),
      ],
    );
  }
}

/// @agent gemini-4-neon
class _NavyCard extends StatelessWidget {
  final ({Date date, NavyEstimate men, NavyEstimate women})? navy;
  final NavyFormulaChoice choice;
  final ValueChanged<NavyFormulaChoice> onChoiceChanged;
  final String locale;

  const _NavyCard({
    required this.navy,
    required this.choice,
    required this.onChoiceChanged,
    required this.locale,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final summary = navy;

    return M3ESegmentedColumn(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: colorScheme.surface,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Symbols.calculate_rounded, color: colorScheme.onSurface),
                const SizedBox(width: 8),
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        t.bodyNavyTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                      if (summary != null)
                        Text(
                          summary.date.format(DateFormat.MMMd(locale)),
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: M3EToggleButtonGroup(
                key: const ValueKey('navyFormulaToggle'),
                type: M3EButtonGroupType.connected,
                size: M3EButtonSize.xs,
                selectedIndex: choice.index,
                onSelectedIndexChanged: (i) {
                  if (i != null) onChoiceChanged(NavyFormulaChoice.values[i]);
                },
                actions: [
                  for (final c in NavyFormulaChoice.values)
                    M3EToggleButtonGroupAction(label: Text(c.localizedName)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (summary == null)
              Text(
                t.bodyNavyMissing(
                  fields: [
                    t.bodyHeight,
                    t.bodyNeck,
                    t.bodyWaistNavel,
                    t.bodyWaistNarrowest,
                    t.bodyHip,
                  ].join(', '),
                ),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
              )
            else
              _buildEstimates(context, summary),
          ],
        ),
      ],
    );
  }

  Widget _buildEstimates(
    BuildContext context,
    ({Date date, NavyEstimate men, NavyEstimate women}) summary,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final showWomen =
        choice == NavyFormulaChoice.both || choice == NavyFormulaChoice.women;
    final showMen =
        choice == NavyFormulaChoice.both || choice == NavyFormulaChoice.men;

    final bothValid = choice == NavyFormulaChoice.both &&
        summary.women.status == NavyStatus.valid &&
        summary.men.status == NavyStatus.valid;
    final low = bothValid
        ? math.min(summary.women.bodyFatPct!, summary.men.bodyFatPct!)
        : null;
    final high = bothValid
        ? math.max(summary.women.bodyFatPct!, summary.men.bodyFatPct!)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (bothValid) ...[
          Text(
            t.bodyNavyRange(
              low: formatDecimal(low!, locale),
              high: formatDecimal(high!, locale),
            ),
            style: theme.textTheme.headlineSmall
                ?.copyWith(color: colorScheme.tertiary),
          ),
          const SizedBox(height: 8),
        ],
        if (showWomen)
          _estimateRow(context, t.bodyNavyWomenLabel, summary.women),
        if (showMen) _estimateRow(context, t.bodyNavyMenLabel, summary.men),
      ],
    );
  }

  Widget _estimateRow(
    BuildContext context,
    String label,
    NavyEstimate estimate,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: switch (estimate.status) {
        NavyStatus.valid => Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
              const SizedBox(width: 8),
              Text(
                '${formatDecimal(estimate.bodyFatPct!, locale)} %',
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        NavyStatus.inputError => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Symbols.error_rounded, size: 18, color: colorScheme.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '$label: ${t.bodyNavyInputError}',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: colorScheme.error),
                ),
              ),
            ],
          ),
        NavyStatus.missingInputs => Text(
            '$label: ${t.bodyNavyMissing(fields: [
              if (estimate.missingHeight) t.bodyHeight,
              for (final k in estimate.missingKinds) k.localizedName,
            ].join(', '))}',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
      },
    );
  }
}
