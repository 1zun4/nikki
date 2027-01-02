import 'dart:convert';
import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/app.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/intake_slot.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/data/providers/personal_diary.dart';
import 'package:mona/i18n/locale_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/home_widget_service.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:mona/theme/app_theme_controller.dart';
import 'package:mona/ui/views/body/day_page.dart';
import 'package:mona/ui/views/home/intake_tile.dart';
import 'package:mona/ui/views/home/overdue_doses_page.dart';
import 'package:mona/ui/views/home/settings/data/data_management.dart';
import 'package:mona/ui/views/home/settings/data/export_for_mona_page.dart';
import 'package:mona/ui/views/home/settings/data/import_page.dart';
import 'package:mona/ui/views/home/settings/schedules/edit_schedule/edit_schedule_main_info.dart';
import 'package:mona/ui/views/home/settings/schedules/schedule_page.dart';
import 'package:mona/ui/views/home/settings/schedules/schedules_page.dart';
import 'package:mona/ui/views/home/settings/schedules/weekday_block_page.dart';
import 'package:mona/ui/views/home/settings/settings_page.dart';
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:mona/ui/views/home/take_together.dart';
import 'package:mona/ui/views/household/hand_over_page.dart';
import 'package:mona/ui/views/household/household_page.dart';
import 'package:mona/ui/views/household/new_person_page.dart';
import 'package:mona/ui/views/household/people_stack.dart';
import 'package:mona/ui/views/household/person_bar.dart';
import 'package:mona/ui/views/household/person_page.dart';
import 'package:mona/ui/views/main_page.dart';
import 'package:mona/ui/views/supplies/bottle_page.dart';
import 'package:mona/ui/views/supplies/edit_item_page.dart';
import 'package:mona/ui/views/supplies/new_consumable_item_specifics_page.dart';
import 'package:mona/ui/views/supplies/new_counted_item_page.dart';
import 'package:mona/ui/views/supplies/new_item_page.dart';
import 'package:mona/ui/widgets/dropdowns/consumable_type_dropdown.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/photos_in_backups_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../fixtures.dart';
import '../household.dart';
import '../photos.dart';
import '../services/import/mona_backups.dart';
import '../services/notification_service_test.dart'
    show FakeFlutterLocalNotificationsPlugin;
import '../util/test_clock.dart';
import 'legible_texts.dart';

const _evening = TimeOfDay(hour: 23, minute: 59);
const _longName = 'Maximiliane-Alexandra 🦊 von Hohenlohe-Langenburg';

MedicationSchedule _pill(int id, String name) => aMedicationSchedule(
      id: id,
      name: name,
      startDate: Date.today(),
      scheduling: const DailySchedule(intakeTimes: [_evening]),
    );

MedicationSupplyItem _box(int id, String name) => aMedicationSupplyItem(
      id: id,
      name: name,
      totalDose: Decimal.fromInt(40),
      usedDose: Decimal.zero,
    );

/// @agent claude-opus-5-6
class _Picker extends FileSelectorPlatform {
  final File _file;

  _Picker(this._file);

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async =>
      XFile(_file.path);
}

/// @agent claude-opus-5-6
void main() {
  late Database db;
  late PreferencesService preferences;
  late Household household;
  late FakeFlutterLocalNotificationsPlugin plugin;

  setUpAll(() async {
    final roboto = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      roboto.addFont(File('${Platform.environment['FLUTTER_ROOT']}'
              '/bin/cache/artifacts/material_fonts/Roboto-$weight.ttf')
          .readAsBytes()
          .then(ByteData.sublistView));
    }
    await roboto.load();
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
  });

  setUp(() async {
    databaseFactory = databaseFactoryFfiNoIsolate;
    LocaleSettings.setLocaleRawSync('en');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (call) async => call.method == 'getLocalTimezone' ? 'Europe/Paris' : null,
    );
    PackageInfo.setMockInitialValues(
      appName: 'Nikki',
      packageName: 'net.ccbluex.nikki',
      version: '1',
      buildNumber: '1',
      buildSignature: '',
    );
    SharedPreferences.setMockInitialValues({'notifications_enabled': true});
    plugin = FakeFlutterLocalNotificationsPlugin();
    final create = NotificationService.createPlugin;
    final isSupported = NotificationService.isPlatformSupported;
    NotificationService.createPlugin = () => plugin;
    NotificationService.isPlatformSupported = () => true;
    addTearDown(() {
      NotificationService.createPlugin = create;
      NotificationService.isPlatformSupported = isSupported;
      LocaleSettings.setLocaleRawSync('en');
    });
  });

  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 6));
        if (db.isOpen) {
          await db
              .rawQuery('SELECT 1')
              .timeout(const Duration(milliseconds: 100), onTimeout: () => []);
        }
      });
      await tester.pump(const Duration(milliseconds: 40));
    }
    for (var i = 0;
        i < 1000 &&
            find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.pumpAndSettle();
  }

  Future<int> launch(
    WidgetTester tester, {
    String? other = 'Alex',
    bool isAlone = false,
    Brightness brightness = Brightness.light,
    GlobalKey? picture,
    String yourName = '',
    Duration supplyDelay = Duration.zero,
    bool isOnlyTheirsSlow = false,
  }) async {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final person = (await tester.runAsync(() async {
      db = await AppDatabase.getInstance().database;
      preferences = await PreferencesService.init();
      await preferences.setNotificationsEnabled(true);
      household = supplyDelay == Duration.zero
          ? await Household.open(preferences)
          : await openHousehold(
              db,
              preferences,
              diary: isOnlyTheirsSlow ? diaryIn(db, preferences) : null,
              supplyDelay: supplyDelay,
            );
      await household.yours.schedules.add(_pill(1, 'Your pill'));
      await household.yours.supplies.add(_box(11, 'Box'));
      await household.settled();
      if (yourName.isNotEmpty) await household.rename(yourself, yourName);
      if (isAlone) return yourself;
      final id = await household.add(other!);
      await household.diaryOf(id)!.schedules.add(_pill(2, 'Their pill'));
      await household.settled();
      return id;
    }))!;
    await tester.pumpWidget(RepaintBoundary(
      key: picture,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: household),
          ChangeNotifierProvider(create: (_) => ReminderNotesState()),
          ChangeNotifierProvider(
              create: (_) =>
                  LinkedAppProvider(onStored: () async {}, apps: const [])),
          ChangeNotifierProvider(create: (_) => FactProvider(topics: const [])),
          ChangeNotifierProvider(create: (_) => AppThemeProvider(preferences)),
          ChangeNotifierProvider(create: (_) => LocaleProvider(preferences)),
          ChangeNotifierProvider(
              create: (_) => DailyBackup(BackupService(preferences))),
        ],
        child: const MonaApp(),
      ),
    ));
    await flush(tester);
    return person;
  }

  Finder key(String name) => find.byKey(ValueKey(name));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
    await tester.tap(finder.first);
    await flush(tester);
  }

  Future<void> show(WidgetTester tester, int person) async {
    await tap(tester, key('personBar'));
    await tap(tester, key('showPerson_$person'));
  }

  NavigatorState navigator(WidgetTester tester) => tester
      .state<PeopleStackState>(find.byType(PeopleStack))
      .navigatorOf(household.shown.person)!;

  Future<void> open(WidgetTester tester, Widget page) async {
    navigator(tester).push(page is TakeTogetherDialog
        ? DialogRoute<void>(
            context: navigator(tester).context, builder: (_) => page)
        : MaterialPageRoute<void>(builder: (_) => page));
    await flush(tester);
  }

  Future<void> comeBack(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await flush(tester);
  }

  Finder inBar(String name) =>
      find.descendant(of: find.byType(PersonBar), matching: find.text(name));

  Set<int?> schedulesOfDoses(int person) => {
        for (final it in household.diaryOf(person)!.intakes.takenIntakes)
          it.scheduleId,
      };

  NotificationResponse reminderOf(int schedule, {String? action}) {
    final today = Date.today();
    return NotificationResponse(
      notificationResponseType: action == null
          ? NotificationResponseType.selectedNotification
          : NotificationResponseType.selectedNotificationAction,
      actionId: action,
      id: 99,
      payload: NotificationService().encodePayload(
        scheduleId: schedule,
        scheduledTime: DateTime(today.year, today.month, today.day, 23, 59),
        scheduledDate: today,
        slotTime: _evening,
      ),
    );
  }

  List<String> titles() =>
      {for (final it in plugin.scheduled) '${it['title']}'}.toList()..sort();

  group('alone', () {
    testWidgetsAtNoon('only the settings know about the household',
        (tester) async {
      await launch(tester, isAlone: true);

      expect(find.byType(PersonBar), findsNothing);
      expect(titles().where((it) => it.contains(':')), isEmpty);
      expect(titles(), isNotEmpty);
      await open(tester, const SchedulePage(scheduleId: 1));
      expect(key('handOver'), findsNothing);
      navigator(tester).pop();
      await flush(tester);
      await open(
          tester,
          EditItemPage(
              item: household.yours.supplies.getItemById(11)!
                  as MedicationSupplyItem));
      expect(key('keptFor'), findsNothing);
      await tap(tester, key('anotherLikeThis'));
      expect(key('newMedicationItemAdd'), findsOneWidget);
      expect(key('keptForField'), findsNothing);
      navigator(tester).pop();
      await flush(tester);
      navigator(tester).pop();
      await flush(tester);
      await open(tester, const SettingsPage());
      expect(key('settingsHouseholdTile'), findsOneWidget);
      expect(key('settingsLinkedAppsTile'), findsOneWidget);
      expect(key('navTabBody'), findsNothing);
      navigator(tester).pop();
      await flush(tester);
      expect(key('navTabBody'), findsOneWidget);
    });

    testWidgetsAtNoon('a second person gets what is ticked', (tester) async {
      await launch(tester, isAlone: true);
      await tester.runAsync(() async {
        final yours = household.yours;
        await yours.schedules.add(_pill(3, 'Morning drops'));
        await yours.supplies.add(_box(12, 'Drops'));
        await yours.supplies.add(_box(13, 'Spare box'));
        await yours.manager.takeMedication(
          takenDose: Decimal.one,
          takenDateTime: clock.now().toUtc(),
          schedule: yours.schedules.getScheduleById(3)!,
          medicationItem:
              yours.supplies.getItemById(12)! as MedicationSupplyItem,
        );
      });
      await tap(tester, find.byIcon(Symbols.settings_rounded));
      await tap(tester, key('settingsHouseholdTile'));
      await tap(tester, key('addPerson'));
      await tester.enterText(key('personName'), 'Alex');
      await flush(tester);
      expect(find.text('Goes along'), findsNothing);
      await tap(tester, key('handSchedule_3'));
      expect(find.text('1 dose'), findsOneWidget);
      bool? isTicked(int id) =>
          tester.widget<CheckboxListTile>(key('handSupply_$id')).value;
      expect([isTicked(12), isTicked(13)], [true, false]);
      await tap(tester, key('savePerson'));

      expect(find.byType(NewPersonPage), findsNothing);
      expect(find.byType(HouseholdPage), findsOneWidget);
      expect(inBar('You'), findsOneWidget);
      final alex = household.present.last.id;
      expect(schedulesOfDoses(alex), {3});
      expect(household.yours.supplies.getItemById(12), isNull);
      expect(household.yours.supplies.getItemById(13), isNotNull);

      await tap(tester, key('addPerson'));
      await tester.enterText(key('personName'), ' alex ');
      await flush(tester);
      expect(find.text('Somebody here already has this name'), findsOneWidget);
      await tap(tester, key('savePerson'));
      expect(household.people, hasLength(2));
    });
  });

  group('two people', () {
    testWidgetsAtNoon('a page that is open stays with its person',
        (tester) async {
      final alex = await launch(tester);
      await open(
        tester,
        TakeMedicationPage(household.yours.schedules.getScheduleById(1)!),
      );
      expect(inBar('You'), findsOneWidget);

      await show(tester, alex);
      expect(inBar('Alex'), findsOneWidget);
      expect(find.byType(TakeMedicationPage), findsNothing);
      expect(
        tester
            .element(find.byType(TakeMedicationPage, skipOffstage: false))
            .read<PreferencesService>()
            .person,
        yourself,
      );
      await open(
        tester,
        TakeMedicationPage(
            household.diaryOf(alex)!.schedules.getScheduleById(2)!),
      );
      await tap(tester, key('takeIntakeSubmit'));
      expect(schedulesOfDoses(alex), {2});
      expect(schedulesOfDoses(yourself), isEmpty);

      await show(tester, yourself);
      expect(find.byType(TakeMedicationPage), findsOneWidget);
      await tap(tester, key('takeIntakeSubmit'));
      expect(schedulesOfDoses(yourself), {1});
      expect(schedulesOfDoses(alex), {2});
    });

    testWidgetsAtNoon('a save goes on when the person changes at once',
        (tester) async {
      final alex = await launch(tester);
      await open(
        tester,
        TakeMedicationPage(household.yours.schedules.getScheduleById(1)!),
      );
      await tester.ensureVisible(key('takeIntakeSubmit'));
      await tester.tap(key('takeIntakeSubmit'));
      household.show(alex);
      await flush(tester);

      expect(schedulesOfDoses(yourself), {1});
      expect(schedulesOfDoses(alex), isEmpty);
      expect(inBar('Alex'), findsOneWidget);
      await show(tester, yourself);
      expect(find.byType(TakeMedicationPage), findsNothing);
    });

    testWidgetsAtNoon('a reminder opens with the person it is for',
        (tester) async {
      final alex = await launch(tester);

      plugin.capturedOnTap!(reminderOf(2));
      await flush(tester);
      expect(inBar('Alex'), findsOneWidget);
      expect(find.byType(TakeMedicationPage), findsOneWidget);
      await tap(tester, key('takeIntakeSubmit'));

      expect(schedulesOfDoses(alex), {2});
      expect(schedulesOfDoses(yourself), isEmpty);
      expect(inBar('You'), findsOneWidget);
    });

    testWidgetsAtNoon('what is due together is one reminder and one tap',
        (tester) async {
      final alex = await launch(tester);
      await tester.runAsync(() async {
        await household.yours.schedules.add(_pill(3, 'Vitamin D3'));
        await household.diaryOf(alex)!.schedules.add(_pill(4, 'Tablet'));
      });
      await comeBack(tester);

      expect(
        titles().where((it) => it.contains(',')),
        hasLength(2),
      );
      final both = NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotification,
        id: 98,
        payload: plugin.scheduled.firstWhere(
            (it) => '${it['title']}'.contains('Tablet'))['payload'] as String,
      );
      plugin.capturedOnTap!(both);
      await flush(tester);
      expect(inBar('Alex'), findsOneWidget);
      expect(find.byType(TakeMedicationPage), findsNothing);
      await tap(tester, find.text('Cancel'));
      expect(schedulesOfDoses(alex), isEmpty);

      plugin.capturedOnTap!(both);
      await flush(tester);
      await tap(tester, key('allTaken'));
      expect(schedulesOfDoses(alex), {2, 4});
      expect(schedulesOfDoses(yourself), isEmpty);
      plugin.capturedOnTap!(both);
      await flush(tester);
      expect(find.byType(TakeTogetherDialog), findsNothing);

      await show(tester, yourself);
      await tap(tester, key('takeTogether_23_59'));
      expect(schedulesOfDoses(yourself), {1, 3});
      expect(key('takeTogether_23_59'), findsNothing);
      expect(
          find.textContaining('Your pill, Vitamin D3 taken'), findsOneWidget);
      await tap(tester, find.text('Undo'));
      expect(schedulesOfDoses(yourself), isEmpty);

      await tap(tester, key('quickTake_3_23_59'));
      expect(schedulesOfDoses(yourself), {3});
      expect(key('takeTogether_23_59'), findsNothing);
    });

    testWidgetsAtNoon('doses without a time are no doses of one time',
        (tester) async {
      await launch(tester);
      await tester.runAsync(() async {
        for (final (id, name) in [(3, 'Vitamin D3'), (4, 'Tablet')]) {
          await household.yours.schedules.add(_pill(id, name).copyWith(
            scheduling: const IntervalDaysSchedule(
              intervalDays: 1,
              notificationTimes: [],
            ),
          ));
        }
      });
      await flush(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Vitamin D3'), findsOneWidget);
      expect(find.text('Tablet'), findsOneWidget);
      expect(find.byType(TakeTogetherTile), findsNothing);
    });

    testWidgetsAtNoon('the button in a reminder writes for its person',
        (tester) async {
      final alex = await launch(tester);
      await tester.runAsync(
          () => recordReminderAction(reminderOf(2, action: justTakenActionId)));
      await comeBack(tester);

      expect(schedulesOfDoses(alex), {2});
      expect(schedulesOfDoses(yourself), isEmpty);
      expect(inBar('You'), findsOneWidget);
      expect(
        await tester.runAsync(const SharedPreferencesNoteStore().readAll),
        isEmpty,
      );
    });

    testWidgetsAtNoon('two buttons tapped at once share the last dose',
        (tester) async {
      final alex =
          await launch(tester, supplyDelay: const Duration(milliseconds: 300));
      await tester.runAsync(() async {
        await household.yours.supplies.add(aMedicationSupplyItem(
          id: 12,
          name: 'Last one',
          totalDose: Decimal.one,
          usedDose: Decimal.zero,
        ));
        await household.yours.supplies
            .deleteItem(household.yours.supplies.getItemById(11)!);
        await household.settled();
        await recordReminderAction(reminderOf(1, action: justTakenActionId));
        await recordReminderAction(reminderOf(2, action: justTakenActionId));
      });
      await comeBack(tester);
      await flush(tester);
      await flush(tester);

      expect(schedulesOfDoses(yourself), {1});
      expect(household.yours.intakes.intakes.single.medicationSupplyItemId, 12);
      expect(
        household
            .diaryOf(alex)!
            .intakes
            .intakes
            .where((it) => it.medicationSupplyItemId == 12),
        isEmpty,
      );
    });

    testWidgetsAtNoon('a question of one person holds up nobody else',
        (tester) async {
      final alex = await launch(tester);
      await tester.runAsync(() async {
        final yours = household.yours;
        await yours.manager.takeMedication(
          takenDose: Decimal.one,
          takenDateTime: clock.now().toUtc(),
          schedule: yours.schedules.getScheduleById(1)!,
        );
        await household.settled();
        await recordReminderAction(reminderOf(1, action: justTakenActionId));
      });
      await comeBack(tester);
      expect(find.byType(TakeMedicationPage), findsOneWidget);

      await tester.runAsync(
          () => recordReminderAction(reminderOf(2, action: justTakenActionId)));
      await comeBack(tester);

      expect(schedulesOfDoses(alex), {2});
      expect(
        await tester.runAsync(const SharedPreferencesNoteStore().readAll),
        hasLength(1),
      );
      navigator(tester).pop();
      await flush(tester);
      expect(
        await tester.runAsync(const SharedPreferencesNoteStore().readAll),
        isEmpty,
      );
    });

    testWidgetsAtNoon('an archived person is asked again after the return',
        (tester) async {
      final alex = await launch(tester);
      await tester.runAsync(() async {
        final diary = household.diaryOf(alex)!;
        await diary.manager.takeMedication(
          takenDose: Decimal.one,
          takenDateTime: clock.now().toUtc(),
          schedule: diary.schedules.getScheduleById(2)!,
        );
        await household.settled();
        await recordReminderAction(reminderOf(2, action: justTakenActionId));
      });
      await comeBack(tester);
      expect(inBar('Alex'), findsOneWidget);
      expect(find.byType(TakeMedicationPage), findsOneWidget);

      await tester.runAsync(() => household.archive(alex));
      await flush(tester);
      expect(
        await tester.runAsync(const SharedPreferencesNoteStore().readAll),
        hasLength(1),
      );

      await tester.runAsync(() => household.restore(alex));
      await comeBack(tester);
      expect(inBar('Alex'), findsOneWidget);
      expect(find.byType(TakeMedicationPage), findsOneWidget);
    });

    testWidgetsAtNoon('a day of somebody else shows nothing of your body',
        (tester) async {
      final alex = await launch(tester);
      await tester.runAsync(() async {
        await household.yours.measurements.add(Measurement(
          time: Date.today().toDateTimeAt(const TimeOfDay(hour: 12, minute: 0)),
          kind: MeasurementKind.weight,
          value: 71.3,
          unit: 'kg',
        ));
        await household.settled();
      });
      await open(tester, DayPage(Date.today()));
      expect(find.textContaining('71.3'), findsWidgets);
      expect(key('editDayValues'), findsOneWidget);

      await show(tester, alex);
      await open(tester, DayPage(Date.today()));
      expect(find.byType(DayPage), findsOneWidget);
      expect(find.textContaining('71.3'), findsNothing);
      expect(key('editDayValues'), findsNothing);
    });

    testWidgetsAtNoon('the table and the photos of a backup are only yours',
        (tester) async {
      final alex = await launch(tester);
      const page =
          Scaffold(body: SingleChildScrollView(child: DataManagement()));
      await open(tester, page);
      expect(key('exportMeasurementsCsvTile'), findsOneWidget);
      expect(find.byType(PhotosInBackupsTile), findsOneWidget);

      await show(tester, alex);
      await open(tester, page);
      expect(key('backUpTile'), findsOneWidget);
      expect(key('exportMeasurementsCsvTile'), findsNothing);
      expect(find.byType(PhotosInBackupsTile), findsNothing);
    });

    testWidgetsAtNoon('two taps on the bar ask once', (tester) async {
      final alex = await launch(tester);
      await tester.tap(key('personBar'));
      await tester.tap(key('personBar'));
      await flush(tester);
      await tap(tester, key('showPerson_$alex').last);
      await show(tester, yourself);
      expect(key('showPerson_$alex'), findsNothing);
      await tap(tester, key('personBar'));
      expect(key('showPerson_$alex'), findsOneWidget);
    });

    testWidgetsAtNoon('a reminder names its person, whoever is shown',
        (tester) async {
      final alex = await launch(tester);
      List<(Object?, Object?)> planned() => [
            for (final it in plugin.scheduled) (it['id'], it['title']),
          ]..sort((a, b) => '$a'.compareTo('$b'));
      final before = planned();
      expect(
        {
          for (final it in titles())
            if (it.contains(': ')) it.split(':').first,
        },
        {'Alex', 'You'},
      );
      int ofPerson(String name) =>
          before.where((it) => '${it.$2}'.startsWith('$name: ')).length;
      expect(ofPerson('Alex'), closeTo(ofPerson('You'), 1));

      await show(tester, alex);
      expect(planned(), before);

      await tester.runAsync(() => household.archive(alex));
      await flush(tester);
      expect(titles().where((it) => it.contains(':')), isEmpty);
      expect(planned().length, greaterThanOrEqualTo(before.length ~/ 2));

      await tester.runAsync(() => household.restore(alex));
      await flush(tester);
      expect(planned(), before);
    });

    testWidgetsAtNoon('a restore asks about your photos in every diary',
        (tester) async {
      final alex = await launch(tester);
      await tester.runAsync(() async {
        await household.yours.photos
            .add(aPhoto(1, 3), path: aPickedPhoto().path);
        FileSelectorPlatform.instance =
            _Picker(await BackupService(preferences).writeBackup('backup'));
      });
      await show(tester, alex);
      await open(
        tester,
        const Scaffold(body: SingleChildScrollView(child: DataManagement())),
      );
      await tap(tester, key('restoreTile'));
      expect(find.textContaining('Your progress photos'), findsOneWidget);
    });

    testWidgetsAtNoon('a hidden page that closes leaves the back gesture alone',
        (tester) async {
      final alex = await launch(tester);
      await comeBack(tester);
      await open(tester, const SettingsPage());
      final yours = navigator(tester);
      await show(tester, alex);
      await open(tester, const SettingsPage());
      var handlesBack = true;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
            handlesBack = call.arguments as bool;
          }
          return null;
        },
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));

      yours.pop();
      await flush(tester);
      expect(handlesBack, isTrue);

      navigator(tester).pop();
      await flush(tester);
      expect(handlesBack, isFalse);
    });

    testWidgetsAtNoon('back closes a page of the person who is shown',
        (tester) async {
      final alex = await launch(tester);
      await open(tester, const SettingsPage());
      await show(tester, alex);
      await open(tester, const SchedulePage(scheduleId: 2));

      await tester.binding.handlePopRoute();
      await flush(tester);
      expect(find.byType(SchedulePage), findsNothing);
      await show(tester, yourself);
      expect(find.byType(SettingsPage), findsOneWidget);
    });

    testWidgetsAtNoon('the body and the linked apps are only yours',
        (tester) async {
      final alex = await launch(tester);
      expect(key('navTabBody'), findsOneWidget);

      await show(tester, alex);
      expect(key('navTabBody'), findsNothing);
      await open(tester, const SettingsPage());
      expect(key('settingsLinkedAppsTile'), findsNothing);
      expect(key('settingsHouseholdTile'), findsOneWidget);
      navigator(tester).pop();
      await flush(tester);

      await open(
        tester,
        ImportPage(
            Uint8List.fromList('date,weight_kg\n2026-06-01,75.0\n'.codeUnits)),
      );
      expect(find.textContaining('Switch to your own diary'), findsOneWidget);
      expect(
          await tester.runAsync(() => db.query('nikki_measurements')), isEmpty);
    });

    testWidgetsAtNoon('an import stays with who began it', (tester) async {
      final alex = await launch(tester);
      await show(tester, alex);
      await open(
        tester,
        ImportPage(utf8.encode(jsonEncode(monaBackup(27)))),
      );
      await tester.ensureVisible(key('importConfirm'));
      await tester.tap(key('importConfirm'));
      household.show(yourself);
      await flush(tester);
      await flush(tester);

      expect(household.yours.schedules.schedules.map((it) => it.id), [1]);
      expect(household.yours.intakes.intakes, isEmpty);
      expect(
        household.diaryOf(alex)!.schedules.schedules.length,
        greaterThan(1),
      );
      expect(household.diaryOf(alex)!.intakes.intakes, isNotEmpty);
      expect(inBar('You'), findsOneWidget);
      await show(tester, alex);
      expect(find.byType(ImportPage), findsNothing);
    });

    testWidgetsAtNoon('the home screen widget is yours', (tester) async {
      final isSupported = HomeWidgetService.isPlatformSupported;
      HomeWidgetService.isPlatformSupported = () => true;
      addTearDown(() => HomeWidgetService.isPlatformSupported = isSupported);
      final saved = <Object?, Object?>{};
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('home_widget'),
        (call) async {
          if (call.method == 'saveWidgetData') {
            final arguments = call.arguments as Map;
            saved[arguments['id']] = arguments['data'];
          }
          return true;
        },
      );
      final alex = await launch(tester);
      await tester.runAsync(() => preferences
          .setHrtStartDate(Date.today().subtract(const Duration(days: 5))));
      await flush(tester);
      final yours = {...saved};
      expect(yours, isNotEmpty);

      await tester.runAsync(() => household
          .diaryOf(alex)!
          .preferences
          .setHrtStartDate(Date.today().subtract(const Duration(days: 99))));
      await tester.runAsync(() async {
        final diary = household.diaryOf(alex)!;
        await diary.manager.takeMedication(
          takenDose: Decimal.one,
          takenDateTime: clock.now().toUtc(),
          schedule: diary.schedules.schedules.single,
        );
        await household.settled();
        expect(diary.intakes.hrtTakenIntakes, hasLength(1));
      });
      await show(tester, alex);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await flush(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await flush(tester);
      expect(saved, yours);
    });

    testWidgetsAtNoon('a schedule is handed over from its page',
        (tester) async {
      final alex = await launch(tester);
      await open(tester, const SchedulePage(scheduleId: 1));
      await tap(tester, key('handOver'));
      expect(find.byType(HandOverPage), findsOneWidget);
      await tap(tester, key('handSupply_11'));
      await tap(tester, key('confirmHandOver'));

      expect(find.byType(HandOverPage), findsNothing);
      expect(find.byType(SchedulePage), findsNothing);
      expect(find.text('Your pill moved to: Alex'), findsOneWidget);
      expect(
        {for (final it in household.diaryOf(alex)!.schedules.schedules) it.id},
        {1, 2},
      );
      expect(household.yours.schedules.schedules, isEmpty);
      expect(household.yours.supplies.items, isEmpty);
    });

    testWidgetsAtNoon('nobody takes the place of who was chosen',
        (tester) async {
      final alex = await launch(tester);
      final robin = (await tester.runAsync(() => household.add('Robin')))!;
      await flush(tester);
      await open(tester, const SchedulePage(scheduleId: 1));
      await tap(tester, key('handOver'));
      await tap(tester, key('handTo_$robin'));
      await tester.runAsync(() => household.archive(robin));
      await flush(tester);

      await tap(tester, key('confirmHandOver'));
      expect(find.byType(HandOverPage), findsOneWidget);
      expect(household.yours.schedules.getScheduleById(1), isNotNull);

      await tap(tester, key('handTo_$alex'));
      await tap(tester, key('confirmHandOver'));
      expect(household.diaryOf(alex)!.schedules.getScheduleById(1), isNotNull);
    });

    for (final brightness in Brightness.values) {
      testWidgetsAtNoon(
          'the bar leaves Android its see-through bars, $brightness',
          (tester) async {
        await launch(tester, brightness: brightness);
        final style = tester
            .widget<AnnotatedRegion<SystemUiOverlayStyle>>(find
                .ancestor(
                  of: key('personBar'),
                  matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
                )
                .first)
            .value;
        expect(style.statusBarColor, Colors.transparent);
        expect(style.systemNavigationBarColor, isNull);
        expect(style.statusBarIconBrightness, isNot(brightness));
      });
    }

    testWidgetsAtNoon('the page of a supply that goes to somebody else closes',
        (tester) async {
      final alex = await launch(
        tester,
        supplyDelay: const Duration(milliseconds: 150),
        isOnlyTheirsSlow: true,
      );
      await open(
          tester,
          EditItemPage(
              item: household.yours.supplies.getItemById(11)!
                  as MedicationSupplyItem));
      await tap(tester, key('keptFor'));
      await tap(tester, key('keepFor_$alex'));
      await flush(tester);

      expect(household.yours.supplies.items, isEmpty);
      expect(find.byType(EditItemPage), findsNothing);
      expect(navigator(tester).canPop(), isFalse);
    });

    testWidgetsAtNoon('a supply leads to the schedules of everybody',
        (tester) async {
      final alex = await launch(tester);
      EditItemPage page() => EditItemPage(
          item: household.shown.supplies.getItemById(11)!
              as MedicationSupplyItem);

      await open(tester, page());
      expect(find.textContaining('You • '), findsOneWidget);
      expect(find.textContaining('Alex • '), findsOneWidget);
      await tap(tester, key('usedBy_2'));
      expect(household.shown.person, alex);
      expect(
        tester.widget<SchedulePage>(find.byType(SchedulePage)).scheduleId,
        2,
      );
      expect(find.text('Their pill'), findsWidgets);

      await tester.runAsync(() async {
        await household.keep(
            household.yours.supplies.partOf(FileHolder.supplyItem, 11)!,
            person: alex);
      });
      await flush(tester);
      await open(tester, page());
      expect(key('usedBy_1'), findsNothing);
      await tap(tester, key('usedBy_2'));
      expect(household.shown.person, alex);
      expect(find.byType(SchedulePage), findsOneWidget);
    });

    testWidgetsAtNoon('the counts of a person lead to what they count',
        (tester) async {
      final alex = await launch(tester);
      await open(tester, PersonPage(id: alex));
      await tap(tester, find.text('1 schedule'));
      expect(household.shown.person, alex);
      expect(find.byType(SchedulesPage), findsOneWidget);
      expect(find.text('Their pill'), findsWidgets);
      expect(find.text('Your pill'), findsNothing);

      navigator(tester).pop();
      await flush(tester);
      await tester.runAsync(() => household.archive(alex));
      await flush(tester);
      await open(tester, PersonPage(id: alex));
      expect(
        tester
            .widget<TappableListTile>(find.ancestor(
                of: find.text('1 schedule'),
                matching: find.byType(TappableListTile)))
            .onTap,
        isNull,
      );
    });

    testWidgetsAtNoon('a new supply asks for whom', (tester) async {
      final alex = await launch(tester);
      Map<String, int?> owners() => {
            for (final diary in household.diaries)
              for (final part in diary.supplies.stock) part.name!: part.owner,
          };
      Future<void> choose(String name) async {
        await tap(tester, key('keptForField'));
        await tap(tester, find.text(name).last);
      }

      await open(tester, const NewItemPage());
      await tester.enterText(key('newItemName'), 'Shared pens');
      await tap(tester, key('newItemTypeConsumable'));
      await tap(tester, key('newItemNext'));
      expect(
          find.descendant(
              of: key('keptForField'), matching: find.text('Everybody')),
          findsWidgets);
      await tap(tester, find.byType(FormDropdownField<ConsumableType>));
      await tap(tester, find.text('Needles').last);
      await tester.enterText(key('newConsumableItemAmount'), '5');
      await tap(tester, key('newConsumableItemAdd'));
      expect(owners()['Shared pens'], isNull);

      await open(tester, const NewConsumableItemSpecificsPage(name: 'Theirs'));
      await tap(tester, find.byType(FormDropdownField<ConsumableType>));
      await tap(tester, find.text('Needles').last);
      await tester.enterText(key('newConsumableItemAmount'), '5');
      await choose('Alex');
      await tap(tester, key('newConsumableItemAdd'));
      expect(owners()['Theirs'], alex);
      expect(household.yours.supplies.stock.map((it) => it.name),
          isNot(contains('Theirs')));

      await open(tester, const BottlePage(brand: 'Water'));
      await tester.enterText(key('bottleVolume'), '30');
      await tester.enterText(key('bottleCount'), '2');
      await flush(tester);
      await choose('Alex');
      await tap(tester, key('bottleSave'));
      expect(owners()['Water'], alex);
      expect(household.yours.supplies.batches, isEmpty);
      expect(household.diaryOf(alex)!.supplies.batches, hasLength(1));
      await tester.runAsync(() async {
        final theirs = household.diaryOf(alex)!.supplies;
        await household.keep(
            theirs.stock.firstWhere((it) => it.name == 'Water'),
            person: null);
      });
      await flush(tester);
      expect(household.yours.supplies.batches, hasLength(1));

      await show(tester, alex);
      final theirs = household.shown.schedules.getScheduleById(2)!;
      await open(tester, NewItemPage(schedule: theirs));
      expect(key('newItemVial'), findsNothing);
      expect(key('newItemMixingLiquid'), findsNothing);
      await tap(tester, key('newItemTablets'));
      await tester.enterText(key('newCountedName'), 'From schedule');
      await tester.enterText(key('countedCount'), '30');
      await tester.enterText(key('countedAmount'), '2');
      await tap(tester, key('newCountedAdd'));
      expect(owners()['From schedule'], alex);
      final made = household.shown.supplies.medicationItems
          .singleWhere((it) => it.name == 'From schedule');
      expect([made.molecule, made.administrationRoute],
          [theirs.molecule, theirs.administrationRoute]);

      await open(tester, NewItemPage(schedule: theirs));
      await tap(tester, key('newItemNext'));
      await tester.enterText(key('newMedicationItemTotalAmount'), '10');
      await tester.enterText(key('newMedicationItemConcentration'), '1');
      await tap(tester, key('newMedicationItemAdd'));
      expect(owners()['Estradiol'], alex);
    });

    testWidgetsAtNoon('a supply is kept for who nobody else shares it with',
        (tester) async {
      final alex = await launch(tester);
      Future<void> takeFrom(int person, int schedule) async {
        final diary = household.diaryOf(person)!;
        await diary.manager.takeMedication(
          takenDose: Decimal.one,
          takenDateTime: clock.now().toUtc(),
          schedule: diary.schedules.getScheduleById(schedule)!,
          medicationItem:
              diary.supplies.getItemById(11)! as MedicationSupplyItem,
        );
        await household.settled();
      }

      await tester.runAsync(() => takeFrom(alex, 2));
      await open(
          tester,
          EditItemPage(
              item: household.yours.supplies.getItemById(11)!
                  as MedicationSupplyItem));
      expect(find.text('For everybody'), findsOneWidget);
      await tap(tester, key('keptFor'));
      ListTile option(int? person) =>
          tester.widget<ListTile>(key('keepFor_$person'));
      expect(option(yourself).enabled, isFalse);
      expect(find.text('Already used by: Alex'), findsOneWidget);
      await tap(tester, key('keepFor_$alex'));

      expect(find.byType(EditItemPage), findsNothing);
      expect(household.yours.supplies.items, isEmpty);
      expect(household.diaryOf(alex)!.supplies.items.single.id, 11);
    });

    testWidgetsAtNoon('a dose keeps its name when its person is archived',
        (tester) async {
      final alex = await launch(tester);
      late final int dose;
      await tester.runAsync(() async {
        final diary = household.diaryOf(alex)!;
        dose = (await diary.manager.takeMedication(
          takenDose: Decimal.one,
          takenDateTime: clock.now().toUtc(),
          schedule: diary.schedules.schedules.single,
          medicationItem:
              diary.supplies.getItemById(11)! as MedicationSupplyItem,
        ))
            .id;
        await household.settled();
      });
      String? nameFor(int person) => tester
          .element(find
              .byType(MainPage, skipOffstage: false)
              .at(household.diaries.indexOf(household.diaryOf(person)!)))
          .nameOfOtherTaking(dose);
      expect(nameFor(yourself), 'Alex');

      await tester.runAsync(() => household.archive(alex));
      await flush(tester);
      expect(nameFor(yourself), 'Alex');

      await tester.runAsync(() => household.restore(alex));
      await flush(tester);
      await show(tester, alex);
      expect(nameFor(alex), isNull);
    });

    testWidgetsAtNoon('archive, bring back and delete', (tester) async {
      final alex = await launch(tester);
      await tester.runAsync(() async {
        final diary = household.diaryOf(alex)!;
        for (var i = 0; i < 2; i++) {
          await diary.manager.takeMedication(
            takenDose: Decimal.one,
            takenDateTime: clock.now().toUtc(),
            schedule: diary.schedules.schedules.single,
          );
        }
      });
      await open(tester, const HouseholdPage());
      await tap(tester, key('person_0'));
      expect(key('deletePerson'), findsNothing);
      expect(key('archivePerson'), findsNothing);
      navigator(tester).pop();
      await flush(tester);

      await tap(tester, key('person_$alex'));
      await tap(tester, key('archivePerson'));
      expect(find.byType(PersonBar), findsNothing);
      expect(find.text('Archived'), findsOneWidget);
      await tap(tester, key('person_$alex'));
      await tap(tester, key('restorePerson'));
      expect(find.byType(PersonBar), findsOneWidget);

      await tap(tester, key('person_$alex'));
      await tap(tester, key('deletePerson'));
      final question = tester
          .widgetList<Text>(find.descendant(
              of: find.byType(AlertDialog), matching: find.byType(Text)))
          .map((it) => it.data)
          .join('\n');
      expect(question, contains('Delete Alex?'));
      expect(question, contains('1 schedule'));
      expect(question, contains('2 doses'));
      await tap(tester, key('confirmDeleteConfirmButton'));
      expect(household.people, hasLength(1));
      expect(find.byType(PersonBar), findsNothing);
      expect(
        await tester.runAsync(() => db.query('medication_schedules')),
        hasLength(1),
      );
    });

    Future<int> launchOverdue(WidgetTester tester) async {
      final alex = await launch(tester);
      await tester.runAsync(() async {
        await household.diaryOf(alex)!.schedules.add(aMedicationSchedule(
              id: 4,
              name: 'Late pill',
              startDate: Date.today().subtract(const Duration(days: 2)),
              scheduling: const DailySchedule(intakeTimes: [_evening]),
            ));
        await household.settled();
      });
      await flush(tester);
      return alex;
    }

    List<SkippedDose> skippedIn(PersonalDiary diary) => [
          for (final it in diary.schedules.schedules)
            ...diary.states.regimenOf(it).skippedDoses,
        ];

    Future<void> showEverybody(WidgetTester tester) async {
      await tap(tester, key('personBar'));
      await tap(tester, key('showEverybody'));
    }

    List<int?> takenBy(int person) => [
          for (final it in household.diaryOf(person)!.intakes.takenIntakes)
            it.scheduleId,
        ];

    testWidgetsAtNoon('everybody: each dose has a name and goes to its person',
        (tester) async {
      final alex = await launch(tester);
      expect(find.text('Their pill'), findsNothing);
      await showEverybody(tester);

      expect(inBar('Everybody'), findsOneWidget);
      expect(inBar('Other pages: You'), findsOneWidget);
      for (final (pill, name) in [
        ('Your pill', 'You'),
        ('Their pill', 'Alex')
      ]) {
        final tile = find.widgetWithText(IntakeTile, pill);
        expect(tile, findsOneWidget);
        expect(find.descendant(of: tile, matching: find.text(name)),
            findsOneWidget);
      }

      await tap(tester, key('quickTake_2_23_59'));
      expect(takenBy(alex), [2]);
      expect(takenBy(yourself), isEmpty);
      expect(find.textContaining('Alex, Their pill'), findsOneWidget);
      final row = await tester.runAsync(() => db.query('medication_intakes'));
      expect(row!.single['scheduleId'], 2);

      await tap(tester, find.text('Undo'));
      expect(takenBy(alex), isEmpty);

      await tap(tester, key('quickTake_1_23_59'));
      expect(takenBy(yourself), [1]);
      expect(takenBy(alex), isEmpty);
      expect(household.showsEverybody, isTrue);
    });

    testWidgetsAtNoon('everybody: one tap takes what one person has together',
        (tester) async {
      final alex = await launch(tester);
      await showEverybody(tester);
      expect(key('takeTogether_23_59'), findsNothing);

      await tester.runAsync(() async {
        await household.yours.schedules.add(_pill(3, 'Vitamin D3'));
        await household.diaryOf(alex)!.schedules.add(_pill(4, 'Tablet'));
      });
      await flush(tester);
      expect(key('takeTogether_23_59'), findsNWidgets(2));
      expect(find.text('You, Your pill, Vitamin D3'), findsOneWidget);

      await tap(tester, find.text('Alex, Their pill, Tablet'));
      expect(takenBy(alex), unorderedEquals([2, 4]));
      expect(takenBy(yourself), isEmpty);
      expect(key('takeTogether_23_59'), findsOneWidget);
      expect(find.textContaining('Alex, Their pill, Tablet taken'),
          findsOneWidget);
      await tap(tester, find.text('Undo'));
      expect(takenBy(alex), isEmpty);

      await tap(tester, find.text('You, Your pill, Vitamin D3'));
      expect(takenBy(yourself), unorderedEquals([1, 3]));
      expect(takenBy(alex), isEmpty);
      expect(household.showsEverybody, isTrue);
    });

    testWidgetsAtNoon(
        'everybody: a dose at night counts in the day of its person',
        (tester) async {
      final alex = await launch(tester);
      await tester.runAsync(() async {
        final diary = household.diaryOf(alex)!;
        await diary.preferences
            .setLogicalDayStart(const TimeOfDay(hour: 0, minute: 0));
        final now = clock.now();
        await diary.intakes.add(aMedicationIntake(
          id: 70,
          scheduleId: 2,
          takenDateTime: DateTime(now.year, now.month, now.day, 2).toUtc(),
        ).copyWith(takenTimeZone: 'Europe/Paris'));
      });
      await flush(tester);
      await showEverybody(tester);
      await tap(tester, key('quickTake_2_23_59'));
      expect(takenBy(alex), [2]);
      expect(find.byType(TakeMedicationPage), findsOneWidget);
      expect(find.textContaining('2:00'), findsWidgets);
    });

    testWidgetsAtNoon('everybody: two quick taps share the last dose',
        (tester) async {
      final alex =
          await launch(tester, supplyDelay: const Duration(milliseconds: 300));
      await showEverybody(tester);
      await tester.runAsync(() async {
        await household.yours.supplies.add(aMedicationSupplyItem(
          id: 12,
          name: 'Last one',
          totalDose: Decimal.one,
          usedDose: Decimal.zero,
        ));
        await household.yours.supplies
            .deleteItem(household.yours.supplies.getItemById(11)!);
        await household.settled();
      });
      await flush(tester);
      await flush(tester);

      await tester.tap(key('quickTake_1_23_59'));
      for (var i = 0; takenBy(yourself).isEmpty && i < 50; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 5)));
      }
      await tester.tap(key('quickTake_2_23_59'));
      await flush(tester);
      await flush(tester);

      expect(takenBy(yourself), [1]);
      expect(takenBy(alex), isEmpty);
      expect(find.byType(TakeMedicationPage), findsOneWidget);
      expect(inBar('Alex'), findsOneWidget);
    });

    testWidgetsAtNoon('everybody: a dose of a tap that needs a form gets one',
        (tester) async {
      final alex = await launch(tester);
      final theirs = household.diaryOf(alex)!;
      await tester.runAsync(() async {
        await theirs.schedules.add(_pill(4, 'Tablet'));
        await theirs.manager.takeMedication(
          takenDose: Decimal.one,
          takenDateTime: clock.now().toUtc(),
          schedule: theirs.schedules.getScheduleById(4)!,
        );
      });
      await showEverybody(tester);
      await tap(tester, find.text('Alex, Their pill, Tablet'));

      expect(takenBy(alex), unorderedEquals([2, 4]));
      expect(find.byType(TakeMedicationPage), findsOneWidget);
      expect(inBar('Alex'), findsOneWidget);
      await tap(tester, key('takeIntakeSubmit'));
      expect(takenBy(alex), unorderedEquals([2, 4, 4]));
      expect(takenBy(yourself), isEmpty);
      expect(inBar('Everybody'), findsOneWidget);
    });

    testWidgetsAtNoon(
        'a shared reminder of somebody else is confirmed where you are',
        (tester) async {
      final alex = await launch(tester);
      await tester.runAsync(
          () => household.diaryOf(alex)!.schedules.add(_pill(4, 'Tablet')));
      await comeBack(tester);
      final both = NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotification,
        id: 98,
        payload: plugin.scheduled.firstWhere(
            (it) => '${it['title']}'.contains('Tablet'))['payload'] as String,
      );
      plugin.capturedOnTap!(both);
      await flush(tester);
      expect(
          find.descendant(
              of: find.byType(TakeTogetherDialog), matching: find.text('Alex')),
          findsOneWidget);
      await tap(tester, key('allTaken'));

      expect(takenBy(alex), unorderedEquals([2, 4]));
      expect(inBar('You'), findsOneWidget);
      expect(
          find.textContaining('Alex, Their pill, Tablet taken').hitTestable(),
          findsOneWidget);
      await tap(tester, find.text('Undo').hitTestable());
      expect(takenBy(alex), isEmpty);
      expect(takenBy(yourself), isEmpty);

      final states = household.diaryOf(alex)!.states;
      final skipped = SkippedDose(
        scheduleId: 4,
        date: Date.today(),
        time: const TimeOfDay(hour: 23, minute: 59),
      );
      await tester.runAsync(() => states.skip(skipped));
      plugin.capturedOnTap!(both);
      await flush(tester);
      expect(find.byType(TakeTogetherDialog), findsNothing);
      expect(find.byType(TakeMedicationPage), findsOneWidget);
      expect(find.text('Tablet').hitTestable(), findsNothing);
      await tap(tester, find.byType(CloseButton).hitTestable());
      await tester.runAsync(() => states.undoSkip(skipped));

      plugin.capturedOnTap!(both);
      await flush(tester);
      await tester.runAsync(() => household.archive(alex));
      await flush(tester);
      expect(find.byType(TakeTogetherDialog), findsNothing);
      expect(inBar('You'), findsNothing);
      final rows = await tester.runAsync(() => db.query('medication_intakes'));
      expect(rows, isEmpty);
    });

    testWidgetsAtNoon('a form out of a shared reminder is that of its person',
        (tester) async {
      final alex = await launch(tester);
      final theirs = household.diaryOf(alex)!;
      await tester.runAsync(() => theirs.schedules.add(_pill(4, 'Tablet')));
      await comeBack(tester);
      final payload = plugin.scheduled.firstWhere(
          (it) => '${it['title']}'.contains('Tablet'))['payload'] as String;
      await tester.runAsync(() => theirs.manager.takeMedication(
            takenDose: Decimal.one,
            takenDateTime: clock.now().toUtc(),
            schedule: theirs.schedules.getScheduleById(4)!,
          ));
      await flush(tester);

      plugin.capturedOnTap!(NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotification,
        id: 98,
        payload: payload,
      ));
      await flush(tester);
      expect(find.byType(TakeTogetherDialog), findsOneWidget);
      await tap(tester, key('allTaken'));

      expect(takenBy(alex), unorderedEquals([2, 4]));
      expect(inBar('Alex'), findsOneWidget);
      expect(
        tester
            .element(find.byType(TakeMedicationPage).hitTestable())
            .read<PreferencesService>()
            .person,
        alex,
      );
      await tap(tester, key('takeIntakeSubmit'));
      expect(takenBy(alex), unorderedEquals([2, 4, 4]));
      expect(takenBy(yourself), isEmpty);
      expect(inBar('You'), findsOneWidget);
    });

    testWidgetsAtNoon('everybody: a skipped dose goes to its person',
        (tester) async {
      final alex = await launch(tester);
      await showEverybody(tester);
      await tap(tester, key('skip_2_23_59'));
      expect(
          find.descendant(
              of: find.byType(AlertDialog),
              matching: find.textContaining('Alex, Their pill')),
          findsOneWidget);
      await tap(tester, key('confirmSkip'));

      final theirs = household.diaryOf(alex)!;
      expect(skippedIn(theirs), hasLength(1));
      expect(skippedIn(household.yours), isEmpty);
      await tap(tester, find.text('Undo'));
      expect(skippedIn(theirs), isEmpty);
    });

    testWidgetsAtNoon('everybody: the form is that of the person of the dose',
        (tester) async {
      final alex = await launch(tester);
      await showEverybody(tester);
      await tap(tester, find.text('Their pill'));

      expect(find.byType(TakeMedicationPage), findsOneWidget);
      expect(inBar('Alex'), findsOneWidget);
      await tap(tester, key('takeIntakeSubmit'));
      expect(takenBy(alex), [2]);
      expect(takenBy(yourself), isEmpty);
      expect(inBar('Everybody'), findsOneWidget);
      expect(household.shown.person, yourself);
    });

    testWidgetsAtNoon('everybody: overdue doses are answered by their person',
        (tester) async {
      final alex = await launchOverdue(tester);
      await showEverybody(tester);
      expect(find.widgetWithText(IntakeTile, 'Late pill'), findsNWidgets(3));
      await tap(
          tester,
          find.descendant(
              of: key('overdueReviewOf_$alex'),
              matching: find.textContaining('Alex: ')));
      expect(find.byType(OverdueDosesPage), findsOneWidget);
      expect(inBar('Alex'), findsOneWidget);
      await tap(tester, key('overdueTaken'));
      expect(takenBy(alex), [4]);
      expect(takenBy(yourself), isEmpty);
      await tester.pump(const Duration(seconds: 1));
      await tap(tester, find.byType(CloseButton));
      expect(inBar('Everybody'), findsOneWidget);
      expect(find.widgetWithText(IntakeTile, 'Late pill'), findsNWidgets(2));
    });

    testWidgetsAtNoon('a quiet line says that somebody else has a dose due',
        (tester) async {
      final alex = await launchOverdue(tester);
      expect(find.text('Dose due: Alex'), findsOneWidget);
      await show(tester, alex);
      expect(key('dueForOthers'), findsNothing);
      await show(tester, yourself);

      await tap(tester, find.text('Dose due: Alex'));
      expect(inBar('Everybody'), findsOneWidget);
      expect(household.shown.person, yourself);
      await show(tester, yourself);
      expect(inBar('You'), findsOneWidget);

      await tester.runAsync(() => household.archive(alex));
      await flush(tester);
      expect(key('dueForOthers'), findsNothing);
    });

    testWidgetsAtNoon('nothing due for others, no line', (tester) async {
      await launch(tester);
      expect(key('dueForOthers'), findsNothing);
    });

    testWidgetsAtNoon('the other tabs say whose they are', (tester) async {
      final alex = await launch(tester);
      await show(tester, alex);
      await tap(tester, key('navTabIntakes'));
      expect(key('onlyOnePerson'), findsNothing);
      await showEverybody(tester);
      expect(
          find.text('This page: Alex. Home shows everybody.'), findsOneWidget);
      await tap(tester, key('navTabHome'));
      expect(key('onlyOnePerson'), findsNothing);
      expect(find.byType(IntakeTile), findsNWidgets(2));
    });

    testWidgetsAtNoon('everybody ends with the second person', (tester) async {
      final alex = await launch(tester);
      await showEverybody(tester);
      await tester.runAsync(() => household.archive(alex));
      await flush(tester);
      expect(find.byType(PersonBar), findsNothing);
      expect(household.showsEverybody, isFalse);
      expect(find.text('Their pill'), findsNothing);
      await tester.runAsync(() => household.restore(alex));
      await flush(tester);
      expect(inBar('You'), findsOneWidget);
    });

    testWidgetsAtNoon('the person can be changed without seeing',
        (tester) async {
      final semantics = tester.ensureSemantics();
      final alex = await launch(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      final bar = find.bySemanticsLabel('Diary: You');
      expect(
        tester.getSemantics(bar),
        isSemantics(
          label: 'Diary: You',
          hint: 'Switch person',
          isButton: true,
          hasTapAction: true,
        ),
      );
      tester.semantics.tap(find.semantics.byLabel('Diary: You'));
      await flush(tester);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tap(tester, key('showPerson_$alex'));
      expect(find.bySemanticsLabel('Diary: Alex'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('every screen', () {
    for (final language in ['en', 'de']) {
      for (final Size(:width, :height) in const [
        Size(320, 800),
        Size(412, 800),
        Size(800, 360),
      ]) {
        for (final scale in [1.0, 2.0]) {
          final brightness = (width == 320) == (scale == 1)
              ? Brightness.light
              : Brightness.dark;
          testWidgetsAtNoon('$language, $width dp, $scale, ${brightness.name}',
              (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = Size(width, height);
            tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.reset);
            addTearDown(
                tester.platformDispatcher.clearTextScaleFactorTestValue);
            final picture = GlobalKey();
            final other = await launch(
              tester,
              other: _longName,
              brightness: brightness,
              picture: picture,
            );
            await tester.runAsync(() async {
              await preferences.setSavedLanguageTag(language);
              final robin = await household.add('Robin');
              await household.archive(robin);
              final diary = household.diaryOf(other)!;
              for (final (id, name, color) in [
                (4, 'Vitamin D3', ScheduleColor.orange),
                (5, 'Multivitamin', ScheduleColor.blue),
              ]) {
                await diary.schedules.add(_pill(id, name));
                await diary.states
                    .setState(ScheduleState(scheduleId: id, color: color));
              }
              await diary.supplies
                  .add(Needle(id: 15, name: 'Needles', amount: 9));
              await diary.manager.takeMedication(
                takenDose: Decimal.one,
                takenDateTime: clock.now().toUtc(),
                schedule: diary.schedules.schedules.first,
                medicationItem:
                    diary.supplies.getItemById(11)! as MedicationSupplyItem,
              );
              await household.settled();
            });
            LocaleSettings.setLocaleRawSync(language);
            await flush(tester);

            Future<void> check(String name) async {
              if (Platform.environment['PICTURES'] case final folder?) {
                await tester.runAsync(() async {
                  final image = await (picture.currentContext!
                          .findRenderObject()! as RenderRepaintBoundary)
                      .toImage(pixelRatio: 2);
                  final png =
                      await image.toByteData(format: ImageByteFormat.png);
                  File('$folder/${name}_${language}_${width.toInt()}_'
                          '${scale.toInt()}_${brightness.name}.png')
                      .writeAsBytesSync(png!.buffer.asUint8List());
                });
              }
              expect(tester.takeException(), isNull, reason: name);
            }

            await show(tester, other);
            await check('home');
            final onHome = brokenWords(tester).toSet();
            await tap(tester, key('personBar'));
            await check('choose');
            await tap(tester, key('showEverybody'));
            await check('everybody');
            await tap(tester, key('navTabIntakes'));
            await check('only_one');
            await tap(tester, key('navTabHome'));
            await show(tester, other);
            for (final (name, page) in [
              ('household', const HouseholdPage()),
              ('new', const NewPersonPage()),
              ('person', PersonPage(id: other)),
              ('export_for_mona', const ExportForMonaPage()),
              ('schedules', SchedulesPage()),
              ('schedule', const SchedulePage(scheduleId: 4)),
              (
                'edit_schedule',
                EditScheduleMainInfoPage(
                  schedule:
                      household.diaryOf(other)!.schedules.getScheduleById(4)!,
                )
              ),
              (
                'supply',
                EditItemPage(
                  item: household.diaryOf(other)!.supplies.getItemById(11)!
                      as MedicationSupplyItem,
                )
              ),
              (
                'new_tablets',
                const NewCountedItemPage(route: AdministrationRoute.oral)
              ),
              (
                'weekdays',
                WeekdayBlockPage(
                  number: 1,
                  schedule:
                      household.diaryOf(other)!.schedules.getScheduleById(4)!,
                  unit: null,
                  hasAmounts: false,
                )
              ),
              (
                'together',
                TakeTogetherDialog([
                  for (final schedule
                      in household.diaryOf(other)!.schedules.schedules)
                    IntakeSlot(
                      schedule: schedule,
                      status: ScheduleStatus.today,
                      date: Date.today(),
                      time: _evening,
                    ),
                ], person: _longName)
              ),
              (
                'hand_over',
                HandOverPage(
                  schedule: household.diaryOf(other)!.schedules.schedules.first,
                  from: other,
                )
              ),
            ]) {
              await open(tester, page);
              if (name == 'new') {
                await tap(tester, key('handSchedule_2'));
                await tester.drag(
                    find.byType(Scrollable).first, const Offset(0, 2000));
                await flush(tester);
              }
              await check(name);
              if (Platform.environment.containsKey('PICTURES')) {
                for (final (index, list)
                    in find.byType(Scrollable).evaluate().indexed.toList()) {
                  final position =
                      ((list as StatefulElement).state as ScrollableState)
                          .position;
                  if (position.axis != Axis.vertical ||
                      position.maxScrollExtent < 50) {
                    continue;
                  }
                  position.jumpTo(position.maxScrollExtent);
                  await flush(tester);
                  await check('${name}_end$index');
                  position.jumpTo(0);
                  await flush(tester);
                }
              }
              expect(
                brokenWords(tester).where(
                    (it) => !_longName.contains(it) && !onHome.contains(it)),
                isEmpty,
                reason: name,
              );
              if (name == 'household') {
                await tester.drag(
                    find.byType(ListView).last, const Offset(0, -2000));
                await flush(tester);
                expect(
                  tester.getRect(find.byType(FloatingActionButton).last).top,
                  greaterThan(tester
                      .getRect(find
                          .ancestor(
                              of: find.text('Robin').last,
                              matching: find.byType(ListTile))
                          .first)
                      .bottom),
                );
              }
              if (name == 'person') {
                await tap(tester, key('deletePerson'));
                await check('delete');
                await tap(tester, find.byType(TextButton).first);
              }
              navigator(tester).pop();
              await flush(tester);
            }
          });
        }
      }
    }
  });
}
