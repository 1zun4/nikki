// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Frozzie "Frozzie89"
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mona/controllers/notification_planner.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/planned_notification.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../fixtures.dart';
import '../reminders.dart';
import '../util/test_clock.dart';
import '../vials.dart';

@GenerateNiceMocks([
  MockSpec<NotificationPlanner>(),
  MockSpec<PreferencesService>(),
  MockSpec<FlutterLocalNotificationsPlugin>(),
])
import 'notification_scheduler_test.mocks.dart';

void main() {
  late MockNotificationPlanner planner;
  late MockPreferencesService preferences;
  late MockFlutterLocalNotificationsPlugin plugin;
  late bool Function()? origPlatformCheck;
  late FlutterLocalNotificationsPlugin Function()? origCreatePlugin;

  setUpAll(() async {
    await initializeDateFormatting('en');
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Etc/UTC'));
  });

  setUp(() {
    planner = MockNotificationPlanner();
    preferences = MockPreferencesService();
    plugin = MockFlutterLocalNotificationsPlugin();

    origPlatformCheck = NotificationService.isPlatformSupported;
    origCreatePlugin = NotificationService.createPlugin;
    NotificationService.isPlatformSupported = () => true;
    NotificationService.createPlugin = () => plugin;

    when(preferences.notificationsEnabled).thenReturn(true);
    when(preferences.logicalDayStartMinutesRaw)
        .thenReturn(logicalDayStartMinutes);
    when(planner.planNotifications(maxScheduled: anyNamed('maxScheduled')))
        .thenReturn(const []);
    when(plugin.zonedSchedule(
      id: anyNamed('id'),
      title: anyNamed('title'),
      body: anyNamed('body'),
      scheduledDate: anyNamed('scheduledDate'),
      notificationDetails: anyNamed('notificationDetails'),
      androidScheduleMode: anyNamed('androidScheduleMode'),
      matchDateTimeComponents: anyNamed('matchDateTimeComponents'),
      payload: anyNamed('payload'),
    )).thenAnswer((_) async {});
  });

  tearDown(() {
    NotificationService.isPlatformSupported = origPlatformCheck;
    NotificationService.createPlugin = origCreatePlugin;
  });

  VerificationResult verifyScheduled({
    String? title,
    Matcher? body,
    Matcher? matchDateTimeComponents,
  }) =>
      verify(plugin.zonedSchedule(
        id: anyNamed('id'),
        title: title != null
            ? argThat(equals(title), named: 'title')
            : anyNamed('title'),
        body: body != null ? argThat(body, named: 'body') : anyNamed('body'),
        scheduledDate: anyNamed('scheduledDate'),
        notificationDetails: anyNamed('notificationDetails'),
        androidScheduleMode: anyNamed('androidScheduleMode'),
        matchDateTimeComponents: matchDateTimeComponents != null
            ? argThat(matchDateTimeComponents, named: 'matchDateTimeComponents')
            : anyNamed('matchDateTimeComponents'),
        payload: anyNamed('payload'),
      ));

  group('pending notifications', () {
    test('regenerateAll triggers past pending notifications', () async {
      await withFixedClockAsync(() async {
        final pending = PendingNotificationRequest(
          1,
          'title',
          'body',
          '{"scheduledTime":"${clock.now().subtract(const Duration(days: 1)).toIso8601String()}"}',
        );
        when(plugin.pendingNotificationRequests())
            .thenAnswer((_) async => [pending]);
        when(plugin.show(
          id: anyNamed('id'),
          title: anyNamed('title'),
          body: anyNamed('body'),
          notificationDetails: anyNamed('notificationDetails'),
          payload: anyNamed('payload'),
        )).thenAnswer((_) async {});
        final sut = schedulerFor(planner, preferences);

        await sut.regenerateAll('en');

        verify(plugin.show(
          id: anyNamed('id'),
          title: argThat(equals('title'), named: 'title'),
          body: argThat(equals('body'), named: 'body'),
          notificationDetails: anyNamed('notificationDetails'),
          payload: anyNamed('payload'),
        )).called(1);
      });
    });

    for (final late in const [Duration.zero, Duration(milliseconds: 1)]) {
      test('a reminder due while planning is not lost, $late late', () async {
        final due = DateTime(2026, 6, 1, 9);
        var now = due.subtract(const Duration(milliseconds: 1));
        when(plugin.pendingNotificationRequests()).thenAnswer((_) async => [
              PendingNotificationRequest(1, 'title', 'body',
                  '{"scheduledTime":"${due.toIso8601String()}"}'),
            ]);
        when(planner.planNotifications(maxScheduled: anyNamed('maxScheduled')))
            .thenAnswer((_) {
          now = due.add(late);
          return [
            if (due.isAfter(clock.now()))
              aPlannedNotification(
                  schedule: aMedicationSchedule(), dateTime: due),
          ];
        });

        await withClock(Clock(() => now), () async {
          await schedulerFor(planner, preferences).regenerateAll('en');
        });

        verifyScheduled().called(1);
      });
    }

    test('a reminder due this very moment is shown', () async {
      await withFixedClockAsync(() async {
        when(plugin.pendingNotificationRequests()).thenAnswer((_) async => [
              PendingNotificationRequest(1, 'title', 'body',
                  '{"scheduledTime":"${clock.now().toIso8601String()}"}'),
            ]);

        await schedulerFor(planner, preferences).regenerateAll('en');

        verify(plugin.show(
          id: anyNamed('id'),
          title: argThat(equals('title'), named: 'title'),
          body: anyNamed('body'),
          notificationDetails: anyNamed('notificationDetails'),
          payload: anyNamed('payload'),
        )).called(1);
      });
    });

    test('regenerateAll cancels pending notifications', () async {
      await withFixedClockAsync(() async {
        final pending = PendingNotificationRequest(
          1,
          'title',
          'body',
          '{"scheduledTime":"${clock.now().add(const Duration(days: 1)).toIso8601String()}"}',
        );
        when(plugin.pendingNotificationRequests())
            .thenAnswer((_) async => [pending]);
        when(plugin.cancel(id: anyNamed('id'))).thenAnswer((_) async {});
        final sut = schedulerFor(planner, preferences);

        await sut.regenerateAll('en');

        verify(plugin.cancel(id: anyNamed('id'))).called(1);
      });
    });
  });

  group('regenerateAll', () {
    test('returns early when notifications are disabled', () async {
      when(preferences.notificationsEnabled).thenReturn(false);
      final sut = schedulerFor(planner, preferences);

      await sut.regenerateAll('en');

      verifyNever(
          planner.planNotifications(maxScheduled: anyNamed('maxScheduled')));
      verifyNever(plugin.zonedSchedule(
        id: anyNamed('id'),
        title: anyNamed('title'),
        body: anyNamed('body'),
        scheduledDate: anyNamed('scheduledDate'),
        notificationDetails: anyNamed('notificationDetails'),
        androidScheduleMode: anyNamed('androidScheduleMode'),
        matchDateTimeComponents: anyNamed('matchDateTimeComponents'),
        payload: anyNamed('payload'),
      ));
    });

    test('schedules one zonedSchedule call per plan', () async {
      // Arrange
      final s = aMedicationSchedule();
      when(planner.planNotifications(maxScheduled: anyNamed('maxScheduled')))
          .thenReturn([
        aPlannedNotification(
            schedule: s, dateTime: DateTime.utc(2026, 6, 2, 9, 0)),
        aPlannedNotification(
            schedule: s, dateTime: DateTime.utc(2026, 6, 2, 14, 0)),
        aPlannedNotification(
            schedule: s, dateTime: DateTime.utc(2026, 6, 3, 20, 0)),
      ]);
      final sut = schedulerFor(planner, preferences);

      // Act
      await sut.regenerateAll('en');

      // Assert
      verifyScheduled().called(3);
    });

    test('schedules a one-shot alert', () async {
      // Arrange
      when(planner.planNotifications(maxScheduled: anyNamed('maxScheduled')))
          .thenReturn([aPlannedNotification(schedule: aMedicationSchedule())]);
      final sut = schedulerFor(planner, preferences);

      // Act
      await sut.regenerateAll('en');

      // Assert
      verifyScheduled(
        matchDateTimeComponents: isNull,
      ).called(1);
    });
  });

  group('body', () {
    final cases = [
      (
        'daily schedule -> shows the time',
        aDailyStrategy(),
        'Scheduled for 09:00'
      ),
      (
        'weekly schedule -> shows the weekday',
        aWeeklyStrategy(),
        'Scheduled for Tuesday'
      ),
      (
        'interval schedule -> shows the date',
        anIntervalStrategy(),
        'Scheduled for June 2'
      ),
      (
        'dynamic interval schedule -> shows the date',
        aDynamicIntervalStrategy(),
        'Scheduled for June 2'
      ),
      (
        'monthly schedule -> shows the date',
        aMonthlyStrategy(),
        'Scheduled for June 2'
      ),
    ];

    for (final (name, scheduling, body) in cases) {
      test(name, () async {
        // Arrange
        when(planner.planNotifications(maxScheduled: anyNamed('maxScheduled')))
            .thenReturn([
          aPlannedNotification(
              schedule: aMedicationSchedule(scheduling: scheduling))
        ]);
        final sut = schedulerFor(planner, preferences);

        // Act
        await sut.regenerateAll('en');

        // Assert
        verifyScheduled(body: equals(body)).called(1);
      });
    }
  });

  group('payload', () {
    String capturedScheduledPayload() => verify(plugin.zonedSchedule(
          id: anyNamed('id'),
          title: anyNamed('title'),
          body: anyNamed('body'),
          scheduledDate: anyNamed('scheduledDate'),
          notificationDetails: anyNamed('notificationDetails'),
          androidScheduleMode: anyNamed('androidScheduleMode'),
          matchDateTimeComponents: anyNamed('matchDateTimeComponents'),
          payload: captureAnyNamed('payload'),
        )).captured.single as String;

    test('embeds the schedule id in the scheduled payload', () async {
      // Arrange
      when(planner.planNotifications(maxScheduled: anyNamed('maxScheduled')))
          .thenReturn(
              [aPlannedNotification(schedule: aMedicationSchedule(id: 42))]);
      final sut = schedulerFor(planner, preferences);

      // Act
      await sut.regenerateAll('en');

      // Assert
      final payload =
          jsonDecode(capturedScheduledPayload()) as Map<String, Object?>;
      expect(payload['scheduleId'], 42);
    });
  });

  /// @agent claude-opus-5-6
  test('a reminder carries the day of its person', () async {
    when(preferences.logicalDayStartMinutesRaw).thenReturn(0);
    when(planner.planNotifications(maxScheduled: anyNamed('maxScheduled')))
        .thenReturn([
      PlannedNotification(
        aMedicationSchedule(
            scheduling: const DynamicIntervalSchedule(intervalDays: 3)),
        dateTime: DateTime(2026, 6, 5, 3),
      ),
    ]);

    await schedulerFor(planner, preferences).regenerateAll('en');

    final payload = verify(plugin.zonedSchedule(
      id: anyNamed('id'),
      title: anyNamed('title'),
      body: anyNamed('body'),
      scheduledDate: anyNamed('scheduledDate'),
      notificationDetails: anyNamed('notificationDetails'),
      androidScheduleMode: anyNamed('androidScheduleMode'),
      matchDateTimeComponents: anyNamed('matchDateTimeComponents'),
      payload: captureAnyNamed('payload'),
    )).captured.single;
    expect(payload, contains('"scheduledDate":"2026-06-05"'));
  });

  test('reminders of one moment that need no form are one', () async {
    final at8 = DateTime(2026, 6, 5, 8);
    const daily = DailySchedule(intakeTimes: [TimeOfDay(hour: 8, minute: 0)]);
    MedicationSchedule pill(
      int id,
      String name, {
      AdministrationRoute route = AdministrationRoute.oral,
      SchedulingStrategy scheduling = daily,
    }) =>
        aMedicationSchedule(
          id: id,
          name: name,
          administrationRoute: route,
          scheduling: scheduling,
        );
    when(planner.planNotifications(maxScheduled: anyNamed('maxScheduled')))
        .thenReturn([
      for (final schedule in [
        pill(1, 'D3',
            scheduling: const WeeklySchedule(
                daysOfWeek: [5],
                notificationTimes: [TimeOfDay(hour: 8, minute: 0)])),
        pill(2, 'Shot', route: AdministrationRoute.injection),
        pill(3, 'Shot two', route: AdministrationRoute.injection),
        pill(4, 'A–Z'),
      ])
        PlannedNotification(schedule, dateTime: at8),
      PlannedNotification(pill(5, 'Later'),
          dateTime: at8.add(const Duration(minutes: 1))),
    ]);

    await schedulerFor(planner, preferences).regenerateAll('en');

    final captured = verify(plugin.zonedSchedule(
      id: anyNamed('id'),
      title: captureAnyNamed('title'),
      body: captureAnyNamed('body'),
      scheduledDate: anyNamed('scheduledDate'),
      notificationDetails: captureAnyNamed('notificationDetails'),
      androidScheduleMode: anyNamed('androidScheduleMode'),
      matchDateTimeComponents: anyNamed('matchDateTimeComponents'),
      payload: captureAnyNamed('payload'),
    )).captured;
    final reminders = {
      for (final [title, body, details, payload] in captured.slices(4))
        '$title': (
          body: '$body',
          buttons: [
            for (final action
                in (details as NotificationDetails).android!.actions!)
              action.title,
          ],
          payload: jsonDecode('$payload') as Map,
        ),
    };
    expect(reminders.keys, [
      'Time to take D3, A–Z',
      'Time to take Shot',
      'Time to take Shot two',
      'Time to take Later',
    ]);
    final both = reminders.values.first;
    expect(both.body, startsWith('Scheduled for 08:00'));
    expect(both.buttons, ['All taken', 'Skip all']);
    expect(both.payload['scheduleId'], 1);
    expect(both.payload.containsKey('slotTime'), isFalse);
    expect(both.payload['together'], [
      {'scheduleId': 4, 'scheduledDate': '2026-06-05', 'slotTime': '8:0'},
    ]);
    expect(reminders['Time to take Later']!.buttons, ['Just taken', 'Skip']);
    expect(reminders['Time to take Shot']!.payload.containsKey('together'),
        isFalse);
  });

  group('dated schedules', () {
    final cycle = aMedicationSchedule(
      id: 9,
      scheduling: CycleSchedule(daysOn: 5, daysOff: 2, doses: [
        TimedDose(time: afternoon, dose: Decimal.parse('0.25')),
      ]),
    );
    final titration = aMedicationSchedule(
      id: 10,
      scheduling: TitrationSchedule(steps: [
        TitrationStep(
          startWeek: 1,
          dose: Decimal.fromInt(5),
          scheduling: const DailySchedule(intakeTimes: [afternoon]),
        ),
      ]),
    );

    Future<List<List<Object?>>> scheduled(
        List<PlannedNotification> plans) async {
      when(planner.planNotifications(maxScheduled: anyNamed('maxScheduled')))
          .thenReturn(plans);
      await schedulerFor(planner, preferences).regenerateAll('en');
      final captured = verify(plugin.zonedSchedule(
        id: captureAnyNamed('id'),
        title: anyNamed('title'),
        body: captureAnyNamed('body'),
        scheduledDate: anyNamed('scheduledDate'),
        notificationDetails: anyNamed('notificationDetails'),
        androidScheduleMode: anyNamed('androidScheduleMode'),
        matchDateTimeComponents: anyNamed('matchDateTimeComponents'),
        payload: captureAnyNamed('payload'),
      )).captured;
      return [
        for (var i = 0; i < captured.length; i += 3) captured.sublist(i, i + 3),
      ];
    }

    PlannedNotification dose(MedicationSchedule schedule, String amount) =>
        PlannedNotification(
          schedule,
          dateTime: DateTime(2026, 6, 5, 15),
          scheduledDate: Date(year: 2026, month: 6, day: 5),
          scheduledTime: afternoon,
          dose: Decimal.parse(amount),
        );

    test('say the amount of the slot and carry its time', () async {
      final all = [
        ...await scheduled([dose(cycle, '0.25')]),
        ...await scheduled([dose(titration, '5')]),
      ];

      expect(all.map((it) => it[1]), [contains('0.25 mg'), contains('5 mg')]);
      expect(all.map((it) => it[2]), everyElement(contains('"slotTime"')));
    });

    test('say no amount when there is none', () async {
      expect((await scheduled([dose(cycle, '0')])).single[1],
          isNot(contains('mg')));
    });

    test('announce a change beside the dose, without a dose behind it',
        () async {
      final tomorrow = Date(year: 2026, month: 6, day: 6);
      PlannedNotification change(MedicationSchedule schedule, Phase phase) =>
          PlannedNotification(
            schedule,
            dateTime: DateTime(2026, 6, 5, 15),
            scheduledDate: tomorrow,
            startsPhase: phase,
          );
      final all = await scheduled([
        dose(cycle, '0.25'),
        change(cycle, (
          kind: PhaseKind.daysOff,
          length: 2,
          dose: null,
          scheduling: null,
        )),
        change(titration, (
          kind: PhaseKind.step,
          length: 5,
          dose: Decimal.parse('7.5'),
          scheduling: const DailySchedule(intakeTimes: [afternoon]),
        )),
      ]);

      expect(all.map((it) => it[0]).toSet(), hasLength(3));
      expect(all[1][1], 'From Saturday, June 6: 2 days off');
      expect(all[2][1], 'From Saturday, June 6: 7.5 mg • Every day');
      expect(all[1][2], contains('"isAnnouncement":true'));
      expect(all[1][2], isNot(contains('showJustTaken')));
    });
  });

  group('notification ids', () {
    List<int> capturedScheduledIds() => verify(plugin.zonedSchedule(
          id: captureAnyNamed('id'),
          title: anyNamed('title'),
          body: anyNamed('body'),
          scheduledDate: anyNamed('scheduledDate'),
          notificationDetails: anyNamed('notificationDetails'),
          androidScheduleMode: anyNamed('androidScheduleMode'),
          matchDateTimeComponents: anyNamed('matchDateTimeComponents'),
          payload: anyNamed('payload'),
        )).captured.cast<int>();

    test('distinct plans yield distinct ids', () async {
      // Arrange
      final a = aMedicationSchedule();
      final b = aMedicationSchedule();
      final c = aMedicationSchedule();
      when(planner.planNotifications(maxScheduled: anyNamed('maxScheduled')))
          .thenReturn([
        aPlannedNotification(
            schedule: a, dateTime: DateTime.utc(2026, 6, 2, 9, 0)),
        aPlannedNotification(
            schedule: a, dateTime: DateTime.utc(2026, 6, 3, 9, 0)),
        aPlannedNotification(
            schedule: b, dateTime: DateTime.utc(2026, 6, 2, 9, 0)),
        aPlannedNotification(
            schedule: c, dateTime: DateTime.utc(2026, 6, 2, 9, 0)),
      ]);
      final sut = schedulerFor(planner, preferences);

      // Act
      await sut.regenerateAll('en');

      // Assert
      final ids = capturedScheduledIds();
      expect(ids.toSet().length, equals(ids.length));
    });
  });

  group('stock reminders', () {
    final part = StockedItem(
      aMedicationSupplyItem(id: 5, name: 'Vial'),
      vial: Vial(
        id: 5,
        supplyItemId: 5,
        stage: VialStage.inUse,
        expiresOn: Date(year: 2026, month: 3, day: 20),
      ),
    );
    late List<StockNotice> notices;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      when(preferences.stockLimits).thenReturn(const StockLimits());
      when(plugin.pendingNotificationRequests()).thenAnswer((_) async => []);
      notices = [
        StockNotice(part, runsOutOn: Date(year: 2026, month: 3, day: 12)),
      ];
    });

    Future<List<(String, String, String)>> plannedAt(DateTime now) =>
        withClock(Clock.fixed(now), () async {
          clearInteractions(plugin);
          await schedulerFor(
            planner,
            preferences,
            stockNotices: () => notices,
          ).regenerateAll('en');
          final captured = verify(plugin.zonedSchedule(
            id: anyNamed('id'),
            title: captureAnyNamed('title'),
            body: captureAnyNamed('body'),
            scheduledDate: captureAnyNamed('scheduledDate'),
            notificationDetails: anyNamed('notificationDetails'),
            androidScheduleMode: anyNamed('androidScheduleMode'),
            matchDateTimeComponents: anyNamed('matchDateTimeComponents'),
            payload: anyNamed('payload'),
          )).captured;
          return [
            for (final [title, body, date] in captured.slices(3))
              (
                '$title',
                '$body',
                DateFormat('d.M. H').format(DateTime.fromMillisecondsSinceEpoch(
                    (date as DateTime).millisecondsSinceEpoch))
              ),
          ]..sortBy((it) => it.$2);
        });

    Future<void> nothingAt(DateTime now) =>
        withClock(Clock.fixed(now), () async {
          clearInteractions(plugin);
          await schedulerFor(
            planner,
            preferences,
            stockNotices: () => notices,
          ).regenerateAll('en');
          verifyNever(plugin.zonedSchedule(
            id: anyNamed('id'),
            title: anyNamed('title'),
            body: anyNamed('body'),
            scheduledDate: anyNamed('scheduledDate'),
            notificationDetails: anyNamed('notificationDetails'),
            androidScheduleMode: anyNamed('androidScheduleMode'),
            matchDateTimeComponents: anyNamed('matchDateTimeComponents'),
            payload: anyNamed('payload'),
          ));
        });

    test('come the chosen days before, for running out and for a date',
        () async {
      expect(await plannedAt(DateTime(2026, 3, 1, 12)), [
        ('Vial', 'Expires on Mar 20, 2026', '13.3. 10'),
        ('Vial', 'Not enough for the dose on Mar 12, 2026', '5.3. 10'),
      ]);
      when(preferences.stockLimits)
          .thenReturn(const StockLimits(daysBefore: 2));
      expect(await plannedAt(DateTime(2026, 3, 1, 12)), [
        ('Vial', 'Expires on Mar 20, 2026', '18.3. 10'),
        ('Vial', 'Not enough for the dose on Mar 12, 2026', '10.3. 10'),
      ]);
    });

    test('inside these days come at the next 10:00, and only once', () async {
      notices = [StockNotice(part)];
      final late = DateTime(2026, 3, 15, 12);

      expect((await plannedAt(late)).single.$3, '16.3. 10');
      expect((await plannedAt(late.add(const Duration(hours: 3)))).single.$3,
          '16.3. 10');
      await nothingAt(DateTime(2026, 3, 16, 11));
      await nothingAt(DateTime(2026, 3, 17, 9));
    });

    test('stay said when a skipped dose moves the day a little', () async {
      await plannedAt(DateTime(2026, 3, 1, 12));
      notices = [
        StockNotice(part, runsOutOn: Date(year: 2026, month: 3, day: 14)),
      ];
      expect(await plannedAt(DateTime(2026, 3, 6, 9)), hasLength(1));

      notices = [
        StockNotice(part, runsOutOn: Date(year: 2026, month: 4, day: 14)),
      ];
      expect((await plannedAt(DateTime(2026, 3, 6, 9))).last.$3, '7.4. 10');
    });

    test('stay said after switching off and on', () async {
      notices = [StockNotice(part)];
      await plannedAt(DateTime(2026, 3, 1, 12));
      final later = DateTime(2026, 3, 14, 12);

      when(preferences.stockLimits)
          .thenReturn(const StockLimits(daysBefore: null));
      await nothingAt(later);
      when(preferences.stockLimits).thenReturn(const StockLimits());
      await nothingAt(later);
      when(preferences.notificationsEnabled).thenReturn(false);
      await nothingAt(later);
      when(preferences.notificationsEnabled).thenReturn(true);
      await nothingAt(later);
    });

    test('come after all when they were switched off before their time',
        () async {
      notices = [StockNotice(part)];
      await plannedAt(DateTime(2026, 3, 1, 12));
      when(preferences.notificationsEnabled).thenReturn(false);
      await nothingAt(DateTime(2026, 3, 2, 12));
      when(preferences.notificationsEnabled).thenReturn(true);

      expect(
          (await plannedAt(DateTime(2026, 3, 14, 12))).single.$3, '15.3. 10');
    });

    test('stay said after a flight to the west', () async {
      notices = [StockNotice(part)];
      final shown = DateTime(2026, 3, 13, 10);
      await plannedAt(DateTime(2026, 3, 1, 12));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('stock_reminders'),
          contains(shown.toUtc().toIso8601String()));
    });

    test('say once what holds for a whole pack', () async {
      notices = [
        for (var id = 1; id <= 50; id++)
          StockNotice(StockedItem(
            aMedicationSupplyItem(id: id, name: 'Vial'),
            vial: part.vial,
            stage: VialStage.reserve,
          )),
      ];
      expect(await plannedAt(DateTime(2026, 3, 1, 12)), hasLength(1));
      notices.removeAt(0);
      await nothingAt(DateTime(2026, 3, 14, 12));
    });

    test('take a quarter of the places, the doses the rest', () async {
      notices = [
        for (var id = 1; id <= 80; id++)
          StockNotice(StockedItem(
            aMedicationSupplyItem(id: id, name: 'Vial $id'),
            vial: part.vial,
          )),
      ];
      expect(await plannedAt(DateTime(2026, 3, 1, 12)), hasLength(50));
      verify(planner.planNotifications(maxScheduled: 150)).called(1);
      expect(await plannedAt(DateTime(2026, 3, 14, 12)), hasLength(30));
    });

    test('are planned anew in another time zone', () async {
      notices = [StockNotice(part)];
      final now = DateTime(2026, 3, 1, 12);
      final sut =
          schedulerFor(planner, preferences, stockNotices: () => notices);
      PendingNotificationRequest pending(int offset) {
        final [id, title, body, payload] = verify(plugin.zonedSchedule(
          id: captureAnyNamed('id'),
          title: captureAnyNamed('title'),
          body: captureAnyNamed('body'),
          scheduledDate: anyNamed('scheduledDate'),
          notificationDetails: anyNamed('notificationDetails'),
          androidScheduleMode: anyNamed('androidScheduleMode'),
          matchDateTimeComponents: anyNamed('matchDateTimeComponents'),
          payload: captureAnyNamed('payload'),
        )).captured;
        final content = jsonDecode(payload as String) as Map<String, Object?>;
        content['utcOffset'] = (content['utcOffset']! as int) + offset;
        return PendingNotificationRequest(
            id as int, title as String, body as String, jsonEncode(content));
      }

      await withClock(Clock.fixed(now), () async {
        clearInteractions(plugin);
        await sut.regenerateAll('en');
        final moved = pending(540);
        when(plugin.pendingNotificationRequests())
            .thenAnswer((_) async => [moved]);
        await sut.regenerateAll('en');
        final same = pending(0);
        when(plugin.pendingNotificationRequests())
            .thenAnswer((_) async => [same]);
        await sut.regenerateAll('en');
      });
      verifyNever(plugin.zonedSchedule(
        id: anyNamed('id'),
        title: anyNamed('title'),
        body: anyNamed('body'),
        scheduledDate: anyNamed('scheduledDate'),
        notificationDetails: anyNamed('notificationDetails'),
        androidScheduleMode: anyNamed('androidScheduleMode'),
        matchDateTimeComponents: anyNamed('matchDateTimeComponents'),
        payload: anyNamed('payload'),
      ));
    });

    test('move with the day it runs out', () async {
      final now = DateTime(2026, 3, 1, 12);
      await plannedAt(now);
      notices = [
        StockNotice(part, runsOutOn: Date(year: 2026, month: 3, day: 18)),
      ];
      expect((await plannedAt(now)).last.$3, '11.3. 10');
    });

    test('are not sent for a date that is over, nor when switched off',
        () async {
      notices = [StockNotice(part)];
      await nothingAt(DateTime(2026, 4, 1, 12));
      when(preferences.stockLimits)
          .thenReturn(const StockLimits(daysBefore: null));
      await nothingAt(DateTime(2026, 3, 1, 12));
      when(preferences.stockLimits).thenReturn(const StockLimits());
      when(preferences.notificationsEnabled).thenReturn(false);
      await nothingAt(DateTime(2026, 3, 1, 12));
    });
  });

  test('a reminder shows the new draw after liquid was added', () async {
    final diary = await VialDiary.open();
    await diary.addMonaVial(1);
    final schedule = aMedicationSchedule(
      dose: Decimal.fromInt(2),
      administrationRoute: AdministrationRoute.injection,
    );
    when(planner.planNotifications(maxScheduled: anyNamed('maxScheduled')))
        .thenReturn([aPlannedNotification(schedule: schedule)]);
    final scheduler = schedulerFor(
      planner,
      preferences,
      drawOf: diary.manager.drawOf,
    );
    when(plugin.pendingNotificationRequests()).thenAnswer((_) async => []);
    Future<String> body() async {
      await scheduler.regenerateAll('en');
      return verify(plugin.zonedSchedule(
        id: anyNamed('id'),
        title: anyNamed('title'),
        body: captureAnyNamed('body'),
        scheduledDate: anyNamed('scheduledDate'),
        notificationDetails: anyNamed('notificationDetails'),
        androidScheduleMode: anyNamed('androidScheduleMode'),
        matchDateTimeComponents: anyNamed('matchDateTimeComponents'),
        payload: anyNamed('payload'),
      )).captured.single as String;
    }

    await withClock(Clock.fixed(testNow), () async {
      expect(await body(), endsWith('Draw 40\u00A0units (0.4\u00A0mL)'));
      await diary.addLiquid(diary.liquid(1, 0, '0.5'));
      expect(await body(), endsWith('Draw 50\u00A0units (0.5\u00A0mL)'));
    });
  });
}
