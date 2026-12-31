import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/import/measurements_csv.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/new_tape_page.dart';
import 'package:mona/ui/views/body/new_weight_page.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
Future<void> exportMeasurementsCsv(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final items = context.read<MeasurementProvider>().measurements;
  if (items.isEmpty) {
    messenger
        .showSnackBar(SnackBar(content: Text(t.exportMeasurementsCsvEmpty)));
    return;
  }
  try {
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box != null ? box.localToGlobal(Offset.zero) & box.size : null;
    if (await shareMeasurementsCsv(items, sharePositionOrigin: origin) &&
        context.mounted) {
      messenger
          .showSnackBar(SnackBar(content: Text(t.exportMeasurementsCsvDone)));
    }
  } catch (e) {
    if (context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(t.exportFailed(error: e))));
    }
  }
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class MeasurementsPage extends StatelessWidget {
  const MeasurementsPage({super.key});

  String _displayValue(
    Measurement m,
    WeightUnit weightUnit,
    LengthUnit lengthUnit,
    String locale,
  ) {
    if (m.kind.isMass) return weightUnit.format(m.valueInKg, locale);
    if (m.kind.isTape) return lengthUnit.format(m.valueInCm, locale);
    if (m.kind == MeasurementKind.muscle && WeightUnit.parse(m.unit) != null) {
      return weightUnit.format(m.valueInKg, locale);
    }
    if (m.kind.isPercentage || m.unit == '%') {
      return '${formatDecimal(m.value, locale)} %';
    }
    final numText = formatTrimmedDecimal(m.value, locale);
    return m.unit.isEmpty ? numText : '$numText ${m.unit}';
  }

  @override
  Widget build(BuildContext context) {
    final (isLoading, measurements) = context.select(
      (MeasurementProvider p) => (p.isLoading, p.measurements),
    );
    final (weightUnit, lengthUnit) = context.select(
      (PreferencesService p) => (p.weightUnit, p.lengthUnit),
    );
    final locale = context.intlLanguageTag;
    final fullDate = DateFormat.yMMMd(locale);
    final timeFormat = MediaQuery.of(context).alwaysUse24HourFormat
        ? DateFormat.Hm(locale)
        : DateFormat.jm(locale);

    final byDay = SplayTreeMap<Date, List<Measurement>>(
      (a, b) => b.value.compareTo(a.value),
    );
    for (final m in measurements) {
      (byDay[m.calendarDay] ??= []).add(m);
    }
    final dayEntries = byDay.entries.toList();

    return LiquidGlassBottomClamp(
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        appBar: AppBar(
          title: Text(t.bodyHistory),
          backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
          actions: [
            IconButton(
              key: const ValueKey('historyExportCsvButton'),
              tooltip: t.exportMeasurementsCsv,
              icon: const Icon(Symbols.upload_rounded),
              onPressed: () => exportMeasurementsCsv(context),
            ),
          ],
        ),
        body: SafeArea(
          child: MainPageWrapper(
            isLoading: isLoading,
            isEmpty: measurements.isEmpty,
            emptyMessage: t.bodyHistoryEmpty,
            child: ListView.builder(
              padding: pagePadding.add(const EdgeInsets.only(bottom: 24)),
              itemCount: dayEntries.length,
              itemBuilder: (context, index) {
                final entry = dayEntries[index];
                final dayTape = [
                  for (final item in entry.value)
                    if (item.kind.isTape) item,
                ]..sort((a, b) => a.time.compareTo(b.time));
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(
                          left: contentInset, top: 12, bottom: 6),
                      child: Text(
                        entry.key.format(fullDate),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    M3ESegmentedColumn(
                      padding: EdgeInsets.zero,
                      color: Theme.of(context).colorScheme.surface,
                      children: [
                        for (final m in entry.value)
                          TappableListTile(
                            title: m.kind.localizedName,
                            subtitle: [
                              if (m.source != 'health_connect')
                                timeFormat.format(m.time),
                              if (m.linkedApp case final app?) app,
                            ].join(' · '),
                            trailing: Text(
                              _displayValue(m, weightUnit, lengthUnit, locale),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            onTap: () {
                              if (m.kind.isTape) {
                                final sameKindCount = dayTape
                                    .where((item) => item.kind == m.kind)
                                    .length;
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    fullscreenDialog: true,
                                    builder: (_) => NewTapePage(
                                      initialDate: entry.key,
                                      existingRows:
                                          sameKindCount > 1 ? [m] : dayTape,
                                      singleEntry: sameKindCount > 1,
                                    ),
                                  ),
                                );
                              } else {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    fullscreenDialog: true,
                                    builder: (_) => NewWeightPage(existing: m),
                                  ),
                                );
                              }
                            },
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
