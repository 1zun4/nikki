import 'package:flutter/material.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/widgets/collapsible_facts_card.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class BloodTestFactsCard extends StatelessWidget {
  final DateTime testLocalDateTime;
  final Set<String> markers;

  const BloodTestFactsCard({
    super.key,
    required this.testLocalDateTime,
    this.markers = const {},
  });

  @override
  Widget build(BuildContext context) {
    final factProvider = context.watchOrNull<FactProvider>();
    final scheduleProvider = context.watchOrNull<MedicationScheduleProvider>();
    if (factProvider == null || scheduleProvider == null) {
      return const SizedBox.shrink();
    }
    final intakeProvider = context.watchOrNull<MedicationIntakeProvider>();
    final preferences = context.watch<PreferencesService>();
    final facts = factsForBloodTest(
      allFacts: factProvider.allFacts,
      testLocalDateTime: testLocalDateTime,
      schedules: scheduleProvider.schedules,
      intakes: intakeProvider?.intakes ?? const [],
      compoundFor: preferences.compoundFor,
      regimenOf: context.regimenOf,
      markers: markers,
    );
    if (facts.isEmpty) return const SizedBox.shrink();
    return CollapsibleFactsCard(facts: facts);
  }
}
