import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/symptom_check.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/symptom_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/symptom_impact_icon.dart';
import 'package:mona/ui/views/symptoms/edit_symptom_page.dart';
import 'package:mona/ui/views/symptoms/symptom_page.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:mona/ui/widgets/symptom_note_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class SymptomsPage extends StatelessWidget {
  const SymptomsPage({super.key});

  Future<void> _deleteAnswer(BuildContext context, SymptomCheck check) async {
    final symptoms = context.read<SymptomProvider>();
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deleteAnswer,
      content: t.deleteAnswerHint,
    );
    if (confirmed == true) await symptoms.deleteCheck(check);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<TodayProvider>();
    context.watchOrNull<ScheduleStateProvider>();
    final preferences = context.watch<PreferencesService>();
    final symptoms = context.watch<SymptomProvider>();
    final entries = <(Date, Object)>[
      for (final symptom in symptoms.symptoms) (symptom.lastDay, symptom),
      for (final check in symptoms.checks)
        if (check.feltFine) (check.lastDay, check),
      for (final schedule
          in context.watch<MedicationScheduleProvider>().schedules)
        if (context.regimenOf(schedule) case final regimen)
          for (final change in regimen.symptomNotes)
            (change.date, (regimen, change)),
    ];
    mergeSort(entries, compare: (a, b) => b.$1.value.compareTo(a.$1.value));

    return Scaffold(
      appBar: AppBar(title: Text(t.symptoms)),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: pagePadding,
              sliver: SliverToBoxAdapter(
                child: M3ESegmentedColumn(
                  padding: EdgeInsets.zero,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    SwitchTile(
                      key: const ValueKey('asksForSymptoms'),
                      title: t.asksForSymptoms,
                      subtitle: t.asksForSymptomsHint,
                      value: preferences.asksForSymptoms,
                      onChanged: preferences.setAsksForSymptoms,
                    ),
                  ],
                ),
              ),
            ),
            if (entries.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.all(borderPadding + contentInset),
                sliver: SliverToBoxAdapter(
                  child: symptoms.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : Text(t.noSymptoms, textAlign: TextAlign.center),
                ),
              ),
            SliverM3ESegmentedList(
              margin: pagePadding,
              padding: EdgeInsets.zero,
              itemCount: entries.length,
              itemBuilder: (context, index) => switch (entries[index].$2) {
                final Symptom symptom => TappableListTile(
                    key: ValueKey('symptom_${symptom.id}'),
                    leading: Icon(symptom.impact.icon),
                    title: symptom.localizedName,
                    subtitle: symptom.localizedSummary(context.intlLanguageTag),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SymptomPage(symptom.id),
                      ),
                    ),
                  ),
                final SymptomCheck check => TappableListTile(
                    key: ValueKey('check_${check.id}'),
                    leading: const Icon(Symbols.sentiment_satisfied_rounded),
                    title: t.feltFine,
                    subtitle:
                        context.localizedPeriod(check.firstDay, check.lastDay),
                    trailing: Icon(
                      Symbols.delete_rounded,
                      semanticLabel: t.delete,
                    ),
                    onTap: () => _deleteAnswer(context, check),
                  ),
                (final Regimen regimen, final ScheduleChange change) =>
                  SymptomNoteTile(regimen, change),
                _ => const SizedBox.shrink(),
              },
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        key: const ValueKey('addSymptom'),
        tooltip: t.addSymptom,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => const EditSymptomPage(),
          ),
        ),
        child: const Icon(Symbols.add_rounded),
      ),
    );
  }
}
