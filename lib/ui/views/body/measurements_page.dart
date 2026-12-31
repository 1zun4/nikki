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
import 'package:mona/ui/views/body/body_formatting.dart';
import 'package:mona/ui/views/body/new_tape_page.dart';
import 'package:mona/ui/views/body/new_weight_page.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
class MeasurementsPage extends StatelessWidget {
  const MeasurementsPage({super.key});

  String _displayValue(
    Measurement m,
    WeightUnit weightUnit,
    LengthUnit lengthUnit,
  ) {
    if (m.kind.isMass) return formatWeight(m.valueInKg, weightUnit);
    if (m.kind.isTape) return formatLength(m.valueInCm, lengthUnit);
    if (m.kind == MeasurementKind.muscle && WeightUnit.parse(m.unit) != null) {
      return formatWeight(m.valueInKg, weightUnit);
    }
    if (m.kind.isPercentage) return '${m.value.toStringAsFixed(1)} %';
    final numText = m.value == m.value.roundToDouble()
        ? m.value.round().toString()
        : m.value.toStringAsFixed(1);
    return m.unit.isEmpty ? numText : '$numText ${m.unit}';
  }

  Future<void> _exportCsv(BuildContext context, List<Measurement> items) async {
    final messenger = ScaffoldMessenger.of(context);
    if (items.isEmpty) {
      messenger
          .showSnackBar(SnackBar(content: Text(t.exportMeasurementsCsvEmpty)));
      return;
    }
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box != null ? box.localToGlobal(Offset.zero) & box.size : null;
    if (await shareMeasurementsCsv(items, sharePositionOrigin: origin) &&
        context.mounted) {
      messenger
          .showSnackBar(SnackBar(content: Text(t.exportMeasurementsCsvDone)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MeasurementProvider>();
    final prefs = context.watch<PreferencesService>();
    final locale = context.intlLanguageTag;
    final timeFormat = MediaQuery.of(context).alwaysUse24HourFormat
        ? DateFormat.Hm(locale)
        : DateFormat.jm(locale);

    final byDay = SplayTreeMap<Date, List<Measurement>>(
      (a, b) => b.value.compareTo(a.value),
    );
    for (final m in provider.measurements) {
      (byDay[m.calendarDay] ??= []).add(m);
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      appBar: AppBar(
        title: Text(t.bodyHistory),
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        actions: [
          IconButton(
            key: const ValueKey('historyExportCsvButton'),
            tooltip: t.exportMeasurementsCsv,
            icon: const Icon(Symbols.upload_rounded),
            onPressed: () => _exportCsv(context, provider.measurements),
          ),
        ],
      ),
      body: SafeArea(
        child: MainPageWrapper(
          isLoading: provider.isLoading,
          isEmpty: provider.measurements.isEmpty,
          emptyMessage: t.bodyHistoryEmpty,
          child: ListView(
            padding: pagePadding,
            children: [
              for (final entry in byDay.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(
                      left: contentInset, top: 12, bottom: 6),
                  child: Text(
                    formatFullDate(entry.key, locale),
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
                        subtitle: timeFormat.format(m.time),
                        trailing: Text(
                          _displayValue(m, prefs.weightUnit, prefs.lengthUnit),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        onTap: () {
                          if (m.kind.isTape) {
                            final dayValues = {
                              for (final item in entry.value)
                                if (item.kind.isTape) item.kind: item.valueInCm,
                            };
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                fullscreenDialog: true,
                                builder: (_) => NewTapePage(
                                  initialDate: entry.key,
                                  initialValuesCm: dayValues,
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
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
