import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class StrengthChange extends StatelessWidget {
  final VialHistory before;
  final VialHistory after;

  const StrengthChange({super.key, required this.before, required this.after});

  Molecule get _molecule => before.item.molecule;

  @override
  Widget build(BuildContext context) {
    final manager = MedicationIntakeManager(
      context.read<MedicationIntakeProvider>(),
      context.read<SupplyItemProvider>(),
      context.read<PreferencesService>(),
      context.regimens,
    );
    final schedules = [
      for (final schedule
          in context.readOrNull<MedicationScheduleProvider>()?.schedules ??
              const [])
        if (schedule.molecule == _molecule &&
            context.regimenOf(schedule).isRunning)
          (schedule, manager.comingDosesOf(schedule)),
    ];
    final syringe = before.vial?.syringe;
    final asks = after.dosesWithOtherStrength.length;
    return TitledCard(
      key: const ValueKey('strengthChange'),
      title: t.strengthChanges,
      children: [
        _row(
          t.vialStrength,
          (contents) => contents.strength
              .localizedBy((value) => _molecule.localizedStrength(value)),
        ),
        _row(
          t.vialVolume,
          (contents) =>
              contents.volume.localizedBy((value) => value.localizedVolume),
        ),
        _row(
          t.amountStays,
          (contents) => _molecule.localizedMass(contents.amount),
        ),
        for (final (schedule, doses) in schedules)
          if (schedule.administrationRoute == AdministrationRoute.injection &&
              manager.suggestMedicationItem(schedule: schedule)?.id ==
                  before.item.id)
            for (final due in doses)
              if (due.dose > Decimal.zero)
                _row(
                  '${schedule.name} • ${_molecule.localizedMass(due.dose)}',
                  (contents) => contents
                      .draw(due.dose, syringe: syringe)
                      .localized(syringe: syringe),
                  problemsOf: (contents) =>
                      contents.draw(due.dose, syringe: syringe).doesNotFit,
                ),
        for (final (schedule, doses) in schedules)
          for (final draw in {for (final due in doses) due.draw}.nonNulls)
            TappableListTile(
              leading: const Icon(Symbols.visibility_rounded),
              title: '${schedule.name}: ${t.checkYourself}',
              subtitle: t.checkYourselfHint(draw: draw),
            ),
        if (asks > 0)
          TappableListTile(
            leading: const Icon(Symbols.help_rounded),
            title: t.dosesToAnswerLater(count: asks),
          ),
      ],
    );
  }

  Widget _row(
    String label,
    String Function(VialContents contents) format, {
    Set<VialProblem> Function(VialContents contents)? problemsOf,
  }) =>
      _Comparison(
        label: label,
        before: format(before.now),
        after: format(after.now),
        problems: problemsOf?.call(after.now) ?? const {},
      );
}

/// @agent claude-opus-5-6
class _Comparison extends StatelessWidget {
  final String label;
  final String before;
  final String after;
  final Set<VialProblem> problems;

  const _Comparison({
    required this.label,
    required this.before,
    required this.after,
    required this.problems,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget value(String label, String value, {required bool isNew}) =>
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              FittingText(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: isNew ? theme.colorScheme.tertiary : null,
                  fontWeight: isNew ? FontWeight.w700 : null,
                ),
              ),
            ],
          ),
        );
    final isStacked = MediaQuery.sizeOf(context).width <
        MediaQuery.textScalerOf(context).scale(300);
    final values = [
      value(t.before, before, isNew: false),
      value(t.after, after, isNew: true),
    ];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(label, style: theme.textTheme.titleSmall),
          if (isStacked)
            ...values
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [for (final it in values) Expanded(child: it)],
            ),
          for (final problem in problems) ProblemText(problem.localizedText),
        ],
      ),
    );
  }
}

/// @agent claude-opus-5-6
Future<bool> confirmStrengthChange(
  BuildContext context,
  Iterable<({VialHistory before, VialHistory after})> changes, {
  String? title,
  String? confirmLabel,
}) async {
  final changed = [
    for (final it in changes)
      if (title != null || it.before.now.strength != it.after.now.strength) it,
  ];
  if (changed.isEmpty) return true;
  final isConfirmed = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: pagePadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (:before, :after) in changed) ...[
              Text(
                title ?? t.strengthChangeNotice(name: before.item.name),
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              StrengthChange(before: before, after: after),
            ],
            const SizedBox(height: 8),
            FilledButton(
              key: const ValueKey('confirmStrengthChange'),
              onPressed: () => Navigator.of(sheetContext).pop(true),
              child: Text(confirmLabel ?? t.applyChange),
            ),
            TextButton(
              onPressed: () => Navigator.of(sheetContext).pop(false),
              child: Text(t.cancel),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    ),
  );
  return isConfirmed ?? false;
}
