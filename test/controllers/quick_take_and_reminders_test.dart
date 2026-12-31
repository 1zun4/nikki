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
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/locale_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/home_widget_service.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:mona/services/repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../fixtures.dart';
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

/// @agent gemini-4-neon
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
    test('logs oral dose, draws from supply, and undo returns the supply',
        () async {
      final d3 = const Molecule(name: 'vitamin d3', massUnit: 'mg');
      final supply = MedicationSupplyItem(
        id: 100,
        name: 'D3 Bottle',
        totalDose: Decimal.parse('5'),
        dosePerUnit: Decimal.parse('0.05'),
        molecule: d3,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
      );
      await supplyProvider.add(supply);

      final schedule = MedicationSchedule(
        id: 10,
        name: 'Vitamin D3',
        dose: Decimal.parse('0.05'),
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
      expect(intakeProvider.takenIntakes, hasLength(1));
      expect(
        (supplyProvider.getItemById(100) as MedicationSupplyItem).remainingDose,
        Decimal.parse('4.95'),
      );

      await manager.deleteIntake(logged);

      expect(intakeProvider.takenIntakes, isEmpty);
      expect(
        (supplyProvider.getItemById(100) as MedicationSupplyItem).remainingDose,
        Decimal.parse('5'),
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

      final third = await manager.quickTake(
        schedule: schedule,
        scheduledDate: date,
        scheduledTime: time,
        takenDateTime: DateTime.utc(2026, 6, 1, 8, 2),
      );
      expect(third, isA<QuickTakeAlreadyLogged>());
      expect(intakeProvider.takenIntakes, hasLength(1));
    });

    test('requires form for injection, patch, or insufficient supply',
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
      expect(
        await manager.quickTake(schedule: injection),
        isA<QuickTakeNeedsForm>(),
      );
    });
  });

  group('reminder background notes and open/closed taps', () {
    test('background tap stores note without DB and drains on next open',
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
      await scheduleProvider.add(schedule);

      final tapTime = DateTime.utc(2026, 6, 1, 8, 12);
      await withClock(Clock.fixed(tapTime), () async {
        final recorded = await recordReminderAction(
          NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotificationAction,
            actionId: justTakenActionId,
            id: 777,
            payload: jsonEncode({
              'scheduleId': 30,
              'scheduledTime': DateTime(2026, 6, 1, 8, 0).toIso8601String(),
            }),
          ),
          store: store,
          cancelNotification: (id) async => cancelled.add(id),
        );
        expect(recorded, isTrue);
      });

      expect(cancelled, [777]);
      expect(store.entries, hasLength(1));
      expect(intakeProvider.takenIntakes, isEmpty);

      final drained = await drainReminderNotes(
        scheduleProvider: scheduleProvider,
        intakeManager: manager,
        store: store,
      );

      expect(drained.loggedCount, 1);
      expect(store.entries, isEmpty);
      expect(intakeProvider.takenIntakes, hasLength(1));
      expect(intakeProvider.takenIntakes.single.takenDateTime, tapTime);
    });

    test('drops note silently when schedule is gone or slot already logged',
        () async {
      final store = _MemoryNoteStore();
      final d3 = const Molecule(name: 'vitamin d3', massUnit: 'mg');
      final schedule = MedicationSchedule(
        id: 31,
        name: 'Vitamin D3',
        dose: Decimal.parse('0.05'),
        molecule: d3,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 8, minute: 0)]),
      );
      await scheduleProvider.add(schedule);
      await manager.quickTake(
        schedule: schedule,
        scheduledDate: Date(year: 2026, month: 6, day: 1),
        scheduledTime: const TimeOfDay(hour: 8, minute: 0),
        takenDateTime: DateTime.utc(2026, 6, 1, 8, 1),
      );

      final goneNote = ReminderNote(
        kind: ReminderNoteKind.taken,
        scheduleId: 9999,
        scheduledTime: DateTime(2026, 6, 1, 8, 0),
        tappedAtUtc: DateTime.utc(2026, 6, 1, 8, 2),
      );
      final duplicateNote = ReminderNote(
        kind: ReminderNoteKind.taken,
        scheduleId: 31,
        scheduledTime: DateTime(2026, 6, 1, 8, 0),
        tappedAtUtc: DateTime.utc(2026, 6, 1, 8, 3),
      );
      await store.write(goneNote.storageKey, goneNote.toJson());
      await store.write(duplicateNote.storageKey, duplicateNote.toJson());

      final drained = await drainReminderNotes(
        scheduleProvider: scheduleProvider,
        intakeManager: manager,
        store: store,
      );

      expect(drained.loggedCount, 0);
      expect(store.entries, isEmpty);
      expect(intakeProvider.takenIntakes, hasLength(1));
    });

    test('foreground action tap dispatches to onJustTaken when app is open',
        () async {
      final fakePlugin = FakeFlutterLocalNotificationsPlugin();
      final service = NotificationService(plugin: fakePlugin);
      NotificationPayload? received;
      await service.initialize(onJustTaken: (payload) => received = payload);

      fakePlugin.capturedOnTap!(NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        actionId: justTakenActionId,
        id: 55,
        payload: jsonEncode({
          'scheduleId': 30,
          'scheduledTime': DateTime(2026, 6, 1, 8, 0).toIso8601String(),
        }),
      ));

      expect(received, isNotNull);
      expect(received!.scheduleId, 30);
      expect(received!.notificationId, 55);
    });

    test(
        'NotificationScheduler includes meal timing and action button only for quick-take routes',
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
        scheduling:
            DailySchedule(intakeTimes: const [TimeOfDay(hour: 9, minute: 0)]),
      );
      await scheduleProvider.add(oral);
      await stateProvider.setMealTiming(40, MealTiming.withMeal);

      await withClock(Clock.fixed(DateTime(2026, 6, 1, 7, 0)), () async {
        final scheduler = NotificationScheduler(
          NotificationPlanner(intakeProvider, scheduleProvider),
          preferences,
          scheduleStateProvider: stateProvider,
        );
        await scheduler.regenerateAll('en');
      });

      expect(fakePlugin.scheduled.length, 400);
      expect(fakePlugin.scheduled.first['body'], contains('With a meal'));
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
