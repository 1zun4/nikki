import 'package:flutter/material.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/widgets/collapsible_facts_card.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class ScheduleFactsCard extends StatelessWidget {
  final Molecule molecule;
  final AdministrationRoute route;
  final int? excludeScheduleId;
  final InjectionType? injectionType;

  const ScheduleFactsCard({
    super.key,
    required this.molecule,
    required this.route,
    this.excludeScheduleId,
    this.injectionType,
  });

  @override
  Widget build(BuildContext context) {
    final factProvider = context.watchOrNull<FactProvider>();
    if (factProvider == null) return const SizedBox.shrink();
    final scheduleProvider = context.watch<MedicationScheduleProvider>();
    context.watchOrNull<ScheduleStateProvider>();
    final preferences = context.watch<PreferencesService>();

    final compound = preferences.compoundFor(molecule);
    final isTablet = compound?.isTablet ?? false;
    final countsAsMultivitamin = compound?.countsAsMultivitamin ?? false;
    final thisCompounds = scheduleCompoundsOf(
      molecule,
      preferences.compoundFor,
      route: route,
    );
    final otherActiveCompounds = {
      for (final s in scheduleProvider.schedules)
        if (s.id != excludeScheduleId && context.regimenOf(s).isRunning)
          ...scheduleCompoundsOf(
            s.molecule,
            preferences.compoundFor,
            route: s.administrationRoute,
          ),
    };

    final scheduleFacts = factsForSchedule(
      allFacts: factProvider.allFacts,
      scheduleCompounds: thisCompounds,
      otherActiveCompounds: otherActiveCompounds,
      isTablet: isTablet,
      countsAsMultivitamin: countsAsMultivitamin,
      compoundKey: molecule.normalizedName,
      route: route,
      isIntravenous: isGivenIntravenously(
        excludeScheduleId == null
            ? const []
            : context
                    .watchOrNull<MedicationIntakeProvider>()
                    ?.getTakenIntakesDescForSchedule(excludeScheduleId!) ??
                const [],
        planned: injectionType,
      ),
    );

    final filterCompounds = {
      for (final name in thisCompounds)
        if (name != swallowedAlongsideTag) name,
    };
    final hasMore = hasMoreFactsForCompounds(
      allFacts: factProvider.allFacts,
      compounds: filterCompounds,
      shownFacts: scheduleFacts,
    );
    if (scheduleFacts.isEmpty && !hasMore) return const SizedBox.shrink();

    final allLabel = isTablet
        ? t.allFactsOnIngredients
        : t.allFactsOn(name: molecule.localizedName);

    return CollapsibleFactsCard(
      facts: scheduleFacts,
      allFactsLabel: hasMore ? allLabel : null,
      allFactsCompounds: hasMore ? filterCompounds : null,
    );
  }
}
