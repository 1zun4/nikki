import 'dart:io';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/compound_curves.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/calculator/elimination.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/half_life.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/time_to_peak.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../schedule_table.dart';

const _semaglutide = Molecule(name: 'Semaglutide', massUnit: 'mg');
const _blend = Molecule(name: 'CagriSema', massUnit: 'mg');
const _tablet = Molecule(name: 'morning tablet', massUnit: 'pieces');
const _injection = AdministrationRoute.injection;
const _oral = AdministrationRoute.oral;
const _eight = TimeOfDay(hour: 8, minute: 0);

final _tabletCompound = Compound(
  name: 'morning tablet',
  rawUnit: 'pieces',
  parts: [
    CompoundPart(compound: 'Zinc', amount: mg('10')),
    CompoundPart(compound: 'Iron', amount: mg('0.5')),
  ],
);

/// @agent claude-opus-5-6
class _Supplies extends Fake implements SupplyItemProvider {
  final List<VialHistory> histories;

  _Supplies(this.histories);

  @override
  List<MedicationSupplyItem> get medicationItems =>
      [for (final history in histories) history.item];

  @override
  VialHistory? historyOf(int supplyItemId) =>
      histories.singleWhere((it) => it.item.id == supplyItemId);

  @override
  MedicationSupplyItem? getMostUsedItemForMedication(
          Molecule molecule, AdministrationRoute route, Ester? ester) =>
      medicationItems.where((it) => it.molecule == molecule).firstOrNull;
}

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  final now = DateTime(2026, 6, 12, 12);

  MedicationIntake intake(
    int id,
    DateTime time,
    String dose, {
    Molecule molecule = _semaglutide,
    AdministrationRoute route = _injection,
    DosingBasis basis = DosingBasis.mass,
    int? scheduleId,
    Date? scheduledDate,
    TimeOfDay? scheduledTime,
    InjectionType? injectionType,
    Ester? ester,
  }) =>
      MedicationIntake(
        id: id,
        takenDateTime: time.toUtc(),
        takenTimeZone: 'Europe/Paris',
        takenDose: mg(dose),
        molecule: molecule,
        administrationRoute: route,
        dosingBasis: basis,
        scheduleId: scheduleId,
        scheduledDate: scheduledDate,
        scheduledTime: scheduledTime,
        injectionType: injectionType,
        ester: ester,
      );

  MedicationSchedule schedule(
    SchedulingStrategy scheduling, {
    int id = 1,
    String dose = '1',
    Molecule molecule = _semaglutide,
    Date? startDate,
    AdministrationRoute route = _injection,
    Ester? ester,
  }) =>
      MedicationSchedule(
        id: id,
        name: 'Schedule $id',
        dose: mg(dose),
        scheduling: scheduling,
        startDate: startDate ?? Date(year: 2026, month: 6, day: 1),
        molecule: molecule,
        administrationRoute: route,
        dosingBasis: DosingBasis.mass,
        ester: ester,
      );

  VialHistory blendVial(
    int id,
    List<(String, String)> parts, {
    Map<int, String> doses = const {},
  }) =>
      VialHistory(
        MedicationSupplyItem(
          id: id,
          name: 'Vial $id',
          totalDose: mg('1000'),
          usedDose: Decimal.zero,
          dosePerUnit: mg('5'),
          molecule: _blend,
          administrationRoute: _injection,
          dosingBasis: DosingBasis.mass,
        ),
        vial: Vial(
          id: id,
          supplyItemId: id,
          stage: VialStage.inUse,
          parts: [
            for (final (name, amount) in parts)
              CompoundPart(compound: name, amount: mg(amount)),
          ],
        ),
        doses: [
          for (final MapEntry(key: intakeId, value: amount) in doses.entries)
            VialDose(
              id: intakeId * 10 + id,
              intakeId: intakeId,
              time: now,
              amount: mg(amount),
            ),
        ],
      );

  List<CompoundCurve> curvesOf(
    List<MedicationIntake> intakes, {
    List<VialHistory> vials = const [],
    List<Regimen> regimens = const [],
    Map<String, Decimal> typed = const {},
    Map<Ester, Decimal> typedForEsters = const {},
    List<Fact> facts = const [],
    List<(String, String)> shares = const [],
  }) =>
      withClock(
        Clock.fixed(now),
        () => compoundCurves(
          intakes: intakes,
          supplies: _Supplies(vials),
          schedules: [for (final regimen in regimens) regimen.schedule],
          regimenOf: (it) =>
              regimens.singleWhere((regimen) => regimen.schedule == it),
          compoundFor: (molecule) => molecule.normalizedName == _tablet.name
              ? _tabletCompound
              : Compound(
                  name: molecule.name,
                  halfLifeHours: typed[molecule.normalizedName],
                  halfLivesOfEsters: typedForEsters,
                  parts: [
                    if (molecule == _blend)
                      for (final (name, amount) in shares)
                        CompoundPart(compound: name, amount: mg(amount)),
                  ],
                ),
          facts: facts,
        ),
      );

  Map<String, List<double>> amounts(List<CompoundCurve> curves) => {
        for (final curve in curves)
          curve.key.compound: [for (final dose in curve.taken) dose.amount],
      };

  DateTime june(int day, [int hour = 8]) => DateTime(2026, 6, day, hour);

  Fact fact(
    List<String> compounds, {
    List<AdministrationRoute> routes = const [_injection],
  }) =>
      Fact(
        id: 'half_life',
        aspect: FactAspect.halfLife,
        compounds: compounds,
        halfLife: HalfLife(from: 5, to: 6, unit: TimeUnit.days),
        routes: [for (final route in routes) route.name],
        text: LocalizedText(en: 'Text', de: 'Text'),
        sources: [
          FactSource(
            kind: SourceKind.medicineLabel,
            name: 'Label',
            setId: '5a9ef4ea-c76a-4d34-a604-27c5b505f5a4',
            quote: 'The elimination half-life is approximately 5-6 days in',
            checkedBy: QuoteCheck.openFda,
            checkedOn: DateTime.utc(2026, 12, 31),
          ),
        ],
      );

  test('a half-life under the skin holds for no other way', () {
    final daily = schedule(const DailySchedule(intakeTimes: [_eight]));
    CompoundCurve only(List<MedicationIntake> intakes) => curvesOf(
          intakes,
          regimens: [Regimen(daily)],
          facts: [
            fact(['semaglutide'])
          ],
        ).first;
    for (final route in AdministrationRoute.values) {
      if (route == AdministrationRoute.patch) continue;
      expect(only([intake(1, june(11), '1', route: route)]).halfLife,
          route == _injection ? isNotNull : isNull,
          reason: route.name);
    }

    final skin = intake(1, june(10), '1',
        scheduleId: 1, injectionType: InjectionType.subcutaneous);
    final vein = intake(2, june(11), '1',
        scheduleId: 1, injectionType: InjectionType.intravenous);
    final [last, first] = curvesOf(
      [skin, vein],
      regimens: [Regimen(daily)],
      facts: [
        fact(['semaglutide'])
      ],
    );
    expect(
        (last.injectionType, last.halfLife), (InjectionType.intravenous, null));
    expect(last.source, isNull);
    expect(last.planned, isNotEmpty);
    expect(first.injectionType, isNull);
    expect(first.halfLife, isNotNull);
    expect(first.planned, isEmpty);
    expect(only([skin]).planned, isNotEmpty);

    final intoVein = Regimen(
      daily,
      state: const ScheduleState(
          scheduleId: 1, injectionType: InjectionType.intravenous),
    );
    expect(curvesOf([skin], regimens: [intoVein]).single.planned, isEmpty);
    expect(curvesOf([vein], regimens: [intoVein]).single.planned, isNotEmpty);
  });

  group('a half-life measured in a muscle', () {
    final shipped = [
      for (final name in ['testosterone', 'progesterone'])
        ...FactTopicMapper.fromJson(
          File('assets/facts/$name.json').readAsStringSync(),
        ).facts,
    ];
    const testosterone = KnownMolecules.testosterone;
    const progesterone = KnownMolecules.progesterone;

    String? sourceOf(
      Molecule molecule, {
      AdministrationRoute route = _injection,
      InjectionType? type,
      Ester? ester,
    }) =>
        curvesOf(
          [
            intake(1, june(11), '50',
                molecule: molecule,
                route: route,
                injectionType: type,
                ester: ester),
          ],
          facts: shipped,
        ).single.source?.id;

    test('counts for its ester only', () {
      expect({
        for (final ester in [null, ...Ester.values])
          ester: sourceOf(testosterone,
              ester: ester, type: InjectionType.intramuscular),
      }, {
        for (final ester in [null, ...Ester.values]) ester: null,
        Ester.cypionate: 'testosterone_cypionate_half_life',
        Ester.undecylate: 'testosterone_undecanoate_half_life',
      });
      expect(sourceOf(progesterone, type: InjectionType.intramuscular),
          'progesterone_injection_half_life');
    });

    test('needs to know that it was a muscle', () {
      Fact? half(InjectionType? type) => sourcedHalfLife(
            testosterone,
            _injection,
            shipped,
            injectionType: type,
            ester: Ester.cypionate,
          );
      expect(half(InjectionType.intramuscular), isNotNull);
      expect(half(InjectionType.subcutaneous), isNull);
      expect(half(null), isNull);
    });

    test('says which doses lack the kind of injection', () {
      bool lacks(InjectionType? type, {Ester ester = Ester.cypionate}) =>
          curvesOf([
            intake(1, june(8), '50',
                molecule: testosterone, ester: ester, injectionType: type),
          ], facts: shipped)
              .single
              .lacksInjectionType;
      expect(lacks(null), isTrue);
      expect(lacks(null, ester: Ester.enanthate), isFalse);
      for (final type in InjectionType.values) {
        expect(lacks(type), isFalse, reason: type.name);
      }
    });

    test('asks the schedule when a dose does not say how it was injected', () {
      final weekly = schedule(
        const DailySchedule(intakeTimes: [_eight]),
        molecule: testosterone,
        ester: Ester.cypionate,
      );
      CompoundCurve curveWith(InjectionType? type) => curvesOf(
            [
              intake(1, june(8), '50',
                  molecule: testosterone,
                  ester: Ester.cypionate,
                  scheduleId: 1),
            ],
            regimens: [
              Regimen(
                weekly,
                state: ScheduleState(scheduleId: 1, injectionType: type),
              ),
            ],
            facts: shipped,
          ).single;

      for (final type in [null, ...InjectionType.values]) {
        final curve = curveWith(type);
        expect(curve.injectionType, type, reason: type?.name);
        expect(
          curve.source,
          type == InjectionType.intramuscular ? isNotNull : isNull,
          reason: type?.name,
        );
        expect(curve.planned, isNotEmpty, reason: type?.name);
      }
      expect(sourceOf(testosterone, ester: Ester.cypionate), isNull);
    });

    test('counts neither under the skin, nor in a vein, nor swallowed', () {
      for (final (molecule, ester) in [
        (testosterone, Ester.cypionate),
        (testosterone, Ester.undecylate),
        (progesterone, null),
      ]) {
        for (final type in InjectionType.values) {
          expect(
            sourceOf(molecule, ester: ester, type: type),
            type == InjectionType.intramuscular ? isNotNull : isNull,
            reason: '${molecule.name} ${type.name}',
          );
        }
        for (final route in AdministrationRoute.values) {
          if (route == _injection || route == AdministrationRoute.patch) {
            continue;
          }
          expect(sourceOf(molecule, ester: ester, route: route), isNull,
              reason: '${molecule.name} ${route.name}');
        }
      }
    });

    test('keeps esters and ways apart, with the planned doses of each', () {
      final weekly = schedule(
        const DailySchedule(intakeTimes: [_eight]),
        molecule: testosterone,
        ester: Ester.cypionate,
      );
      final curves = curvesOf(
        [
          intake(1, june(8), '50',
              molecule: testosterone,
              ester: Ester.cypionate,
              injectionType: InjectionType.intramuscular),
          intake(2, june(9), '60',
              molecule: testosterone,
              ester: Ester.cypionate,
              injectionType: InjectionType.subcutaneous),
          intake(3, june(10), '70',
              molecule: testosterone, ester: Ester.enanthate),
          intake(4, june(11), '80',
              molecule: testosterone,
              ester: Ester.cypionate,
              injectionType: InjectionType.intramuscular,
              scheduleId: 1),
        ],
        regimens: [Regimen(weekly)],
        facts: shipped,
      );

      expect(
        [
          for (final curve in curves)
            (
              curve.ester,
              [for (final dose in curve.taken) dose.amount],
              curve.halfLife?.longestHours,
              curve.planned.isNotEmpty,
            ),
        ].toString(),
        [
          (Ester.cypionate, [50.0, 80.0], 192.0, true),
          (Ester.enanthate, [70.0], null, false),
          (Ester.cypionate, [60.0], null, false),
        ].toString(),
      );
    });

    test('gives way to a typed one, for every ester together', () {
      final curve = curvesOf(
        [
          intake(1, june(8), '50',
              molecule: testosterone, ester: Ester.cypionate),
          intake(2, june(9), '60',
              molecule: testosterone,
              ester: Ester.enanthate,
              injectionType: InjectionType.subcutaneous),
        ],
        typed: {'testosterone': mg('100')},
        facts: shipped,
      ).single;

      expect(curve.source, isNull);
      expect(curve.halfLife!.longestHours, 100);
      expect(curve.taken, hasLength(2));
    });

    test('gives way to one typed for its ester only', () {
      List<(Ester?, int?, String?, int)> typedFor(
        Map<Ester, Decimal> esters, {
        Map<String, Decimal> typed = const {},
      }) =>
          [
            for (final curve in curvesOf(
              [
                for (final (index, ester) in [
                  Ester.enanthate,
                  Ester.undecylate,
                  Ester.cypionate,
                ].indexed)
                  intake(index, june(8 + index), '50',
                      molecule: testosterone,
                      ester: ester,
                      injectionType: InjectionType.intramuscular),
              ],
              typed: typed,
              typedForEsters: esters,
              facts: shipped,
            ))
              (
                curve.ester,
                curve.halfLife?.longestHours.round(),
                curve.source?.id,
                curve.taken.length,
              ),
          ];

      expect(typedFor({Ester.enanthate: mg('108')}), [
        (Ester.cypionate, 192, 'testosterone_cypionate_half_life', 1),
        (Ester.undecylate, 814, 'testosterone_undecanoate_half_life', 1),
        (Ester.enanthate, 108, null, 1),
      ]);
      expect(
        typedFor({Ester.enanthate: mg('108')},
            typed: {'testosterone': mg('100')}),
        [(null, 100, null, 2), (Ester.enanthate, 108, null, 1)],
      );
    });

    test('leaves the injections of other compounds together', () {
      final curve = curvesOf(
        [
          intake(1, june(8), '1'),
          intake(2, june(9), '1', injectionType: InjectionType.subcutaneous),
          intake(3, june(10), '1', injectionType: InjectionType.intramuscular),
        ],
        facts: [
          fact(['semaglutide']),
          ...shipped,
        ],
      ).single;

      expect(curve.taken, hasLength(3));
    });
  });

  test('the dose that was taken counts, not the one of the schedule', () {
    final planned = schedule(const DailySchedule(intakeTimes: [_eight]));
    final curves = curvesOf(
      [intake(1, june(11), '0.25', scheduleId: 1)],
      regimens: [Regimen(planned)],
    );

    expect(amounts(curves), {
      'semaglutide': [0.25]
    });
  });

  test('a blend counts as its parts', () {
    final curves = curvesOf(
      [intake(1, june(10), '6', molecule: _blend)],
      vials: [
        blendVial(5, [('Cagrilintide', '10'), ('Semaglutide', '5')],
            doses: {1: '6'}),
      ],
    );

    expect(amounts(curves), {
      'cagrilintide': [4],
      'semaglutide': [2]
    });
  });

  test('a blend without a vial counts by its shares, once they are typed', () {
    Map<String, List<double>> of(String semaglutide) => amounts(curvesOf(
          [intake(1, june(10), '6', molecule: _blend)],
          shares: [('Cagrilintide', '10'), ('Semaglutide', semaglutide)],
        ));
    expect(of('5'), {
      'cagrilintide': [4],
      'semaglutide': [2]
    });
    expect(of('0'), {
      _blend.normalizedName: [6]
    });
  });

  test('a vial keeps its shares when the blend changes', () {
    final curves = curvesOf(
      [intake(1, june(10), '6', molecule: _blend)],
      vials: [
        blendVial(5, [('Cagrilintide', '10'), ('Semaglutide', '5')],
            doses: {1: '6'}),
      ],
      shares: [('Cagrilintide', '1'), ('Semaglutide', '5')],
    );
    expect(amounts(curves), {
      'cagrilintide': [4],
      'semaglutide': [2]
    });
  });

  test('a dose from two blends counts both, each with its own shares', () {
    final curves = curvesOf(
      [intake(1, june(10), '6', molecule: _blend)],
      vials: [
        blendVial(5, [('Cagrilintide', '1'), ('Semaglutide', '1')],
            doses: {1: '2'}),
        blendVial(6, [('Cagrilintide', '3'), ('Semaglutide', '1')],
            doses: {1: '4'}),
      ],
    );

    expect(amounts(curves), {
      'cagrilintide': [4],
      'semaglutide': [2]
    });
  });

  test('what came from a deleted blend stays under its own name', () {
    final curves = curvesOf(
      [intake(1, june(10), '6', molecule: _blend)],
      vials: [
        blendVial(5, [('Cagrilintide', '1'), ('Semaglutide', '1')],
            doses: {1: '2'}),
      ],
    );

    expect(amounts(curves), {
      'cagrilintide': [1],
      'semaglutide': [1],
      'cagrisema': [4]
    });
  });

  test('a tablet counts as its parts, for each piece', () {
    final curves =
        curvesOf([intake(1, june(10), '2', molecule: _tablet, route: _oral)]);

    expect(amounts(curves), {
      'zinc': [20],
      'iron': [1]
    });
  });

  test('swallowed and injected doses never add up', () {
    final curves = curvesOf([
      intake(1, june(10), '1'),
      intake(2, june(11), '14', route: _oral),
    ]);

    expect(curves.map((it) => (it.route, it.taken.single.amount)),
        [(_oral, 14.0), (_injection, 1.0)]);
  });

  test('estradiol, patches and untaken doses have no compound curve', () {
    expect(
      curvesOf([
        intake(1, june(10), '5', molecule: KnownMolecules.estradiol),
        intake(2, june(10), '50', basis: DosingBasis.releaseRate),
        intake(3, june(10), '0'),
        intake(5, june(10), '5', route: AdministrationRoute.patch),
        MedicationIntake(
          id: 4,
          takenDose: mg('1'),
          molecule: _semaglutide,
          administrationRoute: _injection,
          dosingBasis: DosingBasis.mass,
        ),
      ]),
      isEmpty,
    );
  });

  test('estradiol counts neither alone nor in a blend', () {
    final estradiol =
        intake(1, june(10), '5', molecule: KnownMolecules.estradiol);
    final curves = curvesOf(
      [intake(1, june(10), '4', molecule: _blend)],
      vials: [
        blendVial(5, [('Estradiol', '1'), ('Zinc', '3')], doses: {1: '4'}),
      ],
    );

    expect(hasCompoundCurve(estradiol), isFalse);
    expect(amounts(curves), {
      'zinc': [3]
    });
  });

  test('a dose logged for later is not the last one yet', () {
    final curve = curvesOf([
      intake(1, june(20), '2'),
      intake(2, june(11), '1'),
    ]).single;

    expect(curve.lastDoseAt(now)!.amount, 1);
    expect(curve.lastDoseAt(june(21))!.amount, 2);
    expect(curve.lastDoseAt(june(1)), isNull);
  });

  test('a half-life comes from the person, then from a fact', () {
    final doses = [intake(1, june(10), '1')];
    final sourced = curvesOf(doses, facts: [
      fact(['semaglutide'])
    ]).single;
    final typed = curvesOf(doses, facts: [
      fact(['semaglutide'])
    ], typed: {
      'semaglutide': mg('36')
    }).single;

    expect(sourced.halfLife!.shortestHours, 120);
    expect(sourced.halfLife!.longestHours, 144);
    expect(sourced.source!.id, 'half_life');
    expect(typed.halfLife!.longestHours, 36);
    expect(typed.source, isNull);
    expect(
        curvesOf(doses, facts: [
          fact(['liraglutide'])
        ]).single.halfLife,
        isNull);
  });

  test('a half-life from a fact counts only for the routes it names', () {
    final doses = [
      intake(1, june(10), '1'),
      intake(2, june(11), '14', route: _oral),
    ];
    Map<AdministrationRoute, bool> sourced(List<AdministrationRoute> routes) =>
        {
          for (final curve in curvesOf(doses, facts: [
            fact(['semaglutide'], routes: routes)
          ]))
            curve.route: curve.halfLife != null,
        };

    expect(sourced([_injection]), {_injection: true, _oral: false});
    expect(sourced([_injection, _oral]), {_injection: true, _oral: true});
  });

  test('a half-life too small for a number counts as none', () {
    expect(
      curvesOf([intake(1, june(10), '1')],
          typed: {'semaglutide': mg('0.${'0' * 400}1')}).single.halfLife,
      isNull,
    );
  });

  test('planned doses carry the amounts of the schedule from now on', () {
    final titration = schedule(TitrationSchedule(
      steps: [
        for (final (week, dose) in [(1, '1'), (3, '2')])
          TitrationStep(
            startWeek: week,
            dose: mg(dose),
            scheduling: const DailySchedule(intakeTimes: [_eight]),
          ),
      ],
    ));
    final curve = curvesOf(
      [
        intake(1, june(12), '1',
            scheduleId: 1,
            scheduledDate: june(12).toDate,
            scheduledTime: _eight),
      ],
      regimens: [Regimen(titration)],
    ).single;

    expect(curve.planned.first, (time: june(13), amount: 1.0));
    expect(curve.planned.firstWhere((it) => it.amount == 2).time, june(15));
  });

  test('planned: not what is answered, paused, over or a reminder only', () {
    final daily = schedule(const DailySchedule(intakeTimes: [_eight]));
    final taken = [
      intake(1, june(12), '1',
          scheduleId: 1, scheduledDate: june(12).toDate, scheduledTime: _eight),
    ];
    List<AmountAt> planned(Regimen regimen) =>
        curvesOf(taken, regimens: [regimen]).single.planned;

    expect(planned(Regimen(daily)).first, (time: june(13), amount: 1.0));
    expect(planned(Regimen(daily)), hasLength(plannedDays));
    expect(
        planned(Regimen(daily,
            state: ScheduleState(
                scheduleId: 1, endDate: Date(year: 2026, month: 6, day: 14)))),
        hasLength(2));
    expect(
        planned(Regimen(daily,
            state: const ScheduleState(scheduleId: 1, reminderOnly: true))),
        isEmpty);
    expect(
        planned(Regimen(daily, changes: [
          ScheduleChange(
              before: daily, dateTime: june(12), status: RegimenStatus.paused),
        ])),
        isEmpty);
  });

  test('a planned dose before 04:00 is on the next calendar day', () {
    final night = schedule(
        const DailySchedule(intakeTimes: [TimeOfDay(hour: 1, minute: 30)]));
    final curve =
        curvesOf([intake(1, june(10), '1')], regimens: [Regimen(night)]).single;

    expect(curve.planned.first.time, DateTime(2026, 6, 13, 1, 30));
  });

  test('planned doses of a blend count as its parts', () {
    final daily =
        schedule(const DailySchedule(intakeTimes: [_eight]), molecule: _blend);
    final curves = curvesOf(
      [intake(1, june(11), '3', molecule: _blend)],
      vials: [
        blendVial(5, [('Cagrilintide', '2'), ('Semaglutide', '1')],
            doses: {1: '3'}),
      ],
      regimens: [Regimen(daily)],
    );

    expect({
      for (final curve in curves)
        curve.key.compound: curve.planned.last.amount.toStringAsFixed(3),
    }, {
      'cagrilintide': '0.667',
      'semaglutide': '0.333'
    });
  });

  test('the hour of a clock change does not count twice', () {
    final before = DateTime(2026, 3, 28, 12);
    final after = DateTime(2026, 3, 29, 12);
    final curve = curvesOf([intake(1, before, '8')]).single;

    expect(after.difference(before).inHours, 23,
        reason: 'run with TZ=Europe/Paris');
    expect(Elimination(23, curve.taken).leftAt(after), closeTo(4, 1e-12));
  });

  test('1,500 random diaries against a sum of my own', () {
    final random = Random(5);
    const names = ['Semaglutide', 'Cagrilintide', 'Zinc', 'Iron'];
    for (var diary = 0; diary < 1500; diary++) {
      final halfLives = {
        for (final name in names)
          name.toLowerCase(): Decimal.fromInt(1 + random.nextInt(400)),
      };
      final expected =
          <(String, AdministrationRoute), List<(DateTime, double)>>{};
      void expectDose(String name, AdministrationRoute route, DateTime time,
              double amount) =>
          expected.putIfAbsent(
              (name.toLowerCase(), route), () => []).add((time, amount));

      final intakes = <MedicationIntake>[];
      final drawn = [<int, String>{}, <int, String>{}];
      final shares = [
        for (var i = 0; i < 2; i++)
          [1 + random.nextInt(9), 1 + random.nextInt(9)],
      ];
      final count = 1 + random.nextInt(30);
      for (var id = 1; id <= count; id++) {
        final time =
            now.subtract(Duration(minutes: random.nextInt(60 * 24 * 300)));
        final tenths = 1 + random.nextInt(200);
        final dose = '${tenths / 10}';
        final isDeleted = random.nextInt(6) == 0;
        switch (random.nextInt(4)) {
          case 0:
            final route = random.nextBool() ? _injection : _oral;
            if (isDeleted) break;
            intakes.add(intake(id, time, dose, route: route));
            expectDose('Semaglutide', route, time, tenths / 10);
          case 1:
            final pieces = 1 + random.nextInt(3);
            if (isDeleted) break;
            intakes.add(
                intake(id, time, '$pieces', molecule: _tablet, route: _oral));
            expectDose('Zinc', _oral, time, pieces * 10);
            expectDose('Iron', _oral, time, pieces * 0.5);
          case final kind:
            final fromSecond = kind == 2 ? 0 : random.nextInt(tenths + 1);
            if (isDeleted) break;
            intakes.add(intake(id, time, dose, molecule: _blend));
            for (final (vial, part)
                in [tenths - fromSecond, fromSecond].indexed) {
              if (part == 0) continue;
              drawn[vial][id] = '${part / 10}';
              final [first, second] = shares[vial];
              final whole = first + second;
              expectDose(
                  'Cagrilintide', _injection, time, part / 10 * first / whole);
              expectDose(
                  'Semaglutide', _injection, time, part / 10 * second / whole);
            }
        }
      }
      final curves = curvesOf(
        intakes..shuffle(random),
        vials: [
          for (var i = 0; i < 2; i++)
            blendVial(
              5 + i,
              [
                ('Cagrilintide', '${shares[i][0]}'),
                ('Semaglutide', '${shares[i][1]}'),
              ],
              doses: drawn[i],
            ),
        ],
        typed: halfLives,
      );

      expect({
        for (final curve in curves) (curve.key.compound, curve.route)
      }, expected.keys.toSet(), reason: 'diary $diary');
      for (final curve in curves) {
        final hours = curve.halfLife!.longestHours;
        final own = expected[(curve.key.compound, curve.route)]!;
        double leftAt(DateTime time) {
          var sum = 0.0;
          for (final (taken, amount) in own) {
            final minutes =
                (time.microsecondsSinceEpoch - taken.microsecondsSinceEpoch) /
                    60000000;
            if (minutes >= 0) {
              sum += amount * exp(-ln2 * minutes / 60 / hours);
            }
          }
          return sum;
        }

        final elimination = Elimination(hours, curve.taken);
        final from = now.subtract(Duration(days: random.nextInt(300)));
        expect(elimination.leftAt(from),
            closeTo(leftAt(from), 1e-9 * (1 + leftAt(from))),
            reason: 'diary $diary');
        final points = elimination.between(from, now, samples: 7);
        expect(
            points.last.amount, closeTo(leftAt(now), 1e-9 * (1 + leftAt(now))),
            reason: 'diary $diary');
        for (final (index, point) in points.indexed) {
          if (index + 1 < points.length &&
              points[index + 1].time == point.time) {
            continue;
          }
          expect(point.amount,
              closeTo(leftAt(point.time), 1e-9 * (1 + leftAt(point.time))),
              reason: 'diary $diary');
        }
      }
    }
  });

  test('three years of daily doses', () {
    final daily = schedule(const DailySchedule(intakeTimes: [_eight]),
        startDate: Date(year: 2023, month: 6, day: 13));
    final intakes = [
      for (var day = 0; day < 1096; day++)
        intake(day + 1, DateTime(2023, 6, 13 + day, 8), '1',
            scheduleId: 1,
            scheduledDate: DateTime(2023, 6, 13 + day, 8).toDate,
            scheduledTime: _eight),
    ];
    curvesOf(intakes, regimens: [Regimen(daily)]);
    final watch = Stopwatch()..start();
    final curve = curvesOf(intakes, regimens: [Regimen(daily)]).single;
    final built = watch.elapsedMilliseconds;
    watch.reset();
    final points = Elimination(168, curve.dosesFrom(now))
        .between(DateTime(2025, 12, 12), DateTime(2026, 12, 12), samples: 300);
    final drawn = watch.elapsedMilliseconds;

    printOnFailure('built in $built ms, drawn in $drawn ms');
    expect(built + drawn, lessThan(500));
    expect(curve.taken, hasLength(1096));
    expect(points.length, lessThan(1100));
  });

  Fact peakFact(
    List<String> compounds, {
    List<String> routes = const ['injection'],
    Ester? ester,
  }) =>
      Fact(
        id: 'peak',
        aspect: FactAspect.halfLife,
        compounds: compounds,
        timeToPeak: TimeToPeak(from: 1, to: 3, unit: TimeUnit.days),
        routes: routes,
        ester: ester,
        text: LocalizedText(en: 'Text', de: 'Text'),
        sources: [
          FactSource(
            kind: SourceKind.medicineLabel,
            name: 'Label',
            setId: 'ee06186f-2aa3-4990-a760-757579d8f77b',
            quote: 'Maximum concentration of semaglutide is reached 1 to 3'
                ' days post dose.',
            checkedBy: QuoteCheck.openFda,
            checkedOn: DateTime.utc(2026, 12, 31),
          ),
        ],
      );

  test('a sourced time to the peak makes the curve rise', () {
    final curve = curvesOf(
      [intake(1, june(10), '8')],
      facts: [
        fact(['semaglutide']),
        peakFact(['semaglutide'])
      ],
    ).single;
    final rising = Elimination(
      curve.halfLife!.longestHours,
      curve.taken,
      timeToPeakHours: curve.timeToPeakHours,
    );

    expect(curve.timeToPeakHours, 48);
    expect(curve.peakSource?.id, 'peak');
    expect(rising.leftAt(june(10)), 0);
    expect(rising.leftAt(june(12)), greaterThan(rising.leftAt(june(11))));
    expect(rising.leftAt(june(12)), greaterThan(rising.leftAt(june(13))));
    expect(rising.leftAt(june(12)), lessThan(8));
  });

  test('a peak holds only for the routes of its fact', () {
    for (final route in [_injection, _oral]) {
      final curve = curvesOf(
        [intake(1, june(10), '8', route: route)],
        typed: {'semaglutide': Decimal.fromInt(168)},
        facts: [
          peakFact(['semaglutide'], routes: ['oral'])
        ],
      ).single;

      expect(curve.timeToPeak, route == _oral ? isNotNull : isNull,
          reason: route.name);
    }
  });

  test('an intravenous dose never rises', () {
    final curve = curvesOf(
      [
        intake(1, june(10), '8', injectionType: InjectionType.intravenous),
      ],
      typed: {'semaglutide': Decimal.fromInt(168)},
      facts: [
        peakFact(['semaglutide'], routes: ['injection', 'intravenous']),
      ],
    ).single;

    expect(curve.injectionType, InjectionType.intravenous);
    expect(curve.timeToPeak, isNull);
    expect(curve.timeToPeakHours, isNull);
  });

  test('a typed half-life keeps the sourced rise', () {
    final curve = curvesOf(
      [intake(1, june(10), '8')],
      typed: {'semaglutide': Decimal.fromInt(168)},
      facts: [
        peakFact(['semaglutide'])
      ],
    ).single;

    expect(curve.source, isNull);
    expect(curve.halfLife?.longestHours, 168);
    expect(curve.timeToPeakHours, 48);
  });

  test('a peak of another ester does not count', () {
    final curve = curvesOf(
      [intake(1, june(10), '8', ester: Ester.cypionate)],
      typed: {'semaglutide': Decimal.fromInt(168)},
      facts: [
        peakFact(['semaglutide'], ester: Ester.enanthate)
      ],
    ).single;

    expect(curve.timeToPeak, isNull);
  });
}
