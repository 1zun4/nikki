import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/app.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/delivery_form.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/supply_batch.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/intake_time_provider.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/personal_diary.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/locale_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:mona/services/vial_store.dart';
import 'package:mona/theme/app_theme_controller.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/home_page.dart';
import 'package:mona/ui/views/home/settings/compounds/blend_page.dart';
import 'package:mona/ui/views/home/settings/schedules/schedule_page.dart';
import 'package:mona/ui/views/home/settings/stock_limits_page.dart';
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/views/supplies/adjust_vial_page.dart';
import 'package:mona/ui/views/supplies/batch_page.dart';
import 'package:mona/ui/views/supplies/bottle_page.dart';
import 'package:mona/ui/views/supplies/edit_consumable_item_page.dart'
    as consumable;
import 'package:mona/ui/views/supplies/edit_item_page.dart';
import 'package:mona/ui/views/supplies/files_card.dart';
import 'package:mona/ui/views/supplies/mix_page.dart';
import 'package:mona/ui/views/supplies/mixing_calculator_page.dart';
import 'package:mona/ui/views/supplies/new_item_page.dart';
import 'package:mona/ui/views/supplies/new_vial_page.dart';
import 'package:mona/ui/views/supplies/pharmacy_page.dart';
import 'package:mona/ui/views/supplies/stock_notice_lines.dart';
import 'package:mona/ui/views/supplies/supply_item_card.dart';
import 'package:mona/ui/views/supplies/vial_details_page.dart';
import 'package:mona/ui/views/supplies/vial_liquid_page.dart';
import 'package:mona/ui/views/supplies/vial_page.dart';
import 'package:mona/ui/views/supplies/vial_start_page.dart';
import 'package:mona/ui/widgets/collapsible_facts_card.dart';
import 'package:mona/ui/widgets/compound_picker_field.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:mona/util/fractions.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../fixtures.dart';
import '../household.dart';
import '../schedule_table.dart';
import '../services/notification_service_test.dart'
    show FakeFlutterLocalNotificationsPlugin;
import '../vials.dart';

final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

/// @agent claude-opus-5-6
class _Picker extends FileSelectorPlatform {
  _Picker(this.path, {this.deniesCamera = false});

  String path;
  final bool deniesCamera;
  int asked = 0;

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async {
    asked++;
    if (deniesCamera) throw PlatformException(code: 'camera_access_denied');
    return XFile(path);
  }
}

const _tirzepatide = Molecule(name: 'tirzepatide', massUnit: 'mg');
const _eight = TimeOfDay(hour: 8, minute: 0);

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  final now = DateTime(2026, 6, 10, 12);

  late Database db;
  late PreferencesService preferences;
  late MedicationScheduleProvider schedules;
  late MedicationIntakeProvider intakes;
  List<FactTopic> topics = const [];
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
    name: 'Tirzepatide',
    dose: mg('2'),
    scheduling: const DailySchedule(intakeTimes: [_eight]),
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
    double textScale = 1,
    Brightness brightness = Brightness.light,
    Widget? app,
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
        child: app ??
            MaterialApp(
              key: UniqueKey(),
              theme: ThemeData(brightness: brightness),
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

  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)));
      await tester.idle();
    }
    await tester.pumpAndSettle();
  }

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100 && !tester.any(finder); i++) {
      await flush(tester);
    }
    expect(finder, findsWidgets);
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

  Iterable<String> splitNumbers() sync* {
    for (final element in find.byType(RichText).evaluate()) {
      final paragraph = element.renderObject! as RenderParagraph;
      final text = paragraph.text.toPlainText();
      for (final match in RegExp('[-+]?[0-9][0-9.,]*\u00A0'
              '((mg|µg|IE)(/\u2060mL)?|mL|Einheit(en)?)')
          .allMatches(text)) {
        final lines = {
          for (final box in paragraph.getBoxesForSelection(TextSelection(
            baseOffset: match.start,
            extentOffset: match.end,
          )))
            box.top,
        };
        if (lines.length > 1) yield match[0]!;
      }
    }
  }

  String textOf(WidgetTester tester, String name) =>
      tester.widget<TextField>(key(name)).controller!.text;

  Vial aVial({
    VialStage stage = VialStage.inUse,
    String name = 'Tirzepatide 10',
    String amount = '10',
    String? strength = '5',
    List<CompoundPart> parts = const [],
    Molecule molecule = _tirzepatide,
    AdministrationRoute route = AdministrationRoute.injection,
  }) =>
      Vial(
        id: 0,
        stage: stage,
        name: name,
        molecule: molecule,
        administrationRoute: route,
        amount: mg(amount),
        parts: parts,
        startStrength: strength?.toFraction,
        syringe: SyringeSize.units50,
        brand: 'Musterlabor für Peptide',
        lot: 'A-1234',
        expiresOn: Date(year: 2027, month: 1, day: 31),
      );

  Future<void> addVial(Vial vial) async {
    expect(await supplies.changeVials((store) => store.addVials(vial)), isNull);
  }

  MedicationSupplyItem vialNamed(String name) =>
      supplies.medicationItems.singleWhere((item) => item.name == name);

  Future<MedicationIntake> take(
    MedicationSupplyItem vial,
    DateTime time, [
    String dose = '2',
  ]) =>
      MedicationIntakeManager(intakes, supplies, preferences).takeMedication(
        takenDose: mg(dose),
        takenDateTime: time.toUtc(),
        medicationItem: vial,
        schedule: schedule,
      );

  VialLiquid liquid(int vialId, String volume, DateTime time,
          {int id = 77, int? bottleId}) =>
      VialLiquid(
        id: id,
        vialId: vialId,
        bottleId: bottleId,
        volume: volume.toFraction,
        time: time,
        note: 'BAC',
      );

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

  testWidgets('a camera Nikki may not use is said in words', (tester) async {
    FileSelectorPlatform.instance = _Picker('', deniesCamera: true);
    await tester.pumpWidget(wrap(const Scaffold(
        body: SingleChildScrollView(
            child: FilesCard(holder: FileHolder.vial, id: 1)))));
    await tester.tap(find.byKey(const ValueKey('chooseFile')));
    await tester.pumpAndSettle();

    expect(
        find.textContaining('Nikki may not use the camera.'), findsOneWidget);
    expect(find.textContaining('PlatformException'), findsNothing);
  });

  testWidgets('a vial shows what holds for its route', (tester) async {
    topics = [
      for (final name in ['semaglutide', 'vitamin_c', 'zinc'])
        FactTopicMapper.fromJson(
            File('assets/facts/$name.json').readAsStringSync()),
    ];
    addTearDown(() => topics = const []);
    await run(tester, () async {
      await addVial(aVial(
          name: 'Semaglutide',
          molecule: const Molecule(name: 'semaglutide', massUnit: 'mg')));
      await addVial(aVial(
          name: 'Vitamin C',
          molecule: const Molecule(name: 'vitamin c', massUnit: 'mg')));
      await addVial(aVial(
          name: 'Zinc',
          molecule: const Molecule(name: 'zinc', massUnit: 'mg'),
          route: AdministrationRoute.oral));
    }, () async {
      List<String> shown() => [
            for (final fact in tester
                .widget<CollapsibleFactsCard>(
                    find.byType(CollapsibleFactsCard, skipOffstage: false))
                .facts)
              fact.id,
          ];
      await show(tester, VialPage(id: vialNamed('Semaglutide').id));
      expect(shown(), contains('semaglutide_taking_injection'));
      expect(
          topics
              .expand((topic) => topic.facts)
              .where((fact) => shown().contains(fact.id))
              .where(
                  (fact) => !fact.holdsFor(AdministrationRoute.injection.name)),
          isEmpty);

      await tester.pageBack();
      await flush(tester);
      await show(tester, VialPage(id: vialNamed('Vitamin C').id));
      expect(shown(), isNot(contains('vitamin_c_dose_limit')));

      await tester.pageBack();
      await flush(tester);
      await show(tester, VialPage(id: vialNamed('Zinc').id));
      expect(shown(), isNotEmpty);
      expect(shown(), isNot(contains('zinc_iron')));
    });
  });

  testWidgets('a new vial by total amount, three at once', (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const NewVialPage(name: 'Tirzepatide 10'));
      await pickCompound(tester, 'Tirzepatide');
      await type(tester, 'vialAmount', '10');
      await type(tester, 'vialVolume', '3');
      expect(find.text('3.3333\u00A0mg/\u2060mL'), findsOneWidget);

      await tapKey(tester, 'doseUnit_ug');
      expect(textOf(tester, 'vialAmount'), '10000');
      expect(find.text('3333.3333\u00A0µg/\u2060mL'), findsOneWidget);
      await tapKey(tester, 'doseUnit_ug');
      expect(textOf(tester, 'vialAmount'), '10000');
      await tapKey(tester, 'doseUnit_mg');
      expect(textOf(tester, 'vialAmount'), '10');

      await type(tester, 'vialCount', '3');
      await tester.tap(key('newVialAdd'));
      await tester.tap(key('newVialAdd'));
      await flush(tester);

      expect(supplies.medicationItems, hasLength(3));
      for (final item in supplies.medicationItems) {
        expect(item.totalDose, mg('10'));
        expect(supplies.contentsOf(item).volume.value, '3'.toFraction);
        expect(supplies.contentsOf(item).strength.value, '10/3'.toFraction);
      }
    });
  });

  testWidgets('a new vial by strength, in reserve', (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const NewVialPage(name: 'Spare'));
      await pickCompound(tester, 'Tirzepatide');
      await tapKey(tester, 'vialByStrength');
      await type(tester, 'vialStrength', '5');
      await type(tester, 'vialVolume', '2');
      expect(find.text('10\u00A0mg'), findsOneWidget);
      await tapKey(tester, 'vialReserve');
      await tapKey(tester, 'newVialAdd');
      final item = supplies.medicationItems.single;
      expect(item.totalDose, mg('10'));
      expect(supplies.stageOf(item), VialStage.reserve);
      expect(
        MedicationIntakeManager(intakes, supplies, preferences)
            .suggestMedicationItem(schedule: schedule),
        isNull,
      );
    });
  });

  testWidgets('mixes powder with two bottles', (tester) async {
    await run(tester, () async {
      await addVial(aVial(stage: VialStage.powder, strength: null));
      await supplies.changeVials((store) async {
        await store.saveBottle(
            MixingLiquid(id: 5, volume: mg('30'), brand: 'Hospira'));
        await store
            .saveBottle(MixingLiquid(id: 6, volume: mg('1'), brand: 'Rest'));
        return null;
      });
    }, () async {
      await show(tester, MixPage(powder: supplies.powders.single));
      await type(tester, 'mixingVolume_0', '1,5');
      await tester.ensureVisible(find.byType(DropdownButtonFormField<int?>));
      await tester.tap(find.byType(DropdownButtonFormField<int?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hospira • 30\u00A0mL left').last);
      await tester.pumpAndSettle();
      await tapKey(tester, 'anotherBottle');
      await type(tester, 'mixingVolume_1', '0.5');
      expect(find.text('5\u00A0mg/\u2060mL'), findsOneWidget);
      await tapKey(tester, 'mixVial');

      expect(supplies.powders, isEmpty);
      final item = supplies.medicationItems.single;
      expect(supplies.contentsOf(item).strength.value, '5'.toFraction);
      expect(supplies.contentsOf(item).volume.value, '2'.toFraction);
      expect(supplies.bottles.first.$2, '28.5'.toFraction);

      await show(tester, EditItemPage(item: supplies.medicationItems.single));
      await tapKey(tester, 'editItemDelete');
      expect(find.textContaining('goes back into its bottle'), findsOneWidget);
      await tapKey(tester, 'confirmDeleteConfirmButton');
      await flush(tester);
      expect(supplies.bottles.first.$2, '30'.toFraction);
      expect(find.text('open'), findsOneWidget);
    });
  });

  testWidgets('liquid added: three fields, the card, the new draw',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial());
      await take(vialNamed('Tirzepatide 10'), DateTime(2026, 6, 9, 8));
      await states.setState(const ScheduleState(scheduleId: 1, draw: '40 u'));
    }, () async {
      final id = supplies.medicationItems.single.id;
      await show(tester, VialPage(id: id));
      expect(find.text('1.6\u00A0mL'), findsOneWidget);
      expect(
          find.text('2\u00A0mg • 40\u00A0units (0.4\u00A0mL)'), findsOneWidget);

      await tapKey(tester, 'addLiquid');
      await type(tester, 'liquid_added', '0.4');
      expect(textOf(tester, 'liquid_volume'), '2');
      expect(textOf(tester, 'liquid_strength'), '4');
      await type(tester, 'liquid_strength', '4');
      expect(textOf(tester, 'liquid_added'), '0.4');
      await type(tester, 'liquid_volume', '1');
      expect(textOf(tester, 'liquid_added'), '');
      expect(find.textContaining('takes liquid away'), findsOneWidget);
      await type(tester, 'liquid_volume', '2');

      expect(find.text('40\u00A0units (0.4\u00A0mL)'), findsOneWidget);
      expect(find.text('50\u00A0units (0.5\u00A0mL)'), findsOneWidget);
      expect(find.text('Tirzepatide: Check this one yourself'), findsOneWidget);
      expect(find.text('You typed its draw: 40 u'), findsOneWidget);
      await tester.tap(key('vialLiquidSave'));
      await tester.tap(key('vialLiquidSave'));
      await flush(tester);

      expect(supplies.historyOf(id)!.liquids, hasLength(1));
      expect(find.text('4\u00A0mg/\u2060mL'), findsOneWidget);
      expect(
          find.text('2\u00A0mg • 40\u00A0units (0.4\u00A0mL)'), findsOneWidget);

      await show(tester, TakeMedicationPage(schedule));
      expect(find.text('50\u00A0units'), findsOneWidget);
      expect(find.text('0.5\u00A0mL'), findsOneWidget);
      expect(key('syringeBar'), findsOneWidget);
    });
  });

  testWidgets('saving liquid nobody touched keeps the fraction',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial());
      final id = supplies.medicationItems.single.id;
      await supplies.changeVials((store) =>
          store.addLiquid(liquid(id, '1/3', DateTime(2026, 6, 9, 9))));
    }, () async {
      final before = await tester.runAsync(() => db.dump());
      final id = supplies.medicationItems.single.id;
      await show(
        tester,
        VialLiquidPage(
            vialId: id, liquid: supplies.historyOf(id)!.liquids.single),
      );
      expect(textOf(tester, 'liquid_added'), '0.333');
      await tapKey(tester, 'vialLiquidSave');
      expect(await tester.runAsync(() => db.dump()), before);
    });
  });

  testWidgets('asks about a dose drawn with another strength', (tester) async {
    await run(tester, () async {
      await addVial(aVial());
      final vial = supplies.medicationItems.single;
      await take(vial, DateTime(2026, 6, 9, 8));
      await supplies.changeVials((store) =>
          store.addLiquid(liquid(vial.id, '0.5', DateTime(2026, 6, 8, 8))));
    }, () async {
      final vial = supplies.medicationItems.single;
      final intake = intakes.takenIntakes.single;
      expect(supplies.dosesToAnswer, {intake.id: vial.id});
      await show(tester, VialPage(id: vial.id));
      expect(
          find.text('40\u00A0units (0.4\u00A0mL) drawn, that was 1.6\u00A0mg'),
          findsOneWidget);
      expect(find.text('2\u00A0mg taken, that was 50\u00A0units (0.5\u00A0mL)'),
          findsOneWidget);
      await tapKey(tester, 'keepDrawn_${intake.id}');
      expect(supplies.dosesToAnswer, isEmpty);
      expect(intakes.takenIntakes.single.takenDose, mg('1.6'));
      expect(supplies.contentsOf(supplies.medicationItems.single).amount,
          mg('8.4'));
    });
  });

  testWidgets('one dose from two vials, then deleted', (tester) async {
    await run(tester, () async {
      await addVial(aVial(name: 'Old', amount: '1'));
      await addVial(aVial(name: 'New', strength: '10'));
      await supplies.changeVials((store) async {
        await store.saveVial(supplies
            .historyOf(vialNamed('New').id)!
            .vial!
            .withColumns({'stage': 'reserve'}));
        return null;
      });
    }, () async {
      await show(tester, TakeMedicationPage(schedule));
      expect(
        find.text('It does not hold that much: '
            '0.2\u00A0mL (1\u00A0mg) missing'),
        findsOneWidget,
      );
      await tapKey(tester, 'takeRestFrom');
      await tapKey(tester, 'secondVial_${vialNamed('New').id}');
      expect(find.textContaining('missing'), findsNothing);
      expect(find.text('30\u00A0units'), findsOneWidget);
      expect(find.text('20\u00A0units (0.2\u00A0mL)'), findsOneWidget);
      expect(find.text('10\u00A0units (0.1\u00A0mL)'), findsOneWidget);
      await tapKey(tester, 'takeIntakeSubmit');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(supplies.stageOf(vialNamed('Old')), VialStage.empty);
      expect(vialNamed('New').remainingDose, mg('9'));
      expect(supplies.stageOf(vialNamed('New')), VialStage.inUse);
      final intake = intakes.takenIntakes.single;
      expect(states.syringeOf(intake.id), SyringeSize.units50);

      await show(tester, EditIntakePage(intake));
      expect(find.text('1. Old • 1\u00A0mg'), findsOneWidget);
      expect(find.text('2. New • 1\u00A0mg'), findsOneWidget);
      expect(find.text('30\u00A0units'), findsOneWidget);
      expect(find.text('Does not fit into this syringe'), findsNothing);
      await tester.enterText(find.byType(TextField).at(2), '9');
      await tester.pumpAndSettle();
      expect(find.text('100\u00A0units'), findsOneWidget);
      expect(find.text('Does not fit into this syringe'), findsOneWidget);
      await tapKey(tester, 'editIntakeDelete');
      await tapKey(tester, 'confirmDeleteConfirmButton');
      await flush(tester);
      expect(vialNamed('Old').remainingDose, mg('1'));
      expect(vialNamed('New').remainingDose, mg('10'));
    });
  });

  testWidgets('a dose larger than the rest is announced and can be saved',
      (tester) async {
    await run(tester, () => addVial(aVial(amount: '3')), () async {
      const warning = 'It does not hold that much: '
          '0.1\u00A0mL (0.5\u00A0mg) missing';
      await show(tester, TakeMedicationPage(schedule));
      expect(find.text(warning), findsNothing);
      await tester.enterText(find.widgetWithText(TextField, '2'), '3.5');
      await tester.pumpAndSettle();
      expect(find.text(warning), findsOneWidget);
      await tapKey(tester, 'takeIntakeSubmit');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(intakes.takenIntakes.single.takenDose, mg('3.5'));

      await show(tester, EditIntakePage(intakes.takenIntakes.single));
      expect(find.text(warning), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, '3.5'), '3');
      await tester.pumpAndSettle();
      expect(find.text(warning), findsNothing);
      await tester.enterText(find.widgetWithText(TextField, '3'), '4');
      await tester.pumpAndSettle();
      expect(find.textContaining('0.2\u00A0mL (1\u00A0mg) missing'),
          findsOneWidget);
      await tapKey(tester, 'editIntakeSave');
      expect(intakes.takenIntakes.single.takenDose, mg('4'));
      expect(supplies.medicationItems.single.remainingDose, mg('0'));
    });
  });

  testWidgets('another vial like this keeps all but what is its own',
      (tester) async {
    await run(tester, () async {
      await addVial(
          aVial(name: 'Mixed', stage: VialStage.powder, strength: null)
              .withColumns({'note': 'Bag A', 'pharmacy': 'Corner'}));
      final powder = supplies.powders.single;
      await supplies.changeVials((store) => store.mix(
            powder,
            [liquid(powder.id, '2', now)],
            mixedOn: now,
          ));
      await addVial(aVial(name: 'Ready', amount: '15', strength: '7.5', parts: [
        CompoundPart(compound: 'Part A', amount: mg('10')),
        CompoundPart(compound: 'Part B', amount: mg('5')),
      ]));
      await supplies.changeVials((store) async {
        await store.saveBottle(MixingLiquid(
          id: 90,
          volume: mg('30'),
          brand: 'Water',
          lot: 'B-1',
          note: 'Bottle note',
          stage: VialStage.inUse,
        ));
        return null;
      });
      await supplies.add(aMedicationSupplyItem(
        id: 77,
        name: 'Gel',
        totalDose: mg('60'),
        usedDose: mg('20'),
        dosePerUnit: mg('1.5'),
        molecule: KnownMolecules.estradiol,
        administrationRoute: AdministrationRoute.gel,
      ).copyWith(deliveryForm: DeliveryForm.gram));
      await supplies.add(Needle(
          id: 78,
          name: 'Needles',
          amount: 7,
          needleType: NeedleType.values.last));
    }, () async {
      final mixed = vialNamed('Mixed');
      await show(tester, VialPage(id: mixed.id));
      await tapKey(tester, 'anotherLikeThis');
      expect(textOf(tester, 'newVialName'), 'Mixed');
      expect(textOf(tester, 'vialAmount'), '10');
      expect(textOf(tester, 'vialBrand'), 'Musterlabor für Peptide');
      expect(textOf(tester, 'vialPharmacy'), 'Corner');
      expect(textOf(tester, 'vialLot'), isEmpty);
      expect(textOf(tester, 'vialNote'), isEmpty);
      await type(tester, 'vialLot', 'L-7');
      await type(tester, 'vialNote', 'Spare');
      await tapKey(tester, 'newVialAdd');
      final powder = supplies.powders.single;
      expect([powder.lot, powder.note], ['L-7', 'Spare']);
      expect(powder.amount, mg('10'));
      expect(powder.syringe, SyringeSize.units50);
      expect(powder.expiresOn, isNull);
      expect(powder.id, isNot(mixed.id));
      expect(find.byType(VialPage), findsOneWidget);

      await show(tester, MixPage(powder: powder));
      await tapKey(tester, 'anotherLikeThis');
      await tapKey(tester, 'newVialAdd');
      expect(supplies.powders, hasLength(2));
      final copy = supplies.powders.singleWhere((it) => it.id != powder.id);
      expect([copy.lot, copy.note, copy.brand], [null, null, powder.brand]);

      final ready = vialNamed('Ready');
      await show(tester, VialPage(id: ready.id));
      await tapKey(tester, 'anotherLikeThis');
      expect(textOf(tester, 'vialVolume'), '2');
      await tapKey(tester, 'newVialAdd');
      final copies = supplies.medicationItems
          .where((it) => it.name == 'Ready' && it.id != ready.id);
      expect(copies.single.totalDose, mg('15'));
      expect(
          supplies.contentsOf(copies.single).strength.value, '7.5'.toFraction);
      expect(supplies.historyOf(copies.single.id)!.vial!.parts, hasLength(2));

      final (bottle, left) = supplies.bottles.single;
      await show(tester, BottlePage(bottle: bottle, left: left));
      await tapKey(tester, 'anotherLikeThis');
      await tapKey(tester, 'bottleSave');
      final other =
          supplies.bottles.singleWhere((it) => it.$1.id != bottle.id).$1;
      expect([other.volume, other.brand, other.lot, other.note],
          [mg('30'), 'Water', null, null]);

      await show(tester, EditItemPage(item: vialNamed('Gel')));
      await tapKey(tester, 'anotherLikeThis');
      await tapKey(tester, 'newMedicationItemAdd');
      final gel = supplies.medicationItems
          .singleWhere((it) => it.name == 'Gel' && it.id != 77);
      expect([gel.totalDose, gel.usedDose, gel.dosePerUnit, gel.deliveryForm],
          [mg('60'), mg('0'), mg('1.5'), DeliveryForm.gram]);

      await show(tester,
          consumable.EditItemPage(item: supplies.consumableItems.single));
      expect(find.text('Everything filled in but lot, dates, notes and files'),
          findsNothing);
      await tapKey(tester, 'anotherLikeThis');
      expect(textOf(tester, 'newConsumableItemAmount'), isEmpty);
      await type(tester, 'newConsumableItemAmount', '50');
      await tapKey(tester, 'newConsumableItemAdd');
      final needles =
          supplies.consumableItems.singleWhere((it) => it.id != 78) as Needle;
      expect([needles.name, needles.amount, needles.needleType],
          ['Needles', 50, NeedleType.values.last]);
    });
  });

  testWidgets('a pack that Mona keeps says what is missing', (tester) async {
    await run(tester, () async {
      await supplies.add(aMedicationSupplyItem(
        name: 'Tablets',
        totalDose: mg('4'),
        usedDose: mg('1'),
        dosePerUnit: mg('2'),
      ));
      await schedules.add(aMedicationSchedule(id: 2, dose: mg('3')));
    }, () async {
      await show(tester, TakeMedicationPage(schedules.getScheduleById(2)!));
      expect(find.textContaining('missing'), findsNothing);
      await type(tester, 'takenAmount', '5');
      expect(
        find.text('It does not hold that much: 1 pill (2 mg) missing'),
        findsOneWidget,
      );
    });
  });

  testWidgets('a dose keeps the part of a deleted vial', (tester) async {
    await run(tester, () async {
      await addVial(aVial(name: 'Old', amount: '1'));
      await addVial(aVial(name: 'New', strength: '10'));
      await MedicationIntakeManager(intakes, supplies, preferences)
          .takeMedication(
        takenDose: mg('2'),
        takenDateTime: now.toUtc(),
        medicationItem: vialNamed('New'),
        schedule: schedule,
        otherVials: {vialNamed('Old').id: mg('1')},
      );
      await supplies.deleteItem(vialNamed('Old'));
    }, () async {
      await show(tester, EditIntakePage(intakes.takenIntakes.single));
      expect(find.text('30\u00A0units'), findsOneWidget);
      expect(find.text('1. Deleted supply • 1\u00A0mg'), findsOneWidget);
      expect(find.text('20\u00A0units (0.2\u00A0mL)'), findsOneWidget);
      expect(find.text('2. New • 1\u00A0mg'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(2), '0.5');
      await tester.pumpAndSettle();
      expect(find.text('Smaller than what came from the other one'),
          findsOneWidget);
      await tester.enterText(find.byType(TextField).at(2), '3');
      await tester.pumpAndSettle();
      await tapKey(tester, 'editIntakeSave');
      expect(vialNamed('New').remainingDose, mg('8'));

      await show(tester, EditIntakePage(intakes.takenIntakes.single));
      await tapKey(tester, 'onlyOneVial');
      expect(find.textContaining('Deleted supply'), findsNothing);
      await tapKey(tester, 'editIntakeSave');
      expect(vialNamed('New').remainingDose, mg('7'));
    });
  });

  testWidgets('a dose smaller than the part of the other vial cannot be saved',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial(name: 'Old', amount: '1'));
      await addVial(aVial(name: 'New'));
      await MedicationIntakeManager(intakes, supplies, preferences)
          .takeMedication(
        takenDose: mg('2'),
        takenDateTime: now.toUtc(),
        medicationItem: vialNamed('New'),
        schedule: schedule,
        otherVials: {vialNamed('Old').id: mg('1')},
      );
    }, () async {
      await show(tester, EditIntakePage(intakes.takenIntakes.single));
      await tester.enterText(find.byType(TextField).at(2), '0.5');
      await tester.pumpAndSettle();
      expect(find.text('Smaller than what came from the other one'),
          findsOneWidget);
      await tapKey(tester, 'onlyOneVial');
      await tapKey(tester, 'editIntakeSave');
      expect(vialNamed('Old').remainingDose, mg('1'));
      expect(vialNamed('New').remainingDose, mg('9.5'));
    });
  });

  testWidgets('doses left stand on the card, the page and the picker',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial(name: 'Open', amount: '7'));
      await addVial(
          aVial(name: 'Spare', amount: '1', stage: VialStage.reserve));
      await supplies.add(aMedicationSupplyItem(
        id: 77,
        name: 'Tablets',
        totalDose: mg('10'),
        usedDose: mg('0'),
      ));
      await schedules.add(aMedicationSchedule(
        id: 2,
        dose: mg('2.5'),
        scheduling: const DailySchedule(intakeTimes: [_eight]),
      ));
    }, () async {
      await show(tester, const PharmacyPage());
      Finder onCard(String name, String text) => find.descendant(
            of: find.widgetWithText(SupplyCard, name),
            matching: find.text(text),
          );
      expect(onCard('Open', '3 doses left'), findsOneWidget);
      expect(onCard('Spare', 'Less than one dose left'), findsOneWidget);
      expect(onCard('Tablets', '4 doses left'), findsOneWidget);

      await show(tester, VialPage(id: vialNamed('Open').id));
      expect(find.text('3 doses left'), findsOneWidget);
      final icon = find
          .descendant(
            of: find.byType(StockNoticeLines),
            matching: find.byType(Icon),
          )
          .first;
      expect(
        tester.widget<Icon>(icon).color,
        Theme.of(tester.element(icon)).colorScheme.onSurfaceVariant,
      );
      await show(tester, EditItemPage(item: vialNamed('Tablets')));
      expect(find.text('4 doses left'), findsOneWidget);

      await show(tester, TakeMedicationPage(schedule));
      expect(find.textContaining('3 doses left'), findsOneWidget);
      await tester.ensureVisible(find.text('Choose an item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose an item'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Less than one dose left'), findsOneWidget);

      await tester.runAsync(() => schedules.deleteSchedule(schedule));
      await show(tester, VialPage(id: vialNamed('Open').id));
      expect(find.textContaining('left'), findsWidgets);
      expect(find.textContaining('doses left'), findsNothing);
    });
  });

  testWidgets('a blend shows each part of the dose', (tester) async {
    await run(tester, () async {
      await addVial(aVial(amount: '15', strength: '7.5', parts: [
        CompoundPart(compound: 'Part A', amount: mg('10')),
        CompoundPart(
          compound: 'Part B',
          amount: mg('5'),
          displayUnit: DoseUnit.ug,
        ),
      ]));
    }, () async {
      await show(tester, TakeMedicationPage(schedule));
      expect(find.text('1.333\u00A0mg'), findsOneWidget);
      expect(find.text('666.667\u00A0µg'), findsOneWidget);
    });
  });

  Future<void> addPart(WidgetTester tester, String name, String amount) async {
    await tapKey(tester, 'addBlendPart');
    await tester.enterText(key('compoundSearch'), name);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, name).first);
    await flush(tester);
    await type(tester, 'extraIngredientAmount', amount);
    await tapKey(tester, 'confirmExtraIngredient');
  }

  List<(String, String)> sharesOf(List<CompoundPart> parts) =>
      [for (final it in parts) (it.normalizedCompound, '${it.amount}')];

  testWidgets('an own blend fills a new vial, a change leaves the vial alone',
      (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const BlendPage());
      await type(tester, 'blendName', 'Repair Mix');
      await addPart(tester, 'BPC-157', '10');
      expect(find.text(t.blendNeedsTwo), findsOneWidget);
      await tester.tap(key('blendSave'));
      await flush(tester);
      expect(preferences.compoundByName('Repair Mix'), isNull);
      await addPart(tester, 'KPV', '2.5');
      await tapKey(tester, 'blendSave');
      expect(sharesOf(preferences.compoundByName('Repair Mix')!.parts),
          [('bpc-157', '10'), ('kpv', '2.5')]);

      await show(tester, const NewVialPage(name: 'Mixed'));
      await pickCompound(tester, 'Repair Mix');
      await type(tester, 'vialVolume', '2.5');
      await tapKey(tester, 'newVialAdd');
      final vial = supplies.historyOf(vialNamed('Mixed').id)!.vial!;
      expect(sharesOf(vial.parts), [('bpc-157', '10'), ('kpv', '2.5')]);
      expect(vialNamed('Mixed').totalDose, mg('12.5'));

      await show(tester,
          BlendPage(compound: preferences.compoundByName('Repair Mix')));
      expect(find.byKey(const ValueKey('blendDelete')), findsNothing);
      await tapKey(tester, 'blendPart_kpv');
      expect(textOf(tester, 'extraIngredientAmount'), '2.5');
      await type(tester, 'extraIngredientAmount', '5');
      await tapKey(tester, 'confirmExtraIngredient');
      await tapKey(tester, 'blendSave');
      expect(sharesOf(preferences.compoundByName('Repair Mix')!.parts),
          [('bpc-157', '10'), ('kpv', '5')]);
      await tester.runAsync(supplies.fetchItems);
      expect(sharesOf(supplies.historyOf(vialNamed('Mixed').id)!.vial!.parts),
          [('bpc-157', '10'), ('kpv', '2.5')]);
      expect(vialNamed('Mixed').totalDose, mg('12.5'));
    });
  });

  testWidgets('an unused blend is deleted, a taken name refused',
      (tester) async {
    await run(tester, () async {
      await preferences.saveCompound(Compound(
        name: 'Repair Mix',
        rawUnit: 'mg',
        parts: [
          CompoundPart(compound: 'bpc-157', amount: mg('1')),
          CompoundPart(compound: 'kpv', amount: mg('1')),
        ],
      ));
    }, () async {
      await show(tester, const BlendPage(initialName: 'repair mix'));
      expect(find.text(t.compoundDuplicate), findsOneWidget);
      await show(tester,
          BlendPage(compound: preferences.compoundByName('Repair Mix')));
      await waitFor(tester, find.byKey(const ValueKey('blendDelete')));
      await tapKey(tester, 'blendDelete');
      await tester.tap(find.text(t.delete).last);
      await flush(tester);
      expect(preferences.compoundByName('Repair Mix'), isNull);
    });
  });

  testWidgets('a blend of the catalogue asks for its amounts once',
      (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const NewVialPage(name: 'First'));
      await pickCompound(tester, 'Wolverine Blend');
      expect(find.byKey(const ValueKey('blendPart_bpc-157')), findsOneWidget);
      await type(tester, 'vialVolume', '2');
      await tester.tap(key('newVialAdd'));
      await flush(tester);
      expect(supplies.medicationItems, isEmpty);
      for (final (part, amount) in [('bpc-157', '6'), ('tb-500', '4')]) {
        await tapKey(tester, 'blendPart_$part');
        await type(tester, 'extraIngredientAmount', amount);
        await tapKey(tester, 'confirmExtraIngredient');
      }
      await tapKey(tester, 'newVialAdd');
      expect(vialNamed('First').totalDose, mg('10'));
      expect(sharesOf(preferences.compoundByName('Wolverine Blend')!.parts),
          [('bpc-157', '6'), ('tb-500', '4')]);

      await show(tester, const NewVialPage(name: 'Second'));
      await pickCompound(tester, 'Wolverine Blend');
      await type(tester, 'vialVolume', '1');
      expect(find.text('10\u00A0mg/\u2060mL'), findsOneWidget);
      await pickCompound(tester, 'Tirzepatide');
      expect(find.byKey(const ValueKey('blendPart_bpc-157')), findsNothing);
      expect(find.byKey(const ValueKey('vialAmount')), findsOneWidget);
    });
  });

  testWidgets('deleting a dose from before the liquid shows the change first',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial());
      final vial = supplies.medicationItems.single;
      await take(vial, DateTime(2026, 6, 8, 8));
      await supplies.changeVials((store) =>
          store.addLiquid(liquid(vial.id, '0.4', DateTime(2026, 6, 9, 8))));
    }, () async {
      await show(tester, EditIntakePage(intakes.takenIntakes.single));
      expect(find.text('40\u00A0units'), findsOneWidget);
      await tapKey(tester, 'editIntakeDelete');
      await tapKey(tester, 'confirmDeleteConfirmButton');
      expect(find.text('4.1667\u00A0mg/\u2060mL'), findsOneWidget);
      expect(find.text('48\u00A0units (0.48\u00A0mL)'), findsOneWidget);
      expect(intakes.takenIntakes, hasLength(1));
      await tapKey(tester, 'confirmStrengthChange');
      await flush(tester);
      expect(intakes.takenIntakes, isEmpty);
      expect(supplies.contentsOf(supplies.medicationItems.single).volume.value,
          '2.4'.toFraction);
    });
  });

  testWidgets("Mona's form asks what happened to the strength", (tester) async {
    await run(tester, () async {
      await addVial(aVial());
      await take(supplies.medicationItems.single, DateTime(2026, 6, 9, 8));
    }, () async {
      final before = await tester.runAsync(() => db.dump());
      final item = supplies.medicationItems.single;
      await show(tester, EditItemPage(item: item));
      await tapKey(tester, 'editItemSave');
      expect(await tester.runAsync(() => db.dump()), before);

      await show(tester, EditItemPage(item: item));
      await tester.ensureVisible(find.widgetWithText(TextField, '5'));
      await tester.enterText(find.widgetWithText(TextField, '5'), '4');
      await tester.pumpAndSettle();
      await tapKey(tester, 'editItemSave');
      await tapKey(tester, 'strengthLiquidAdded');
      expect(key('liquid_added'), findsOneWidget);
      expect(await tester.runAsync(() => db.dump()), before);

      await show(tester, EditItemPage(item: item));
      await tester.ensureVisible(find.widgetWithText(TextField, '5'));
      await tester.enterText(find.widgetWithText(TextField, '5'), '4');
      await tester.pumpAndSettle();
      await tapKey(tester, 'editItemSave');
      await tapKey(tester, 'strengthWrongFromStart');
      final contents = supplies.contentsOf(supplies.medicationItems.single);
      expect(contents.strength.value, '4'.toFraction);
      expect(contents.amount, mg('6'));
    });
  });

  testWidgets('no strength in the form of a vial with added liquid',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial());
      await supplies.changeVials((store) => store.addLiquid(liquid(
          supplies.medicationItems.single.id,
          '1/10',
          DateTime(2026, 6, 9, 8))));
    }, () async {
      final item = supplies.medicationItems.single;
      await show(tester, EditItemPage(item: item));
      expect(find.textContaining('Liquid was added to this'), findsOneWidget);
      expect(find.text('Concentration'), findsNothing);
      await type(tester, 'editItemName', 'Renamed');
      await tapKey(tester, 'editItemSave');
      final renamed = supplies.medicationItems.single;
      expect(renamed.name, 'Renamed');
      expect(renamed.dosePerUnit, item.dosePerUnit);
      expect(renamed.totalDose, item.totalDose);
    });
  });

  testWidgets('choosing a compound or route keeps every digit of the strength',
      (tester) async {
    await run(tester, () => addVial(aVial(strength: '80/21')), () async {
      final item = supplies.medicationItems.single;
      await show(tester, EditItemPage(item: item));
      await pickCompound(tester, 'Semaglutide');
      await tester.ensureVisible(
          find.byType(DropdownButtonFormField<AdministrationRoute>));
      await tester
          .tap(find.byType(DropdownButtonFormField<AdministrationRoute>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Injection').last);
      await tester.pumpAndSettle();
      await tapKey(tester, 'editItemSave');

      final saved = supplies.medicationItems.single;
      expect(saved.molecule.normalizedName, 'semaglutide');
      expect(saved.dosePerUnit, item.dosePerUnit);
      expect(saved.totalDose, item.totalDose);
      expect(find.text('open'), findsOneWidget);
    });
  });

  testWidgets('another compound leaves a vial with added liquid as strong',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial());
      await supplies.changeVials((store) => store.addLiquid(liquid(
          supplies.medicationItems.single.id,
          '1/10',
          DateTime(2026, 6, 9, 8))));
    }, () async {
      final item = supplies.medicationItems.single;
      final strength = supplies.contentsOf(item).strength.value;
      await show(tester, EditItemPage(item: item));
      await pickCompound(tester, 'Semaglutide');
      await tapKey(tester, 'editItemSave');

      final saved = supplies.medicationItems.single;
      expect(saved.molecule.normalizedName, 'semaglutide');
      expect(supplies.contentsOf(saved).strength.value, strength);
      expect(saved.dosePerUnit, item.dosePerUnit);
    });
  });

  testWidgets('a compound with another unit is refused once a dose was taken',
      (tester) async {
    await run(tester, () async {
      await preferences.saveCompound(Compound(name: 'Invented', rawUnit: 'IU'));
      await addVial(aVial());
      await take(supplies.medicationItems.single, DateTime(2026, 6, 9, 8));
    }, () async {
      final before = await tester.runAsync(() => db.dump());
      await show(tester, EditItemPage(item: supplies.medicationItems.single));
      await pickCompound(tester, 'Invented');
      expect(find.textContaining('Another unit would turn'), findsOneWidget);
      await tapKey(tester, 'editItemSave');
      expect(await tester.runAsync(() => db.dump()), before);
    });
  });

  testWidgets('the start of a ready vial is corrected after liquid was added',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial());
      final id = supplies.medicationItems.single.id;
      await supplies.changeVials((store) =>
          store.addLiquid(liquid(id, '0.5', DateTime(2026, 6, 9, 8))));
    }, () async {
      final id = supplies.medicationItems.single.id;
      await show(tester, VialPage(id: id));
      await tapKey(tester, 'vialStart');
      final before = await tester.runAsync(() => db.dump());
      await tapKey(tester, 'vialStartSave');
      expect(await tester.runAsync(() => db.dump()), before);

      await tapKey(tester, 'startByStrength');
      await type(tester, 'startStrength', '10');
      expect(find.text('20\u00A0mg'), findsWidgets);
      expect(find.text('8\u00A0mg/\u2060mL'), findsOneWidget);
      await tapKey(tester, 'startByTotal');
      await type(tester, 'startAmount', '20');
      await tapKey(tester, 'vialStartSave');

      final contents = supplies.contentsOf(supplies.medicationItems.single);
      expect(contents.amount, mg('20'));
      expect(contents.volume.value, '2.5'.toFraction);
      expect(contents.strength.value, '8'.toFraction);
      expect(supplies.medicationItems.single.dosePerUnit, mg('8'));
    });
  });

  testWidgets('a start of 10 mg in 3 mL keeps its fraction', (tester) async {
    await run(tester, () => addVial(aVial(strength: '10/3')), () async {
      final id = supplies.medicationItems.single.id;
      await show(tester, VialStartPage(vialId: id));
      await type(tester, 'startAmount', '20');
      await tapKey(tester, 'vialStartSave');
      expect(
          supplies.contentsOf(supplies.medicationItems.single).strength.value,
          '20/3'.toFraction);
    });
  });

  testWidgets('a volume nobody touched keeps its fraction', (tester) async {
    await run(tester, () => addVial(aVial(strength: '3.5')), () async {
      final id = supplies.medicationItems.single.id;
      await show(tester, VialStartPage(vialId: id));
      expect(textOf(tester, 'startVolume'), '2.857');
      await type(tester, 'startAmount', '12');
      await tapKey(tester, 'vialStartSave');
      final contents = supplies.contentsOf(supplies.medicationItems.single);
      expect(contents.strength.value, '4.2'.toFraction);
      expect(contents.volume.value, '20/7'.toFraction);
    });
  });

  testWidgets('taking liquid away leads to the adjustment or the start',
      (tester) async {
    await run(tester, () => addVial(aVial()), () async {
      final id = supplies.medicationItems.single.id;
      for (final (tile, field) in [
        ('liquidToAdjustment', 'adjustVialVolume'),
        ('liquidToStart', 'startAmount'),
      ]) {
        await show(tester, VialLiquidPage(vialId: id));
        expect(find.byKey(ValueKey(tile)), findsNothing);
        await type(tester, 'liquid_volume', '1');
        await tapKey(tester, tile);
        expect(key(field), findsOneWidget);
        expect(find.byType(VialLiquidPage), findsNothing);
      }
    });
  });

  testWidgets('taking liquid away from a mixed vial leads to its mixing',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial(stage: VialStage.powder, strength: null));
      await supplies.changeVials((store) => store.mix(
            supplies.powders.single,
            [liquid(0, '2', DateTime(2026, 6, 9, 8))],
            mixedOn: DateTime(2026, 6, 9, 8),
          ));
    }, () async {
      final id = supplies.medicationItems.single.id;
      await show(tester, VialLiquidPage(vialId: id));
      await type(tester, 'liquid_volume', '1');
      await tapKey(tester, 'liquidToStart');
      expect(textOf(tester, 'liquid_added'), '2');
      expect(key('vialLiquidSave'), findsOneWidget);
      expect(find.byType(VialStartPage), findsNothing);

      await show(tester, VialStartPage(vialId: id));
      expect(find.byKey(const ValueKey('startVolume')), findsNothing);
      await type(tester, 'startAmount', '20');
      await tapKey(tester, 'vialStartSave');
      final item = supplies.medicationItems.single;
      expect(supplies.contentsOf(item).strength.value, '10'.toFraction);
      expect(supplies.contentsOf(item).volume.value, '2'.toFraction);
    });
  });

  testWidgets('adjust, delete the adjustment, discard', (tester) async {
    await run(tester, () => addVial(aVial()), () async {
      final id = supplies.medicationItems.single.id;
      await show(tester, VialPage(id: id));
      await tapKey(tester, 'adjustVial');
      await type(tester, 'adjustVialVolume', '1.5');
      await type(tester, 'adjustVialNote', ' The stopper leaked ');
      await tapKey(tester, 'adjustVialSave');
      expect(vialNamed('Tirzepatide 10').remainingDose, mg('7.5'));
      final change = supplies.historyOf(id)!.adjustments.single;
      expect(change.note, 'The stopper leaked');
      expect(find.textContaining('\nThe stopper leaked\n'), findsOneWidget);
      expect(find.byTooltip('Delete this adjustment?'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Delete this adjustment?'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete this adjustment?'));
      await tester.pumpAndSettle();
      expect(change.reason, 'counted');
      await tapKey(tester, 'confirmStrengthChange');
      expect(vialNamed('Tirzepatide 10').remainingDose, mg('10'));

      await tapKey(tester, 'discardVial');
      expect(
          supplies.stageOf(vialNamed('Tirzepatide 10')), VialStage.discarded);
      expect(
        supplies.getItemsForMedication(
            _tirzepatide, AdministrationRoute.injection, null),
        isEmpty,
      );
    });
  });

  testWidgets('deleting a vial closes its page', (tester) async {
    await run(tester, () => addVial(aVial()), () async {
      await show(tester, VialPage(id: supplies.medicationItems.single.id));
      await tapKey(tester, 'editVial');
      await tapKey(tester, 'editItemDelete');
      await tapKey(tester, 'confirmDeleteConfirmButton');
      expect(supplies.medicationItems, isEmpty);
      expect(find.text('open'), findsOneWidget);
      expect(await tester.runAsync(() => db.query('nikki_vials')), isEmpty);
    });
  });

  testWidgets('the calculator: published examples', (tester) async {
    await run(tester, () => addVial(aVial()), () async {
      await show(tester, const MixingCalculatorPage());
      await type(tester, 'calculatorAmount', '10');
      await type(tester, 'calculatorVolume', '2.5');
      await type(tester, 'calculatorDose', '1');
      expect(find.text('25\u00A0units'), findsOneWidget);
      expect(find.text('0.25\u00A0mL'), findsOneWidget);
      await type(tester, 'calculatorAmount', '80');
      await type(tester, 'calculatorVolume', '4');
      await type(tester, 'calculatorDose', '4');
      expect(find.text('20\u00A0units'), findsOneWidget);

      final ug = find
          .descendant(
              of: key('calculatorDoseUnit'),
              matching: find.byKey(const ValueKey('doseUnit_ug')))
          .first;
      await tester.ensureVisible(ug);
      await tester.pumpAndSettle();
      await tester.tap(ug);
      await tester.pumpAndSettle();
      await tester.tap(ug);
      await tester.pumpAndSettle();
      expect(textOf(tester, 'calculatorDose'), '4000');
      expect(find.text('20\u00A0units'), findsOneWidget);

      await tapKey(tester, 'calculatorByStrength');
      await type(tester, 'calculatorStrength', '20');
      expect(find.text('20\u00A0units'), findsOneWidget);

      await tapKey(tester, 'calculatorInUse');
      await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Tirzepatide 10').last);
      await tester.pumpAndSettle();
      await type(tester, 'liquid_strength', '4');
      expect(textOf(tester, 'liquid_added'), '0.5');
      expect(textOf(tester, 'calculatorDose'), '4000');
      expect(find.text('100\u00A0units'), findsOneWidget);
    });
  });

  testWidgets('the calculator keeps the unit of a blend', (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const MixingCalculatorPage());
      await type(tester, 'calculatorDose', '1');
      await tapKey(tester, 'calculatorBlend');
      for (final (name, amount) in [('HCG', '5000'), ('Somatropin', '10')]) {
        await tapKey(tester, 'addBlendPart');
        await tester.enterText(key('compoundSearch'), name);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, name).first);
        await flush(tester);
        await type(tester, 'extraIngredientAmount', amount);
        await tapKey(tester, 'confirmExtraIngredient');
      }
      expect(textOf(tester, 'calculatorDose'), '');
      await type(tester, 'calculatorVolume', '2');
      await type(tester, 'calculatorDose', '250.5');
      expect(find.text('2505\u00A0IU/\u2060mL'), findsOneWidget);
      expect(find.text('5010\u00A0IU'), findsOneWidget);
      expect(find.text('10\u00A0units'), findsOneWidget);
      expect(find.text('250\u00A0IU'), findsOneWidget);
      expect(find.text('0.5\u00A0IU'), findsOneWidget);
      expect(find.textContaining('mg'), findsNothing);

      await tapKey(tester, 'calculatorBlend');
      expect(textOf(tester, 'calculatorDose'), '');
      expect(find.text('mg'), findsWidgets);
      expect(find.text('IU'), findsNothing);
    });
  });

  String missing(WidgetTester tester) => tester
      .widget<Text>(find.descendant(
        of: key('calculatorMissing'),
        matching: find.byType(Text),
      ))
      .data!;

  String fullDoses(WidgetTester tester) => tester
      .widget<LargeValue>(find.descendant(
        of: key('calculatorFullDoses'),
        matching: find.byType(LargeValue),
      ))
      .value;

  Future<void> doseOf(WidgetTester tester, String name) async {
    final field = find.byWidgetPredicate((it) =>
        it is FormDropdownField<String?> && it.label == t.calculatorDoseOf);
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).last);
    await tester.pumpAndSettle();
  }

  testWidgets('the calculator says what is missing', (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const MixingCalculatorPage());
      expect(missing(tester),
          'Still missing: Amount in total, Liquid in total, Dose');
      await type(tester, 'calculatorDose', '1');
      expect(
          missing(tester), 'Still missing: Amount in total, Liquid in total');
      await type(tester, 'calculatorAmount', '10');
      expect(missing(tester), 'Still missing: Liquid in total');
      await tapKey(tester, 'calculatorByStrength');
      expect(missing(tester), 'Still missing: Strength');
      await type(tester, 'calculatorStrength', '4');
      expect(find.byKey(const ValueKey('calculatorMissing')), findsNothing);
      expect(find.text('25\u00A0units'), findsOneWidget);
      expect(find.byKey(const ValueKey('calculatorFullDoses')), findsNothing);
      await type(tester, 'calculatorVolume', '2.6');
      expect(fullDoses(tester), '10');

      await tapKey(tester, 'calculatorInUse');
      expect(missing(tester), 'Still missing: Vial');
    });
  });

  testWidgets('total and strength convert each other and keep fractions',
      (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const MixingCalculatorPage());
      await type(tester, 'calculatorAmount', '10');
      await type(tester, 'calculatorVolume', '3');
      await type(tester, 'calculatorDose', '1');
      expect(fullDoses(tester), '10');
      await tapKey(tester, 'calculatorByStrength');
      expect(textOf(tester, 'calculatorStrength'), '3.3333');
      expect(fullDoses(tester), '10');
      await tapKey(tester, 'calculatorByTotal');
      expect(textOf(tester, 'calculatorAmount'), '10');

      await tapKey(tester, 'calculatorByStrength');
      await type(tester, 'calculatorVolume', '');
      await type(tester, 'calculatorStrength', '5');
      await tapKey(tester, 'calculatorByTotal');
      expect(textOf(tester, 'calculatorAmount'), '');
      await type(tester, 'calculatorAmount', '8');

      await tapKey(tester, 'calculatorStartOver');
      for (final field in ['Amount', 'Volume', 'Dose']) {
        expect(textOf(tester, 'calculator$field'), '', reason: field);
      }
    });
  });

  testWidgets('a blend by the dose of one part, then saved as a supply',
      (tester) async {
    await run(tester, () async {
      await preferences
          .saveCompound(preferences.compoundByName('KLOW')!.copyWith(parts: [
        CompoundPart(compound: 'bpc-157', amount: mg('10')),
        CompoundPart(compound: 'tb-500', amount: mg('10')),
        CompoundPart(compound: 'ghk-cu', amount: mg('50')),
        CompoundPart(compound: 'kpv', amount: mg('10')),
      ]));
    }, () async {
      await show(tester, const MixingCalculatorPage());
      await pickCompound(tester, 'KLOW');
      await type(tester, 'calculatorVolume', '4');
      await type(tester, 'calculatorDose', '4');
      expect(find.text('20\u00A0units'), findsOneWidget);
      expect(find.text('GHK-Cu'), findsWidgets);
      expect(find.text('2.5\u00A0mg'), findsOneWidget);
      expect(fullDoses(tester), '20');

      await doseOf(tester, 'GHK-Cu');
      expect(textOf(tester, 'calculatorDose'), '2.5');
      expect(find.text('20\u00A0units'), findsOneWidget);
      await type(tester, 'calculatorDose', '5');
      expect(find.text('40\u00A0units'), findsOneWidget);
      expect(find.text('1\u00A0mg'), findsNWidgets(3));
      expect(fullDoses(tester), '10');
      await doseOf(tester, 'Together');
      expect(textOf(tester, 'calculatorDose'), '8');

      await tapKey(tester, 'calculatorSave');
      expect(textOf(tester, 'newVialName'), 'KLOW');
      expect(textOf(tester, 'vialVolume'), '4');
      await tapKey(tester, 'newVialAdd');
      final vial = vialNamed('KLOW');
      expect(vial.totalDose, mg('80'));
      expect(vial.molecule.normalizedName, 'klow');
      expect(supplies.historyOf(vial.id)!.vial!.parts, hasLength(4));
      expect(supplies.contentsOf(vial).volume.value, '4'.toFraction);
      await waitFor(tester, find.byKey(const ValueKey('calculatorStartOver')));
    });
  });

  testWidgets('the calculator of a blend fits small screens in German',
      (tester) async {
    LocaleSettings.setLocaleRawSync('de');
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    await run(tester, () async {}, () async {
      for (final (width, scale) in [(320.0, 2.0), (412.0, 1.0)]) {
        tester.view.physicalSize = Size(width, 800);
        await tester.pumpWidget(const SizedBox());
        await tester
            .pumpWidget(wrap(const MixingCalculatorPage(), textScale: scale));
        await flush(tester);
        await pickCompound(tester, 'KLOW');
        expect(missing(tester), contains('Menge von GHK-Cu'));
        for (final part in ['bpc-157', 'tb-500', 'ghk-cu', 'kpv']) {
          await tapKey(tester, 'blendPart_$part');
          await type(tester, 'extraIngredientAmount', '12,5');
          await tapKey(tester, 'confirmExtraIngredient');
        }
        await type(tester, 'calculatorVolume', '3');
        await type(tester, 'calculatorDose', '1');
        await tester.ensureVisible(key('calculatorStartOver'));
        await tester.pumpAndSettle();
        expect(fullDoses(tester), '50');
        expect(tester.takeException(), isNull, reason: '$width, $scale');
        expect(splitNumbers(), isEmpty, reason: '$width, $scale');
      }
    });
  });

  testWidgets('a result without a compound asks for one before it is saved',
      (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const MixingCalculatorPage());
      expect(find.byKey(const ValueKey('calculatorSave')), findsNothing);
      await tapKey(tester, 'calculatorByStrength');
      await type(tester, 'calculatorStrength', '5');
      await tapKey(tester, 'calculatorSave');
      await tester.enterText(key('compoundSearch'), 'Tirzepatide');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Tirzepatide').first);
      await flush(tester);
      expect(textOf(tester, 'vialStrength'), '5');
      expect(textOf(tester, 'vialVolume'), '');
      await type(tester, 'vialVolume', '2');
      await tapKey(tester, 'newVialAdd');
      expect(vialNamed('Tirzepatide').totalDose, mg('10'));
    });
  });

  testWidgets('a mixture from the calculator becomes an own blend',
      (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const MixingCalculatorPage());
      await tapKey(tester, 'calculatorBlend');
      await addPart(tester, 'BPC-157', '10');
      await addPart(tester, 'KPV', '5');
      await type(tester, 'calculatorVolume', '3');
      await tapKey(tester, 'calculatorSave');
      await type(tester, 'blendName', 'Repair Mix');
      await tapKey(tester, 'blendSave');
      await waitFor(tester, find.byKey(const ValueKey('newVialAdd')));
      await tapKey(tester, 'newVialAdd');
      expect(vialNamed('Repair Mix').totalDose, mg('15'));
      expect(sharesOf(preferences.compoundByName('Repair Mix')!.parts),
          [('bpc-157', '10'), ('kpv', '5')]);
    });
  });

  testWidgets('the dose of an ingredient never becomes that of the whole blend',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial());
    }, () async {
      Future<void> mixByDoseOfKpv() async {
        await type(tester, 'calculatorVolume', '3');
        await doseOf(tester, 'KPV');
        await type(tester, 'calculatorDose', '0.5');
        expect(find.text('30\u00A0units'), findsOneWidget);
      }

      await show(tester, const MixingCalculatorPage());
      await tapKey(tester, 'calculatorBlend');
      await addPart(tester, 'BPC-157', '10');
      await addPart(tester, 'KPV', '5');
      await mixByDoseOfKpv();
      await tester.ensureVisible(find.byTooltip('Delete: KPV'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete: KPV'));
      await tester.pumpAndSettle();
      expect(textOf(tester, 'calculatorDose'), '');

      await addPart(tester, 'KPV', '5');
      await mixByDoseOfKpv();
      await tapKey(tester, 'calculatorInUse');
      expect(textOf(tester, 'calculatorDose'), '');

      await tapKey(tester, 'calculatorNewVial');
      await mixByDoseOfKpv();
      await tapKey(tester, 'calculatorBlend');
      expect(textOf(tester, 'calculatorDose'), '');

      await type(tester, 'calculatorDose', '2');
      await tapKey(tester, 'calculatorInUse');
      expect(textOf(tester, 'calculatorDose'), '2');
    });
  });

  testWidgets('amounts changed while a mixture is named reach the supply',
      (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const MixingCalculatorPage());
      await tapKey(tester, 'calculatorBlend');
      await addPart(tester, 'BPC-157', '10');
      await addPart(tester, 'KPV', '5');
      await type(tester, 'calculatorVolume', '3');
      await tapKey(tester, 'calculatorSave');
      await type(tester, 'blendName', 'Repair Mix');
      await tapKey(tester, 'blendPart_kpv');
      await type(tester, 'extraIngredientAmount', '20');
      await tapKey(tester, 'confirmExtraIngredient');
      await tapKey(tester, 'blendSave');
      await waitFor(tester, find.byKey(const ValueKey('newVialAdd')));
      await tapKey(tester, 'newVialAdd');
      final vial = vialNamed('Repair Mix');
      expect(vial.totalDose, mg('30'));
      expect(sharesOf(supplies.historyOf(vial.id)!.vial!.parts),
          [('bpc-157', '10'), ('kpv', '20')]);
      expect(supplies.contentsOf(vial).volume.value, '3'.toFraction);
    });
  });

  testWidgets('the calculator takes compound and dose from a schedule',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial());
      await schedules.add(MedicationSchedule(
        id: 2,
        name: 'Tablet',
        dose: mg('1'),
        scheduling: const DailySchedule(intakeTimes: [_eight]),
        startDate: Date(year: 2026, month: 6, day: 10),
        molecule: _tirzepatide,
        administrationRoute: AdministrationRoute.oral,
        dosingBasis: DosingBasis.mass,
      ));
    }, () async {
      await show(tester, const MixingCalculatorPage());
      await tapKey(tester, 'calculatorFromSchedule');
      expect(find.byKey(const ValueKey('calculatorSchedule_2')), findsNothing);
      await tester.tap(key('calculatorSchedule_1'));
      await flush(tester);
      expect(textOf(tester, 'calculatorDose'), '2');
      expect(
        tester
            .widget<CompoundPickerField>(find.byType(CompoundPickerField))
            .value,
        _tirzepatide,
      );
      expect(
          missing(tester), 'Still missing: Amount in total, Liquid in total');

      await tapKey(tester, 'calculatorInUse');
      await tapKey(tester, 'calculatorFromSchedule');
      await tester.tap(key('calculatorSchedule_1'));
      await flush(tester);
      expect(find.text('40\u00A0units'), findsOneWidget);
      expect(fullDoses(tester), '5');
      expect(find.text('Full doses left'), findsOneWidget);
    });
  });

  testWidgets('a supply from a schedule keeps its ester', (tester) async {
    await run(tester, () async {
      await schedules.add(MedicationSchedule(
        id: 2,
        name: 'Oil',
        dose: mg('50'),
        scheduling: const DailySchedule(intakeTimes: [_eight]),
        startDate: Date(year: 2026, month: 6, day: 10),
        molecule: KnownMolecules.testosterone,
        ester: Ester.cypionate,
        administrationRoute: AdministrationRoute.injection,
        dosingBasis: DosingBasis.mass,
      ));
    }, () async {
      await show(tester, const MixingCalculatorPage());
      await tapKey(tester, 'calculatorFromSchedule');
      await tester.tap(key('calculatorSchedule_2'));
      await flush(tester);
      await type(tester, 'calculatorAmount', '2000');
      await type(tester, 'calculatorVolume', '10');
      await tapKey(tester, 'calculatorSave');
      await tapKey(tester, 'newVialAdd');
      expect(supplies.medicationItems.single.ester, Ester.cypionate);
    });
  });

  testWidgets('the calculator counts in IU where a compound does',
      (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const MixingCalculatorPage());
      await pickCompound(tester, 'HCG');
      await type(tester, 'calculatorAmount', '5000');
      await type(tester, 'calculatorVolume', '2');
      await type(tester, 'calculatorDose', '250');
      expect(find.text('2500\u00A0IU/\u2060mL'), findsOneWidget);
      expect(find.text('10\u00A0units'), findsOneWidget);
      expect(fullDoses(tester), '20');
      await tapKey(tester, 'calculatorSave');
      expect(textOf(tester, 'vialAmount'), '5000');
      await tapKey(tester, 'newVialAdd');
      expect(vialNamed('HCG').totalDose, mg('5000'));
    });
  });

  testWidgets('liquid at the moment of a dose shows what will be saved',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial());
      await take(supplies.medicationItems.single, now);
    }, () async {
      final id = supplies.medicationItems.single.id;
      await show(tester, VialLiquidPage(vialId: id));
      await type(tester, 'liquid_volume', '2.4');
      expect(textOf(tester, 'liquid_added'), '0.4');
      expect(textOf(tester, 'liquid_strength'), '4.1667');
      await tapKey(tester, 'vialLiquidSave');
      expect(
          supplies.contentsOf(supplies.medicationItems.single).strength.value,
          '25/6'.toFraction);
    });
  });

  testWidgets('liquid by a strength typed in µg', (tester) async {
    await run(tester, () async {
      await preferences.setCompoundDisplayUnit(_tirzepatide, DoseUnit.ug);
      await addVial(aVial());
    }, () async {
      final id = supplies.medicationItems.single.id;
      await show(tester, VialLiquidPage(vialId: id));
      await type(tester, 'liquid_strength', '4000');
      expect(textOf(tester, 'liquid_added'), '0.5');
      expect(textOf(tester, 'liquid_volume'), '2.5');
      expect(find.text('5000\u00A0µg/\u2060mL'), findsOneWidget);
      expect(find.text('4000\u00A0µg/\u2060mL'), findsOneWidget);
      await tapKey(tester, 'vialLiquidSave');
      final item = supplies.medicationItems.single;
      expect(item.dosePerUnit, mg('4'));
      expect(item.remainingDose, mg('10'));
    });
  });

  testWidgets('a supply card rounds the strength and keeps a small rest',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial(strength: '80/21'));
      await supplies.changeVials((store) => store.adjust(
          supplies.medicationItems.single.id,
          left: mg('0.1'),
          reason: AdjustmentReason.counted));
    }, () async {
      await show(tester, const Scaffold(body: PharmacyPage()));
      expect(
          find.text(
              'Tirzepatide • 3.8095\u00A0mg/\u2060mL\n0.026\u00A0mL left'),
          findsOneWidget);
    });
  });

  testWidgets('used liquid typed by hand follows a corrected strength',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial());
      final item = supplies.medicationItems.single;
      await supplies.updateItem(item.copyWith(usedDose: mg('2.5')));
    }, () async {
      await show(tester, EditItemPage(item: supplies.medicationItems.single));
      await tester.ensureVisible(find.widgetWithText(TextField, '5'));
      await tester.enterText(find.widgetWithText(TextField, '5'), '4');
      await tester.pumpAndSettle();
      await tapKey(tester, 'editItemSave');
      await tapKey(tester, 'strengthWrongFromStart');
      final item = supplies.medicationItems.single;
      expect(item.totalDose, mg('8'));
      expect(item.usedDose, mg('2'));
      expect(supplies.contentsOf(item).volume.value, '1.5'.toFraction);
    });
  });

  File pdf() => File('${Directory.systemTemp.createTempSync().path}/lab.pdf')
    ..writeAsBytesSync('%PDF-1.7 invented'.codeUnits);

  File photo() => File('${Directory.systemTemp.createTempSync().path}/box.png')
    ..writeAsBytesSync(_png);

  Future<void> attach(FileHolder holder, int id, File file) => supplies
      .addFile(holder, id, path: file.path, name: file.uri.pathSegments.last);

  const pack = SupplyBatch(id: 70, name: 'Juni-Packung vom Großhändler');

  testWidgets('three vials become a pack, tapped twice', (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const NewVialPage(name: 'Tirzepatide 10'));
      await pickCompound(tester, 'Tirzepatide');
      await type(tester, 'vialAmount', '10');
      await type(tester, 'vialVolume', '2');
      expect(find.byKey(const ValueKey('groupAsBatch')), findsNothing);
      await type(tester, 'vialCount', '3');
      expect(find.byKey(const ValueKey('groupAsBatch')), findsOneWidget);
      await tester.tap(key('newVialAdd'));
      await tester.tap(key('newVialAdd'));
      await flush(tester);

      final batch = supplies.batches.single;
      expect(batch.name, 'Tirzepatide 10');
      expect(supplies.membersOf(batch.id).map((it) => it.isUnopened),
          [true, true, true]);

      await show(tester, BatchPage(id: batch.id));
      expect(find.text('3 of 3'), findsOneWidget);
      await tapKey(tester, 'batchPart_0');
      await tapKey(tester, 'putInUse');
      expect(supplies.stock.first.stage, VialStage.inUse);
      await tapKey(tester, 'markEmpty');
      expect(supplies.stock.first.stage, VialStage.empty);
      expect(find.byKey(const ValueKey('putInUse')), findsNothing);
      await tapKey(tester, 'discardVial');
      await tapKey(tester, 'bringBack');
      expect(supplies.stock.first.stage, VialStage.empty);
      await tester.tap(find.byType(CloseButton));
      await flush(tester);
      expect(find.text('2 of 3'), findsOneWidget);

      await tapKey(tester, 'editBatch');
      await tapKey(tester, 'batchDelete');
      await tapKey(tester, 'confirmDeleteConfirmButton');
      expect(supplies.batches, isEmpty);
      expect(supplies.stock, hasLength(3));
      expect(find.text('open'), findsOneWidget);
    });
  });

  testWidgets('saved untouched, a pack, a bottle and a vial stay as they are',
      (tester) async {
    await run(tester, () async {
      await supplies.changeVials((store) => store.addVials(
            aVial(stage: VialStage.reserve),
            batch: pack,
            count: 2,
          ));
      await supplies.changeVials((store) async {
        await store.addBottles(
          MixingLiquid(
            id: 5,
            volume: mg('30'),
            brand: 'Hospira',
            stage: VialStage.reserve,
            expiresOn: Date(year: 2027),
          ),
          batch: const SupplyBatch(id: 71, name: 'Water'),
        );
        return null;
      });
    }, () async {
      final bottle = supplies.stock.whereType<StockedBottle>().single;
      final before = await tester.runAsync(db.dump);
      for (final (page, button) in [
        (EditBatchPage(batch: supplies.batches.first), 'batchSave'),
        (BottlePage(bottle: bottle.bottle, left: bottle.left), 'bottleSave'),
        (
          VialDetailsPage(
            vial: (supplies.stock.first as StockedItem).vial!,
            name: 'Vial',
          ),
          'vialDetailsSave'
        ),
      ]) {
        await show(tester, page);
        await tapKey(tester, button);
        expect(find.text('open'), findsOneWidget, reason: button);
        expect(await tester.runAsync(db.dump), before, reason: button);
      }
    });
  });

  testWidgets('a bottle is emptied and comes back, two become a pack',
      (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const BottlePage(brand: 'Hospira'));
      await type(tester, 'bottleVolume', '30');
      await type(tester, 'bottleCount', '2');
      await tapKey(tester, 'bottleSave');
      expect(supplies.bottles, hasLength(2));
      expect(supplies.batches.single.name, 'Hospira');

      final (bottle, left) = supplies.bottles.first;
      await show(tester, BottlePage(bottle: bottle, left: left));
      await tapKey(tester, 'putInUse');
      expect(supplies.bottles.first.$1.openedOn, Date.today());
      await tapKey(tester, 'markEmpty');
      expect(supplies.bottlesToMixWith, hasLength(1));
      await tapKey(tester, 'bringBack');
      expect(supplies.bottlesToMixWith, hasLength(2));
      await tapKey(tester, 'bottleSave');
      expect(supplies.bottles.first.$1.openedOn, Date.today());
    });
  });

  testWidgets('the form of a vial leaves its files to the page of the vial',
      (tester) async {
    await run(tester, () => addVial(aVial()), () async {
      await show(tester, EditItemPage(item: supplies.medicationItems.single));
      expect(find.byType(EditItemPage), findsOneWidget);
      expect(find.byType(FilesCard, skipOffstage: false), findsNothing);
    });
  });

  testWidgets('a file is attached once, opened and deleted', (tester) async {
    await run(tester, () => addVial(aVial()), () async {
      final id = supplies.medicationItems.single.id;
      final picker = _Picker(photo().path);
      FileSelectorPlatform.instance = picker;
      await show(tester, VialPage(id: id));

      await tester.ensureVisible(key('chooseFile'));
      await tester.pumpAndSettle();
      await tester.tap(key('chooseFile'));
      await tester.tap(key('chooseFile'));
      await flush(tester);
      final file = supplies.filesOf(FileHolder.supplyItem, id).single;
      expect(file.name, 'box.png');
      expect(picker.asked, 1);

      await tapKey(tester, 'file_${file.id}');
      final shown = tester.widget<Image>(find.descendant(
          of: find.byType(InteractiveViewer), matching: find.byType(Image)));
      expect(shown.image, isA<ResizeImage>());
      expect((shown.image as ResizeImage).width, 4096);
      await tester.tap(find.byType(CloseButton));
      await flush(tester);

      await tapKey(tester, 'deleteFile_${file.id}');
      await tapKey(tester, 'confirmDeleteConfirmButton');
      expect(supplies.filesOf(FileHolder.supplyItem, id), isEmpty);
      expect(supplies.contentOf(file)!.existsSync(), isFalse);

      picker.path = (File('${picker.path}.txt')..writeAsStringSync('a')).path;
      await tapKey(tester, 'chooseFile');
      expect(find.text('Nikki takes photos and PDF files.'), findsOneWidget);
    });
  });

  testWidgets('a vial that runs low stands on Home until it is discarded',
      (tester) async {
    await run(tester, () async {
      await addVial(aVial());
      await addVial(aVial(name: 'Spare', stage: VialStage.reserve));
      await addVial(aVial(
              name: 'Old spare', amount: '1', stage: VialStage.reserve)
          .withColumns({'expiresOn': '${Date(year: 2026, month: 6, day: 1)}'}));
    }, () async {
      await tester.pumpWidget(wrap(const HomePage()));
      await flush(tester);
      expect(find.text('Running low'), findsNothing);
      expect(find.textContaining('Old spare'), findsNothing);

      final id = vialNamed('Tirzepatide 10').id;
      await tester.runAsync(() => supplies.changeVials((store) =>
          store.adjust(id, left: mg('2'), reason: AdjustmentReason.counted)));
      await flush(tester);
      expect(key('stock_$id'), findsOneWidget);
      expect(find.textContaining('Running low'), findsOneWidget);
      expect(find.textContaining('Not enough for the dose on Jun 16, 2026'),
          findsOneWidget);

      await tapKey(tester, 'stock_$id');
      await tapKey(tester, 'discardVial');
      await tester.tap(find.byType(CloseButton));
      await flush(tester);
      expect(find.byKey(ValueKey('stock_$id')), findsNothing);
    });
  });

  testWidgets('a paused schedule takes its warning off the supplies',
      (tester) async {
    await run(tester, () => addVial(aVial(amount: '3')), () async {
      await tester.pumpWidget(wrap(const Scaffold(body: PharmacyPage())));
      await flush(tester);
      expect(find.textContaining('Not enough for the dose on'), findsOneWidget);

      await tester.runAsync(() => schedules.deleteSchedule(schedule));
      await flush(tester);
      expect(find.textContaining('Not enough for the dose on'), findsNothing);
    });
  });

  for (final isLaunch in [false, true]) {
    testWidgets(
        'a stock reminder opens its vial, ${isLaunch ? 'closed' : 'open'} app',
        (tester) async {
      final plugin = FakeFlutterLocalNotificationsPlugin();
      final create = NotificationService.createPlugin;
      final isSupported = NotificationService.isPlatformSupported;
      NotificationService.createPlugin = () => plugin;
      NotificationService.isPlatformSupported = () => true;
      addTearDown(() {
        NotificationService.createPlugin = create;
        NotificationService.isPlatformSupported = isSupported;
      });
      await run(tester, () async {
        await preferences.setNotificationsEnabled(true);
        await addVial(aVial(name: 'Spare', stage: VialStage.reserve));
      }, () async {
        final tap = NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
          id: 99,
          payload: NotificationService().encodePayload(
            scheduleId: null,
            stockId: vialNamed('Spare').id,
            scheduledTime: now,
            isAnnouncement: true,
          ),
        );
        if (isLaunch) {
          plugin.launchDetails =
              NotificationAppLaunchDetails(true, notificationResponse: tap);
        }
        final household = (await tester.runAsync(() => openHousehold(
              db,
              preferences,
              diary: PersonalDiary(
                preferences,
                schedules: schedules,
                states: states,
                intakes: intakes,
                supplies: supplies,
              ),
            )))!;
        await tester.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<Household>.value(value: household),
            ChangeNotifierProvider(
                create: (_) => ReminderNotesState()..markReady()),
            ChangeNotifierProvider(create: (_) => BloodTestProvider()),
            ChangeNotifierProvider(create: (_) => MeasurementProvider()),
            ChangeNotifierProvider(create: (_) => MealProvider()),
            ChangeNotifierProvider(
                create: (_) =>
                    LinkedAppProvider(onStored: () async {}, apps: const [])),
            ChangeNotifierProvider(
                create: (_) => AppThemeProvider(preferences)),
            ChangeNotifierProvider(create: (_) => LocaleProvider(preferences)),
          ],
          child: wrap(const SizedBox(), app: const MonaApp()),
        ));
        await flush(tester);
        if (!isLaunch) {
          DateTime expiryReminder() => plugin.scheduled
              .where((it) => '${it['body']}'.startsWith('Expires on'))
              .single['date'] as DateTime;
          expect(expiryReminder().toLocal().toDate,
              Date(year: 2027, month: 1, day: 24));
          await tester.runAsync(() =>
              preferences.setStockLimits(const StockLimits(daysBefore: 3)));
          await flush(tester);
          expect(expiryReminder().toLocal().toDate,
              Date(year: 2027, month: 1, day: 28));

          expect(find.byType(VialPage), findsNothing);
          plugin.capturedOnTap!(tap);
          await flush(tester);
        }
        expect(tester.widget<VialPage>(find.byType(VialPage)).id,
            vialNamed('Spare').id);
        await tester.pumpWidget(const SizedBox());
      });
    });
  }

  testWidgets('limits: typed, switched off, too high', (tester) async {
    await run(tester, () async {}, () async {
      await show(tester, const StockLimitsPage());
      expect(find.text('From 20 % left'), findsOneWidget);
      await tapKey(tester, 'limitVials');
      await tester.enterText(find.byType(TextField), '101');
      await tester.pumpAndSettle();
      expect(find.text('Only whole numbers up to 100'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '35');
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await flush(tester);
      expect(preferences.stockLimits, const StockLimits(vialPercent: 35));

      await tapKey(tester, 'limitDays');
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await flush(tester);
      expect(preferences.stockLimits,
          const StockLimits(vialPercent: 35, daysBefore: null));
      expect(find.text('Off'), findsOneWidget);
    });
  });

  final pages = <String, Widget Function()>{
    'pack': () => BatchPage(id: pack.id),
    'edit pack': () => EditBatchPage(batch: supplies.batches.single),
    'new bottle': () => const BottlePage(brand: 'Bakteriostatisches Wasser'),
    'limits': () => const StockLimitsPage(),
    'new blend': () => const BlendPage(initialName: 'Reparaturmischung'),
    'blend': () => BlendPage(compound: preferences.compoundByName('KLOW')),
    'supplies': () => const Scaffold(body: PharmacyPage()),
    'new item': NewItemPage.new,
    'new vial': () => const NewVialPage(name: 'Tirzepatid von der Apotheke'),
    'bottle': () => BottlePage(
          bottle: supplies.bottles.single.$1,
          left: supplies.bottles.single.$2,
        ),
    'mix': () => MixPage(powder: supplies.powders.single),
    'vial': () => VialPage(id: vialNamed('Tirzepatide 10').id),
    'details': () => VialDetailsPage(
          vial: supplies.historyOf(vialNamed('Tirzepatide 10').id)!.vial!,
          name: 'Tirzepatide 10',
        ),
    'liquid': () => VialLiquidPage(
          vialId: vialNamed('Tirzepatide 10').id,
          liquid: supplies
              .historyOf(vialNamed('Tirzepatide 10').id)!
              .liquids
              .single,
        ),
    'start': () => VialStartPage(vialId: vialNamed('Tirzepatide 10').id),
    'adjust': () => AdjustVialPage(item: vialNamed('Tirzepatide 10')),
    'calculator': () => const MixingCalculatorPage(),
    'take': () => TakeMedicationPage(schedule),
    'edit dose': () => EditIntakePage(intakes.takenIntakes.first),
    'edit item': () => EditItemPage(item: vialNamed('Tirzepatide 10')),
    'schedule': () => SchedulePage(scheduleId: 1),
    'home': () => const HomePage(),
  };

  for (final MapEntry(key: name, value: page) in pages.entries) {
    testWidgets('$name fits every size, in German, light and dark',
        (tester) async {
      LocaleSettings.setLocaleRawSync('de');
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      await run(tester, () async {
        await addVial(aVial(parts: [
          CompoundPart(compound: 'Tirzepatide', amount: mg('9.995')),
          CompoundPart(
            compound: 'Vitamin B12',
            amount: mg('0.005'),
            displayUnit: DoseUnit.ug,
          ),
        ]));
        final vial = vialNamed('Tirzepatide 10');
        await take(vial, DateTime(2026, 6, 9, 8));
        await supplies.changeVials((store) async {
          await store.saveBottle(MixingLiquid(
              id: 5, volume: mg('30'), brand: 'Bakteriostatisches Wasser'));
          return store.addLiquid(
              liquid(vial.id, '0.5', DateTime(2026, 6, 8, 8), bottleId: 5));
        });
        await supplies.changeVials((store) => store.adjust(vial.id,
            left: mg('1.5'), reason: AdjustmentReason.spilled));
        await supplies.changeVials((store) => store.addVials(
              aVial(name: 'Zweites Vial', stage: VialStage.reserve),
              count: 3,
              batch: pack,
            ));
        await attach(FileHolder.supplyItem, vial.id, photo());
        await attach(FileHolder.supplyItem, vial.id, pdf());
        await attach(FileHolder.batch, pack.id, pdf());
        await addVial(
            aVial(name: 'Pulver', stage: VialStage.powder, strength: null));
      }, () async {
        for (final width in [320.0, 412.0]) {
          for (final scale in [1.0, 2.0]) {
            for (final brightness in Brightness.values) {
              tester.view.physicalSize = Size(width, 800);
              await tester.pumpWidget(const SizedBox());
              await tester.pumpWidget(
                  wrap(page(), textScale: scale, brightness: brightness));
              await flush(tester);
              expect(tester.takeException(), isNull,
                  reason: '$name, $width dp, scale $scale, $brightness');
              expect(splitNumbers(), isEmpty,
                  reason: '$name, $width dp, scale $scale');
              final scrollable = find.byType(Scrollable).first;
              if (tester.any(scrollable)) {
                await tester.drag(scrollable, const Offset(0, -20000),
                    warnIfMissed: false);
                await tester.pumpAndSettle();
                expect(tester.takeException(), isNull,
                    reason: '$name at its end, $width dp, scale $scale');
              }
              for (final button in tester.widgetList<IconButton>(
                find.byWidgetPredicate((it) =>
                    it is IconButton &&
                    it.icon is Icon &&
                    (it.icon as Icon).icon == Symbols.delete_rounded),
              )) {
                expect(button.tooltip, isNotNull);
              }
            }
          }
        }
      });
    });
  }
  test('a store of its own changes nothing by reading', () async {
    await addVial(aVial());
    final before = await db.dump();
    await VialStore(db).history(supplies.medicationItems.single.id);
    expect(await db.dump(), before);
  });
}
