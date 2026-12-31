import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/controllers/schedule_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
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
    (:schedules, :intakes, :supplies, bloodTests: _, measurements: _) =
        await db.providers(preferences);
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
      state: const ScheduleState(
          scheduleId: 1, mealTiming: MealTiming.withMeal, draw: '10 units'),
    );

    expect(current().changes, isEmpty);
    expect(current().schedule.name, 'Other');
    expect(current().state.mealTiming, MealTiming.withMeal);
    expect(current().state.draw, '10 units');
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
