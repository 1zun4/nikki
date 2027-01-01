import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/intake_time_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/home_page.dart';
import 'package:mona/ui/views/home/settings/schedules/edit_schedule/edit_schedule_main_info.dart';
import 'package:mona/ui/views/home/settings/schedules/new_schedule_main_info_page.dart';
import 'package:mona/ui/views/home/settings/schedules/schedule_page.dart';
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:mona/ui/views/supplies/bottle_page.dart';
import 'package:mona/ui/views/supplies/mix_page.dart';
import 'package:mona/ui/views/supplies/new_counted_item_page.dart';
import 'package:mona/ui/views/supplies/new_vial_page.dart';
import 'package:mona/ui/views/supplies/pharmacy_page.dart';
import 'package:mona/ui/views/supplies/vial_details_page.dart';
import 'package:mona/ui/views/supplies/vial_page.dart';
import 'package:mona/util/fractions.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../schedule_table.dart' show mg;
import '../vials.dart';
import 'legible_texts.dart';

const _tirzepatide = Molecule(name: 'Tirzepatide', massUnit: 'mg');

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  final now = DateTime(2026, 6, 10, 12);

  late Database db;
  late PreferencesService preferences;
  late MedicationScheduleProvider schedules;
  late MedicationIntakeProvider intakes;
  late SupplyItemProvider supplies;
  late ScheduleStateProvider states;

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

  final schedule = MedicationSchedule(
    id: 1,
    name: 'Testide',
    dose: mg('2.5'),
    scheduling: const IntervalDaysSchedule(
      intervalDays: 7,
      notificationTimes: [TimeOfDay(hour: 8, minute: 0)],
    ),
    startDate: Date(year: 2026, month: 6, day: 10),
    molecule: _tirzepatide,
    administrationRoute: AdministrationRoute.injection,
    dosingBasis: DosingBasis.mass,
  );

  setUp(() async {
    LocaleSettings.setLocaleRawSync('en');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_timezone'),
            (_) async => {'identifier': 'Europe/Paris'});
    SharedPreferences.setMockInitialValues({});
    db = await VialDiary.fastDatabase();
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
    await schedules.add(schedule);
  });

  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  Widget wrap(
    Widget child, {
    GlobalKey? picture,
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) =>
      MultiProvider(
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
          key: UniqueKey(),
          theme: ThemeData(
            brightness: brightness,
            colorSchemeSeed: Colors.pink,
          ),
          builder: (context, inner) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: withMaterialUiTheme(
              scheme: Theme.of(context).colorScheme,
              child: inner!,
            ),
          ),
          home: RepaintBoundary(key: picture, child: child),
        ),
      );

  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)));
      await tester.idle();
    }
    await tester.pumpAndSettle();
  }

  Finder key(String name) => find.byKey(ValueKey(name)).first;

  Future<void> tapKey(WidgetTester tester, String name) async {
    await tester.ensureVisible(key(name));
    await tester.pumpAndSettle();
    await tester.tap(key(name));
    await flush(tester);
  }

  Future<void> type(WidgetTester tester, String name, String text) async {
    await tester.ensureVisible(key(name));
    await tester.pumpAndSettle();
    await tester.enterText(key(name), text);
    await tester.pumpAndSettle();
  }

  Future<void> run(
    WidgetTester tester,
    Future<void> Function() prepare,
    Future<void> Function() body,
  ) =>
      withClock(Clock.fixed(now), () async {
        await tester.runAsync(prepare);
        await body();
      });

  Future<void> show(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(wrap(Builder(
      builder: (context) => TextButton(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => page)),
        child: const Text('open'),
      ),
    )));
    await tester.tap(find.text('open'));
    await flush(tester);
  }

  Vial vial(String name, VialStage stage, {String? note}) => Vial(
        id: 0,
        stage: stage,
        name: name,
        molecule: _tirzepatide,
        administrationRoute: AdministrationRoute.injection,
        amount: mg('10'),
        startStrength: stage == VialStage.powder ? null : '5'.toFraction,
        note: note,
      );

  Future<void> fill({String? note}) async {
    for (final it in [
      vial('Ready vial', VialStage.inUse, note: note),
      vial('Dry vial', VialStage.powder, note: note),
      Vial(
        id: 0,
        stage: VialStage.inUse,
        name: 'Tablets',
        molecule: _tirzepatide,
        administrationRoute: AdministrationRoute.oral,
        amount: mg('100'),
        startStrength: '10'.toFraction,
        note: note,
      ),
    ]) {
      expect(await supplies.changeVials((store) => store.addVials(it)), isNull);
    }
    await supplies.changeVials((store) async {
      await store.addBottles(MixingLiquid(
        id: 0,
        volume: mg('30'),
        brand: 'Example water',
        note: note,
      ));
      return null;
    });
    await states.setState(ScheduleState(scheduleId: 1, note: note));
  }

  MedicationSupplyItem named(String name) =>
      supplies.medicationItems.singleWhere((item) => item.name == name);

  final pages = <String, Widget Function()>{
    'schedule': () => SchedulePage(scheduleId: 1),
    'vial': () => VialPage(id: named('Ready vial').id),
    'tablets': () => VialPage(id: named('Tablets').id),
    'powder': () => MixPage(powder: supplies.powders.single),
    'bottle': () => BottlePage(bottle: supplies.bottles.single.$1),
  };
  final forms = <String, Widget Function()>{
    'scheduleForm': () => EditScheduleMainInfoPage(schedule: schedule),
    'newSchedule': () => const NewScheduleMainInfoPage(),
    'vialForm': () => VialDetailsPage(
          vial: supplies.historyOf(named('Ready vial').id)!.vial!,
          name: 'Ready vial',
          hasSyringe: true,
        ),
    'powderForm': () =>
        VialDetailsPage(vial: supplies.powders.single, name: 'Dry vial'),
    'newVial': () => const NewVialPage(),
    'newTablets': () =>
        const NewCountedItemPage(route: AdministrationRoute.oral),
    'newBottle': () => const BottlePage(),
  };

  testWidgets('a note is typed, shown, changed and taken away', (tester) async {
    await run(tester, fill, () async {
      for (final (form, field, button, page) in [
        ('scheduleForm', 'editScheduleNote', 'editScheduleSave', 'schedule'),
        ('vialForm', 'vialNote', 'vialDetailsSave', 'vial'),
        ('powderForm', 'vialNote', 'vialDetailsSave', 'powder'),
        ('bottle', 'bottleNote', 'bottleSave', 'bottle'),
      ]) {
        final open = forms[form] ?? pages[form]!;
        for (final note in ['Keep upright\nAsk in May', 'Only this', '']) {
          await show(tester, open());
          await type(tester, field, ' $note ');
          await tapKey(tester, button);
          await show(tester, pages[page]!());
          for (final shown in ['Keep upright\nAsk in May', 'Only this']) {
            expect(
                find.text(shown), note == shown ? findsOneWidget : findsNothing,
                reason: '$page: $note');
          }
          expect(
            find.text('Notes'),
            note.isEmpty && page != 'bottle' ? findsNothing : findsOneWidget,
            reason: '$page: $note',
          );
        }
      }
      expect(
        (await tester.runAsync(
            () => db.query('nikki_schedule_states', where: 'id = 1')))!,
        isEmpty,
      );
      expect(supplies.bottles.single.$1.note, isNull);
    });
  });

  testWidgets('a note of a new schedule is stored with it', (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const NewScheduleMainInfoPage());
      await type(tester, 'newScheduleName', 'Second');
      await tapKey(tester, 'moleculeField');
      await tester.enterText(key('compoundSearch'), 'Tirzepatide');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Tirzepatide').first);
      await flush(tester);
      await tester
          .tap(find.byType(DropdownButtonFormField<AdministrationRoute>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Injection').last);
      await tester.pumpAndSettle();
      await type(tester, 'newScheduleAmount', '1');
      await type(tester, 'newScheduleNote', ' Take it with breakfast ');
      await tapKey(tester, 'newScheduleNext');
      await tapKey(tester, 'schedulingTypePicker');
      await tester.tap(find.text('As needed').last);
      await tester.pumpAndSettle();
      await tapKey(tester, 'newScheduleSave');
      final second =
          schedules.schedules.singleWhere((it) => it.name == 'Second');
      expect(states.regimenOf(second).state.note, 'Take it with breakfast');
    });
  });

  testWidgets('a note of a new bottle stands on each of them', (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const BottlePage());
      await type(tester, 'bottleVolume', '30');
      await type(tester, 'bottleNote', 'From the corner shop');
      await tapKey(tester, 'bottleSave');
      expect(supplies.bottles.single.$1.note, 'From the corner shop');
    });
  });

  testWidgets('a note survives other changes', (tester) async {
    await run(tester, () => fill(note: 'Mine'), () async {
      await tester.runAsync(() async {
        final powder = supplies.powders.single;
        await supplies.changeVials((store) => store.mix(
              powder,
              [
                VialLiquid(
                  id: 5,
                  vialId: powder.id,
                  volume: '2'.toFraction,
                  time: DateTime(2026, 6, 10, 11),
                ),
              ],
              mixedOn: DateTime(2026, 6, 10, 11),
            ));
        final item = named('Ready vial');
        await supplies.changeVials((store) => store.adjust(item.id,
            left: mg('4'), reason: AdjustmentReason.counted));
        await supplies.changeVials((store) async {
          for (final part in supplies.stock) {
            await store.markEmpty(part);
          }
          return null;
        });
      });
      expect(
        const ScheduleState(scheduleId: 1, note: 'Mine'),
        isNot(const ScheduleState(scheduleId: 1, note: 'Yours')),
      );
      await tester.runAsync(() => states.setMealTiming(1, MealTiming.withMeal));
      for (final row in [
        ...(await tester.runAsync(() => db.query('nikki_vials')))!,
        ...(await tester.runAsync(() => db.query('nikki_mixing_liquids')))!,
        ...(await tester.runAsync(() => db.query('nikki_schedule_states')))!,
      ]) {
        expect(row['note'], 'Mine', reason: '$row');
      }
    });
  });

  testWidgets('a note stands on its own page and nowhere else', (tester) async {
    await run(tester, () => fill(note: 'Keep upright'), () async {
      for (final MapEntry(key: name, value: page) in pages.entries) {
        await show(tester, page());
        expect(find.text('Keep upright'), findsOneWidget, reason: name);
      }
      for (final page in [
        HomePage(),
        const PharmacyPage(),
        TakeMedicationPage(schedule),
      ]) {
        await show(tester, page);
        expect(find.text('Keep upright'), findsNothing, reason: '$page');
      }
    });
  });

  for (final language in ['en', 'de']) {
    for (final brightness in Brightness.values) {
      testWidgets('notes fit every size in $language, ${brightness.name}',
          (tester) async {
        LocaleSettings.setLocaleRawSync(language);
        addTearDown(tester.view.reset);
        final note = language == 'en'
            ? 'Keep upright in the door of the fridge.\nAsk for the longer needle next time.'
            : 'Aufrecht in der Kühlschranktür lagern.\nNächstes Mal nach der längeren Nadel fragen.';
        await run(tester, () => fill(note: note), () async {
          for (final (width, scale) in [
            (320.0, 1.0),
            (320.0, 2.0),
            (412.0, 1.0),
            (412.0, 2.0),
          ]) {
            tester.view
              ..physicalSize = Size(width, 2600)
              ..devicePixelRatio = 1;
            for (final MapEntry(key: name, value: page)
                in {...pages, ...forms}.entries) {
              final picture = GlobalKey();
              await tester.pumpWidget(const SizedBox());
              await tester.pumpWidget(wrap(page(),
                  textScale: scale, picture: picture, brightness: brightness));
              await flush(tester);
              if (Platform.environment['PICTURES'] case final folder?) {
                await tester.runAsync(() async {
                  final image = await (picture.currentContext!
                          .findRenderObject()! as RenderRepaintBoundary)
                      .toImage();
                  final png =
                      await image.toByteData(format: ImageByteFormat.png);
                  File('$folder/${name.replaceAll(' ', '_')}_${language}_${brightness.name}_'
                          '${width.toInt()}_${scale.toInt()}.png')
                      .writeAsBytesSync(png!.buffer.asUint8List());
                });
              }
              final reason = '$name at $width dp and $scale';
              expect(tester.takeException(), isNull, reason: reason);
              expect(cutTexts(tester).intersection({note, t.notes}), isEmpty,
                  reason: reason);
              expect(find.text(note),
                  name.startsWith('new') ? findsNothing : findsOneWidget,
                  reason: reason);
            }
          }
        });
      }, timeout: const Timeout(Duration(minutes: 3)));
    }
  }
}
