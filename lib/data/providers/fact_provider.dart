import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class FactProvider extends ChangeNotifier {
  List<FactTopic> _topics = [];
  bool _isLoading = true;

  FactProvider({List<FactTopic>? topics}) {
    if (topics != null) {
      _topics = topics;
      _isLoading = false;
    } else {
      _init();
    }
  }

  bool get isLoading => _isLoading;
  List<FactTopic> get topics => _topics;

  List<Fact> get allFacts => [for (final topic in _topics) ...topic.facts];

  Fact? factById(String id) => _topics
      .expand((topic) => topic.facts)
      .firstWhereOrNull((fact) => fact.id == id);

  FactTopic? topicForFact(Fact fact) =>
      _topics.firstWhereOrNull((topic) => topic.facts.contains(fact));

  Future<void> _init() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    _topics = [
      for (final asset in manifest.listAssets())
        if (asset.startsWith('assets/facts/') && asset.endsWith('.json'))
          FactTopicMapper.fromJson(await rootBundle.loadString(asset)),
    ];
    _isLoading = false;
    notifyListeners();
  }
}

/// @agent gemini-4-neon
Set<String> scheduleCompoundsOf(
  Molecule molecule,
  Compound? Function(Molecule) compoundFor,
) {
  final compound = compoundFor(molecule);
  if (compound != null) return compound.containedCompounds;
  return {molecule.normalizedName};
}

/// @agent gemini-4-neon
List<Fact> factsForSchedule({
  required Iterable<Fact> allFacts,
  required Set<String> scheduleCompounds,
  required Set<String> allActiveCompounds,
  AdministrationRoute? route,
}) {
  final active = {...allActiveCompounds, ...scheduleCompounds};
  final isSwallowed = route == AdministrationRoute.oral ||
      route == AdministrationRoute.sublingual;
  final matched = <Fact>[];
  for (final fact in allFacts) {
    if (fact.compounds.isEmpty) continue;
    if (fact.alongside.isEmpty) {
      final isSwallowedInteraction = fact.id == 'tirzepatide_oral_medicines' &&
          isSwallowed &&
          active.contains('tirzepatide');
      final isTimingAspect =
          fact.aspect == null || fact.aspect == FactAspect.taking;
      if ((isTimingAspect && fact.compounds.any(scheduleCompounds.contains)) ||
          isSwallowedInteraction) {
        matched.add(fact);
      }
      continue;
    }
    final forward = fact.compounds.any(scheduleCompounds.contains) &&
        fact.alongside.any(active.contains);
    final reverse = fact.alongside.any(scheduleCompounds.contains) &&
        fact.compounds.any(active.contains);
    if (forward || reverse) matched.add(fact);
  }
  return matched;
}

/// @agent gemini-4-neon
bool hasMoreFactsForCompounds({
  required Iterable<Fact> allFacts,
  required Set<String> compounds,
  required Iterable<Fact> shownFacts,
}) {
  final shownIds = {for (final fact in shownFacts) fact.id};
  return allFacts.any((fact) =>
      !shownIds.contains(fact.id) &&
      (fact.compounds.any(compounds.contains) ||
          fact.alongside.any(compounds.contains)));
}

/// @agent gemini-4-neon
List<Fact> factsForBloodTest({
  required Iterable<Fact> allFacts,
  required DateTime testLocalDateTime,
  required Iterable<MedicationSchedule> schedules,
  required Compound? Function(Molecule) compoundFor,
}) {
  final testDate = Date(
    year: testLocalDateTime.year,
    month: testLocalDateTime.month,
    day: testLocalDateTime.day,
  );
  final hasBiotinBefore = schedules.any((schedule) {
    if (!scheduleCompoundsOf(schedule.molecule, compoundFor)
        .contains('biotin')) {
      return false;
    }
    if (schedule.startDate.isBefore(testDate)) return true;
    if (schedule.startDate != testDate) return false;
    return switch (schedule.scheduling) {
      DailySchedule(:final intakeTimes) => intakeTimes.any((t) =>
          t.hour < testLocalDateTime.hour ||
          (t.hour == testLocalDateTime.hour &&
              t.minute <= testLocalDateTime.minute)),
      _ => true,
    };
  });
  if (!hasBiotinBefore) return const [];
  return [
    for (final fact in allFacts)
      if (fact.compounds.contains('biotin') && fact.alongside.isEmpty) fact,
  ];
}
