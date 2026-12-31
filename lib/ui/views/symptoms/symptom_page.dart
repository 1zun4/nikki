import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/diary_day.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/dose_history_l10n.dart';
import 'package:mona/i18n/helpers/medication_intake_l10n.dart';
import 'package:mona/i18n/helpers/symptom_l10n.dart';
import 'package:mona/i18n/helpers/units_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/estradiol_unit_precision.dart';
import 'package:mona/ui/extensions/symptom_impact_icon.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/views/levels/curve_note.dart';
import 'package:mona/ui/views/levels/graph_calculator.dart';
import 'package:mona/ui/views/levels/level_calibration.dart';
import 'package:mona/ui/views/symptoms/edit_symptom_page.dart';
import 'package:mona/ui/widgets/dose_tile.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/symptom_note_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class SymptomPage extends StatelessWidget {
  final int symptomId;

  const SymptomPage(this.symptomId, {super.key});

  Future<void> _edit(BuildContext context, Symptom symptom) async {
    final navigator = Navigator.of(context);
    final symptoms = context.read<SymptomProvider>();
    await navigator.push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => EditSymptomPage(symptom: symptom),
      ),
    );
    if (navigator.mounted && symptoms.symptomById(symptomId) == null) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<TodayProvider>();
    context.watchOrNull<ScheduleStateProvider>();
    final preferences = context.watch<PreferencesService>();
    final intakes = context.watch<MedicationIntakeProvider>().intakes;
    final schedules = context.watch<MedicationScheduleProvider>().schedules;
    final bloodTests = context.watch<BloodTestProvider>();
    final symptoms = context.watch<SymptomProvider>();
    final symptom = symptoms.symptomById(symptomId);
    if (symptom == null) return Scaffold(appBar: AppBar());

    final histories = [
      for (final schedule in schedules) context.historyOf(schedule),
    ];
    final factor = calculateFactor(
      bloodTests.estradiolTestsSortedDesc,
      intakes,
      preferences.calibrationEnabled,
    );
    final languageTag = context.intlLanguageTag;
    final check = symptoms.checkById(symptom.checkId);
    final enteredOn =
        symptom.enteredAt.toLocal().toDate.localizedShort(languageTag);

    return Scaffold(
      appBar: AppBar(
        title: Text(symptom.localizedName),
        actions: [
          IconButton(
            key: const ValueKey('editSymptom'),
            tooltip: t.edit,
            icon: const Icon(Symbols.edit_rounded),
            onPressed: () => _edit(context, symptom),
          ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: pagePadding,
              sliver: SliverList.list(
                children: [
                  M3ESegmentedColumn(
                    padding: EdgeInsets.zero,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      TappableListTile(
                        leading: Icon(symptom.impact.icon),
                        title: symptom.localizedName,
                        subtitle: [
                          symptom.localizedSummary(languageTag),
                          if (symptom.compound case final compound?)
                            t.suspected(
                              compound: preferences.compoundNameOf(compound),
                            ),
                          check == null
                              ? t.enteredOn(date: enteredOn)
                              : t.answeredOn(
                                  date:
                                      check.lastDay.localizedShort(languageTag),
                                ),
                        ].where((it) => it.isNotEmpty).join('\n'),
                      ),
                      if (symptom.note case final note?)
                        TappableListTile(
                          leading: const Icon(Symbols.notes_rounded),
                          title: note,
                        ),
                    ],
                  ),
                  FormInfoText(infoText: ' ${t.sameTimeNote}'),
                ],
              ),
            ),
            SliverPadding(
              padding: pagePadding,
              sliver: SliverList.builder(
                itemCount: symptom.days.length,
                itemBuilder: (context, index) => _Day(
                  DiaryDay(
                    symptom.days[index],
                    intakes: intakes,
                    histories: histories,
                  ),
                  estradiol: GraphCalculator().rangeOn(
                    symptom.days[index],
                    intakes,
                    preferences.estradiolUnit,
                    factor: factor,
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: borderPadding)),
          ],
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _Day extends StatelessWidget {
  final DiaryDay day;
  final ({double low, double high})? estradiol;

  const _Day(this.day, {required this.estradiol});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(contentInset, 16, contentInset, 4),
          child: Semantics(
            header: true,
            child: Text(
              context.doseDate(day.date),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 4),
          children: [
            for (final intake in day.taken) _TakenTile(intake),
            for (final dose in day.notTaken) DoseTile(dose),
            for (final (regimen, change) in day.notedChanges)
              SymptomNoteTile(regimen, change),
            if (estradiol case final range?) _EstradiolTile(range),
            if (day.isEmpty && estradiol == null)
              TappableListTile(title: t.nothingOnDay),
          ],
        ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _TakenTile extends StatelessWidget {
  final MedicationIntake intake;

  const _TakenTile(this.intake);

  @override
  Widget build(BuildContext context) => TappableListTile(
        key: ValueKey('taken_${intake.id}'),
        leading: Icon(intake.administrationRoute.icon),
        title:
            TimeOfDay.fromDateTime(intake.takenLocalDateTime!).format(context),
        subtitle: intake.localizedSummary,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => EditIntakePage(intake),
          ),
        ),
      );
}

/// @agent claude-opus-5-6
class _EstradiolTile extends StatelessWidget {
  final ({double low, double high}) range;

  const _EstradiolTile(this.range);

  @override
  Widget build(BuildContext context) {
    final unit = context.watch<PreferencesService>().estradiolUnit;
    final low = range.low.toStringAsFixed(unit.decimalsToDisplay);
    final high = range.high.toStringAsFixed(unit.decimalsToDisplay);
    final value = low == high
        ? '$low ${unit.localizedName}'
        : t.estradiolRange(low: low, high: high, unit: unit.localizedName);
    return TappableListTile(
      key: const ValueKey('estradiolOfDay'),
      leading: const Icon(Symbols.labs_rounded),
      title: '${t.estradiol}: $value',
      subtitle: t.curveEstimate,
      trailing: const CurveLabel(isCompact: true),
    );
  }
}
