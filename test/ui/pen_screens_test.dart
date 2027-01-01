import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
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
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/views/supplies/adjust_vial_page.dart';
import 'package:mona/ui/views/supplies/counted_start_page.dart';
import 'package:mona/ui/views/supplies/edit_item_page.dart';
import 'package:mona/ui/views/supplies/new_counted_item_page.dart';
import 'package:mona/ui/views/supplies/new_item_page.dart';
import 'package:mona/ui/views/supplies/pharmacy_page.dart';
import 'package:mona/ui/views/supplies/vial_drawing.dart';
import 'package:mona/ui/views/supplies/vial_liquid_page.dart';
import 'package:mona/ui/views/supplies/vial_page.dart';
import 'package:mona/ui/widgets/collapsible_facts_card.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/fractions.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../fixtures.dart';
import '../schedule_table.dart' show mg;
import '../vials.dart';

const _tirzepatide = Molecule(name: 'Tirzepatide', massUnit: 'mg');
const _clicks = Molecule(name: 'Tirzepatide', massUnit: 'pieces');
const _daily = DailySchedule(intakeTimes: [TimeOfDay(hour: 8, minute: 0)]);
const _brokenBefore = {'Regelmäßigkeit'};
const _nbsp = '\u00A0';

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
  final topics = [
    for (final name in ['tirzepatide', 'glp_1'])
      FactTopicMapper.fromJson(
          File('assets/facts/$name.json').readAsStringSync()),
  ];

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

  MedicationSchedule scheduleBy(AdministrationRoute route,
          {String dose = '2.4'}) =>
      MedicationSchedule(
        id: route.index + 1,
        name: 'By ${route.name}',
        dose: mg(dose),
        scheduling: _daily,
        startDate: Date(year: 2026, month: 6, day: 10),
        molecule: _tirzepatide,
        administrationRoute: route,
        dosingBasis: DosingBasis.mass,
      );
  final injected = scheduleBy(AdministrationRoute.injection);
  final sprayed = scheduleBy(AdministrationRoute.intranasal, dose: '1');
  final swallowed = scheduleBy(AdministrationRoute.oral, dose: '10');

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
    for (final schedule in [injected, sprayed, swallowed]) {
      await schedules.add(schedule);
    }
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
          ChangeNotifierProvider(create: (_) => FactProvider(topics: topics)),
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

  Future<void> pickCompound(WidgetTester tester, String name) async {
    await tapKey(tester, 'moleculeField');
    await tester.enterText(key('compoundSearch'), name);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, name).first);
    await flush(tester);
  }

  String textOf(WidgetTester tester, String name) =>
      tester.widget<TextField>(key(name)).controller!.text;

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

  Future<void> add(
    String name,
    String amount,
    String strength, {
    PenKind? pen,
    String? sprayVolume,
    Molecule molecule = _tirzepatide,
    AdministrationRoute route = AdministrationRoute.injection,
  }) async =>
      expect(
        await supplies.changeVials((store) => store.addVials(Vial(
              id: 0,
              stage: VialStage.inUse,
              name: name,
              molecule: molecule,
              administrationRoute: route,
              amount: mg(amount),
              startStrength: strength.toFraction,
              pen: pen,
              sprayVolume: sprayVolume?.toFraction,
              brand: 'Example Pharma',
              expiresOn: Date(year: 2027, month: 1, day: 31),
            ))),
        isNull,
      );

  MedicationSupplyItem named(String name) =>
      supplies.medicationItems.singleWhere((item) => item.name == name);

  Future<void> pick(WidgetTester tester, String field, String option) async {
    await tapKey(tester, field);
    await tester.tap(find.byKey(ValueKey(option)).last);
    await tester.pumpAndSettle();
  }

  Future<void> fillAll() async {
    await add('Volume pen', '15', '5', pen: PenKind.volume);
    await add('Dose pen', '10', '2.4', pen: PenKind.doses);
    await add('Click pen', '15', '0.05', pen: PenKind.clicks);
    await add('Bare pen', '300', '1', pen: PenKind.clicks, molecule: _clicks);
    await add('Spray', '12', '0.1',
        sprayVolume: '0.1', route: AdministrationRoute.intranasal);
    await add('Tablets', '1000', '10', route: AdministrationRoute.oral);
  }

  testWidgets('a pen by clicks from its page to its dose', (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, NewItemPage());
      await tapKey(tester, 'newItemPen');
      await pickCompound(tester, 'Tirzepatide');
      await pick(tester, 'penKind', 'penKind_clicks');
      await type(tester, 'countedCount', '300');
      expect(find.text('Counts clicks only'), findsOneWidget);
      expect(find.textContaining('does not fit a dose in mg'), findsOneWidget);
      await type(tester, 'countedAmount', '15');
      expect(find.text('0.05${_nbsp}mg/\u200Bclick'), findsOneWidget);
      expect(find.byKey(const ValueKey('syringeSize')), findsNothing);
      await tapKey(tester, 'newCountedAdd');

      final pen = supplies.medicationItems.single;
      expect(supplies.historyOf(pen.id)!.pen, PenKind.clicks);
      expect(supplies.contentsOf(pen).volume.value, '300'.toFraction);

      await show(tester, TakeMedicationPage(injected));
      expect(find.text('To take'), findsOneWidget);
      expect(find.text('48 clicks'), findsOneWidget);
      expect(find.byKey(const ValueKey('syringeSize')), findsNothing);
      await tapKey(tester, 'enterCount');
      await tester.enterText(find.byType(TextField).last, '50');
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(textOf(tester, 'takenAmount'), '2.5');
      expect(find.text('50 clicks'), findsOneWidget);
      await tapKey(tester, 'takeIntakeSubmit');
      await tester.pump(const Duration(seconds: 2));
      await flush(tester);
      expect(intakes.takenIntakes.single.takenDose, mg('2.5'));
      expect(named(pen.name).remainingDose, mg('12.5'));
    });
  });

  testWidgets('the other kinds are entered by what is on the pack',
      (tester) async {
    await run(tester, () async {}, () async {
      for (final (tile, kind, count, amount, strength, total) in [
        ('newItemPen', 'volume', '3', '15', '5${_nbsp}mg/\u2060mL', '15'),
        ('newItemPen', 'doses', '4', '2.5', '2.5${_nbsp}mg/\u200Bdose', '10'),
        (
          'newItemNasalSpray',
          null,
          '120',
          '0.1',
          '0.1${_nbsp}mg/\u200Bspray',
          '12'
        ),
        (
          'newItemTablets',
          null,
          '100',
          '25',
          '25${_nbsp}mg/\u200Bpiece',
          '2500'
        ),
      ]) {
        final before = supplies.medicationItems.toSet();
        await show(tester, NewItemPage());
        await tapKey(tester, tile);
        await pickCompound(tester, 'Tirzepatide');
        if (kind != null) await pick(tester, 'penKind', 'penKind_$kind');
        await type(tester, 'countedCount', count);
        await type(tester, 'countedAmount', amount);
        expect(find.text(strength), findsOneWidget, reason: strength);
        await tapKey(tester, 'newCountedAdd');
        final item =
            supplies.medicationItems.singleWhere((it) => !before.contains(it));
        expect(item.totalDose, mg(total));
        expect(supplies.contentsOf(item).volume.value, count.toFraction);
        expect(
          item.administrationRoute,
          switch (tile) {
            'newItemPen' => AdministrationRoute.injection,
            'newItemNasalSpray' => AdministrationRoute.intranasal,
            _ => AdministrationRoute.oral,
          },
        );
      }
    });
  });

  testWidgets('one in use is entered with what is left in it', (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, NewItemPage());
      await tapKey(tester, 'newItemPen');
      await pickCompound(tester, 'Tirzepatide');
      await pick(tester, 'penKind', 'penKind_doses');
      await type(tester, 'countedCount', '4');
      await type(tester, 'countedAmount', '2.5');
      await type(tester, 'countedLeft', '5');
      expect(find.text('More than it ever held'), findsOneWidget);
      expect(
        tester.widget<ModelForm>(find.byType(ModelForm)).isFormValid,
        isFalse,
      );
      await type(tester, 'countedLeft', '3');
      await tapKey(tester, 'newCountedAdd');

      final pen = supplies.medicationItems.single;
      expect([pen.totalDose, pen.remainingDose], [mg('10'), mg('7.5')]);
      expect(supplies.contentsOf(pen).volume.value, '3'.toFraction);
      expect(supplies.historyOf(pen.id)!.adjustments.single.reason, 'counted');
      expect(supplies.stock.single.isUnopened, isFalse);

      await show(
          tester, const NewCountedItemPage(route: AdministrationRoute.oral));
      expect(key('countedLeft'), findsOneWidget);
      await tapKey(tester, 'vialReserve');
      expect(find.byKey(const ValueKey('countedLeft')), findsNothing);
      await tapKey(tester, 'vialReserve');
      await pickCompound(tester, 'Tirzepatide');
      await type(tester, 'countedCount', '30');
      await type(tester, 'countedAmount', '5');
      await type(tester, 'countedLeft', '12');
      await type(tester, 'vialCount', '2');
      expect(find.byKey(const ValueKey('countedLeft')), findsNothing);
      await tapKey(tester, 'newCountedAdd');
      expect(
        [
          for (final it in supplies.medicationItems)
            if (it.administrationRoute == AdministrationRoute.oral)
              it.remainingDose,
        ],
        [mg('150'), mg('150')],
      );
    });
  });

  testWidgets('another one like this is full and keeps its kind',
      (tester) async {
    await run(tester, () async {
      await fillAll();
      await MedicationIntakeManager(intakes, supplies, preferences)
          .takeMedication(
        takenDose: mg('2.4'),
        takenDateTime: DateTime(2026, 6, 9, 8).toUtc(),
        medicationItem: named('Click pen'),
        schedule: injected,
      );
    }, () async {
      for (final name in [
        'Volume pen',
        'Dose pen',
        'Click pen',
        'Bare pen',
        'Spray',
        'Tablets',
      ]) {
        final before = named(name);
        final history = supplies.historyOf(before.id)!;
        await show(tester, VialPage(id: before.id));
        await tapKey(tester, 'anotherLikeThis');
        expect(textOf(tester, 'vialBrand'), 'Example Pharma');
        await tapKey(tester, 'newCountedAdd');
        final copy = supplies.medicationItems
            .singleWhere((it) => it.name == name && it.id != before.id);
        final copied = supplies.historyOf(copy.id)!;
        expect(copy.remainingDose, before.totalDose, reason: name);
        expect(copied.start.strength, history.start.strength, reason: name);
        expect(copied.pen, history.pen, reason: name);
        expect(copied.vial!.sprayVolume, history.vial!.sprayVolume);
        expect(copied.vial!.expiresOn, isNull);
        expect(copy.administrationRoute, before.administrationRoute);
        expect(copy.molecule, before.molecule);
      }
    });
  });

  testWidgets('a pen that does not match says why and is repaired',
      (tester) async {
    await run(tester, () async {
      await add('Bare pen', '300', '1', pen: PenKind.clicks, molecule: _clicks);
    }, () async {
      final id = named('Bare pen').id;
      await show(tester, TakeMedicationPage(injected));
      expect(
        find.text('It counts clicks only, your dose is in mg. '
            'Add the amount in the pen.'),
        findsOneWidget,
      );
      await tapKey(tester, 'repairSupply_$id');
      expect(textOf(tester, 'countedCount'), '300');
      expect(textOf(tester, 'countedAmount'), isEmpty);
      await type(tester, 'countedAmount', '15');
      await tapKey(tester, 'countedStartSave');
      expect(named('Bare pen').molecule, _tirzepatide);
      expect(named('Bare pen').totalDose, mg('15'));
      expect(find.byKey(ValueKey('repairSupply_$id')), findsNothing);
      expect(find.text('48 clicks'), findsOneWidget);
    });
  });

  testWidgets('leaving the repair without saving chooses nothing',
      (tester) async {
    await run(tester, () async {
      await add('Bare pen', '300', '1', pen: PenKind.clicks, molecule: _clicks);
    }, () async {
      final id = named('Bare pen').id;
      await show(tester, TakeMedicationPage(injected));
      await tapKey(tester, 'repairSupply_$id');
      await tester.tap(find.byType(CloseButton).last);
      await tester.pumpAndSettle();
      expect(find.byKey(ValueKey('repairSupply_$id')), findsOneWidget);
      expect(find.text('Choose an item'), findsOneWidget);
    });
  });

  testWidgets('mg are never taken for IU', (tester) async {
    const inUnits = Molecule(name: 'Tirzepatide', massUnit: 'IU');
    await run(tester, () async {
      await add('Click pen', '15', '0.05', pen: PenKind.clicks);
    }, () async {
      final id = named('Click pen').id;
      await show(tester, CountedStartPage(itemId: id, wanted: inUnits));
      expect(textOf(tester, 'countedCount'), '300');
      expect(textOf(tester, 'countedAmount'), isEmpty);
    });
  });

  testWidgets('a pen with doses says why its unit stays', (tester) async {
    await run(tester, () async {
      await add('Click pen', '15', '0.05', pen: PenKind.clicks);
      await MedicationIntakeManager(intakes, supplies, preferences)
          .takeMedication(
        takenDose: mg('2.4'),
        takenDateTime: DateTime(2026, 6, 9, 8).toUtc(),
        medicationItem: named('Click pen'),
        schedule: injected,
      );
    }, () async {
      await show(tester,
          CountedStartPage(itemId: named('Click pen').id, wanted: _clicks));
      expect(find.textContaining('mark this one as discarded'), findsOneWidget);
      expect(find.byKey(const ValueKey('penKind')), findsNothing);
      await tapKey(tester, 'countedStartSave');
      expect(named('Click pen').molecule, _tirzepatide);
    });
  });

  testWidgets('waste stays when the supply is removed', (tester) async {
    await run(tester, () async {
      await add('Volume pen', '15', '5', pen: PenKind.volume);
    }, () async {
      await show(tester, TakeMedicationPage(injected));
      await tester.ensureVisible(find.text('Add wasted amount'));
      await tester.tap(find.text('Add wasted amount'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '0.1');
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('0.1 mL'), findsOneWidget);
      await tester.ensureVisible(find.byIcon(Symbols.close_rounded).last);
      await tester.tap(find.byIcon(Symbols.close_rounded).last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('drawAmount')), findsNothing);
      expect(find.text('0.1 mL'), findsOneWidget);
    });
  });

  testWidgets('only a vial is drawn as a vial', (tester) async {
    await run(tester, () async {
      await fillAll();
      await add('A vial', '10', '5');
    }, () async {
      for (final item in supplies.medicationItems) {
        await show(tester, VialPage(id: item.id));
        expect(find.byType(VialDrawing),
            item.name == 'A vial' ? findsOneWidget : findsNothing,
            reason: item.name);
      }
    });
  });

  testWidgets('waste of a dose is dropped with another pen', (tester) async {
    await run(tester, () async {
      await add('Click pen', '15', '0.05', pen: PenKind.clicks);
      await add('Volume pen', '15', '5', pen: PenKind.volume);
      await MedicationIntakeManager(intakes, supplies, preferences)
          .takeMedication(
        takenDose: mg('2.4'),
        takenDateTime: DateTime(2026, 6, 9, 8).toUtc(),
        medicationItem: named('Click pen'),
        schedule: injected,
        wastedAmount: mg('2'),
      );
    }, () async {
      await show(tester, EditIntakePage(intakes.takenIntakes.single));
      expect(find.text('2 clicks'), findsOneWidget);
      await tester.ensureVisible(find.text('Choose an item'));
      await tester.tap(find.text('Choose an item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Volume pen').last);
      await tester.pumpAndSettle();
      expect(find.text('2 mL'), findsNothing);
      await tapKey(tester, 'editIntakeSave');
      await flush(tester);
      expect(named('Volume pen').remainingDose, mg('12.6'));
      expect(named('Click pen').remainingDose, mg('15'));
    });
  });

  testWidgets('units of a pen by volume become its mg', (tester) async {
    await run(tester, () async {
      await add('Volume pen', '15', '5', pen: PenKind.volume);
    }, () async {
      await show(tester, TakeMedicationPage(injected));
      await tapKey(tester, 'enterCount');
      await tester.enterText(find.byType(TextField).last, '20');
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(textOf(tester, 'takenAmount'), '1');
    });
  });

  testWidgets('numbers are not kept for what counts differently',
      (tester) async {
    await run(tester, () async {}, () async {
      await show(tester,
          const NewCountedItemPage(route: AdministrationRoute.injection));
      await pickCompound(tester, 'Tirzepatide');
      await type(tester, 'countedCount', '3');
      await type(tester, 'countedAmount', '15');
      await pick(tester, 'penKind', 'penKind_clicks');
      expect(textOf(tester, 'countedCount'), isEmpty);
      expect(textOf(tester, 'countedAmount'), isEmpty);
      await type(tester, 'countedAmount', '15');
      await pickCompound(tester, 'HCG');
      expect(textOf(tester, 'countedAmount'), isEmpty);
    });
  });

  testWidgets('waste follows what is counted', (tester) async {
    await run(tester, () async {
      await add('Click pen', '15', '0.05', pen: PenKind.clicks);
      await add('Volume pen', '15', '5', pen: PenKind.volume);
    }, () async {
      await show(tester, TakeMedicationPage(injected));
      expect(find.text('Set dead space'), findsNothing);
      final isClicks = find.text('48 clicks').evaluate().isNotEmpty;
      await tester.ensureVisible(find.text('Add wasted amount'));
      await tester.tap(find.text('Add wasted amount'));
      await tester.pumpAndSettle();
      expect(find.text(isClicks ? 'clicks' : 'mL'), findsWidgets);
      await tester.enterText(find.byType(TextField).last, '2');
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text(isClicks ? '2 clicks' : '2 mL'), findsOneWidget);
      await tester.ensureVisible(find.text('Choose an item'));
      await tester.tap(find.text('Choose an item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(isClicks ? 'Volume pen' : 'Click pen').last);
      await tester.pumpAndSettle();
      expect(find.text('Add wasted amount'), findsOneWidget);
    });
  });

  testWidgets('the dose of a deleted pen keeps its lost clicks',
      (tester) async {
    await run(tester, () async {
      await add('Click pen', '15', '0.05', pen: PenKind.clicks);
      await MedicationIntakeManager(intakes, supplies, preferences)
          .takeMedication(
        takenDose: mg('2.4'),
        takenDateTime: DateTime(2026, 6, 9, 8).toUtc(),
        medicationItem: named('Click pen'),
        schedule: injected,
        wastedAmount: mg('2'),
      );
      await supplies.deleteItem(named('Click pen'));
      await intakes.fetchIntakes();
    }, () async {
      await show(tester, EditIntakePage(intakes.takenIntakes.single));
      expect(find.text('2 clicks'), findsOneWidget);
      expect(find.text('Add dead space'), findsNothing);
    });
  });

  testWidgets('a spray without its volume asks for it before liquid',
      (tester) async {
    await run(tester, () async {
      await add('Spray', '12', '0.1', route: AdministrationRoute.intranasal);
    }, () async {
      final id = named('Spray').id;
      await show(tester, VialPage(id: id));
      expect(find.text('120 sprays'), findsOneWidget);
      await tapKey(tester, 'addLiquid');
      expect(find.byKey(const ValueKey('liquid_added')), findsNothing);
      await tapKey(tester, 'enterSprayVolume');
      await type(tester, 'countedSprayVolume', '0.1');
      await tapKey(tester, 'countedStartSave');
      await tapKey(tester, 'addLiquid');
      await type(tester, 'liquid_added', '12');
      expect(textOf(tester, 'liquid_volume'), '24');
      expect(textOf(tester, 'liquid_strength'), '0.05');
      await tapKey(tester, 'vialLiquidSave');
      expect(
          supplies.contentsOf(named('Spray')).volume.value, '240'.toFraction);
    });
  });

  testWidgets('only a pen says that it is for one person', (tester) async {
    await run(tester, () async {
      await fillAll();
      await add('A vial', '10', '5');
    }, () async {
      Future<Iterable<String>> shownAt(String name) async {
        await show(tester, VialPage(id: named(name).id));
        return [
          for (final card in tester.widgetList<CollapsibleFactsCard>(
              find.byType(CollapsibleFactsCard, skipOffstage: false)))
            for (final fact in card.facts) fact.id,
        ];
      }

      for (final name in ['Volume pen', 'Dose pen', 'Click pen', 'Bare pen']) {
        expect(await shownAt(name), contains('glp_1_never_share_pen'));
        expect(find.byKey(const ValueKey('addLiquid')), findsNothing);
      }
      for (final name in ['A vial', 'Spray', 'Tablets']) {
        expect(await shownAt(name), isNot(contains('glp_1_never_share_pen')));
      }
    });
  });

  testWidgets('old tablets get a page with stage and expiry', (tester) async {
    await run(tester, () async {
      await supplies.add(aMedicationSupplyItem(
        id: 70,
        name: 'Old tablets',
        totalDose: mg('100'),
        usedDose: mg('20'),
        dosePerUnit: mg('10'),
        molecule: _tirzepatide,
      ));
    }, () async {
      await show(tester, EditItemPage(item: named('Old tablets')));
      await type(tester, 'editItemName', 'Other name');
      expect(find.byKey(const ValueKey('trackDetails')), findsNothing);
      await type(tester, 'editItemName', 'Old tablets');
      await tapKey(tester, 'trackDetails');
      expect(find.byType(VialPage), findsOneWidget);
      expect(find.text('8 pieces'), findsOneWidget);
      expect(named('Old tablets').remainingDose, mg('80'));
    });
  });

  testWidgets('a name is changed without touching what a pen holds',
      (tester) async {
    await run(tester, fillAll, () async {
      for (final name in ['Click pen', 'Dose pen', 'Spray', 'Tablets']) {
        final item = named(name);
        await show(tester, EditItemPage(item: item));
        expect(find.textContaining('Correct the contents'), findsOneWidget);
        await type(tester, 'editItemName', '$name 2');
        await tapKey(tester, 'editItemSave');
        expect(named('$name 2').copyWith(name: name), item);
        expect(supplies.historyOf(item.id)!.vial!.pen, isNot(PenKind.volume));
      }
    });
  });

  for (final language in ['en', 'de']) {
    for (final width in [320.0, 412.0]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('every page in $language at $width dp and $scale',
            (tester) async {
          LocaleSettings.setLocaleRawSync(language);
          tester.view
            ..physicalSize = Size(width, 2600)
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await run(tester, () async {
            await fillAll();
            final manager =
                MedicationIntakeManager(intakes, supplies, preferences);
            for (final (name, schedule, dose) in [
              ('Click pen', injected, '2.4'),
              ('Spray', sprayed, '1'),
            ]) {
              await manager.takeMedication(
                takenDose: mg(dose),
                takenDateTime: DateTime(2026, 6, 9, 8).toUtc(),
                medicationItem: named(name),
                schedule: schedule,
                wastedAmount: mg('2'),
              );
            }
            await supplies.changeVials((store) => store.addLiquid(VialLiquid(
                  id: 77,
                  vialId: named('Spray').id,
                  volume: '3'.toFraction,
                  time: DateTime(2026, 6, 9, 20),
                )));
            await supplies.changeVials((store) => store.adjust(
                named('Dose pen').id,
                left: mg('4.8'),
                reason: AdjustmentReason.counted));
          }, () async {
            int id(String name) => named(name).id;
            final pages = <String, Widget>{
              'new': NewItemPage(),
              for (final kind in PenKind.values)
                'new_${kind.name}': NewCountedItemPage(
                    key: ValueKey(kind), route: AdministrationRoute.injection),
              'new_spray': const NewCountedItemPage(
                  route: AdministrationRoute.intranasal),
              'new_tablets':
                  const NewCountedItemPage(route: AdministrationRoute.oral),
              'supplies': const PharmacyPage(),
              'home': HomePage(),
              for (final name in [
                'Volume pen',
                'Dose pen',
                'Click pen',
                'Bare pen',
                'Spray',
                'Tablets',
              ]) ...{
                'page_$name': VialPage(id: id(name)),
                'start_$name': CountedStartPage(itemId: id(name)),
                'adjust_$name': AdjustVialPage(item: named(name)),
                'edit_$name': EditItemPage(item: named(name)),
              },
              'liquid': VialLiquidPage(vialId: id('Spray')),
              'take_pen': TakeMedicationPage(injected),
              'take_spray': TakeMedicationPage(sprayed),
              'take_tablets': TakeMedicationPage(swallowed),
              for (final intake in intakes.takenIntakes)
                'edit_${intake.administrationRoute.name}':
                    EditIntakePage(intake),
            };
            for (final MapEntry(key: name, value: page) in pages.entries) {
              final picture = GlobalKey();
              await tester.pumpWidget(const SizedBox());
              await tester
                  .pumpWidget(wrap(page, textScale: scale, picture: picture));
              await flush(tester);
              if (page is NewCountedItemPage) {
                await pickCompound(tester, 'Tirzepatide');
                if (page.key case ValueKey<PenKind>(value: final kind)) {
                  await pick(tester, 'penKind', 'penKind_${kind.name}');
                }
                await type(tester, 'countedCount', '30');
                await type(tester, 'countedAmount', '1.75');
              }
              if (Platform.environment['PICTURES'] case final folder?) {
                await tester.runAsync(() async {
                  final image = await (picture.currentContext!
                          .findRenderObject()! as RenderRepaintBoundary)
                      .toImage();
                  final png =
                      await image.toByteData(format: ImageByteFormat.png);
                  File('$folder/${name.replaceAll(' ', '_')}_${language}_'
                          '${width.toInt()}_${scale.toInt()}.png')
                      .writeAsBytesSync(png!.buffer.asUint8List());
                });
              }
              expect(tester.takeException(), isNull, reason: name);
              if (!const {'new', 'supplies', 'home'}.contains(name)) {
                expect(
                  [
                    for (final text
                        in tester.allRenderObjects.whereType<RenderParagraph>())
                      text.text.toPlainText(),
                  ].where((text) => text.toLowerCase().contains('vial')),
                  isEmpty,
                  reason: name,
                );
              }
              if (name != 'home') {
                expect(_brokenWords(tester).difference(_brokenBefore), isEmpty,
                    reason: name);
              }
            }
          });
        }, timeout: const Timeout(Duration(minutes: 3)));
      }
    }
  }
}

/// @agent claude-opus-5-6
Set<String> _brokenWords(WidgetTester tester) => {
      for (final text in tester.allRenderObjects.whereType<RenderParagraph>())
        for (final word in RegExp(r'[^\s/\u2060\u200B\u00AD-]+')
            .allMatches(text.text.toPlainText()))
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
    };
