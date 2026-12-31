import 'package:decimal/decimal.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/dead_space.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/historical_schemas.dart';
import 'package:mona/services/db/nikki_schema.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/vial_store.dart';
import 'package:mona/util/fractions.dart';
import 'package:mona/util/ids.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'diary.dart';
import 'fixtures.dart';

/// @agent claude-opus-5-6
class VialDiary {
  static final _schedule =
      aMedicationSchedule(administrationRoute: AdministrationRoute.injection);

  final Database db;
  final MedicationIntakeProvider intakes;
  final SupplyItemProvider supplies;
  final MedicationIntakeManager manager;
  final VialStore store;

  VialDiary._(this.db, this.intakes, this.supplies, this.manager)
      : store = VialStore(db);

  static Future<Database> fastDatabase() async {
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    addTearDown(db.close);
    for (final statement in historicalSchemaFor(currentDatabaseVersion)) {
      await db.execute(statement);
    }
    await applyNikkiSteps(db);
    await db.execute('PRAGMA foreign_keys = ON');
    return db;
  }

  static Future<VialDiary> open([Database? database]) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (call) async => call.method == 'getLocalTimezone' ? 'Etc/UTC' : null,
    );
    SharedPreferences.setMockInitialValues({});
    final db = database ?? await AppDatabase.getInstance().database;
    final preferences = await PreferencesService.init();
    final (
      :schedules,
      :intakes,
      :supplies,
      bloodTests: _,
      measurements: _,
      meals: _
    ) = await db.providers(preferences);
    await schedules.add(_schedule);
    return VialDiary._(db, intakes, supplies,
        MedicationIntakeManager(intakes, supplies, preferences));
  }

  static DateTime day(int day) =>
      DateTime.utc(2026, 3, 1, 8).add(Duration(days: day));

  Future<void> addMonaVial(int id,
          {String total = '10', String strength = '5'}) =>
      supplies.add(aMedicationSupplyItem(
        id: id,
        totalDose: Decimal.parse(total),
        usedDose: Decimal.zero,
        dosePerUnit: Decimal.parse(strength),
        administrationRoute: AdministrationRoute.injection,
      ));

  int get scheduleId => _schedule.id;

  MedicationSupplyItem item(int id) =>
      supplies.getItemById(id)! as MedicationSupplyItem;

  Future<VialHistory> history(int id) async => (await store.history(id))!;

  Future<MedicationIntake> take(
    int vialId,
    int on,
    String dose, {
    String? wasted,
    String? deadSpace,
    Map<int, Decimal> otherVials = const {},
  }) =>
      manager.takeMedication(
        takenDose: Decimal.parse(dose),
        takenDateTime: day(on),
        medicationItem: item(vialId),
        schedule: _schedule,
        wastedAmount: wasted == null ? null : Decimal.parse(wasted),
        deadSpace: deadSpace == null
            ? null
            : CustomDeadSpace(Decimal.parse(deadSpace)),
        otherVials: otherVials,
      );

  Future<void> edit(
    MedicationIntake intake, {
    String? dose,
    int? on,
    int? vialId,
    Map<int, Decimal>? otherVials,
  }) =>
      manager.editIntake(
        intake,
        takenDose: dose == null ? intake.takenDose : Decimal.parse(dose),
        wastedAmount: intake.wastedAmount,
        deadSpace: intake.deadSpace,
        takenDateTime: on == null ? intake.takenDateTime! : day(on),
        takenTimeZone: intake.takenTimeZone!,
        medicationItem: switch (vialId ?? intake.medicationSupplyItemId) {
          final id? => item(id),
          null => null,
        },
        otherVials: otherVials,
      );

  VialLiquid liquid(int vialId, int on, String volume,
          {int? id, int? bottleId}) =>
      VialLiquid(
        id: id ?? randomId(),
        vialId: vialId,
        bottleId: bottleId,
        volume: volume.toFraction,
        time: day(on),
      );

  Future<VialProblem?> addLiquid(VialLiquid liquid) async {
    final problem = await store.addLiquid(liquid);
    await supplies.fetchItems();
    return problem;
  }

  Future<VialProblem?> deleteLiquid(VialLiquid liquid) async {
    final problem = await store.deleteLiquid(liquid);
    await supplies.fetchItems();
    return problem;
  }

  Future<void> refresh() async {
    await intakes.fetchIntakes();
    await supplies.fetchItems();
  }
}
