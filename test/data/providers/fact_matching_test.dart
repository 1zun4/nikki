import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/ui/views/home/settings/facts_page.dart';

import '../../fixtures.dart';

/// @agent gemini-4-neon
void main() {
  late List<Fact> allFacts;

  setUpAll(() {
    allFacts = [
      for (final file in Directory('assets/facts')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json')))
        ...FactTopicMapper.fromJson(file.readAsStringSync()).facts,
    ];
  });

  group('factsForSchedule', () {
    test('shows single-compound facts at that schedule only', () {
      final d3Facts = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'vitamin d3'},
        allActiveCompounds: const {'vitamin d3'},
      ).map((f) => f.id);

      expect(d3Facts, contains('vitamin_d3_fat_peak'));
      expect(d3Facts, contains('vitamin_d3_fat_25_oh_d'));
      expect(d3Facts, isNot(contains('iron_coffee')));
    });

    test(
        'shows alongside facts only when both sides are active, at both schedules',
        () {
      final ironAlone = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'iron'},
        allActiveCompounds: const {'iron'},
      ).map((f) => f.id);
      expect(ironAlone, contains('iron_coffee'));
      expect(ironAlone, isNot(contains('iron_calcium_supplement')));

      final atIron = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'iron'},
        allActiveCompounds: const {'iron', 'calcium'},
      ).map((f) => f.id);
      final atCalcium = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'calcium'},
        allActiveCompounds: const {'iron', 'calcium'},
      ).map((f) => f.id);

      expect(atIron, contains('iron_calcium_supplement'));
      expect(atCalcium, contains('iron_calcium_supplement'));
    });

    test('matches Mona molecules like spironolactone alongside potassium', () {
      final atSpiro = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'spironolactone'},
        allActiveCompounds: const {'spironolactone', 'potassium'},
      ).map((f) => f.id);
      final atPotassium = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'potassium'},
        allActiveCompounds: const {'spironolactone', 'potassium'},
      ).map((f) => f.id);

      expect(atSpiro, contains('potassium_spironolactone'));
      expect(atPotassium, contains('potassium_spironolactone'));
    });

    test('parts of an A-Z tablet trigger both own and pair facts', () {
      final az = Compound(
        name: 'My A-Z',
        storedUnit: DoseUnit.pieces,
        parts: [
          CompoundPart(compound: 'iron', amount: Decimal.parse('14')),
          CompoundPart(compound: 'biotin', amount: Decimal.parse('0.05')),
        ],
      );
      final azCompounds = scheduleCompoundsOf(
        az.toMolecule(),
        (m) => m.normalizedName == 'my a-z' ? az : null,
      );

      final atAz = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: azCompounds,
        allActiveCompounds: {...azCompounds, 'calcium'},
      ).map((f) => f.id);

      expect(atAz, contains('iron_coffee'));
      expect(atAz, contains('iron_calcium_supplement'));
      expect(atAz, contains('biotin_lab_tests'));
    });

    test(
        'shows tirzepatide warning on oral schedules when tirzepatide is active',
        () {
      final atOral = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'estradiol'},
        allActiveCompounds: const {'estradiol', 'tirzepatide'},
        route: AdministrationRoute.oral,
      ).map((f) => f.id);
      final atInjection = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'estradiol'},
        allActiveCompounds: const {'estradiol', 'tirzepatide'},
        route: AdministrationRoute.injection,
      ).map((f) => f.id);

      expect(atOral, contains('tirzepatide_oral_medicines'));
      expect(atInjection, isNot(contains('tirzepatide_oral_medicines')));
    });

    test(
        'hides non-taking single-compound aspects on schedule, keeps taking and alongside of any aspect',
        () {
      Fact makeFact(
        String id, {
        required List<String> compounds,
        List<String> alongside = const [],
        FactAspect? aspect,
      }) =>
          Fact(
            id: id,
            compounds: compounds,
            alongside: alongside,
            aspect: aspect,
            text: LocalizedText(en: 'Statement $id', de: 'Aussage $id'),
            sources: [
              FactSource(
                kind: SourceKind.report,
                name: 'Source',
                url: 'https://example.org',
                quote: 'Quote',
                checkedBy: QuoteCheck.hand,
                checkedOn: DateTime.utc(2026, 12, 31),
              ),
            ],
          );

      final facts = [
        makeFact('no_aspect', compounds: const ['semaglutide']),
        makeFact('taking_fact',
            compounds: const ['semaglutide'], aspect: FactAspect.taking),
        makeFact('status_fact',
            compounds: const ['semaglutide'], aspect: FactAspect.status),
        makeFact('half_life_fact',
            compounds: const ['semaglutide'], aspect: FactAspect.halfLife),
        makeFact('side_effects_fact',
            compounds: const ['semaglutide'], aspect: FactAspect.sideEffects),
        makeFact(
          'alongside_warning',
          compounds: const ['levothyroxine'],
          alongside: const ['semaglutide'],
          aspect: FactAspect.warnings,
        ),
      ];

      final shown = factsForSchedule(
        allFacts: facts,
        scheduleCompounds: const {'semaglutide'},
        allActiveCompounds: const {'semaglutide', 'levothyroxine'},
      );
      expect(
        shown.map((f) => f.id),
        unorderedEquals(['no_aspect', 'taking_fact', 'alongside_warning']),
      );
      expect(
        hasMoreFactsForCompounds(
          allFacts: facts,
          compounds: const {'semaglutide'},
          shownFacts: shown,
        ),
        isTrue,
      );
    });

    test('FactsPage compound filter matches by compound field, not text search',
        () {
      final topics = [
        for (final file in Directory('assets/facts')
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.json')))
          FactTopicMapper.fromJson(file.readAsStringSync()),
      ];
      final withExtraMention = [
        ...topics,
        FactTopic(
          title: LocalizedText(en: 'Unrelated', de: 'Unabhängig'),
          facts: [
            Fact(
              id: 'mentions_tirzepatide_in_text_only',
              compounds: const ['iron'],
              text: LocalizedText(
                en: 'Mentions tirzepatide in prose only.',
                de: 'Erwähnt Tirzepatid nur im Text.',
              ),
              sources: [
                FactSource(
                  kind: SourceKind.report,
                  name: 'Source',
                  url: 'https://example.org',
                  quote: 'Quote',
                  checkedBy: QuoteCheck.hand,
                  checkedOn: DateTime.utc(2026, 12, 31),
                ),
              ],
            ),
          ],
        ),
      ];

      final filtered = matchingFactTopics(
        withExtraMention,
        '',
        compounds: const {'tirzepatide'},
      );
      final ids = [
        for (final topic in filtered) ...topic.facts.map((f) => f.id)
      ];
      expect(
          ids,
          unorderedEquals(
              ['tirzepatide_oral_medicines', 'tirzepatide_half_life']));
      expect(ids, isNot(contains('mentions_tirzepatide_in_text_only')));
    });
  });

  group('factsForBloodTest', () {
    test('shows biotin facts when a biotin schedule is before the blood test',
        () {
      final biotinSchedule = aMedicationSchedule(
        startDate: Date(year: 2026, month: 6, day: 1),
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      ).copyWith(molecule: const Molecule(name: 'biotin', massUnit: 'mg'));

      final onSameDayAfter = factsForBloodTest(
        allFacts: allFacts,
        testLocalDateTime: DateTime(2026, 6, 1, 10, 0),
        schedules: [biotinSchedule],
        compoundFor: (_) => null,
      ).map((f) => f.id);
      final onSameDayBefore = factsForBloodTest(
        allFacts: allFacts,
        testLocalDateTime: DateTime(2026, 6, 1, 7, 0),
        schedules: [biotinSchedule],
        compoundFor: (_) => null,
      );
      final onLaterDay = factsForBloodTest(
        allFacts: allFacts,
        testLocalDateTime: DateTime(2026, 6, 5, 7, 0),
        schedules: [biotinSchedule],
        compoundFor: (_) => null,
      ).map((f) => f.id);

      expect(onSameDayAfter,
          containsAll(['biotin_lab_tests', 'biotin_estradiol_testosterone']));
      expect(onSameDayBefore, isEmpty);
      expect(onLaterDay,
          containsAll(['biotin_lab_tests', 'biotin_estradiol_testosterone']));
    });

    test('shows biotin facts when biotin is an ingredient of an A-Z tablet',
        () {
      final az = Compound(
        name: 'Daily A-Z',
        storedUnit: DoseUnit.pieces,
        parts: [
          CompoundPart(compound: 'biotin', amount: Decimal.parse('0.05'))
        ],
      );
      final schedule = aMedicationSchedule(
        startDate: Date(year: 2026, month: 5, day: 1),
      ).copyWith(molecule: az.toMolecule());

      final facts = factsForBloodTest(
        allFacts: allFacts,
        testLocalDateTime: DateTime(2026, 6, 1, 9, 0),
        schedules: [schedule],
        compoundFor: (m) => m.normalizedName == 'daily a-z' ? az : null,
      );

      expect(facts.map((f) => f.id), contains('biotin_lab_tests'));
    });
  });
}
