import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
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
    test(
        'shows single-compound facts at that schedule only and excludes units/labs',
        () {
      final d3Facts = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'vitamin d3', swallowedAlongsideTag},
        otherActiveCompounds: const {},
        compoundKey: 'vitamin d3',
      ).map((f) => f.id);

      expect(d3Facts, contains('vitamin_d3_fat_peak'));
      expect(d3Facts, contains('vitamin_d3_fat_25_oh_d'));
      expect(d3Facts, isNot(contains('vitamin_d3_units')));
      expect(d3Facts, isNot(contains('iron_coffee')));

      final estradiolFacts = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'estradiol'},
        otherActiveCompounds: const {},
        compoundKey: 'estradiol',
      ).map((f) => f.id);
      expect(estradiolFacts, isNot(contains('igf1_oral_estrogen')));
    });

    test('says nothing about a nose, a vein or another way unread', () {
      List<Fact> at(AdministrationRoute route, {bool isIntravenous = false}) =>
          factsForSchedule(
            allFacts: allFacts,
            scheduleCompounds: const {'semaglutide', 'tirzepatide'},
            otherActiveCompounds: const {},
            route: route,
            isIntravenous: isIntravenous,
          );
      expect(at(AdministrationRoute.injection).map((it) => it.id),
          contains('glp_1_never_share_pen'));
      for (final facts in [
        at(AdministrationRoute.intranasal),
        at(AdministrationRoute.other),
        at(AdministrationRoute.injection, isIntravenous: true),
      ]) {
        expect(facts.where((it) => it.routes.isNotEmpty), isEmpty);
        expect(
            facts.map((it) => it.id), isNot(contains('glp_1_never_share_pen')));
      }
    });

    test('keeps what is about swallowing away from an injection', () {
      Iterable<String> at(String compound, AdministrationRoute route) =>
          factsForSchedule(
            allFacts: allFacts,
            scheduleCompounds: {compound},
            otherActiveCompounds: const {},
            compoundKey: compound,
            route: route,
          ).map((f) => f.id);

      expect(at('vitamin c', AdministrationRoute.oral),
          contains('vitamin_c_dose_limit'));
      expect(at('vitamin c', AdministrationRoute.injection),
          isNot(contains('vitamin_c_dose_limit')));
      expect(at('iron', AdministrationRoute.oral), contains('iron_coffee'));
      expect(at('iron', AdministrationRoute.injection), isEmpty);
      expect(at('tirzepatide', AdministrationRoute.oral),
          isNot(contains('tirzepatide_missed_dose')));
      expect(at('semaglutide', AdministrationRoute.injection),
          contains('semaglutide_taking_injection'));
      expect(at('semaglutide', AdministrationRoute.oral),
          isNot(contains('semaglutide_taking_injection')));
    });

    test(
        'shows alongside facts only when both sides are active, at both schedules',
        () {
      final ironAlone = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'iron', swallowedAlongsideTag},
        otherActiveCompounds: const {},
        compoundKey: 'iron',
      ).map((f) => f.id);
      expect(ironAlone, contains('iron_coffee'));
      expect(ironAlone, isNot(contains('iron_calcium_supplement')));

      final atIron = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'iron', swallowedAlongsideTag},
        otherActiveCompounds: const {'calcium', swallowedAlongsideTag},
        compoundKey: 'iron',
      ).map((f) => f.id);
      final atCalcium = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'calcium', swallowedAlongsideTag},
        otherActiveCompounds: const {'iron', swallowedAlongsideTag},
        compoundKey: 'calcium',
      ).map((f) => f.id);

      expect(atIron, contains('iron_calcium_supplement'));
      expect(atCalcium, contains('iron_calcium_supplement'));
    });

    test('matches Mona molecules like spironolactone alongside potassium', () {
      final atSpiro = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'spironolactone', swallowedAlongsideTag},
        otherActiveCompounds: const {'potassium', swallowedAlongsideTag},
        compoundKey: 'spironolactone',
      ).map((f) => f.id);
      final atPotassium = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'potassium', swallowedAlongsideTag},
        otherActiveCompounds: const {'spironolactone', swallowedAlongsideTag},
        compoundKey: 'potassium',
      ).map((f) => f.id);

      expect(atSpiro, contains('potassium_spironolactone'));
      expect(atPotassium, contains('potassium_spironolactone'));
    });

    test(
        'multi-nutrient tablet suppresses internal pairs, keeps multivitamin facts and pairs against other schedules',
        () {
      final az = Compound(
        name: 'My A-Z',
        rawUnit: 'pieces',
        parts: [
          CompoundPart(compound: 'iron', amount: Decimal.parse('14')),
          CompoundPart(compound: 'calcium', amount: Decimal.parse('200')),
          CompoundPart(compound: 'biotin', amount: Decimal.parse('0.05')),
        ],
      );
      final azCompounds = scheduleCompoundsOf(
        az.toMolecule(),
        (m) => m.normalizedName == 'my a-z' ? az : null,
        route: AdministrationRoute.oral,
      );

      final azAlone = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: azCompounds,
        otherActiveCompounds: const {},
        isTablet: true,
        countsAsMultivitamin: az.countsAsMultivitamin,
        compoundKey: az.key,
      ).map((f) => f.id);

      expect(azAlone, contains('multivitamin_meal_b12_folate'));
      expect(azAlone, isNot(contains('iron_calcium_supplement')));
      expect(azAlone, isNot(contains('biotin_lab_tests')));
      expect(azAlone, isNot(contains('iron_coffee')));

      final azWithLevo = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: azCompounds,
        otherActiveCompounds: const {'levothyroxine', swallowedAlongsideTag},
        isTablet: true,
        countsAsMultivitamin: az.countsAsMultivitamin,
        compoundKey: az.key,
      ).map((f) => f.id);

      expect(azWithLevo, contains('levothyroxine_iron'));
      expect(azWithLevo, contains('levothyroxine_calcium'));
      expect(azWithLevo, isNot(contains('iron_calcium_supplement')));
    });

    test(
        'tirzepatide_oral_medicines stands at BOTH tirzepatide and oral schedules by the general swallowed rule',
        () {
      final atOral = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: scheduleCompoundsOf(
          KnownMolecules.estradiol,
          (_) => null,
          route: AdministrationRoute.oral,
        ),
        otherActiveCompounds: const {'tirzepatide'},
        compoundKey: 'estradiol',
      ).map((f) => f.id);
      final atTirzepatide = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: const {'tirzepatide'},
        otherActiveCompounds: scheduleCompoundsOf(
          KnownMolecules.estradiol,
          (_) => null,
          route: AdministrationRoute.oral,
        ),
        compoundKey: 'tirzepatide',
      ).map((f) => f.id);
      final atInjection = factsForSchedule(
        allFacts: allFacts,
        scheduleCompounds: scheduleCompoundsOf(
          KnownMolecules.estradiol,
          (_) => null,
          route: AdministrationRoute.injection,
        ),
        otherActiveCompounds: const {'tirzepatide'},
        compoundKey: 'estradiol',
      ).map((f) => f.id);

      expect(atOral, contains('tirzepatide_oral_medicines'));
      expect(atTirzepatide, contains('tirzepatide_oral_medicines'));
      expect(atInjection, isNot(contains('tirzepatide_oral_medicines')));
    });

    test(
        'hides non-taking single-compound aspects on schedule, keeps taking and alongside',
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
            label: LocalizedText(en: 'Label $id', de: 'Label $id'),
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
        makeFact('units_fact',
            compounds: const ['semaglutide'], aspect: FactAspect.units),
        makeFact('labs_fact',
            compounds: const ['semaglutide'], aspect: FactAspect.labs),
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
        otherActiveCompounds: const {'levothyroxine'},
        compoundKey: 'semaglutide',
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

    test(
        'every schedule, unit and lab fact has a concise EN and DE label (<= 40 chars)',
        () {
      for (final fact in allFacts) {
        final shownInCard = fact.compounds.isNotEmpty &&
            (fact.aspect == null ||
                fact.aspect == FactAspect.taking ||
                fact.aspect == FactAspect.units ||
                fact.aspect == FactAspect.labs ||
                fact.alongside.isNotEmpty);
        if (!shownInCard) continue;
        expect(fact.label, isNotNull, reason: 'Missing label on ${fact.id}');
        expect(fact.label!.en.trim(), isNotEmpty, reason: fact.id);
        expect(fact.label!.de.trim(), isNotEmpty, reason: fact.id);
        expect(
          fact.label!.en.length,
          lessThanOrEqualTo(40),
          reason: '${fact.id} EN label too long: ${fact.label!.en}',
        );
        expect(
          fact.label!.de.length,
          lessThanOrEqualTo(40),
          reason: '${fact.id} DE label too long: ${fact.label!.de}',
        );
      }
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
        containsAll(['tirzepatide_oral_medicines', 'tirzepatide_half_life']),
      );
      expect(ids, isNot(contains('mentions_tirzepatide_in_text_only')));
    });
  });

  test('every fact that can stand at a schedule or a blood test has a label',
      () {
    for (final fact in allFacts) {
      final isShownCollapsed = fact.compounds.isNotEmpty &&
          (fact.alongside.isNotEmpty ||
              const {
                null,
                FactAspect.taking,
                FactAspect.units,
                FactAspect.labs,
              }.contains(fact.aspect));
      if (isShownCollapsed) {
        expect(fact.label, isNotNull, reason: fact.id);
      }
      if (fact.label case final label?) {
        expect(label.en.length, lessThanOrEqualTo(40), reason: fact.id);
        expect(label.de.length, lessThanOrEqualTo(40), reason: fact.id);
      }
    }
  });

  group('factsForBloodTest', () {
    /// @agent claude-opus-5-6
    test('knows the days off of a washout and of a pause', () {
      final biotin = aMedicationSchedule(
        startDate: Date(year: 2026, month: 6, day: 1),
        scheduling: WashoutSchedule(
          weeksOn: 1,
          weeksOff: 2,
          scheduling: CycleSchedule(daysOn: 6, daysOff: 1, doses: [
            const TimedDose(time: TimeOfDay(hour: 8, minute: 0)),
          ]),
        ),
      ).copyWith(molecule: const Molecule(name: 'biotin', massUnit: 'mg'));
      bool isShown(int day, [Regimen? regimen]) => factsForBloodTest(
            allFacts: allFacts,
            testLocalDateTime: DateTime(2026, 6, day, 9),
            schedules: [biotin],
            compoundFor: (_) => null,
            regimenOf: (schedule) => regimen ?? Regimen(schedule),
          ).isNotEmpty;

      expect([isShown(10), isShown(13), isShown(14)], [true, false, false]);
      final paused = Regimen(biotin, changes: [
        ScheduleChange(
          before: biotin,
          dateTime: DateTime(2026, 6, 2, 7),
          status: RegimenStatus.paused,
        ),
      ]);
      expect([isShown(7, paused), isShown(8, paused)], [true, false]);
    });

    test('counts the days before a change by the rule they had', () {
      final before = aMedicationSchedule(
        startDate: Date(year: 2026, month: 5, day: 1),
        scheduling:
            const DailySchedule(intakeTimes: [TimeOfDay(hour: 8, minute: 0)]),
      ).copyWith(molecule: const Molecule(name: 'biotin', massUnit: 'mg'));
      final regimen = Regimen(
        before.copyWith(
          startDate: Date(year: 2026, month: 6, day: 12),
          scheduling: const WeeklySchedule(daysOfWeek: [7]),
        ),
        changes: [
          ScheduleChange(
            before: before,
            dateTime: DateTime(2026, 6, 12, 8),
            status: RegimenStatus.active,
          ),
        ],
      );
      expect(
        factsForBloodTest(
          allFacts: allFacts,
          testLocalDateTime: DateTime(2026, 6, 12, 9),
          schedules: [regimen.schedule],
          compoundFor: (_) => null,
          regimenOf: (_) => regimen,
        ),
        isNotEmpty,
      );
    });

    test('counts a dose after midnight and interval, monthly and dynamic days',
        () {
      bool isShown(
        SchedulingStrategy scheduling,
        Date start,
        DateTime test, {
        List<MedicationIntake> intakes = const [],
      }) =>
          factsForBloodTest(
            allFacts: allFacts,
            testLocalDateTime: test,
            schedules: [
              aMedicationSchedule(
                id: 5,
                startDate: start,
                scheduling: scheduling,
              ).copyWith(
                molecule: const Molecule(name: 'biotin', massUnit: 'mg'),
              ),
            ],
            intakes: intakes,
            compoundFor: (_) => null,
          ).isNotEmpty;
      Date day(int month, int day) => Date(year: 2026, month: month, day: day);
      const morning = [TimeOfDay(hour: 8, minute: 0)];

      const afterMidnight =
          DailySchedule(intakeTimes: [TimeOfDay(hour: 2, minute: 0)]);
      expect(
          isShown(afterMidnight, day(6, 1), DateTime(2026, 6, 1, 9)), isFalse);
      expect(
          isShown(afterMidnight, day(6, 1), DateTime(2026, 6, 2, 9)), isTrue);

      const everyTenDays =
          IntervalDaysSchedule(intervalDays: 10, notificationTimes: morning);
      expect(
          isShown(everyTenDays, day(6, 1), DateTime(2026, 6, 18, 7)), isTrue);
      expect(
          isShown(everyTenDays, day(6, 1), DateTime(2026, 6, 19, 7)), isFalse);

      const monthly =
          MonthlySchedule(dayOfMonth: 15, notificationTimes: morning);
      expect(isShown(monthly, day(5, 20), DateTime(2026, 6, 14, 9)), isFalse);
      expect(isShown(monthly, day(5, 20), DateTime(2026, 6, 16, 9)), isTrue);

      const dynamicInterval =
          DynamicIntervalSchedule(intervalDays: 10, notificationTimes: morning);
      final taken = aMedicationIntake().copyWith(
        scheduleId: 5,
        takenDateTime: DateTime(2026, 6, 1, 9).toUtc(),
      );
      expect(
          isShown(dynamicInterval, day(5, 1), DateTime(2026, 6, 10, 9),
              intakes: [taken]),
          isFalse);
      expect(
          isShown(dynamicInterval, day(5, 1), DateTime(2026, 6, 12, 9),
              intakes: [taken]),
          isTrue);
    });

    test(
        'checks 7-day window for daily, weekly, PRN schedules and taken intakes',
        () {
      final dailyBiotin = aMedicationSchedule(
        startDate: Date(year: 2026, month: 6, day: 1),
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      ).copyWith(molecule: const Molecule(name: 'biotin', massUnit: 'mg'));

      expect(
        factsForBloodTest(
          allFacts: allFacts,
          testLocalDateTime: DateTime(2026, 6, 1, 10, 0),
          schedules: [dailyBiotin],
          compoundFor: (_) => null,
        ).map((f) => f.id),
        containsAll(['biotin_lab_tests', 'biotin_estradiol_testosterone']),
      );
      expect(
        factsForBloodTest(
          allFacts: allFacts,
          testLocalDateTime: DateTime(2026, 6, 1, 7, 0),
          schedules: [dailyBiotin],
          compoundFor: (_) => null,
        ),
        isEmpty,
      );

      final weeklyMondayEvening = aMedicationSchedule(
        startDate: Date(year: 2026, month: 6, day: 1),
        scheduling: WeeklySchedule(
          daysOfWeek: const [DateTime.monday],
          notificationTimes: const [TimeOfDay(hour: 20, minute: 0)],
        ),
      ).copyWith(molecule: const Molecule(name: 'biotin', massUnit: 'mg'));

      expect(
        factsForBloodTest(
          allFacts: allFacts,
          testLocalDateTime: DateTime(2026, 6, 1, 8, 0),
          schedules: [weeklyMondayEvening],
          compoundFor: (_) => null,
        ),
        isEmpty,
      );
      expect(
        factsForBloodTest(
          allFacts: allFacts,
          testLocalDateTime: DateTime(2026, 6, 2, 8, 0),
          schedules: [weeklyMondayEvening],
          compoundFor: (_) => null,
        ).map((f) => f.id),
        contains('biotin_lab_tests'),
      );

      final prnBiotin = aMedicationSchedule(
        startDate: Date(year: 2026, month: 5, day: 1),
        scheduling: AsNeededSchedule(),
      ).copyWith(molecule: const Molecule(name: 'biotin', massUnit: 'mg'));

      expect(
        factsForBloodTest(
          allFacts: allFacts,
          testLocalDateTime: DateTime(2026, 6, 1, 8, 0),
          schedules: [prnBiotin],
          compoundFor: (_) => null,
        ),
        isEmpty,
      );

      final takenThreeDaysAgo = aMedicationIntake().copyWith(
        molecule: const Molecule(name: 'biotin', massUnit: 'mg'),
        takenDateTime: DateTime(2026, 5, 29, 9, 0).toUtc(),
      );
      final takenTenDaysAgo = aMedicationIntake().copyWith(
        molecule: const Molecule(name: 'biotin', massUnit: 'mg'),
        takenDateTime: DateTime(2026, 5, 20, 9, 0).toUtc(),
      );

      expect(
        factsForBloodTest(
          allFacts: allFacts,
          testLocalDateTime: DateTime(2026, 6, 1, 8, 0),
          schedules: [prnBiotin],
          intakes: [takenThreeDaysAgo],
          compoundFor: (_) => null,
        ).map((f) => f.id),
        contains('biotin_lab_tests'),
      );
      expect(
        factsForBloodTest(
          allFacts: allFacts,
          testLocalDateTime: DateTime(2026, 6, 1, 8, 0),
          schedules: [prnBiotin],
          intakes: [takenTenDaysAgo],
          compoundFor: (_) => null,
        ),
        isEmpty,
      );
    });

    test('shows biotin facts when biotin is an ingredient of an A-Z tablet',
        () {
      final az = Compound(
        name: 'Daily A-Z',
        rawUnit: 'pieces',
        parts: [
          CompoundPart(compound: 'biotin', amount: Decimal.parse('0.05'))
        ],
      );
      final schedule = aMedicationSchedule(
        startDate: Date(year: 2026, month: 5, day: 1),
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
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
