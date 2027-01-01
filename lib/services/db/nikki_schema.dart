import 'package:sqflite/sqlite_api.dart';

const Map<String, List<String>> nikkiSteps = {
  'people': [_createPeople, _createYourself, _createOwners],
  'settings': [_createSettings],
  'imported rows': [_createImportedRows],
  'supply adjustments': [_createSupplyAdjustments],
  'measurements': [_createMeasurements, _createMeasurementsIndex],
  'compounds': [_createCompounds],
  'schedule states': [_createScheduleStates],
  'meals': [_createFoods, _createMeals, _createMealsIndex],
  'schedule changes': [
    'ALTER TABLE nikki_schedule_states ADD COLUMN endDate TEXT',
    'ALTER TABLE nikki_schedule_states '
        'ADD COLUMN reminderOnly INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE nikki_schedule_states ADD COLUMN draw TEXT',
    _createScheduleChanges,
  ],
  'skipped doses': [_createSkippedDoses, _createIntakeDetails],
  'site groups': [
    _createSiteGroups,
    'ALTER TABLE nikki_schedule_states ADD COLUMN siteGroup INTEGER '
        'REFERENCES nikki_site_groups(id) ON DELETE SET NULL',
  ],
  'vials': [
    _createVials,
    _createMixingLiquids,
    _createVialLiquids,
    _createIntakeSupplies,
    _createIntakeSuppliesIndex,
    _fillIntakeSupplies,
  ],
  'batches': [
    _createBatches,
    'ALTER TABLE nikki_vials ADD COLUMN batchId INTEGER '
        'REFERENCES nikki_batches(id) ON DELETE SET NULL',
    'ALTER TABLE nikki_vials ADD COLUMN discardOn TEXT',
    'ALTER TABLE nikki_mixing_liquids ADD COLUMN batchId INTEGER '
        'REFERENCES nikki_batches(id) ON DELETE SET NULL',
    'ALTER TABLE nikki_mixing_liquids ADD COLUMN expiresOn TEXT',
    'ALTER TABLE nikki_mixing_liquids '
        "ADD COLUMN stage TEXT NOT NULL DEFAULT 'inUse'",
  ],
  'files': [_createFiles],
  'symptoms': [_createSymptomChecks, _createSymptoms],
  'lab results': [
    _createLabResults,
    _createLabResultsIndex,
    'ALTER TABLE nikki_files ADD COLUMN bloodTestId INTEGER '
        'REFERENCES blood_tests(id) ON DELETE CASCADE',
  ],
  'pens': [
    'ALTER TABLE nikki_vials ADD COLUMN pen TEXT',
    'ALTER TABLE nikki_vials ADD COLUMN sprayVolume TEXT',
    'ALTER TABLE nikki_intake_supplies ADD COLUMN measure TEXT',
  ],
  'photos': [
    _createPhotos,
    'ALTER TABLE nikki_files ADD COLUMN photoId INTEGER '
        'REFERENCES nikki_photos(id) ON DELETE CASCADE',
    'ALTER TABLE nikki_files ADD COLUMN hash TEXT',
  ],
  'notes': [
    'ALTER TABLE nikki_schedule_states ADD COLUMN note TEXT',
    'ALTER TABLE nikki_vials ADD COLUMN note TEXT',
    'ALTER TABLE nikki_mixing_liquids ADD COLUMN note TEXT',
  ],
  'injection types': [
    'ALTER TABLE nikki_schedule_states ADD COLUMN injectionType TEXT',
    _addInjectionTypes,
    _fillInjectionTypes,
  ],
  'colors': ['ALTER TABLE nikki_schedule_states ADD COLUMN color TEXT'],
  'adjustment notes': [
    'ALTER TABLE nikki_supply_adjustments ADD COLUMN note TEXT',
  ],
  'half-lives of esters': [
    'ALTER TABLE nikki_compounds ADD COLUMN halfLivesOfEsters TEXT',
  ],
};

const _createPeople = '''
    CREATE TABLE nikki_people(
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL
    )
    ''';

const _createYourself = "INSERT INTO nikki_people(id, name) VALUES (0, '')";

const _createOwners = '''
    CREATE TABLE nikki_owners(
      id INTEGER PRIMARY KEY,
      tableName TEXT NOT NULL,
      rowId INTEGER NOT NULL,
      person INTEGER NOT NULL,
      UNIQUE (tableName, rowId),
      FOREIGN KEY (person) REFERENCES nikki_people(id)
    )
    ''';

const _createSettings = '''
    CREATE TABLE nikki_settings(
      id INTEGER PRIMARY KEY,
      person INTEGER NOT NULL,
      key TEXT NOT NULL,
      value TEXT NOT NULL,
      UNIQUE (person, key),
      FOREIGN KEY (person) REFERENCES nikki_people(id) ON DELETE CASCADE
    )
    ''';

const _createImportedRows = '''
    CREATE TABLE nikki_imported_rows(
      id INTEGER PRIMARY KEY,
      source TEXT NOT NULL,
      person INTEGER NOT NULL,
      tableName TEXT NOT NULL,
      key TEXT NOT NULL,
      rowId INTEGER NOT NULL,
      contentHash TEXT NOT NULL,
      UNIQUE (source, person, tableName, key),
      FOREIGN KEY (person) REFERENCES nikki_people(id) ON DELETE CASCADE
    )
    ''';

const _createSupplyAdjustments = '''
    CREATE TABLE nikki_supply_adjustments(
      id INTEGER PRIMARY KEY,
      supplyItemId INTEGER NOT NULL,
      change TEXT NOT NULL,
      reason TEXT NOT NULL,
      dateTime TEXT NOT NULL,
      FOREIGN KEY (supplyItemId) REFERENCES supply_items(id) ON DELETE CASCADE
    )
    ''';

const _createMeasurements = '''
    CREATE TABLE nikki_measurements(
      id INTEGER PRIMARY KEY,
      time TEXT NOT NULL,
      kind TEXT NOT NULL,
      value REAL NOT NULL,
      unit TEXT NOT NULL,
      source TEXT NOT NULL,
      key TEXT
    )
    ''';

const _createMeasurementsIndex = '''
    CREATE INDEX nikki_measurements_kind_time
    ON nikki_measurements(kind, time)
    ''';

const _createCompounds = '''
    CREATE TABLE nikki_compounds(
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL,
      normalizedName TEXT NOT NULL UNIQUE,
      moleculeName TEXT,
      synonyms TEXT NOT NULL,
      unit TEXT NOT NULL,
      displayUnit TEXT,
      parts TEXT NOT NULL,
      halfLifeHours TEXT,
      notes TEXT,
      rateUnit TEXT
    )
    ''';

const _createScheduleStates = '''
    CREATE TABLE nikki_schedule_states(
      id INTEGER PRIMARY KEY,
      mealTiming TEXT,
      FOREIGN KEY (id) REFERENCES medication_schedules(id) ON DELETE CASCADE
    )
    ''';

const _createFoods = '''
    CREATE TABLE nikki_foods(
      id INTEGER PRIMARY KEY,
      source TEXT NOT NULL,
      key TEXT NOT NULL,
      name TEXT,
      producer TEXT,
      unit TEXT,
      nutrients TEXT NOT NULL,
      UNIQUE (source, key)
    )
    ''';

const _createMeals = '''
    CREATE TABLE nikki_meals(
      id INTEGER PRIMARY KEY,
      day TEXT NOT NULL,
      time TEXT,
      daytime TEXT NOT NULL,
      food TEXT,
      name TEXT,
      producer TEXT,
      amount REAL,
      unit TEXT,
      serving TEXT,
      servingQuantity REAL,
      nutrients TEXT NOT NULL,
      source TEXT NOT NULL,
      key TEXT NOT NULL
    )
    ''';

const _createMealsIndex = '''
    CREATE INDEX nikki_meals_day
    ON nikki_meals(day)
    ''';

const _createScheduleChanges = '''
    CREATE TABLE nikki_schedule_changes(
      id INTEGER PRIMARY KEY,
      scheduleId INTEGER NOT NULL,
      dateTime TEXT NOT NULL,
      date TEXT NOT NULL,
      status TEXT NOT NULL,
      startDate TEXT NOT NULL,
      endDate TEXT,
      dose TEXT NOT NULL,
      draw TEXT,
      reminderOnly INTEGER NOT NULL DEFAULT 0,
      scheduling TEXT NOT NULL,
      reason TEXT,
      symptoms TEXT,
      FOREIGN KEY (scheduleId) REFERENCES medication_schedules(id) ON DELETE CASCADE
    )
    ''';

const _createSkippedDoses = '''
    CREATE TABLE nikki_skipped_doses(
      id INTEGER PRIMARY KEY,
      scheduleId INTEGER NOT NULL,
      date TEXT NOT NULL,
      time TEXT,
      state TEXT NOT NULL,
      reason TEXT,
      FOREIGN KEY (scheduleId) REFERENCES medication_schedules(id) ON DELETE CASCADE
    )
    ''';

const _createIntakeDetails = '''
    CREATE TABLE nikki_intake_details(
      id INTEGER PRIMARY KEY,
      extraDoseCounts INTEGER,
      syringe TEXT,
      FOREIGN KEY (id) REFERENCES medication_intakes(id) ON DELETE CASCADE
    )
    ''';

const _createSiteGroups = '''
    CREATE TABLE nikki_site_groups(
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL,
      sites TEXT NOT NULL
    )
    ''';

const _createVials = '''
    CREATE TABLE nikki_vials(
      id INTEGER PRIMARY KEY,
      supplyItemId INTEGER UNIQUE,
      stage TEXT NOT NULL,
      name TEXT,
      molecule TEXT,
      administrationRoute TEXT,
      ester TEXT,
      amount TEXT,
      parts TEXT NOT NULL,
      startStrength TEXT,
      keepsStrengths INTEGER NOT NULL DEFAULT 0,
      mixedOn TEXT,
      openedOn TEXT,
      expiresOn TEXT,
      brand TEXT,
      lot TEXT,
      pharmacy TEXT,
      syringe TEXT,
      FOREIGN KEY (supplyItemId) REFERENCES supply_items(id) ON DELETE CASCADE
    )
    ''';

const _createMixingLiquids = '''
    CREATE TABLE nikki_mixing_liquids(
      id INTEGER PRIMARY KEY,
      volume TEXT NOT NULL,
      brand TEXT,
      lot TEXT,
      openedOn TEXT,
      discardOn TEXT
    )
    ''';

const _createVialLiquids = '''
    CREATE TABLE nikki_vial_liquids(
      id INTEGER PRIMARY KEY,
      vialId INTEGER NOT NULL,
      bottleId INTEGER,
      volume TEXT NOT NULL,
      time TEXT NOT NULL,
      note TEXT,
      FOREIGN KEY (vialId) REFERENCES nikki_vials(id) ON DELETE CASCADE,
      FOREIGN KEY (bottleId) REFERENCES nikki_mixing_liquids(id) ON DELETE SET NULL
    )
    ''';

const _createIntakeSupplies = '''
    CREATE TABLE nikki_intake_supplies(
      id INTEGER PRIMARY KEY,
      intakeId INTEGER NOT NULL,
      supplyItemId INTEGER,
      amount TEXT NOT NULL,
      strength TEXT,
      FOREIGN KEY (intakeId) REFERENCES medication_intakes(id) ON DELETE CASCADE,
      FOREIGN KEY (supplyItemId) REFERENCES supply_items(id) ON DELETE SET NULL
    )
    ''';

const _createIntakeSuppliesIndex = '''
    CREATE INDEX nikki_intake_supplies_intake
    ON nikki_intake_supplies(intakeId)
    ''';

const _fillIntakeSupplies = '''
    INSERT INTO nikki_intake_supplies(id, intakeId, supplyItemId, amount, strength)
    SELECT intake.id, intake.id, supply.id, intake.takenDose, supply.dosePerUnit
    FROM medication_intakes AS intake
    JOIN supply_items AS supply ON supply.id = intake.medicationSupplyItemId
    ''';

const _lastInjectionType = '''
    SELECT injectionType
    FROM medication_intakes
    WHERE scheduleId = schedule.id
      AND administrationRoute = 'injection'
      AND takenDateTime IS NOT NULL
      AND injectionType IS NOT NULL
    ORDER BY takenDateTime DESC
    LIMIT 1
    ''';

const _addInjectionTypes = '''
    INSERT OR IGNORE INTO nikki_schedule_states(id)
    SELECT id
    FROM medication_schedules AS schedule
    WHERE administrationRoute = 'injection'
      AND EXISTS ($_lastInjectionType)
    ''';

const _fillInjectionTypes = '''
    UPDATE nikki_schedule_states
    SET injectionType = (
      SELECT ($_lastInjectionType)
      FROM medication_schedules AS schedule
      WHERE schedule.id = nikki_schedule_states.id
        AND administrationRoute = 'injection'
    )
    ''';

const _createBatches = '''
    CREATE TABLE nikki_batches(
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL,
      boughtOn TEXT,
      note TEXT
    )
    ''';

const _createFiles = '''
    CREATE TABLE nikki_files(
      id INTEGER PRIMARY KEY,
      supplyItemId INTEGER,
      vialId INTEGER,
      bottleId INTEGER,
      batchId INTEGER,
      name TEXT NOT NULL,
      type TEXT NOT NULL,
      addedOn TEXT NOT NULL,
      FOREIGN KEY (supplyItemId) REFERENCES supply_items(id) ON DELETE CASCADE,
      FOREIGN KEY (vialId) REFERENCES nikki_vials(id) ON DELETE CASCADE,
      FOREIGN KEY (bottleId) REFERENCES nikki_mixing_liquids(id) ON DELETE CASCADE,
      FOREIGN KEY (batchId) REFERENCES nikki_batches(id) ON DELETE CASCADE
    )
    ''';

const _createSymptomChecks = '''
    CREATE TABLE nikki_symptom_checks(
      id INTEGER PRIMARY KEY,
      firstDay TEXT NOT NULL,
      lastDay TEXT NOT NULL,
      feltFine INTEGER NOT NULL,
      answeredAt TEXT NOT NULL
    )
    ''';

const _createSymptoms = '''
    CREATE TABLE nikki_symptoms(
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL,
      days TEXT NOT NULL,
      beganEarlier INTEGER NOT NULL DEFAULT 0,
      impact TEXT,
      note TEXT,
      compound TEXT,
      checkId INTEGER,
      enteredAt TEXT NOT NULL,
      FOREIGN KEY (checkId) REFERENCES nikki_symptom_checks(id) ON DELETE SET NULL
    )
    ''';

const _createLabResults = '''
    CREATE TABLE nikki_lab_results(
      id INTEGER PRIMARY KEY,
      bloodTestId INTEGER NOT NULL,
      position INTEGER NOT NULL,
      marker TEXT NOT NULL,
      bound TEXT NOT NULL,
      value TEXT NOT NULL,
      unit TEXT NOT NULL,
      referenceRange TEXT,
      FOREIGN KEY (bloodTestId) REFERENCES blood_tests(id) ON DELETE CASCADE
    )
    ''';

const _createLabResultsIndex = '''
    CREATE INDEX nikki_lab_results_blood_test
    ON nikki_lab_results(bloodTestId)
    ''';

const _createPhotos = '''
    CREATE TABLE nikki_photos(
      id INTEGER PRIMARY KEY,
      pose TEXT NOT NULL,
      takenOn TEXT NOT NULL,
      enteredAt TEXT NOT NULL
    )
    ''';

/// @agent claude-opus-5-6
Future<void> applyNikkiSteps(Database db, {Iterable<Object?>? only}) =>
    db.transaction((txn) async {
      await txn.execute(
          'CREATE TABLE IF NOT EXISTS nikki_schema(name TEXT PRIMARY KEY)');
      final applied = {
        for (final row in await txn.query('nikki_schema')) row['name'],
      };
      final hasInjectionTypes = [
        for (final column
            in await txn.rawQuery('PRAGMA table_info(medication_intakes)'))
          column['name'],
      ].contains('injectionType');
      for (final MapEntry(key: name, value: statements) in nikkiSteps.entries) {
        if (applied.contains(name) || !(only?.contains(name) ?? true)) continue;
        for (final statement in statements) {
          if (statement == _fillIntakeSupplies &&
              (await txn.query('medication_intakes', limit: 1)).isEmpty) {
            continue;
          }
          if (!hasInjectionTypes &&
              (statement == _addInjectionTypes ||
                  statement == _fillInjectionTypes)) {
            continue;
          }
          await txn.execute(statement);
        }
        await txn.insert('nikki_schema', {'name': name});
      }
    });

const _notInBackups = {'nikki_schema', 'android_metadata'};

/// @agent claude-opus-5-6
Future<List<String>> diaryTables(DatabaseExecutor db) async {
  final tables = await db.query(
    'sqlite_master',
    columns: ['name'],
    where: "type = 'table' AND name NOT LIKE 'sqlite_%'",
  );
  return [for (final table in tables) table['name'] as String]
    ..removeWhere(_notInBackups.contains);
}
