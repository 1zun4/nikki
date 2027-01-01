import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/default_color_schemes.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/settings/data/data_management.dart';
import 'package:mona/ui/views/home/settings/data/export_for_mona_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../../../diary.dart';
import '../../../../../fixtures.dart';
import '../../../../../household.dart';
import '../../../../../schedule_table.dart' show mg;
import '../../../../../update_diary.dart';
import '../../../../legible_texts.dart';

const _confirm = ValueKey('exportForMonaConfirm');

/// @agent claude-opus-5-6
Future<void> _insertOneOfEach(Database db) async {
  const injection = AdministrationRoute.injection;
  const other = AdministrationRoute.other;
  for (final (id, name, dose, route) in [
    (7001, 'Drops for the nose', '1', other),
    (7002, 'Only a reminder', '1', AdministrationRoute.oral),
    (7003, 'Evening pill', '1', AdministrationRoute.oral),
  ]) {
    await db.insert(
        'medication_schedules',
        aMedicationSchedule(
          id: id,
          name: name,
          dose: mg(dose),
          administrationRoute: route,
        ).toMap());
  }
  await db.insert('nikki_schedule_states',
      const ScheduleState(scheduleId: 7002, reminderOnly: true).toMap());
  await db.insert(
      'nikki_schedule_changes',
      ScheduleChange(
        id: 7001,
        before: aMedicationSchedule(id: 7003),
        dateTime: DateTime.utc(2026, 1, 3),
        status: RegimenStatus.paused,
      ).toMap());
  for (final (id, name, total, pen) in [
    (7001, 'Pen in clicks', '10', PenKind.clicks),
    (7002, 'Nothing typed', '0', null),
    (7003, 'Another vial', '10', null),
  ]) {
    await db.insert(
        'supply_items',
        aMedicationSupplyItem(
          id: id,
          name: name,
          totalDose: mg(total),
          administrationRoute: injection,
        ).toMap());
    await db.insert(
        'nikki_vials',
        Vial(id: id, supplyItemId: id, stage: VialStage.inUse, pen: pen)
            .toMap());
  }
  for (final (id, dose, route, schedule, supply, wasted) in [
    (7001, '1', other, null, null, null),
    (7002, '0', AdministrationRoute.oral, null, null, null),
    (7003, '1', injection, null, 7001, '2'),
    (7004, '1', injection, 7001, 7001, null),
    (7005, '1', injection, 7003, 7003, null),
  ]) {
    await db.insert('medication_intakes', {
      ...aMedicationIntake(
        id: id,
        dose: mg(dose),
        administrationRoute: route,
        medicationSupplyItemId: supply,
        wastedAmount: wasted == null ? null : mg(wasted),
      ).toMap(),
      'scheduleId': schedule,
    });
  }
  await db.insert(
      'nikki_intake_supplies',
      IntakeSupply(
              id: 7050, intakeId: 7005, supplyItemId: 7001, amount: mg('1'))
          .toMap());
}

/// @agent claude-opus-5-6
void main() {
  const share = MethodChannel('dev.fluttercommunity.plus/share');
  late Database db;
  late PreferencesService preferences;
  late List<Map<Object?, Object?>> shared;
  late Object? Function() answer;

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
    addTearDown(() => LocaleSettings.setLocaleRawSync('en'));
    SharedPreferences.setMockInitialValues({});
    shared = [];
    answer = () => 'saved';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(share, (call) async {
      shared.add(call.arguments as Map<Object?, Object?>);
      return answer();
    });
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester, {
    Future<void> Function()? diary,
    String? other,
    bool isTheirs = false,
    GlobalKey? picture,
    Brightness brightness = Brightness.light,
    Widget page = const ExportForMonaPage(),
  }) async {
    Household? household;
    await tester.runAsync(() async {
      db = await AppDatabase.getInstance().database;
      await diary?.call();
      preferences = await PreferencesService.init();
      if (other != null) {
        household = await openHousehold(db, preferences);
        final id = await household!.add(other);
        await household!.archive(await household!.add('Robin'));
        await household!.settled();
        if (isTheirs) preferences = household!.diaryOf(id)!.preferences;
      }
    });
    addTearDown(() => household?.dispose());
    final scheme = brightness == Brightness.light
        ? DefaultColorSchemes.light
        : DefaultColorSchemes.dark;
    await tester.pumpWidget(RepaintBoundary(
      key: picture,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: preferences),
          ChangeNotifierProvider<Household?>.value(value: household),
          ChangeNotifierProvider(
              create: (_) => DailyBackup(BackupService(preferences))),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(LocaleSettings.currentLocale.languageCode),
          supportedLocales: const [Locale('en'), Locale('de')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ThemeData(colorScheme: scheme, fontFamily: 'Roboto'),
          builder: (context, child) =>
              withMaterialUiTheme(scheme: scheme, child: child!),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => page)),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Map<String, String> counts(WidgetTester tester, String card) => {
        for (final tile in tester.widgetList<TappableListTile>(find.descendant(
          of: find.widgetWithText(TitledCard, card),
          matching: find.byType(TappableListTile),
        )))
          if (tile.trailing case Text(:final data?)) tile.title: data,
      };

  bool canSave(WidgetTester tester) =>
      tester.widget<M3EButton>(find.byKey(_confirm)).onPressed != null;

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(_confirm));
    await settle(tester);
  }

  Future<void> everything() async {
    await insertUpdateDiary(db);
    await _insertOneOfEach(db);
  }

  testWidgets('says what comes along and what stays, each with its count',
      (tester) async {
    await open(tester, diary: everything);

    expect(counts(tester, t.monaFileHolds), {
      t.schedules: '8',
      t.nav_intakes: '20',
      t.nav_supplies: '17',
      t.bloodTestsTitle: '3',
    });
    expect(
        find.text('2 schedules are paused or have an end. '
            'Mona knows neither, they run on there.'),
        findsOneWidget);
    expect(find.text('Progesterone, Evening pill'), findsOneWidget);
    expect(
        find.text('1 dose comes along without its schedule'), findsOneWidget);
    expect(find.text('1 dose comes along without its supply'), findsOneWidget);

    expect(counts(tester, t.monaFileLeavesOut), {
      'Schedules with days off, dose steps or times that differ by weekday':
          '1',
      'Schedules with the route “Nasal” or “Other”': '1',
      'Schedules without an amount': '1',
      'Doses with the route “Nasal” or “Other”': '1',
      'Intravenous doses': '1',
      'Doses without an amount': '1',
      'Doses with waste counted in clicks or doses': '1',
      'Supplies with the route “Nasal” or “Other”': '2',
      'Pens that count doses or clicks': '2',
      'Supplies without an amount': '1',
    });
    for (final name in [
      'Drops for the nose',
      'Only a reminder',
      'Nothing typed',
    ]) {
      expect(find.text(name), findsOneWidget);
    }

    expect(counts(tester, t.monaFileLacks), {
      'Pauses, ends and changes of schedules': '4',
      'Notes of schedules': '1',
      'Colors of schedules': '1',
      'Schedules with an end date, a meal, a draw, a group of sites '
          'or a kind of injection': '5',
      t.importSkippedDoses: '3',
      t.importIntakeDetails: '2',
      'Doses from two vials, Mona only gets the first': '1',
      'Groups of sites': '2',
      t.importVials: '4',
      'Pen details': '2',
      'Spray details': '1',
      'Details of tablets and other pieces': '1',
      'Powders': '2',
      t.importLiquids: '2',
      t.batches: '1',
      t.importSectionVolumeAdjustments: '2',
      'Notes of supplies and packs': '3',
      t.labOtherValues: '5',
      t.symptoms: '2',
      t.symptomChecks: '2',
      t.progressPhotos: '2',
      t.importFiles: '5',
      'Weight and body values': '12',
      t.meals: '2',
      'Compounds you added or changed': '5',
      'Typed half-lives': '3',
    });
    expect(find.text(t.monaFileLacksSettings), findsOneWidget);
    expect(find.text(t.monaFileLacksPeople), findsNothing);
    expect(shared, isEmpty);
  });

  testWidgets('writes the file only after the tap', (tester) async {
    await open(tester, diary: everything);
    final before = await tester.runAsync(() => db.dump());
    final cache = Directory(await tester
        .runAsync(() async => (await getTemporaryDirectory()).path) as String);
    expect(cache.listSync(), isEmpty);

    await save(tester);

    final file = File((shared.single['paths'] as List).single as String);
    expect(shared.single['mimeTypes'], ['application/json']);
    expect(shared.single['subject'], startsWith('mona_backup_'));
    expect(basename(file.path), shared.single['subject']);
    final data = (jsonDecode(file.readAsStringSync()) as Map)['data'] as Map;
    expect({
      for (final it in data.entries) it.key: (it.value as List).length
    }, {
      'medication_intakes': 20,
      'medication_schedules': 8,
      'supply_items': 17,
      'blood_tests': 3,
    });
    expect(find.byType(ExportForMonaPage), findsNothing);
    expect(find.text(t.backupSaved), findsOneWidget);
    expect(await tester.runAsync(() => db.dump()), before);
  });

  testWidgets('stays when nothing was saved', (tester) async {
    answer = () => '';
    await open(tester, diary: everything);
    await save(tester);
    expect(shared, hasLength(1));
    expect(find.byType(ExportForMonaPage), findsOneWidget);
    expect(find.text(t.backupSaved), findsNothing);
    expect(canSave(tester), isTrue);
  });

  testWidgets('says when saving failed, and lets somebody try again',
      (tester) async {
    answer = () => throw PlatformException(code: 'full');
    await open(tester, diary: everything);
    await save(tester);
    expect(find.textContaining('full'), findsOneWidget);
    expect(find.text(t.backupSaved), findsNothing);
    answer = () => 'saved';
    await save(tester);
    expect(shared, hasLength(2));
    expect(find.byType(ExportForMonaPage), findsNothing);
  });

  testWidgets('two taps write one file', (tester) async {
    final isSaved = Completer<String>();
    answer = () => isSaved.future;
    await open(tester, diary: everything);
    await tester.tap(find.byKey(_confirm));
    await tester.tap(find.byKey(_confirm));
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump();
    }
    expect(canSave(tester), isFalse);
    expect(shared, hasLength(1));
    isSaved.complete('saved');
    await settle(tester);
    expect(find.byType(ExportForMonaPage), findsNothing);
  });

  testWidgets('has nothing to save from an empty diary', (tester) async {
    await open(tester);
    expect(find.textContaining(t.monaFileEmpty, findRichText: true),
        findsOneWidget);
    expect(counts(tester, t.monaFileHolds).values, everyElement('0'));
    expect(counts(tester, t.monaFileLacks), isEmpty);
    expect(find.text(t.monaFileLeavesOut), findsNothing);
    expect(canSave(tester), isFalse);
  });

  testWidgets('says when the diary could not be read', (tester) async {
    await open(tester, diary: () async {
      await db.insert('medication_schedules',
          {...aMedicationSchedule(id: 1).toMap(), 'scheduling': 'broken'});
    });
    expect(find.textContaining('Failed to export'), findsOneWidget);
    expect(canSave(tester), isFalse);
  });

  for (final isTheirs in [false, true]) {
    testWidgets(
        'holds only ${isTheirs ? 'their' : 'your'} diary and names the others',
        (tester) async {
      await open(tester, other: 'Alex', isTheirs: isTheirs, diary: () async {
        await db.insert(
            'medication_schedules', aMedicationSchedule(id: 1).toMap());
      });
      final own = isTheirs ? 'Alex' : t.you;
      final others = [if (isTheirs) t.you else 'Alex', 'Robin'];
      final holds = t.monaFileHoldsDiaryOf(name: own);
      expect(counts(tester, holds)[t.schedules], isTheirs ? '0' : '1');
      expect(
        tester
            .widgetList<TappableListTile>(find.descendant(
              of: find.widgetWithText(TitledCard, t.monaFileLacksPeople),
              matching: find.byType(TappableListTile),
            ))
            .map((tile) => tile.title),
        unorderedEquals(others),
      );
    });
  }

  testWidgets('opens from the tile below “Back up”', (tester) async {
    await open(
      tester,
      diary: everything,
      page: const Scaffold(body: DataManagement()),
    );
    final tiles = tester
        .widgetList<TappableListTile>(find.byType(TappableListTile))
        .map((tile) => tile.key)
        .toList();
    const tile = ValueKey('exportForMonaTile');
    expect(
        tiles.indexOf(tile), tiles.indexOf(const ValueKey('backUpTile')) + 1);
    expect(find.text(t.exportForMonaDescription), findsOneWidget);
    await tester.ensureVisible(find.byKey(tile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.exportForMona));
    await settle(tester);
    expect(find.byType(ExportForMonaPage), findsOneWidget);
    expect(shared, isEmpty);
  });

  testWidgets('TalkBack reads every count with what it counts', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, diary: everything);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    expect(find.bySemanticsLabel('Intravenous doses\n1'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^${t.bloodTestsTitle}\n3')),
        findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel(t.exportDataTitle)),
      isSemantics(
        label: t.exportDataTitle,
        isButton: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  for (final language in ['en', 'de']) {
    for (final width in [320.0, 412.0]) {
      for (final scale in [1.0, 2.0]) {
        for (final brightness in Brightness.values) {
          testWidgets('$language, $width dp, $scale, ${brightness.name}',
              (tester) async {
            LocaleSettings.setLocaleRawSync(language);
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = Size(width, 800);
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.reset);
            addTearDown(
                tester.platformDispatcher.clearTextScaleFactorTestValue);
            final picture = GlobalKey();
            await open(
              tester,
              diary: everything,
              brightness: brightness,
              picture: picture,
            );

            Future<void> check(String part) async {
              expect(tester.takeException(), isNull, reason: part);
              expect(cutTexts(tester), isEmpty, reason: part);
              expect(
                brokenWords(tester).where((it) => !it.contains('\u00AD')),
                isEmpty,
                reason: part,
              );
              if (Platform.environment['PICTURES'] case final folder?) {
                await tester.runAsync(() async {
                  final image = await (picture.currentContext!
                          .findRenderObject()! as RenderRepaintBoundary)
                      .toImage(pixelRatio: 2);
                  final png =
                      await image.toByteData(format: ImageByteFormat.png);
                  File('$folder/mona_${part}_${language}_${width.toInt()}_'
                          '${scale.toInt()}_${brightness.name}.png')
                      .writeAsBytesSync(png!.buffer.asUint8List());
                });
              }
            }

            final list = find.byType(SingleChildScrollView);
            final position = tester
                .state<ScrollableState>(find
                    .descendant(of: list, matching: find.byType(Scrollable))
                    .first)
                .position;
            await check('top');
            position.jumpTo(position.maxScrollExtent / 2);
            await tester.pumpAndSettle();
            await check('middle');
            position.jumpTo(position.maxScrollExtent);
            await tester.pumpAndSettle();
            await check('end');
            expect(
              tester.getRect(find.text(t.monaFileLacksSettings)).bottom,
              lessThan(tester.getRect(find.byKey(_confirm)).top),
            );
          });
        }
      }
    }
  }
}
