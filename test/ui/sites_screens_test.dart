import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/placement_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/site_group.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/intake_time_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/settings/application_site_page.dart';
import 'package:mona/ui/views/home/settings/application_sites_page.dart';
import 'package:mona/ui/views/home/settings/schedules/edit_schedule/edit_schedule_main_info.dart';
import 'package:mona/ui/views/home/settings/schedules/new_schedule_main_info_page.dart';
import 'package:mona/ui/views/home/settings/schedules/schedule_page.dart';
import 'package:mona/ui/views/home/settings/site_group_page.dart';
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../fixtures.dart';

const _belly = CustomPlacement('Belly');
const _arm = CustomPlacement('Arm');
const _hip = CustomPlacement('Hip');

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();

  late Database db;
  late PreferencesService preferences;
  late MedicationScheduleProvider schedules;
  late MedicationIntakeProvider intakes;
  late SupplyItemProvider supplies;
  late ScheduleStateProvider states;
  late MedicationSchedule weekly;

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
  });

  setUp(() async {
    LocaleSettings.setLocaleRawSync('en');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_timezone'),
            (_) async => {'identifier': 'Etc/UTC'});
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
    weekly = aMedicationSchedule(
      id: 1,
      name: 'Weekly',
      administrationRoute: AdministrationRoute.injection,
      ester: Ester.valerate,
      scheduling: anIntervalStrategy(),
      startDate: Date(year: 2026, month: 6, day: 1),
    );
    await schedules.add(weekly);
    await schedules.add(aMedicationSchedule(
      id: 2,
      name: 'Other',
      administrationRoute: AdministrationRoute.injection,
      ester: Ester.valerate,
    ));
  });

  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  Future<void> inject(int day, Placement at, {int schedule = 1}) =>
      intakes.add(anInjection(
        id: day,
        scheduleId: schedule,
        takenDateTime: DateTime.utc(2026, 6, day, 8),
        placements: [at],
      ));

  Future<SiteGroup> save(String name, List<Placement> sites) async {
    final group = SiteGroup(name: name, sites: sites);
    await states.saveSiteGroup(group);
    return group;
  }

  Widget wrap(Widget child, {double textScale = 1}) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: preferences),
          ChangeNotifierProvider.value(value: schedules),
          ChangeNotifierProvider.value(value: intakes),
          ChangeNotifierProvider.value(value: supplies),
          ChangeNotifierProvider.value(value: states),
          ChangeNotifierProvider(create: (_) => FactProvider(topics: const [])),
          ChangeNotifierProvider(create: (_) => TodayProvider()),
          ChangeNotifierProvider(create: (_) => IntakeTimeProvider(schedules)),
          ChangeNotifierProvider(
              create: (_) => DailyBackup(BackupService(preferences))),
        ],
        child: MaterialApp(
          builder: (context, inner) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: withMaterialUiTheme(
              scheme: Theme.of(context).colorScheme,
              child: inner!,
            ),
          ),
          home: child,
        ),
      );

  Future<void> flushDb(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) =>
      tapOn(tester, find.byKey(ValueKey(key)));

  Future<void> type(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(ValueKey(key)), text);
    await tester.pumpAndSettle();
  }

  bool isEnabled(WidgetTester tester, String key) =>
      switch (tester.widget(find.byKey(ValueKey(key)))) {
        M3EButton(:final onPressed) => onPressed != null,
        ButtonStyleButton(:final enabled) => enabled,
        IconButton(:final onPressed) => onPressed != null,
        final other => throw StateError('$other'),
      };

  Future<void> show(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(412, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(page));
    await tester.pumpAndSettle();
  }

  Future<void> onJune20(Future<void> Function() body) =>
      withClock(Clock.fixed(DateTime.utc(2026, 6, 20, 12)), body);

  Finder chip(String site) => find.widgetWithText(FilterChip, site);

  bool isChosen(WidgetTester tester, String site) =>
      tester.widget<FilterChip>(chip(site)).selected;

  testWidgets('the picker says when each site was used and which is next',
      (tester) async {
    await onJune20(() async {
      await tester.runAsync(() async {
        await preferences.setPlacementsList([_belly, _arm, _hip]);
        final soft = await save('Soft', [_belly, _arm]);
        await states.setState(ScheduleState(scheduleId: 1, siteGroup: soft.id));
        await inject(17, _belly);
        await inject(10, _arm, schedule: 2);
      });
      await show(tester, TakeMedicationPage(weekly));

      expect(find.text('Soft'), findsOneWidget);
      expect(
          find.descendant(of: chip('Belly'), matching: find.text('3 days ago')),
          findsOneWidget);
      expect(
          find.descendant(
              of: chip('Arm'), matching: find.text('Suggested • 10 days ago')),
          findsOneWidget);
      expect(isChosen(tester, 'Arm'), isTrue);
      expect(isChosen(tester, 'Belly'), isFalse);
      expect(chip('Hip'), findsNothing);
      Finder check(String site) => find.descendant(
          of: chip(site), matching: find.byIcon(Symbols.check_rounded));
      expect(check('Arm'), findsOneWidget);
      expect(check('Belly'), findsNothing);

      await tapKey(tester, 'otherSites');
      expect(
          find.descendant(of: chip('Hip'), matching: find.text('Never used')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('otherSites')), findsNothing);
    });
  });

  testWidgets('a group without a site left stands for all sites',
      (tester) async {
    await tester.runAsync(() async {
      await preferences.setPlacementsList([_belly]);
      final soft = await save('Soft', [_arm]);
      await states.setState(ScheduleState(scheduleId: 1, siteGroup: soft.id));
    });
    await show(tester, TakeMedicationPage(weekly));
    expect(isChosen(tester, 'Belly'), isTrue);
    expect(find.text('Soft'), findsNothing);
    await show(tester, const SchedulePage(scheduleId: 1));
    expect(find.text('Soft'), findsOneWidget);
    expect(find.text('All sites'), findsOneWidget);
  });

  testWidgets('a new group from the schedule form is stored once',
      (tester) async {
    await tester.runAsync(() => preferences.setPlacementsList([_belly, _arm]));
    await show(tester, EditScheduleMainInfoPage(schedule: weekly));
    await tapKey(tester, 'siteRotationTile');
    await tapKey(tester, 'newSiteGroup');
    expect(isEnabled(tester, 'siteGroupSave'), isFalse);
    await type(tester, 'siteGroupName', ' Soft ');
    expect(isEnabled(tester, 'siteGroupSave'), isFalse);
    await tapOn(tester, find.text('Arm'));

    await tester.tap(find.byKey(const ValueKey('siteGroupSave')));
    await tester.tap(find.byKey(const ValueKey('siteGroupSave')));
    await flushDb(tester);
    final stored = states.siteGroups.single;
    expect((stored.name, stored.sites.single), ('Soft', _arm));
    expect(find.text('Soft'), findsOneWidget);

    await tapKey(tester, 'editScheduleSave');
    await flushDb(tester);
    expect(states.stateOf(1)!.siteGroup, states.siteGroups.single.id);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a group keeps its own name and takes no other', (tester) async {
    late SiteGroup soft;
    await tester.runAsync(() async {
      await preferences.setPlacementsList([_belly]);
      soft = await save('Soft', [_belly]);
      await save('Hard', [_belly]);
    });
    await show(tester, SiteGroupPage(group: soft));
    expect(isEnabled(tester, 'siteGroupSave'), isTrue);
    await type(tester, 'siteGroupName', 'hard ');
    expect(isEnabled(tester, 'siteGroupSave'), isFalse);
    expect(
        find.text('There is already a group with this name.'), findsOneWidget);
  });

  testWidgets('a group can be taken off a schedule and shows on its page',
      (tester) async {
    await tester.runAsync(() async {
      await preferences.setPlacementsList([_belly, _arm]);
      final soft = await save('Soft', [_arm]);
      await states.setState(ScheduleState(scheduleId: 1, siteGroup: soft.id));
    });
    await show(tester, const SchedulePage(scheduleId: 1));
    expect(find.text('Soft'), findsOneWidget);
    await tapKey(tester, 'editSchedule');
    await tapKey(tester, 'siteRotationTile');
    await tapKey(tester, 'allSites');
    await tapKey(tester, 'editScheduleSave');
    await flushDb(tester);
    expect(states.stateOf(1)?.siteGroup, isNull);
    expect(find.text('Soft'), findsNothing);
  });

  testWidgets('a new schedule keeps its group, another route drops it',
      (tester) async {
    late SiteGroup soft;
    await tester.runAsync(() async {
      await preferences.setPlacementsList([_belly]);
      soft = await save('Soft', [_belly]);
    });
    void changeRoute(AdministrationRoute route) => tester
        .widget<FormDropdownField<AdministrationRoute>>(
            find.byType(FormDropdownField<AdministrationRoute>))
        .onChanged(route);

    await show(tester, const NewScheduleMainInfoPage());
    await tapKey(tester, 'moleculeField');
    await type(tester, 'compoundSearch', 'b12');
    await tapOn(tester, find.text('Vitamin B12').last);
    changeRoute(AdministrationRoute.injection);
    await tester.pumpAndSettle();
    await type(tester, 'newScheduleAmount', '1');
    await tapKey(tester, 'siteRotationTile');
    await tapOn(tester, find.text('Soft'));
    await tapKey(tester, 'newScheduleNext');
    await tapKey(tester, 'addNotificationTile');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'newScheduleSave');
    await flushDb(tester);
    final made =
        schedules.schedules.singleWhere((it) => it.name == 'Vitamin B12');
    expect(states.stateOf(made.id)?.siteGroup, soft.id);

    await show(tester, EditScheduleMainInfoPage(schedule: made));
    changeRoute(AdministrationRoute.oral);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('siteRotationTile')), findsNothing);
    await tapKey(tester, 'editScheduleSave');
    await flushDb(tester);
    expect(states.stateOf(made.id)?.siteGroup, isNull);
  });

  testWidgets('saving untouched forms changes no row', (tester) async {
    late SiteGroup soft;
    await tester.runAsync(() async {
      await preferences.setPlacementsList([_belly]);
      soft = await save('Soft', [_arm, _belly]);
      await states.setState(ScheduleState(scheduleId: 1, siteGroup: soft.id));
      await inject(17, _arm);
    });
    Future<Map<String, Object?>> rows() async =>
        {...(await tester.runAsync(db.dump))!}..remove('nikki_compounds');
    final before = await rows();

    for (final (page, key) in <(Widget, String)>[
      (SiteGroupPage(group: soft), 'siteGroupSave'),
      (EditScheduleMainInfoPage(schedule: weekly), 'editScheduleSave'),
      (EditIntakePage(intakes.takenIntakes.single), 'editIntakeSave'),
    ]) {
      await show(tester, page);
      expect(isEnabled(tester, key), isTrue, reason: key);
      await tapKey(tester, key);
      await flushDb(tester);
      expect(await rows(), before, reason: key);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a dose keeps a deleted site until it is tapped away',
      (tester) async {
    await tester.runAsync(() async {
      await preferences.setPlacementsList([_belly]);
      await inject(17, _arm);
    });
    await show(tester, EditIntakePage(intakes.takenIntakes.single));
    expect(isChosen(tester, 'Arm'), isTrue);
    await tapOn(tester, chip('Arm'));
    expect(isChosen(tester, 'Arm'), isFalse);
    await tapOn(tester, chip('Belly'));
    await tapKey(tester, 'editIntakeSave');
    await flushDb(tester);
    expect(intakes.takenIntakes.single.placements, [_belly]);
  });

  testWidgets('a site is renamed, deleted and brought back', (tester) async {
    await onJune20(() async {
      await tester.runAsync(() async {
        await preferences.setPlacementsList([_belly, _arm]);
        await save('Soft', [_belly, _arm]);
        await inject(17, _belly);
        await inject(13, _belly);
        await inject(12, _hip);
      });
      await show(tester, const ApplicationSitesPage());
      expect(find.text('Last used: 3 days ago'), findsOneWidget);
      await tapOn(tester, find.text('Belly'));
      expect(find.text('Last used: 3 days ago • 2 doses'), findsOneWidget);
      expect(find.text('Jun 17, 2026'), findsOneWidget);
      expect(find.text('Jun 13, 2026'), findsOneWidget);

      await tapKey(tester, 'renameSite');
      for (final taken in ['', 'hip', 'arm ']) {
        await type(tester, 'siteName', taken);
        expect(isEnabled(tester, 'confirmRenameSite'), isFalse);
      }
      expect(
          find.text('There is already a site with this name.'), findsOneWidget);
      await type(tester, 'siteName', 'Tummy');
      final confirm = find.byKey(const ValueKey('confirmRenameSite'));
      await tester.tap(confirm);
      await tester.tap(confirm, warnIfMissed: false);
      await flushDb(tester);
      const tummy = CustomPlacement('Tummy');
      expect(find.byType(ApplicationSitePage), findsOneWidget);
      expect(find.text('Last used: 3 days ago • 2 doses'), findsOneWidget);
      expect(preferences.placementsList, [tummy, _arm]);
      expect(states.siteGroups.single.sites, [tummy, _arm]);
      expect([
        for (final it in intakes.takenIntakes) it.placements
      ], [
        [_hip],
        [tummy],
        [tummy]
      ]);

      await tapKey(tester, 'deleteSite');
      await tapKey(tester, 'confirmDeleteConfirmButton');
      await flushDb(tester);
      expect(preferences.placementsList, [_arm]);
      expect([
        for (final it in intakes.takenIntakes) it.placements
      ], [
        [_hip],
        [tummy],
        [tummy]
      ]);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Deleted, but in past doses'), findsOneWidget);
      await tapOn(tester, find.text('Tummy'));
      await tapKey(tester, 'bringBackSite');
      await flushDb(tester);
      expect(preferences.placementsList, [_arm, tummy]);
    });
  });

  testWidgets('a site that was never used is gone after deleting it',
      (tester) async {
    await tester.runAsync(() => preferences.setPlacementsList([_belly, _arm]));
    await show(tester, const ApplicationSitesPage());
    await tapOn(tester, find.text('Belly'));
    await tapKey(tester, 'deleteSite');
    await tapKey(tester, 'confirmDeleteConfirmButton');
    await flushDb(tester);
    expect(find.byType(ApplicationSitePage), findsNothing);
    expect(find.text('Belly'), findsNothing);
    expect(find.text('Arm'), findsOneWidget);
  });

  testWidgets('a name in the list is not added again, an old one comes back',
      (tester) async {
    await tester.runAsync(() async {
      await preferences.setPlacementsList([_belly]);
      await inject(17, _arm);
    });
    await show(tester, const ApplicationSitesPage());
    await tapKey(tester, 'addApplicationSiteTile');
    await type(tester, 'customSiteField', 'BELLY');
    expect(
        find.text('There is already a site with this name.'), findsOneWidget);
    expect(isEnabled(tester, 'confirmAddSite'), isFalse);
    await type(tester, 'customSiteField', ' arm');
    await tapKey(tester, 'confirmAddSite');
    await flushDb(tester);
    expect(preferences.placementsList, [_belly, _arm]);
  });

  testWidgets('twelve sites are offered once and can be picked',
      (tester) async {
    await show(
        tester,
        EditScheduleMainInfoPage(
            schedule: aMedicationSchedule(
                administrationRoute: AdministrationRoute.patch)));
    expect(find.byKey(const ValueKey('siteRotationTile')), findsOneWidget);
    expect(find.byKey(const ValueKey('twelveSites')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await show(tester, EditScheduleMainInfoPage(schedule: weekly));
    await tapKey(tester, 'twelveSites');
    expect(find.byType(CheckboxListTile), findsNWidgets(12));
    await tapOn(tester, find.text('Left hip'));
    await tapKey(tester, 'addTwelveSites');
    await flushDb(tester);
    expect(preferences.placementsList, [
      for (final it in twelvePlacements)
        if (it != const CustomPlacement('Left hip')) it,
    ]);
    expect(find.byKey(const ValueKey('twelveSites')), findsNothing);
  });

  testWidgets("somebody else's groups and doses stay out", (tester) async {
    addTearDown(() => preferences = preferences.select(yourself));
    await tester.runAsync(() async {
      await preferences.setPlacementsList([_belly]);
      await save('Mine', [_belly]);
      await inject(17, _belly);
      await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
      preferences = preferences.select(7);
      await preferences.setPlacementsList([_belly]);
      intakes = MedicationIntakeProvider(repository: db.intakeRepository);
      states = ScheduleStateProvider(db: db, person: 7);
      await intakes.fetchIntakes();
      await states.fetchStates();
    });
    await show(tester, const ApplicationSitesPage());
    expect(find.text('Mine'), findsNothing);
    expect(find.text('Never used'), findsOneWidget);
    await tester.runAsync(() =>
        PlacementManager(intakes, preferences, states).rename(_belly, _hip));
    final rows = (await tester.runAsync(db.dump))!;
    expect('${rows['medication_intakes']}', contains('Belly'));
    expect('${rows['nikki_site_groups']}', contains('Belly'));
  });

  testWidgets('every button has a name', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.runAsync(() async {
      await preferences.setPlacementsList([_belly]);
      await inject(17, _belly);
    });
    for (final page in <Widget>[
      const ApplicationSitesPage(),
      const ApplicationSitePage(placement: _belly),
      const SiteGroupPage(),
      TakeMedicationPage(weekly),
    ]) {
      await show(tester, page);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.pumpWidget(const SizedBox());
    }
    await show(tester, const ApplicationSitesPage());
    await tapKey(tester, 'addApplicationSiteTile');
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('German fits a small phone, twice the text size', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    LocaleSettings.setLocaleRawSync('de');
    late SiteGroup group;
    await tester.runAsync(() async {
      final fonts = '${Platform.environment['FLUTTER_ROOT']}'
          '/bin/cache/artifacts/material_fonts';
      final loader = FontLoader('Roboto');
      for (final weight in ['Regular', 'Medium', 'Bold']) {
        final bytes = await File('$fonts/Roboto-$weight.ttf').readAsBytes();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
      final all = twelvePlacements;
      group = await save('Bauch und Hüfte', all);
      await states.setState(ScheduleState(scheduleId: 1, siteGroup: group.id));
      await inject(17, all.first);
      await inject(10, const CustomPlacement('Alte Stelle'));
    });

    const older = {
      'Zeitplanung',
      'Estradiolvalerat',
      'Einnahme erfassen',
      'Regelmäßigkeit',
    };

    List<RenderParagraph> texts() {
      final titles = tester
          .renderObjectList(find.descendant(
            of: find.byType(AppBar),
            matching: find.byType(RichText),
          ))
          .toSet();
      return [
        for (final it in tester.allRenderObjects.whereType<RenderParagraph>())
          if (!titles.contains(it)) it,
      ];
    }

    List<String> cut() => [
          for (final text in texts())
            if (text.didExceedMaxLines) text.text.toPlainText(),
          for (final text in texts())
            for (final word
                in RegExp(r'[^\s-]+').allMatches(text.text.toPlainText()))
              if (text
                      .getBoxesForSelection(TextSelection(
                        baseOffset: word.start,
                        extentOffset: word.end,
                      ))
                      .map((box) => box.top.round())
                      .toSet()
                      .length >
                  1)
                word[0]!,
        ];

    await onJune20(() async {
      for (final own in [false, true]) {
        if (own) {
          await tester
              .runAsync(() => preferences.setPlacementsList(twelvePlacements));
        }
        for (final (page, taps) in <(Widget, List<String>)>[
          (const ApplicationSitesPage(), ['addApplicationSiteTile']),
          if (!own) (const ApplicationSitesPage(), ['twelveSites']),
          (
            ApplicationSitePage(placement: twelvePlacements.first),
            ['renameSite']
          ),
          (
            const ApplicationSitePage(
                placement: CustomPlacement('Alte Stelle')),
            []
          ),
          (SiteGroupPage(group: group), ['siteGroupDelete']),
          (EditScheduleMainInfoPage(schedule: weekly), ['siteRotationTile']),
          (const SchedulePage(scheduleId: 1), []),
          (TakeMedicationPage(weekly), []),
        ]) {
          for (final textScale in [1.0, 2.0]) {
            for (final height in [568.0, 4000.0]) {
              tester.view.physicalSize = Size(320, height);
              await tester.pumpWidget(wrap(page, textScale: textScale));
              await tester.pumpAndSettle();
              final reason = '$page $textScale $height own $own';
              expect(tester.takeException(), isNull, reason: reason);
              expect(cut().toSet().difference(older), isEmpty, reason: reason);
              for (final box
                  in tester.allRenderObjects.whereType<RenderFittedBox>()) {
                expect(box.child!.size.width,
                    lessThanOrEqualTo(box.size.width + 0.01),
                    reason: '$reason: a label shrinks');
              }
              for (final key in taps) {
                await tapKey(tester, key);
                expect(tester.takeException(), isNull, reason: '$reason $key');
                if (textScale == 1) {
                  expect(cut().toSet().difference(older), isEmpty,
                      reason: '$reason $key');
                }
              }
              await tester.pumpWidget(const SizedBox());
            }
          }
        }
      }
    });
  });
}
