import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/lab_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/levels/blood_tests_page/edit_blood_test_page.dart';
import 'package:mona/ui/views/levels/lab_values/lab_chart.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class LabMarkerPage extends StatelessWidget {
  final String markerKey;

  const LabMarkerPage(this.markerKey, {super.key});

  @override
  Widget build(BuildContext context) {
    final entries =
        context.watch<BloodTestProvider>().labEntriesSortedDesc[markerKey] ??
            const [];
    if (entries.isEmpty) return Scaffold(appBar: AppBar());
    final units = groupBy(entries, (entry) => entry.result.unitKey);

    return Scaffold(
      appBar: AppBar(title: Text(entries.first.result.localizedMarker)),
      body: SafeArea(
        child: ListView(
          padding: pagePadding,
          children: [
            if (units.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: FormInfoText(infoText: ' ${t.labUnitsApart}'),
              ),
            for (final sameUnit in units.values) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    contentInset, 16, contentInset, 12),
                child: Semantics(
                  header: true,
                  child: Text(
                    sameUnit.first.result.unit.isEmpty
                        ? t.labWithoutUnit
                        : sameUnit.first.result.unit,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              SizedBox(
                height: 230,
                child: LabChart(entries: sameUnit.reversed.toList()),
              ),
              LabChartLegend(
                bounds: {for (final entry in sameUnit) entry.result.bound},
              ),
              TitledCard(
                children: [
                  for (final entry in sameUnit) _tile(context, entry),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, LabEntry entry) => TappableListTile(
        key: ValueKey('labEntry_${entry.result.id}'),
        title: entry.result.localizedValue,
        subtitle: [
          entry.test.localDate
              .format(DateFormat.yMMMd(context.intlLanguageTag)),
          if (entry.result.localizedReferenceRange case final range?)
            t.labReferenceOf(range: range),
        ].join('\n'),
        trailing: const Icon(Symbols.chevron_right_rounded),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => EditBloodTestPage(bloodtest: entry.test),
          ),
        ),
      );
}
