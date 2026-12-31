import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/controllers/notification_planner.dart';
import 'package:mona/controllers/schedule_manager.dart';
import 'package:mona/controllers/slots_builder.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';

import '../diary.dart';
import '../fixtures.dart';
import '../schedule_table.dart';

/// @agent claude-opus-5-6
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Database db;
  late PreferencesService preferences;
  late MedicationScheduleProvider schedules;
  late MedicationIntakeProvider intakes;
  late SupplyItemProvider supplies;
  late ScheduleStateProvider states;
  late ScheduleManager manager;

  final start = Date(year: 2026, month: 6, day: 1);
  final plan = aMedicationSchedule(
    id: 1,
    dose: mg('2'),
    startDate: start,
    scheduling: CycleSchedule(
      daysOn: 5,
      daysOff: 2,
      doses: [at(8), at(20, 0, '3')],
    ),
  );

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_timezone'),
            (_) async => {'identifier': 'Europe/Paris'});
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
    (
      :schedules,
      :intakes,
      :supplies,
      bloodTests: _,
      measurements: _,
      meals: _
    ) = await db.providers(preferences);
    states = ScheduleStateProvider(db: db);
    await states.fetchStates();
    manager = ScheduleManager(schedules, states);
  });

  MedicationIntakeManager intakeManager() =>
      MedicationIntakeManager(intakes, supplies, preferences, states.regimenOf);

  Regimen current() => states.regimenOf(schedules.getScheduleById(1)!);

  Future<T> on<T>(int day, Future<T> Function() body, {int hour = 12}) =>
      withClock(Clock.fixed(DateTime(2026, 6, day, hour)), body);

  test('a new amount keeps the old one for the past', () async {
    await manager.add(plan, const ScheduleState(scheduleId: 1));
    await on(
        10,
        () => manager.change(
              current(),
              schedule: plan.copyWith(dose: mg('4')),
            ));

    expect(current().changes.single.status, RegimenStatus.active);
    expect(current().dosesOn(start).map((due) => due.dose), [mg('2'), mg('3')]);
    expect(
      current()
          .dosesOn(Date(year: 2026, month: 6, day: 10))
          .map((due) => due.dose),
      [mg('4'), mg('3')],
    );
  });

  test('a new name or meal timing is not a change of the rule', () async {
    await manager.add(plan, const ScheduleState(scheduleId: 1));
    await manager.change(
      current(),
      schedule: plan.copyWith(name: 'Other'),
      state:
          const ScheduleState(scheduleId: 1, mealTiming: MealTiming.withMeal),
    );

    expect(current().changes, isEmpty);
    expect(current().schedule.name, 'Other');
    expect(current().state.mealTiming, MealTiming.withMeal);
  });

  test('pause, end, bring back and resume, each with its words', () async {
    await manager.add(plan, const ScheduleState(scheduleId: 1));
    await on(
        3,
        () => manager.change(current(),
            status: RegimenStatus.paused,
            reason: 'Travel',
            symptoms: 'Nausea'));
    await on(5, () => manager.change(current(), status: RegimenStatus.ended));
    await on(8, () => manager.change(current(), status: RegimenStatus.paused));
    await on(9, () => manager.change(current(), status: RegimenStatus.active));

    expect(current().status, RegimenStatus.active);
    expect(
      [
        for (var day = 1; day <= 12; day++)
          if (current()
              .dosesOn(Date(year: 2026, month: 6, day: day))
              .isNotEmpty)
            day,
      ],
      [1, 2, 9, 10, 11, 12],
    );
    final first = current().changes.first;
    expect((first.reason, first.symptoms), ('Travel', 'Nausea'));
  });

  test('a change while paused does not resume', () async {
    await manager.add(plan, const ScheduleState(scheduleId: 1));
    await on(3, () => manager.change(current(), status: RegimenStatus.paused));
    await on(
        4,
        () => manager.change(current(),
            schedule: plan.copyWith(dose: Decimal.one)));

    expect(current().status, RegimenStatus.paused);
    expect(current().statusSince, Date(year: 2026, month: 6, day: 3));
  });

  test('nothing is stored when one part fails', () async {
    await manager.add(plan, const ScheduleState(scheduleId: 1));
    await db.execute('CREATE TEMP TRIGGER full BEFORE UPDATE ON '
        "medication_schedules BEGIN SELECT RAISE(ABORT, 'disk full'); END");

    await expectLater(
      manager.change(current(), status: RegimenStatus.paused),
      throwsA(isA<DatabaseException>()),
    );

    expect(await db.query('nikki_schedule_changes'), isEmpty);
  });

  test('past doses are added with their own ids, amounts and no supply',
      () async {
    await manager.add(plan, const ScheduleState(scheduleId: 1));
    await supplies.add(MedicationSupplyItem(
      id: 5,
      name: 'Vial',
      totalDose: mg('100'),
      dosePerUnit: mg('10'),
      molecule: plan.molecule,
      administrationRoute: plan.administrationRoute,
      dosingBasis: DosingBasis.mass,
    ));

    await intakeManager().addPastDoses(
      current(),
      before: Date(year: 2026, month: 6, day: 9),
    );

    final taken = intakes.takenIntakes;
    expect(taken, hasLength(12));
    expect({for (final it in taken) it.id}, hasLength(12));
    expect({for (final it in taken) it.takenDose}, {mg('2'), mg('3')});
    expect(
      {for (final it in taken) it.scheduledDate!.day},
      {1, 2, 3, 4, 5, 8},
    );
    expect(taken.every((it) => it.medicationSupplyItemId == null), isTrue);
    expect((supplies.getItemById(5) as MedicationSupplyItem).usedDose,
        Decimal.zero);
  });

  group('one tap', () {
    test('logs the amount of the slot and takes it from the supply', () async {
      await manager.add(plan, const ScheduleState(scheduleId: 1));
      await supplies.add(MedicationSupplyItem(
        id: 5,
        name: 'Tablets',
        totalDose: mg('100'),
        dosePerUnit: mg('1'),
        molecule: plan.molecule,
        administrationRoute: plan.administrationRoute,
        dosingBasis: DosingBasis.mass,
      ));

      await intakeManager().quickTake(
        schedule: plan,
        dose: mg('3'),
        scheduledDate: start,
        scheduledTime: const TimeOfDay(hour: 20, minute: 0),
      );

      expect(intakes.takenIntakes.single.takenDose, mg('3'));
      expect(
          (supplies.getItemById(5) as MedicationSupplyItem).usedDose, mg('3'));
    });

    test('takes the form when the slot needs more than is left', () async {
      await manager.add(plan, const ScheduleState(scheduleId: 1));
      await supplies.add(MedicationSupplyItem(
        id: 5,
        name: 'Tablets',
        totalDose: mg('2'),
        dosePerUnit: mg('1'),
        molecule: plan.molecule,
        administrationRoute: plan.administrationRoute,
        dosingBasis: DosingBasis.mass,
      ));

      expect(intakeManager().canQuickTake(plan, dose: mg('2')), isTrue);
      expect(intakeManager().canQuickTake(plan, dose: mg('3')), isFalse);
    });

    test('checks off a reminder only injection without amount and supply',
        () async {
      final shot =
          plan.copyWith(administrationRoute: AdministrationRoute.injection);
      await manager.add(
          shot, const ScheduleState(scheduleId: 1, reminderOnly: true));
      await supplies.add(MedicationSupplyItem(
        id: 5,
        name: 'Vial',
        totalDose: mg('100'),
        dosePerUnit: mg('1'),
        molecule: plan.molecule,
        administrationRoute: AdministrationRoute.injection,
        dosingBasis: DosingBasis.mass,
      ));

      final result = await intakeManager().quickTake(
        schedule: shot,
        dose: current().dosesOn(start).first.dose,
        scheduledDate: start,
        scheduledTime: const TimeOfDay(hour: 8, minute: 0),
      );

      expect(result, isA<QuickTakeLogged>());
      expect(intakes.takenIntakes.single.takenDose, Decimal.zero);
      expect(intakes.takenIntakes.single.medicationSupplyItemId, isNull);
    });

    test('in a reminder logs the amount of its slot, by the rule of its day',
        () async {
      await manager.add(plan, const ScheduleState(scheduleId: 1));
      await on(
          2,
          () => manager.change(current(),
              schedule: plan.copyWith(
                  scheduling:
                      CycleSchedule(daysOn: 1, daysOff: 0, doses: [at(20)]))));
      final notes = _Notes();
      for (final (day, hour) in [(1, 20), (1, 8), (2, 20)]) {
        final note = ReminderNote(
          kind: ReminderNoteKind.taken,
          scheduleId: 1,
          scheduledTime: DateTime(2026, 6, day, hour),
          scheduledDate: Date(year: 2026, month: 6, day: day),
          slotTime: TimeOfDay(hour: hour, minute: 0),
          tappedAtUtc: DateTime.utc(2026, 6, 3, day, hour),
        );
        await notes.write(note.storageKey, note.toJson());
      }

      await drainReminderNotes(
        scheduleProvider: schedules,
        intakeManager: intakeManager(),
        store: notes,
      );

      expect(
        {
          for (final it in intakes.takenIntakes)
            (it.scheduledDate!.day, it.scheduledTime!.hour, '${it.takenDose}'),
        },
        {(1, 20, '3'), (1, 8, '2'), (2, 20, '2')},
      );
      expect(notes.entries, isEmpty);
    });
  });

  test('an import that changes the rule leaves the past alone', () async {
    await manager.add(plan, const ScheduleState(scheduleId: 1));
    MedicationSchedule incoming(String dose) => plan.copyWith(dose: mg(dose));
    Future<void> import(MedicationSchedule schedule) async {
      final merge = await Merge.prepare(db, 'mona', [
        IncomingRow(
          table: 'medication_schedules',
          key: '1',
          id: 1767225600001,
          values: {...schedule.toMap()}..remove('id'),
        ),
      ]);
      await merge.apply(merge.rows.toSet(), preferences);
      await states.fetchStates();
      await schedules.fetchSchedules();
    }

    await on(3, () => import(incoming('2')));
    await on(4, () => import(incoming('2').copyWith(name: 'Renamed')));
    await on(10, () => import(incoming('4')));

    final imported =
        schedules.schedules.singleWhere((it) => it.id == 1767225600001);
    final regimen = states.regimenOf(imported);
    expect(regimen.changes, hasLength(1));
    expect(regimen.dosesOn(start).first.dose, mg('2'));
    expect(regimen.dosesOn(Date(year: 2026, month: 6, day: 10)).first.dose,
        mg('4'));
  });

  group('what happened to a dose', () {
    const eight = TimeOfDay(hour: 8, minute: 0);
    const evening = TimeOfDay(hour: 20, minute: 0);
    Date june(int day) => Date(year: 2026, month: 6, day: day);

    MedicationSchedule scheduled(SchedulingStrategy scheduling, int from) =>
        aMedicationSchedule(
          id: 1,
          dose: mg('2'),
          startDate: june(from),
          scheduling: scheduling,
        );

    Future<void> change(SchedulingStrategy scheduling) => manager.change(
          current(),
          schedule: current().schedule.copyWith(scheduling: scheduling),
        );

    Future<void> take(int day, [TimeOfDay? time]) => intakeManager().quickTake(
          schedule: schedules.schedules.single,
          dose: mg('2'),
          scheduledDate: june(day),
          scheduledTime: time,
        );

    Future<void> skip(int day, TimeOfDay? time, [DoseState? state]) =>
        states.skip(SkippedDose(
          scheduleId: 1,
          date: june(day),
          time: time,
          state: state ?? DoseState.skipped,
        ));

    List<String> between(int from, int to) => [
          for (final it in DoseHistory(
            current(),
            intakes.getTakenIntakesDescForSchedule(1),
          ).between(june(from), june(to)))
            '${it.date.day} ${it.due.time?.hour ?? '-'} '
                '${it.isExtra ? 'extra ' : ''}${it.state.name}',
        ];

    List<String> reminders() => [
          for (final it
              in NotificationPlanner(intakes, schedules, states.regimenOf)
                  .planNotifications(maxScheduled: 10)
                  .take(1))
            '${it.scheduledDate?.day} ${it.scheduledTime?.hour}',
        ];

    const twice = DailySchedule(intakeTimes: [eight, evening]);
    const inTheEvening = DailySchedule(intakeTimes: [evening]);
    const inTheMorning = DailySchedule(intakeTimes: [eight]);

    test('the evening dose stays due when the taken morning dose is dropped',
        () async {
      await manager.add(
          scheduled(twice, 10), const ScheduleState(scheduleId: 1));
      await on(10, hour: 9, () async {
        await take(10, eight);
        await change(inTheEvening);
        expect(between(10, 10), ['10 8 taken', '10 20 open']);
        expect(reminders(), ['10 20']);
      });
    });

    test('the evening dose stays due when the skipped morning dose is dropped',
        () async {
      await manager.add(
          scheduled(twice, 10), const ScheduleState(scheduleId: 1));
      await on(10, hour: 9, () async {
        await skip(10, eight);
        await change(inTheEvening);
        expect(between(10, 10), ['10 8 skipped', '10 20 open']);
        expect(reminders(), ['10 20']);
      });
    });

    test('a dose of tomorrow taken early answers no other time of tomorrow',
        () async {
      await manager.add(
          scheduled(twice, 10), const ScheduleState(scheduleId: 1));
      await on(10, hour: 21, () async {
        await take(10, eight);
        await take(10, evening);
        await take(11, eight);
        await change(inTheEvening);
        expect(between(11, 11), contains('11 20 planned'));
        expect(reminders(), ['11 20']);
      });
    });

    test('a moved dose stays answered after another change', () async {
      await manager.add(
          scheduled(inTheMorning, 10), const ScheduleState(scheduleId: 1));
      await on(10, hour: 9, () async {
        await take(10, eight);
        await change(inTheEvening);
        expect(between(10, 10), ['10 20 taken']);
        await manager.change(
          current(),
          schedule: current().schedule.copyWith(dose: mg('3')),
        );
        expect(between(10, 10), ['10 20 taken']);
        expect(reminders(), ['11 20']);
      });
    });

    test('a skipped dose that moved stays skipped', () async {
      await manager.add(
          scheduled(inTheMorning, 10), const ScheduleState(scheduleId: 1));
      await on(10, hour: 9, () async {
        await skip(10, eight);
        await change(inTheEvening);
        expect(between(10, 10), ['10 20 skipped']);
      });
    });

    test('a skipped dose stays in the history when the schedule ends',
        () async {
      await manager.add(
          scheduled(twice, 9), const ScheduleState(scheduleId: 1));
      await on(10, hour: 9, () async {
        await skip(10, eight);
        await manager.change(current(), status: RegimenStatus.ended);
        expect(between(9, 10), ['9 8 missed', '9 20 missed', '10 8 skipped']);
      });
    });

    test('a weekly dose of today stays today when the schedule is paused',
        () async {
      await manager.add(scheduled(const WeeklySchedule(daysOfWeek: [1, 4]), 1),
          const ScheduleState(scheduleId: 1));
      await on(11, hour: 9, () async {
        await take(11);
        await manager.change(current(), status: RegimenStatus.paused);
        expect(between(8, 11), ['8 - missed', '11 - taken']);
      });
    });

    List<String> open() => [
          for (final it in SlotsBuilder(intakes, schedules, states.regimenOf)
              .intakeSlots())
            if (it.intake == null && it.skipped == null)
              '${it.date.day} ${it.time?.hour ?? '-'}',
        ];

    test('a dose taken the evening before is not reminded of again', () async {
      await manager.add(
          scheduled(inTheMorning, 10), const ScheduleState(scheduleId: 1));
      await on(10, hour: 21, () async {
        await take(11, eight);
        expect(reminders(), ['12 8']);
        expect(open(), isNot(contains('11 8')));
      });
    });

    test('a weekly dose taken today is not due again as a block', () async {
      await manager.add(scheduled(const WeeklySchedule(daysOfWeek: [3]), 1),
          const ScheduleState(scheduleId: 1));
      await on(10, hour: 9, () async {
        await take(10);
        await change(BlocksSchedule(blocks: [
          WeekdayBlock(daysOfWeek: [3], doses: [at(20)]),
        ]));
        expect(between(10, 10), ['10 20 taken']);
        expect(reminders(), ['17 20']);
      });
    });

    test('an extra dose does not move the next one', () async {
      await manager.add(
          scheduled(const DynamicIntervalSchedule(intervalDays: 7), 1),
          const ScheduleState(scheduleId: 1));
      await on(1, () => take(1));
      await on(5, () async {
        final extra = await intakeManager().takeMedication(
          takenDose: mg('2'),
          takenDateTime: clock.now().toUtc(),
          schedule: schedules.schedules.single,
        );
        await states.setExtraDose(extra.id, counts: false);
        expect(between(6, 8), ['8 - planned']);
      });
    });

    test('an extra dose does not stand in the way of one tap', () async {
      await manager.add(
          scheduled(twice, 10), const ScheduleState(scheduleId: 1));
      await on(10, hour: 9, () async {
        final extra = await intakeManager().takeMedication(
          takenDose: mg('2'),
          takenDateTime: clock.now().toUtc(),
          schedule: schedules.schedules.single,
        );
        Future<QuickTakeResult> tap() => intakeManager().quickTake(
              schedule: schedules.schedules.single,
              scheduledDate: june(10),
              scheduledTime: eight,
            );
        expect(await tap(), isA<QuickTakeAmbiguous>());
        await states.setExtraDose(extra.id, counts: false);
        expect(await tap(), isA<QuickTakeLogged>());
      });
    });

    test('an ended schedule counted from the last dose leaves Home', () async {
      await manager.add(
          scheduled(const DynamicIntervalSchedule(intervalDays: 7), 1),
          ScheduleState(scheduleId: 1, endDate: june(5)));
      await on(7, () async => expect(open(), ['1 -']));
      await on(8, () async {
        expect(open(), isEmpty);
        expect(between(1, 8), ['1 - missed']);
      });
    });

    test('an answered dose of a schedule that is now as needed stays planned',
        () async {
      await manager.add(
          scheduled(twice, 9), const ScheduleState(scheduleId: 1));
      await on(9, () => take(9, eight));
      await on(10, () async {
        await change(const AsNeededSchedule());
        final doses = DoseHistory(
          current(),
          intakes.getTakenIntakesDescForSchedule(1),
        ).between(june(9), june(10));
        expect(doses.map((it) => it.isPlannedDose), [true, true]);
      });
    });

    for (final weeks in [30, 200]) {
      test('a break of $weeks weeks has an end', () async {
        await manager.add(
            scheduled(
              WashoutSchedule(
                weeksOn: 1,
                weeksOff: weeks,
                scheduling: inTheMorning,
              ),
              1,
            ),
            const ScheduleState(scheduleId: 1));
        await on(8, () async {
          final next = june(1).add(Duration(days: (weeks + 1) * 7));
          expect(current().nextDateFrom(Date.today()), next);
          expect(
            [
              for (final it
                  in NotificationPlanner(intakes, schedules, states.regimenOf)
                      .planNotifications(maxScheduled: 2))
                (it.scheduledDate, it.startsPhase?.kind),
            ],
            [(next, PhaseKind.weeksOn), (next, null)],
          );
        });
      });
    }
  });

  test('the draw of a missed dose stays after a change', () async {
    await manager.add(
        plan, const ScheduleState(scheduleId: 1, draw: '50 units'));
    await on(
        9,
        () => manager.change(current(),
            state: current().state.copyWith(draw: () => '20 units')));
    expect(current().dosesOn(start).first.draw, '50 units');
    expect(current().doseOn(start).draw, '50 units');
    expect(current().dosesOn(Date(year: 2026, month: 6, day: 9)).first.draw,
        '20 units');
  });

  test('reminder only looks forward', () async {
    await manager.add(plan, const ScheduleState(scheduleId: 1));
    await on(
        9,
        () => manager.change(current(),
            state: current().state.copyWith(reminderOnly: true)));
    expect(current().dosesOn(start).first.dose, mg('2'));
    expect(current().doseOn(start).dose, mg('2'));
    expect(current().dosesOn(Date(year: 2026, month: 6, day: 9)).first.dose,
        Decimal.zero);
  });

  test('resume wins when the calendar went back a day', () async {
    await manager.add(plan, const ScheduleState(scheduleId: 1));
    await on(11, () => manager.change(current(), status: RegimenStatus.paused));
    await db.update('nikki_schedule_changes',
        {'dateTime': DateTime.utc(2026, 6, 10, 8).toIso8601String()});
    await states.fetchStates();
    await on(10, () => manager.change(current(), status: RegimenStatus.active));
    expect(current().status, RegimenStatus.active);
  });
}

/// @agent claude-opus-5-6
class _Notes implements ReminderNoteStore {
  final Map<String, String> entries = {};

  @override
  Future<void> write(String key, String value) async => entries[key] = value;

  @override
  Future<Map<String, String>> readAll() async => Map.of(entries);

  @override
  Future<void> remove(String key) async => entries.remove(key);
}
