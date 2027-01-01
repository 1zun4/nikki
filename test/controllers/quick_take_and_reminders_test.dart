import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/controllers/notification_planner.dart';
import 'package:mona/controllers/notification_scheduler.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/locale_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/home_widget_service.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:mona/services/repository.dart';
import 'package:mona/util/ids.dart';
import 'package:rational/rational.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../diary.dart';
import '../fixtures.dart';
import '../reminders.dart';
import '../services/notification_service_test.dart';

/// @agent gemini-4-neon
class _MemoryNoteStore implements ReminderNoteStore {
  final Map<String, String> entries = {};

  @override
  Future<void> write(String key, String value) async => entries[key] = value;

  @override
  Future<Map<String, String>> readAll() async => Map.of(entries);

  @override
  Future<void> remove(String key) async => entries.remove(key);
}

/// @agent claude-opus-5-6
Future<ReminderDrainResult> _drainFor(
  int person,
  Database db,
  PreferencesService preferences,
  ReminderNoteStore store, {
  ScheduleStateProvider? states,
}) async {
  selectedPerson = person;
  final diary = await db.providers(preferences.of(person));
  selectedPerson = yourself;
  return drainReminderNotes(
    scheduleProvider: diary.schedules,
    intakeManager: MedicationIntakeManager(
      diary.intakes,
      diary.supplies,
      preferences.of(person),
    ),
    scheduleStateProvider: states,
    store: store,
  );
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Etc/UTC'));

  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  late Database db;
  late PreferencesService preferences;
  late MedicationScheduleProvider scheduleProvider;
  late MedicationIntakeProvider intakeProvider;
  late SupplyItemProvider supplyProvider;
  late ScheduleStateProvider stateProvider;
  late MedicationIntakeManager manager;

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (call) async => call.method == 'getLocalTimezone' ? 'Etc/UTC' : null,
    );
    SharedPreferences.setMockInitialValues({});
    selectedPerson = yourself;
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();

    scheduleProvider = MedicationScheduleProvider(
      preferences: preferences,
      repository: Repository<MedicationSchedule>(
        db: db,
        tableName: 'medication_schedules',
        toMap: (s) => s.toMap(),
        fromMap: (m) =>
            MedicationScheduleMapper.fromMap(Map<String, dynamic>.from(m)),
      ),
    );
    intakeProvider = MedicationIntakeProvider(
      repository: Repository<MedicationIntake>(
        db: db,
        tableName: 'medication_intakes',
        toMap: (i) => i.toMap(),
        fromMap: (m) =>
            MedicationIntakeMapper.fromMap(Map<String, dynamic>.from(m)),
      ),
    );
    supplyProvider = SupplyItemProvider(
      repository: Repository<SupplyItem>(
        db: db,
        tableName: 'supply_items',
        toMap: (i) => i.toMap(),
        fromMap: (m) => SupplyItemMapper.fromMap(Map<String, dynamic>.from(m)),
      ),
    );
    stateProvider = ScheduleStateProvider(db: db);

    while (scheduleProvider.isLoading ||
        intakeProvider.isLoading ||
        supplyProvider.isLoading ||
        stateProvider.isLoading) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }

    manager = MedicationIntakeManager(
      intakeProvider,
      supplyProvider,
      preferences,
    );
  });

  group('quickTake and undo', () {
    test(
        'logs oral dose, draws from supply, and undo works once and respects edits and overdraw',
        () async {
      final d3 = const Molecule(name: 'vitamin d3', massUnit: 'mg');
      final supply = MedicationSupplyItem(
        id: 100,
        name: 'D3 Bottle',
        totalDose: Decimal.parse('10'),
        dosePerUnit: Decimal.parse('2'),
        molecule: d3,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
      );
      await supplyProvider.add(supply);

      final schedule = MedicationSchedule(
        id: 10,
        name: 'Vitamin D3',
        dose: Decimal.parse('2'),
        molecule: d3,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      await scheduleProvider.add(schedule);

      final result = await manager.quickTake(
        schedule: schedule,
        scheduledDate: Date(year: 2026, month: 6, day: 1),
        scheduledTime: const TimeOfDay(hour: 8, minute: 0),
        takenDateTime: DateTime.utc(2026, 6, 1, 8, 5),
      );

      expect(result, isA<QuickTakeLogged>());
      final logged = (result as QuickTakeLogged).intake;
      expect(
        (supplyProvider.getItemById(100) as MedicationSupplyItem).remainingDose,
        Decimal.parse('8'),
      );

      expect(await manager.undoQuickTake(logged), isTrue);
      expect(await manager.undoQuickTake(logged), isFalse);
      expect(intakeProvider.takenIntakes, isEmpty);
      expect(
        (supplyProvider.getItemById(100) as MedicationSupplyItem).remainingDose,
        Decimal.parse('10'),
      );

      final second = (await manager.quickTake(
        schedule: schedule,
        scheduledDate: Date(year: 2026, month: 6, day: 1),
        scheduledTime: const TimeOfDay(hour: 8, minute: 0),
        takenDateTime: DateTime.utc(2026, 6, 1, 8, 6),
      ) as QuickTakeLogged)
          .intake;
      await intakeProvider.updateIntake(second.copyWith(notes: 'Edited'));
      expect(await manager.undoQuickTake(second), isFalse);
      expect(intakeProvider.takenIntakes, hasLength(1));

      await manager.deleteIntake(intakeProvider.takenIntakes.single);

      final firstDraw = (await manager.quickTake(
        schedule: schedule,
        scheduledDate: Date(year: 2026, month: 6, day: 2),
        scheduledTime: const TimeOfDay(hour: 8, minute: 0),
        takenDateTime: DateTime.utc(2026, 6, 2, 8, 0),
      ) as QuickTakeLogged)
          .intake;
      await manager.takeMedication(
        takenDose: Decimal.parse('10'),
        takenDateTime: DateTime.utc(2026, 6, 2, 9, 0),
        medicationItem: supplyProvider.getItemById(100) as MedicationSupplyItem,
        schedule: schedule,
      );
      expect(
        (supplyProvider.getItemById(100) as MedicationSupplyItem).remainingDose,
        Decimal.zero,
      );

      expect(await manager.undoQuickTake(firstDraw), isTrue);
      expect(
        (supplyProvider.getItemById(100) as MedicationSupplyItem).remainingDose,
        Decimal.zero,
      );
    });

    test('double tap does not log twice', () async {
      final d3 = const Molecule(name: 'vitamin d3', massUnit: 'mg');
      final schedule = MedicationSchedule(
        id: 11,
        name: 'Vitamin D3',
        dose: Decimal.parse('0.05'),
        molecule: d3,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      await scheduleProvider.add(schedule);

      final date = Date(year: 2026, month: 6, day: 1);
      const time = TimeOfDay(hour: 8, minute: 0);

      final results = await Future.wait([
        manager.quickTake(
          schedule: schedule,
          scheduledDate: date,
          scheduledTime: time,
          takenDateTime: DateTime.utc(2026, 6, 1, 8, 1),
        ),
        manager.quickTake(
          schedule: schedule,
          scheduledDate: date,
          scheduledTime: time,
          takenDateTime: DateTime.utc(2026, 6, 1, 8, 1),
        ),
      ]);

      expect(results.whereType<QuickTakeLogged>(), hasLength(1));
      expect(results.whereType<QuickTakeAlreadyLogged>(), hasLength(1));
      expect(intakeProvider.takenIntakes, hasLength(1));
    });

    test(
        'requires form for injection, patch, insufficient supply, insufficient consumables, or two unused matching supplies',
        () async {
      final injection = aMedicationSchedule(
        id: 20,
        administrationRoute: AdministrationRoute.injection,
      );
      final patch = aMedicationSchedule(
        id: 21,
        administrationRoute: AdministrationRoute.patch,
      );
      final oral = aMedicationSchedule(
        id: 22,
        dose: Decimal.parse('10'),
        administrationRoute: AdministrationRoute.oral,
      );
      await supplyProvider.add(MedicationSupplyItem(
        id: 200,
        name: 'Nearly Empty',
        totalDose: Decimal.parse('10'),
        usedDose: Decimal.parse('6'),
        dosePerUnit: Decimal.parse('2'),
        molecule: oral.molecule,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: oral.dosingBasis,
      ));

      expect(manager.canQuickTake(injection), isFalse);
      expect(manager.canQuickTake(patch), isFalse);
      expect(manager.canQuickTake(oral), isFalse);

      final d3 = const Molecule(name: 'vitamin d3', massUnit: 'mg');
      final twoSupplySchedule = MedicationSchedule(
        id: 23,
        name: 'D3',
        dose: Decimal.parse('0.05'),
        molecule: d3,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      await scheduleProvider.add(twoSupplySchedule);
      await supplyProvider.add(MedicationSupplyItem(
        id: 201,
        name: 'Bottle A',
        totalDose: Decimal.parse('5'),
        dosePerUnit: Decimal.parse('0.05'),
        molecule: d3,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
      ));
      await supplyProvider.add(MedicationSupplyItem(
        id: 202,
        name: 'Bottle B',
        totalDose: Decimal.parse('5'),
        dosePerUnit: Decimal.parse('0.05'),
        molecule: d3,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
      ));
      expect(manager.canQuickTake(twoSupplySchedule), isFalse);

      final b12 = const Molecule(name: 'vitamin b12', massUnit: 'mg');
      final consumableSchedule = MedicationSchedule(
        id: 24,
        name: 'B12',
        dose: Decimal.parse('0.5'),
        molecule: b12,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      await scheduleProvider.add(consumableSchedule);
      final swab = OtherSupplyItem(
        id: 203,
        name: 'Swabs',
        amount: 1,
        otherSupplyType: OtherSupplyType.wipe,
      );
      await supplyProvider.add(swab);
      await intakeProvider.add(MedicationIntake(
        id: 204,
        takenDose: Decimal.parse('0.5'),
        takenDateTime: DateTime.utc(2026, 5, 31, 8, 0),
        takenTimeZone: 'Etc/UTC',
        scheduleId: 24,
        molecule: b12,
        administrationRoute: AdministrationRoute.oral,
        consumableSupplyItemIds: const [203, 203],
        dosingBasis: DosingBasis.mass,
      ));
      expect(manager.canQuickTake(consumableSchedule), isFalse);
    });

    test(
        'flags unslotted same-day daily intake as ambiguous and treats on-or-after intake as logged for non-daily schedules',
        () async {
      final d3 = const Molecule(name: 'vitamin d3', massUnit: 'mg');
      final daily = MedicationSchedule(
        id: 25,
        name: 'Daily D3',
        dose: Decimal.parse('0.05'),
        molecule: d3,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      await scheduleProvider.add(daily);
      await manager.takeMedication(
        takenDose: Decimal.parse('0.05'),
        takenDateTime: DateTime.utc(2026, 6, 1, 9, 10),
        schedule: daily,
      );

      final ambiguous = await manager.quickTake(
        schedule: daily,
        scheduledDate: Date(year: 2026, month: 6, day: 1),
        scheduledTime: const TimeOfDay(hour: 8, minute: 0),
        takenDateTime: DateTime.utc(2026, 6, 1, 9, 15),
      );
      expect(ambiguous, isA<QuickTakeAmbiguous>());
      expect(intakeProvider.takenIntakes, hasLength(1));

      final weekly = MedicationSchedule(
        id: 26,
        name: 'Weekly D3',
        startDate: Date(year: 2026, month: 5, day: 31),
        dose: Decimal.parse('0.5'),
        molecule: d3,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling: WeeklySchedule(
          daysOfWeek: const [DateTime.sunday],
          notificationTimes: const [TimeOfDay(hour: 9, minute: 0)],
        ),
      );
      await scheduleProvider.add(weekly);
      await manager.takeMedication(
        takenDose: Decimal.parse('0.5'),
        takenDateTime: DateTime.utc(2026, 6, 1, 10, 0),
        schedule: weekly,
      );
      expect(
        manager.isSlotLogged(weekly, Date(year: 2026, month: 5, day: 31), null),
        isTrue,
      );
      final weeklyResult = await manager.quickTake(
        schedule: weekly,
        scheduledDate: Date(year: 2026, month: 5, day: 31),
        takenDateTime: DateTime.utc(2026, 6, 1, 11, 0),
      );
      expect(weeklyResult, isA<QuickTakeAlreadyLogged>());
    });
  });

  group('DST, background notes, cross-person drain and diff scheduler', () {
    test('Date.toDateTimeAt adds calendar days across Europe/Paris DST changes',
        () {
      final springDate = Date(year: 2026, month: 3, day: 28);
      final springDt =
          springDate.toDateTimeAt(const TimeOfDay(hour: 3, minute: 30));
      expect(springDt.year, 2026);
      expect(springDt.month, 3);
      expect(springDt.day, 29);
      expect(springDt.hour, 3);
      expect(springDt.minute, 30);
      expect(springDt.toDate, springDate);

      final fallDate = Date(year: 2026, month: 10, day: 24);
      final fallDt =
          fallDate.toDateTimeAt(const TimeOfDay(hour: 3, minute: 30));
      expect(fallDt.year, 2026);
      expect(fallDt.month, 10);
      expect(fallDt.day, 25);
      expect(fallDt.hour, 3);
      expect(fallDt.minute, 30);
      expect(fallDt.toDate, fallDate);
    });

    test('reading notes keeps what is saved at the same moment', () async {
      SharedPreferences.resetStatic();
      final slow = _SlowStore();
      final previous = SharedPreferencesStorePlatform.instance;
      SharedPreferencesStorePlatform.instance = slow;
      addTearDown(() {
        SharedPreferencesStorePlatform.instance = previous;
        SharedPreferences.resetStatic();
      });
      final prefs = await SharedPreferences.getInstance();
      slow.gate = Completer();

      final reading = const SharedPreferencesNoteStore().readAll();
      await pumpEventQueue();
      await prefs.setString('daily_backup_folder_name', 'Nikki');
      slow.gate!.complete();
      await reading;

      expect(prefs.getString('daily_backup_folder_name'), 'Nikki');
    });

    test('SharedPreferencesNoteStore writes, reloads and removes notes',
        () async {
      final otherEngine = await SharedPreferences.getInstance();
      SharedPreferences.resetStatic();
      const store = SharedPreferencesNoteStore();
      final note = ReminderNote(
        kind: ReminderNoteKind.taken,
        scheduleId: 30,
        scheduledTime: DateTime(2026, 6, 1, 8, 0),
        scheduledDate: Date(year: 2026, month: 6, day: 1),
        slotTime: const TimeOfDay(hour: 8, minute: 0),
        tappedAtUtc: DateTime.utc(2026, 6, 1, 8, 12),
      );
      await store.write(note.storageKey, note.toJson());
      final all = await store.readAll();
      expect(all.keys, contains(note.storageKey));
      final parsed = ReminderNote.fromJson(all[note.storageKey])!;
      expect(parsed.scheduledDate, Date(year: 2026, month: 6, day: 1));
      await otherEngine.setString('${reminderNotePrefix}other_engine', 'note');
      expect((await store.readAll()).values, contains('note'));
      await store.remove('${reminderNotePrefix}other_engine');
      expect(parsed.slotTime, const TimeOfDay(hour: 8, minute: 0));
      await store.remove(note.storageKey);
      expect(await store.readAll(), isEmpty);
    });

    test(
        'background tap stores note with explicit slot, drains on open, and retains needsForm note until form closes',
        () async {
      final store = _MemoryNoteStore();
      final cancelled = <int>[];
      final d3 = const Molecule(name: 'vitamin d3', massUnit: 'mg');
      final schedule = MedicationSchedule(
        id: 30,
        name: 'Vitamin D3',
        dose: Decimal.parse('0.05'),
        molecule: d3,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      final injection = MedicationSchedule(
        id: 32,
        name: 'Estradiol Injection',
        dose: Decimal.parse('4'),
        molecule: KnownMolecules.estradiol,
        administrationRoute: AdministrationRoute.injection,
        dosingBasis: DosingBasis.mass,
        scheduling: IntervalDaysSchedule(
          intervalDays: 7,
          notificationTimes: const [TimeOfDay(hour: 9, minute: 0)],
        ),
      );
      await scheduleProvider.add(schedule);
      await scheduleProvider.add(injection);

      final tapTime = DateTime.utc(2026, 6, 1, 8, 12);
      await withClock(Clock.fixed(tapTime), () async {
        expect(
          await recordReminderAction(
            NotificationResponse(
              notificationResponseType:
                  NotificationResponseType.selectedNotificationAction,
              actionId: justTakenActionId,
              id: 777,
              payload: jsonEncode({
                'scheduleId': 30,
                'scheduledTime': DateTime(2026, 6, 1, 8, 0).toIso8601String(),
                'scheduledDate': '2026-06-01',
                'slotTime': '8:0',
              }),
            ),
            store: store,
            cancelNotification: (id) async => cancelled.add(id),
          ),
          isTrue,
        );
        expect(
          await recordReminderAction(
            NotificationResponse(
              notificationResponseType:
                  NotificationResponseType.selectedNotificationAction,
              actionId: justTakenActionId,
              id: 778,
              payload: jsonEncode({
                'scheduleId': 32,
                'scheduledTime': DateTime(2026, 6, 1, 9, 0).toIso8601String(),
                'scheduledDate': '2026-06-01',
              }),
            ),
            store: store,
            cancelNotification: (id) async => cancelled.add(id),
          ),
          isTrue,
        );
      });

      expect(cancelled, [777, 778]);
      expect(store.entries, hasLength(2));

      final drained = await drainReminderNotes(
        scheduleProvider: scheduleProvider,
        intakeManager: manager,
        store: store,
      );

      expect(drained.loggedCount, 1);
      expect(drained.needsForm, hasLength(1));
      expect(drained.needsForm.single.schedule.id, 32);
      expect(store.entries.keys, [drained.needsForm.single.noteKey]);
      expect(intakeProvider.takenIntakes, hasLength(1));
      expect(intakeProvider.takenIntakes.single.takenDateTime, tapTime);
    });

    test('keeps the note when its dose cannot be stored', () async {
      final store = _MemoryNoteStore();
      final schedule = aMedicationSchedule(
        id: 36,
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      await scheduleProvider.add(schedule);
      final note = ReminderNote(
        kind: ReminderNoteKind.taken,
        scheduleId: 36,
        scheduledTime: DateTime(2026, 6, 1, 8, 0),
        tappedAtUtc: DateTime.utc(2026, 6, 1, 8, 5),
      );
      await store.write(note.storageKey, note.toJson());
      await db.execute('CREATE TEMP TRIGGER full BEFORE INSERT ON '
          "medication_intakes BEGIN SELECT RAISE(ABORT, 'disk full'); END");

      Future<ReminderDrainResult> drain() => drainReminderNotes(
            scheduleProvider: scheduleProvider,
            intakeManager: manager,
            store: store,
          );
      await expectLater(drain(), throwsA(isA<DatabaseException>()));
      expect(store.entries, hasLength(1));

      await db.execute('DROP TRIGGER full');
      expect((await drain()).loggedCount, 1);
      expect(store.entries, isEmpty);
    });

    test('takes notes in once, after the last reload has finished', () async {
      final notes = ReminderNotesState();
      var drained = 0;
      notes.registerReloadHandler(() async => drained++);

      notes.hold();
      notes.hold();
      await notes.release();
      expect(notes.isHeld, isTrue);
      expect(drained, 0);
      await notes.release();
      expect(notes.isHeld, isFalse);
      expect(drained, 1);
    });

    test('a skip in a reminder leaves a dose entered without a slot', () async {
      final store = _MemoryNoteStore();
      final states = ScheduleStateProvider(db: db);
      final daily = aMedicationSchedule(
        id: 43,
        startDate: Date(year: 2026, month: 6, day: 1),
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      await scheduleProvider.add(daily);
      await withClock(Clock.fixed(DateTime(2026, 6, 1, 9)), () async {
        await manager.takeMedication(
          takenDose: daily.dose,
          takenDateTime: DateTime(2026, 6, 1, 7).toUtc(),
          schedule: daily,
        );
        final note = ReminderNote(
          kind: ReminderNoteKind.skipped,
          scheduleId: 43,
          scheduledTime: DateTime(2026, 6, 1, 8),
          tappedAtUtc: DateTime(2026, 6, 1, 8, 5).toUtc(),
        );
        await store.write(note.storageKey, note.toJson());
        await drainReminderNotes(
          scheduleProvider: scheduleProvider,
          intakeManager: manager,
          scheduleStateProvider: states,
          store: store,
        );
      });
      expect(await db.query('nikki_skipped_doses'), isEmpty);
      expect(store.entries, isEmpty);
    });

    test('a skip in a reminder never replaces an answer', () async {
      await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
      final states = ScheduleStateProvider(db: db);
      final daily = MedicationSchedule(
        id: 41,
        name: 'Daily D3',
        dose: Decimal.parse('0.05'),
        startDate: Date(year: 2026, month: 6, day: 1),
        molecule: const Molecule(name: 'vitamin d3', massUnit: 'mg'),
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      await scheduleProvider.add(daily);
      await setOwner(db, 'medication_schedules', 41, person: 7);
      Date june(int day) => Date(year: 2026, month: 6, day: day);
      const time = TimeOfDay(hour: 8, minute: 0);
      await manager.takeMedication(
        takenDose: Decimal.parse('0.05'),
        takenDateTime: DateTime.utc(2026, 6, 1, 6, 5),
        scheduledDate: june(1),
        scheduledTime: time,
        schedule: daily,
      );
      await states.skip(SkippedDose(
          scheduleId: 41, date: june(2), time: time, reason: 'Fasting'));

      final store = _MemoryNoteStore();
      for (final day in [1, 2, 3, 3]) {
        await recordReminderAction(
          NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotificationAction,
            actionId: skipActionId,
            payload: NotificationService().encodePayload(
              scheduleId: 41,
              scheduledTime: DateTime(2026, 6, day, 8),
              scheduledDate: june(day),
              slotTime: time,
              skipLabel: 'Skip',
            ),
          ),
          store: store,
        );
      }
      final untouched = await drainReminderNotes(
        scheduleProvider: scheduleProvider,
        intakeManager: manager,
        store: store,
      );
      expect(untouched.loggedCount, 0);
      expect(store.entries, hasLength(4));
      final drained =
          await _drainFor(7, db, preferences, store, states: states);

      expect(drained.loggedCount, 0);
      expect(store.entries, isEmpty);
      expect(
        [
          for (final it in states.regimenOf(daily).skippedDoses)
            (it.date, it.reason),
        ],
        [(june(2), 'Fasting'), (june(3), null)],
      );
    });

    test('one button answers every dose of its reminder', () async {
      for (final (action, kind) in [
        (justTakenActionId, ReminderNoteKind.taken),
        (skipActionId, ReminderNoteKind.skipped),
      ]) {
        final store = _MemoryNoteStore();
        final date = Date(year: 2026, month: 6, day: 1);
        await recordReminderAction(
          NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotificationAction,
            actionId: action,
            payload: NotificationService().encodePayload(
              scheduleId: 1,
              scheduledTime: DateTime(2026, 6, 1, 8),
              scheduledDate: date,
              together: [
                (
                  scheduleId: 2,
                  date: date,
                  time: const TimeOfDay(hour: 8, minute: 0),
                ),
                (scheduleId: 3, date: date, time: null),
              ],
            ),
          ),
          store: store,
        );
        final notes = [
          for (final raw in store.entries.values) ReminderNote.fromJson(raw)!,
        ];
        expect(notes.map((it) => it.scheduleId), [1, 2, 3]);
        expect(notes.map((it) => it.kind).toSet(), {kind});
        expect(notes.map((it) => it.scheduledDate).toSet(), {date});
        expect(notes.map((it) => it.slotTime?.hour), [null, 8, null]);
      }
    });

    test('drains another person reminder note under that person owner id',
        () async {
      await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
      final savedPerson = selectedPerson;
      addTearDown(() => selectedPerson = savedPerson);

      selectedPerson = 7;
      final d3 = const Molecule(name: 'vitamin d3', massUnit: 'mg');
      final samSchedule = MedicationSchedule(
        id: 35,
        name: 'Sam D3',
        dose: Decimal.parse('0.05'),
        molecule: d3,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      await db.scheduleRepository.insert(samSchedule);

      selectedPerson = yourself;
      await scheduleProvider.fetchSchedules();
      await intakeProvider.fetchIntakes();
      final yours = MedicationSupplyItem(
        id: 350,
        name: 'Yours',
        totalDose: Decimal.one,
        dosePerUnit: Decimal.parse('0.05'),
        molecule: d3,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
      );
      await supplyProvider.add(yours);
      await db.insert('nikki_owners', {
        'id': 351,
        'tableName': 'supply_items',
        'rowId': 350,
        'person': yourself,
      });

      final store = _MemoryNoteStore();
      final note = ReminderNote(
        kind: ReminderNoteKind.taken,
        scheduleId: 35,
        scheduledTime: DateTime(2026, 6, 1, 8, 0),
        scheduledDate: Date(year: 2026, month: 6, day: 1),
        slotTime: const TimeOfDay(hour: 8, minute: 0),
        tappedAtUtc: DateTime.utc(2026, 6, 1, 8, 5),
      );
      await store.write(note.storageKey, note.toJson());

      final drained = await _drainFor(7, db, preferences, store);

      expect(drained.loggedCount, 1);
      expect(store.entries, isEmpty);
      expect(intakeProvider.takenIntakes, isEmpty);

      await intakeProvider.fetchIntakes();
      expect(intakeProvider.takenIntakes, isEmpty);
      selectedPerson = 7;
      final [logged] = await db.intakeRepository.getAll();
      expect(logged.scheduleId, 35);
      expect(logged.medicationSupplyItemId, isNull);
    });

    for (final (stage, dose, isLogged, used) in [
      (VialStage.reserve, '0.05', false, '0'),
      (VialStage.inUse, '0.05', true, '0.05'),
      (VialStage.discarded, '0.05', true, '0'),
      (VialStage.inUse, '0.075', false, '0'),
    ]) {
      test('a reminder of another person: $dose from a spray ${stage.name}',
          () async {
        await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
        addTearDown(() => selectedPerson = yourself);
        selectedPerson = 7;
        const molecule = Molecule(name: 'vitamin d3', massUnit: 'mg');
        await db.scheduleRepository.insert(MedicationSchedule(
          id: 36,
          name: 'Sam D3',
          dose: Decimal.parse(dose),
          molecule: molecule,
          administrationRoute: AdministrationRoute.intranasal,
          dosingBasis: DosingBasis.mass,
          scheduling:
              DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
        ));
        selectedPerson = yourself;
        await scheduleProvider.fetchSchedules();
        expect(
          await supplyProvider.changeVials((store) => store.addVials(Vial(
                id: 0,
                stage: stage,
                name: 'Spray',
                molecule: molecule,
                administrationRoute: AdministrationRoute.intranasal,
                amount: Decimal.parse('0.5'),
                startStrength: Rational.parse('0.05'),
              ))),
          isNull,
        );
        final store = _MemoryNoteStore();
        final note = ReminderNote(
          kind: ReminderNoteKind.taken,
          scheduleId: 36,
          scheduledTime: DateTime(2026, 6, 1, 8),
          scheduledDate: Date(year: 2026, month: 6, day: 1),
          slotTime: const TimeOfDay(hour: 8, minute: 0),
          tappedAtUtc: DateTime.utc(2026, 6, 1, 8, 5),
        );
        await store.write(note.storageKey, note.toJson());

        await _drainFor(7, db, preferences, store);
        await supplyProvider.fetchItems();

        expect(store.entries, hasLength(isLogged ? 0 : 1));
        expect(supplyProvider.medicationItems.single.usedDose,
            Decimal.parse(used));
      });
    }

    test(
        'NotificationScheduler caps at 200, puts Just taken only on quick-take routes, diffs subsequent runs, and keeps Just taken on past reminders',
        () async {
      final fakePlugin = FakeFlutterLocalNotificationsPlugin();
      final origCreate = NotificationService.createPlugin;
      final origSupported = NotificationService.isPlatformSupported;
      NotificationService.createPlugin = () => fakePlugin;
      NotificationService.isPlatformSupported = () => true;
      addTearDown(() {
        NotificationService.createPlugin = origCreate;
        NotificationService.isPlatformSupported = origSupported;
      });

      await preferences.setNotificationsEnabled(true);
      final oral = MedicationSchedule(
        id: 40,
        name: 'Vitamin D3',
        dose: Decimal.parse('0.05'),
        molecule: const Molecule(name: 'vitamin d3', massUnit: 'mg'),
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        startDate: Date(year: 2026, month: 6, day: 1),
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 9, minute: 0)]),
      );
      final injection = MedicationSchedule(
        id: 41,
        name: 'Estradiol',
        dose: Decimal.parse('4'),
        molecule: KnownMolecules.estradiol,
        administrationRoute: AdministrationRoute.injection,
        dosingBasis: DosingBasis.mass,
        startDate: Date(year: 2026, month: 6, day: 1),
        scheduling: IntervalDaysSchedule(
          intervalDays: 7,
          notificationTimes: const [TimeOfDay(hour: 10, minute: 0)],
        ),
      );
      await scheduleProvider.add(oral);
      await scheduleProvider.add(injection);
      await stateProvider.setMealTiming(40, MealTiming.withMeal);

      final scheduler = schedulerFor(
        NotificationPlanner(intakeProvider, scheduleProvider),
        preferences,
        scheduleStateProvider: stateProvider,
      );

      await withClock(Clock.fixed(DateTime(2026, 6, 1, 7, 0)), () async {
        await scheduler.regenerateAll('en');

        expect(fakePlugin.scheduled.length, 200);
        final oralNotif = fakePlugin.scheduled
            .firstWhere((n) => (n['title'] as String).contains('Vitamin D3'));
        final injNotif = fakePlugin.scheduled
            .firstWhere((n) => (n['title'] as String).contains('Estradiol'));

        expect(oralNotif['body'], contains('With a meal'));
        final oralDetails =
            oralNotif['notificationDetails'] as NotificationDetails;
        final injDetails =
            injNotif['notificationDetails'] as NotificationDetails;
        expect(
          oralDetails.android?.actions?.map((it) => it.id),
          [justTakenActionId, skipActionId],
        );
        expect(
          injDetails.android?.actions?.map((it) => it.id),
          [skipActionId],
        );

        final callsAfterFirst = fakePlugin.zonedScheduleCalls;
        final cancelsAfterFirst = fakePlugin.cancelCalls;

        await scheduler.regenerateAll('en');
        expect(fakePlugin.zonedScheduleCalls, callsAfterFirst);
        expect(fakePlugin.cancelCalls, cancelsAfterFirst);
      });

      await withClock(Clock.fixed(DateTime(2026, 6, 1, 9, 30)), () async {
        await NotificationService(plugin: fakePlugin)
            .triggerPastPendingNotifications();
        expect(fakePlugin.shown, isNotEmpty);
        final shownDetails = fakePlugin.shown.first['notificationDetails']
            as NotificationDetails;
        expect(
          shownDetails.android?.actions?.map((it) => it.id),
          [justTakenActionId, skipActionId],
        );
      });
    });

    test(
        'concurrent regenerateAll calls serialize and coalesce to latest locale',
        () async {
      final fakePlugin = FakeFlutterLocalNotificationsPlugin();
      final origCreate = NotificationService.createPlugin;
      final origSupported = NotificationService.isPlatformSupported;
      NotificationService.createPlugin = () => fakePlugin;
      NotificationService.isPlatformSupported = () => true;
      addTearDown(() {
        NotificationService.createPlugin = origCreate;
        NotificationService.isPlatformSupported = origSupported;
      });

      await preferences.setNotificationsEnabled(true);
      await scheduleProvider.add(MedicationSchedule(
        id: 42,
        name: 'Vitamin D3',
        dose: Decimal.parse('0.05'),
        molecule: const Molecule(name: 'vitamin d3', massUnit: 'mg'),
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 9, minute: 0)]),
      ));

      final scheduler = schedulerFor(
        NotificationPlanner(intakeProvider, scheduleProvider),
        preferences,
        scheduleStateProvider: stateProvider,
      );

      await withClock(Clock.fixed(DateTime(2026, 6, 1, 7, 0)), () async {
        await Future.wait([
          scheduler.regenerateAll('en'),
          scheduler.regenerateAll('en'),
          scheduler.regenerateAll('en'),
        ]);
        expect(fakePlugin.scheduled.length, 200);
        expect(fakePlugin.zonedScheduleCalls, 200);
      });
    });
  });

  group('several at once', () {
    const zinc = Molecule(name: 'zinc', massUnit: 'mg');
    MedicationSchedule daily(List<int> hours, {int id = 90}) =>
        MedicationSchedule(
          id: id,
          name: 'Zinc',
          dose: Decimal.parse('0.05'),
          molecule: zinc,
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
          startDate: Date(year: 2026, month: 6, day: 1),
          scheduling: DailySchedule(intakeTimes: [
            for (final h in hours) TimeOfDay(hour: h, minute: 0)
          ]),
        );
    MedicationSupplyItem box(String used) => MedicationSupplyItem(
          id: 91,
          name: 'Box',
          totalDose: Decimal.fromInt(10),
          usedDose: Decimal.parse(used),
          dosePerUnit: Decimal.parse('0.05'),
          molecule: zinc,
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
        );
    final day = Date(year: 2026, month: 6, day: 1);
    Decimal used() =>
        (supplyProvider.getItemById(91) as MedicationSupplyItem).usedDose;
    Future<QuickTakeResult> take(MedicationSchedule s, int hour) =>
        manager.quickTake(
          schedule: s,
          scheduledDate: day,
          scheduledTime: TimeOfDay(hour: hour, minute: 0),
          takenDateTime: DateTime.utc(2026, 6, 1, hour, 1),
        );

    for (final gap in [0, 2]) {
      test('two tiles sharing a supply, $gap ms apart', () async {
        final s = daily([8, 20]);
        await scheduleProvider.add(s);
        await supplyProvider.add(box('0'));
        final first = take(s, 8);
        await Future<void>.delayed(Duration(milliseconds: gap));
        await take(s, 20);
        await first;
        expect(intakeProvider.takenIntakes, hasLength(2));
        expect(used(), Decimal.parse('0.1'));
      });
    }

    test('two undos at once keep the unexplained use', () async {
      final s = daily([8, 20]);
      await scheduleProvider.add(s);
      await supplyProvider.add(box('0.2'));
      final a = await take(s, 8) as QuickTakeLogged;
      final b = await take(s, 20) as QuickTakeLogged;
      await Future.wait(
          [manager.undoQuickTake(a.intake), manager.undoQuickTake(b.intake)]);
      expect(used(), Decimal.parse('0.2'));
    });

    test('undo keeps unexplained use, one after the other', () async {
      final s = daily([8]);
      await scheduleProvider.add(s);
      await supplyProvider.add(box('0.2'));
      final a = await take(s, 8) as QuickTakeLogged;
      await manager.undoQuickTake(a.intake);
      expect(used(), Decimal.parse('0.2'));
    });

    test('notes taken in within one millisecond keep every dose', () async {
      final s = daily([8, 12, 20]);
      await scheduleProvider.add(s);
      final store = _MemoryNoteStore();
      for (final h in [8, 12, 20]) {
        final note = ReminderNote(
          kind: ReminderNoteKind.taken,
          scheduleId: s.id,
          scheduledTime: DateTime(2026, 6, 1, h),
          scheduledDate: day,
          slotTime: TimeOfDay(hour: h, minute: 0),
          tappedAtUtc: DateTime.utc(2026, 6, 1, h, 5),
        );
        await store.write(note.storageKey, note.toJson());
      }
      await withClock(Clock.fixed(DateTime(2026, 6, 1, 21)), () async {
        await drainReminderNotes(
          scheduleProvider: scheduleProvider,
          intakeManager: manager,
          store: store,
        );
      });
      expect(store.entries, isEmpty);
      expect(intakeProvider.takenIntakes, hasLength(3));
    });

    group('planning', () {
      late FakeFlutterLocalNotificationsPlugin plugin;

      setUp(() async {
        plugin = FakeFlutterLocalNotificationsPlugin();
        final origCreate = NotificationService.createPlugin;
        final origSupported = NotificationService.isPlatformSupported;
        NotificationService.createPlugin = () => plugin;
        NotificationService.isPlatformSupported = () => true;
        addTearDown(() {
          NotificationService.createPlugin = origCreate;
          NotificationService.isPlatformSupported = origSupported;
        });
        await preferences.setNotificationsEnabled(true);
        await scheduleProvider.add(daily([9]));
      });

      NotificationScheduler startedApp() => schedulerFor(
            NotificationPlanner(intakeProvider, scheduleProvider),
            preferences,
            scheduleStateProvider: stateProvider,
          );

      test('a start plans the next 60 anew and touches nothing else', () async {
        await withClock(Clock.fixed(DateTime(2026, 6, 1, 7)), () async {
          await startedApp().regenerateAll('en');
          final ids = {for (final n in plugin.scheduled) n['id']};
          expect(ids, hasLength(200));
          final first = DateTime(2026, 6, 1, 9).millisecondsSinceEpoch;
          expect(
            ids,
            contains(idFor('notification', '90/$first') & 0x7fffffff),
          );

          final again = startedApp();
          await again.regenerateAll('en');
          expect(plugin.zonedScheduleCalls, 260);
          final anew = plugin.scheduled
              .skip(140)
              .map((n) => (n['date'] as tz.TZDateTime).toUtc());
          expect(anew.first, DateTime(2026, 6, 1, 9).toUtc());
          expect(anew.last, DateTime(2026, 7, 30, 9).toUtc());

          await again.regenerateAll('en');
          expect(plugin.zonedScheduleCalls, 260);
          expect(plugin.cancelCalls, 0);
          expect({for (final n in plugin.scheduled) n['id']}, ids);
        });
      });

      test('a changed meal timing replaces the text of every reminder',
          () async {
        await withClock(Clock.fixed(DateTime(2026, 6, 1, 7)), () async {
          final scheduler = startedApp();
          await scheduler.regenerateAll('en');
          await stateProvider.setMealTiming(90, MealTiming.afterMeal);
          await scheduler.regenerateAll('en');

          expect(plugin.scheduled, hasLength(200));
          expect(plugin.cancelCalls, 0);
          for (final reminder in plugin.scheduled) {
            expect(reminder['body'], endsWith('After a meal'));
          }
        });
      });

      test('a reminder planned without exact alarms counts as changed', () {
        String payload(AndroidScheduleMode mode) =>
            NotificationService().encodePayload(
              scheduleId: 90,
              scheduledTime: DateTime(2026, 6, 1, 9),
              androidScheduleMode: mode,
            );
        expect(
          payload(AndroidScheduleMode.inexactAllowWhileIdle),
          isNot(payload(AndroidScheduleMode.exactAllowWhileIdle)),
        );
      });
    });
  });

  group('HRT counter ignores vitamins and peptides', () {
    test('older vitamin intake does not move HRT start date or intake count',
        () async {
      await intakeProvider.add(MedicationIntake(
        id: 1,
        takenDose: Decimal.parse('0.05'),
        takenDateTime: DateTime.utc(2024, 1, 1, 9, 0),
        takenTimeZone: 'Etc/UTC',
        molecule: const Molecule(name: 'vitamin d3', massUnit: 'mg'),
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
      ));
      await intakeProvider.add(MedicationIntake(
        id: 2,
        takenDose: Decimal.parse('2'),
        takenDateTime: DateTime.utc(2026, 3, 15, 9, 0),
        takenTimeZone: 'Etc/UTC',
        molecule: KnownMolecules.estradiol,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
      ));

      expect(intakeProvider.firstTakenLocalDate,
          Date(year: 2024, month: 1, day: 1));
      expect(
        intakeProvider.firstHrtTakenLocalDate,
        Date(year: 2026, month: 3, day: 15),
      );
      expect(intakeProvider.hrtTakenIntakes, hasLength(1));

      final saved = <String, String?>{};
      final origSupported = HomeWidgetService.isPlatformSupported;
      HomeWidgetService.isPlatformSupported = () => true;
      addTearDown(() => HomeWidgetService.isPlatformSupported = origSupported);

      final widgetService = HomeWidgetService(
        saveWidgetData: (id, data) async => saved[id] = data,
        updateWidget: ({qualifiedAndroidName}) async {},
      );
      await widgetService.sync(
        intakeProvider,
        LocaleProvider(preferences),
      );

      expect(saved['hrt_first_date'], '2026-03-15');
      expect(saved['hrt_intake_count'], '1');
    });
  });
}

/// @agent claude-opus-5-6
class _SlowStore extends InMemorySharedPreferencesStore {
  _SlowStore() : super.empty();

  Completer<void>? gate;

  @override
  Future<Map<String, Object>> getAllWithParameters(
    GetAllParameters parameters,
  ) async {
    final before = await super.getAllWithParameters(parameters);
    await gate?.future;
    return before;
  }

  @override
  Future<Map<String, Object>> getAll() async {
    final before = await super.getAll();
    await gate?.future;
    return before;
  }
}
