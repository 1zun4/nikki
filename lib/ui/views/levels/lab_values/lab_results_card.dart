import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/i18n/helpers/lab_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/levels/lab_values/lab_marker_picker_page.dart';
import 'package:mona/ui/views/levels/lab_values/lab_result_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class LabResultsCard extends StatelessWidget {
  final List<LabResult> results;
  final ValueChanged<List<LabResult>> onChanged;

  const LabResultsCard({
    super.key,
    required this.results,
    required this.onChanged,
  });

  Future<({LabResult? result})?> _open(
    BuildContext context,
    LabResultPage page,
  ) =>
      Navigator.of(context).push(
        MaterialPageRoute<({LabResult? result})>(
          fullscreenDialog: true,
          builder: (_) => page,
        ),
      );

  Future<void> _add(BuildContext context) async {
    final entries = context.read<BloodTestProvider>().labEntriesSortedDesc;
    final marker = await Navigator.of(context).push(
      MaterialPageRoute<String>(
        fullscreenDialog: true,
        builder: (_) => const LabMarkerPickerPage(),
      ),
    );
    if (marker == null || !context.mounted) return;
    final before = entries[marker] ?? entries[LabResult.markerKeyOf(marker)];
    final answer = await _open(
      context,
      LabResultPage(marker: marker, usualUnit: before?.first.result.unit),
    );
    if (answer?.result case final result?) onChanged([...results, result]);
  }

  Future<void> _edit(BuildContext context, LabResult result) async {
    final answer = await _open(
      context,
      LabResultPage(marker: result.marker, result: result),
    );
    if (answer == null) return;
    onChanged([
      for (final it in results)
        if (it.id != result.id)
          it
        else if (answer.result case final edited?)
          edited,
    ]);
  }

  @override
  Widget build(BuildContext context) => TitledCard(
        title: t.labOtherValues,
        children: [
          for (final (index, result) in results.indexed)
            TappableListTile(
              key: ValueKey('labResult_$index'),
              title: result.localizedMarker,
              fitsTitle: true,
              subtitle: [
                result.localizedValue,
                if (result.localizedReferenceRange case final range?)
                  t.labReferenceOf(range: range),
              ].join('\n'),
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () => _edit(context, result),
            ),
          TappableListTile(
            key: const ValueKey('addLabResult'),
            leading: const Icon(Symbols.add_rounded),
            title: t.labAddValue,
            onTap: () => _add(context),
          ),
        ],
      );
}
