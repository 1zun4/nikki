import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dead_space.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/historical_schemas.dart';
import 'package:mona/services/demo_data.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/mona_backup.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/util/ids.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../diary.dart';
import '../../fixtures.dart';
import 'mona_backups.dart';

/// @agent claude-opus-5-6
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  late Database db;
  late PreferencesService preferences;

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_timezone'),
            (_) async => {'identifier': 'Europe/Berlin'});
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
  });

  Future<Merge> prepare(Map<String, dynamic> backup,
      {int dayStart = 240}) async {
    final incoming =
        await const MonaBackup().read(asFile(backup), dayStart: dayStart);
    return Merge.prepare(db, 'mona', incoming!.rows);
  }

  Future<Merge> import(Map<String, dynamic> backup,
      {bool Function(MergeRow row)? tick}) async {
    final merge = await prepare(backup);
    await merge.apply({
      if (tick != null)
        for (final row in merge.rows)
          if (row.state != MergeState.present && tick(row)) row,
    }, preferences);
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    return merge;
  }

  Map<MergeState, int> states(Merge merge) => {
        for (final state in MergeState.values)
          if (merge.rows.where((row) => row.state == state).length
              case final count when count > 0)
            state: count,
      };

  group('every version of Mona', () {
    for (var version = oldestImportableVersion;
        version <= currentDatabaseVersion;
        version++) {
      test('$version', () async {
        final merge = await import(monaBackup(version));

        expect(
          {
            for (final it in (await db.schedules()).values)
              it.id: (it.name, it.scheduling),
          },
          {
            injections: (
              'Injection',
              const IntervalDaysSchedule(intervalDays: 5)
            ),
            pills: (
              'Evening pill',
              const DailySchedule(intakeTimes: [TimeOfDay(hour: 22, minute: 0)])
            ),
          },
        );

        final intakes = await db.intakes();
        final first = intakes[firstDose]!;
        expect(intakes, hasLength(3));
        expect(first.takenDose, Decimal.fromInt(4));
        expect(first.takenDateTime, DateTime.utc(2026, 1, 1, 19));
        expect(first.scheduleId, injections);
        expect(first.molecule, KnownMolecules.estradiol);
        expect(first.placements, [aPlacement()]);
        expect(first.medicationSupplyItemId, version < 5 ? null : vial);
        expect(first.notes, version < 7 ? null : 'First one');
        expect(first.wastedAmount, version < 11 ? null : Decimal.parse('0.1'));
        expect(first.deadSpace,
            version < 12 ? null : CustomDeadSpace(Decimal.fromInt(50)));
        expect(first.consumableSupplyItemIds,
            version < 16 ? isEmpty : [syringes, syringes]);
        expect(first.injectionType, InjectionType.intramuscular);
        expect(intakes[pill]!.scheduledTime,
            version < 8 ? null : const TimeOfDay(hour: 22, minute: 0));
        expect(intakes[pill]!.scheduledDate,
            version < 8 ? null : Date(year: 2026, day: 2));

        final supplies = await db.supplies();
        expect((supplies[vial] as MedicationSupplyItem).remainingDose,
            Decimal.fromInt(350));
        if (version < 10) {
          expect(supplies, hasLength(1));
        } else {
          expect((supplies[syringes] as ConsumableSupplyItem).amount, 24);
        }

        final test = (await db.bloodTests())[bloodTest]!;
        expect('${test.estradiolLevels}', '120 pg/mL');
        expect('${test.testosteroneLevels}', '30 ng/dL');
        expect(states(merge), {MergeState.added: merge.rows.length});

        final diary = await db.dump();
        expect(states(await import(monaBackup(version))),
            {MergeState.present: merge.rows.length});
        expect(await db.dump(), diary);
      });
    }
  });

  test('a whole diary arrives unchanged', () async {
    final demo = DemoData.generate('Europe/Berlin');
    Map<String, dynamic> backup() => monaBackup(27)
      ..['data'] = {
        'medication_schedules': [for (final it in demo.schedules) it.toMap()],
        'supply_items': [for (final it in demo.supplyItems) it.toMap()],
        'medication_intakes': [for (final it in demo.intakes) it.toMap()],
        'blood_tests': [for (final it in demo.bloodTests) it.toMap()],
      };

    await import(backup());

    final schedules = await db.schedules();
    final supplies = await db.supplies();
    Object? withNames(
            MedicationIntake intake,
            Map<int, MedicationSchedule> schedules,
            Map<int, SupplyItem> supplies) =>
        (
          intake.copyWith(
            id: 0,
            scheduleId: null,
            medicationSupplyItemId: null,
            consumableSupplyItemIds: [],
          ),
          schedules[intake.scheduleId]?.name,
          supplies[intake.medicationSupplyItemId]?.name,
          intake.consumableSupplyItemIds.map((id) => supplies[id]!.name).join(),
        );
    expect(
      {for (final it in schedules.values) it.copyWith(id: 0)},
      {for (final it in demo.schedules) it.copyWith(id: 0)},
    );
    expect(
      [for (final it in supplies.values) (it.name, it.left)],
      unorderedEquals([for (final it in demo.supplyItems) (it.name, it.left)]),
    );
    expect(
      {
        for (final it in (await db.intakes()).values)
          withNames(it, schedules, supplies),
      },
      {
        for (final it in demo.intakes)
          withNames(
            it,
            {for (final it in demo.schedules) it.id: it},
            {for (final it in demo.supplyItems) it.id: it},
          ),
      },
    );
    expect(states(await import(backup())), {
      MergeState.present: demo.schedules.length +
          demo.supplyItems.length +
          demo.intakes.length +
          demo.bloodTests.length,
    });
  });

  group('the same file again', () {
    test('keeps what was changed in Nikki since', () async {
      await import(monaBackup(27));
      await db.update('medication_schedules', {'name': 'Renamed'},
          where: 'id = ?', whereArgs: [injections]);
      final diary = await db.dump();

      final merge = await import(monaBackup(27), tick: (_) => true);

      expect(states(merge), {MergeState.present: 8});
      expect(await db.dump(), diary);
    });

    test('is recognized when an older version of Mona wrote it', () async {
      await import(monaBackup(20));

      expect(states(await prepare(monaBackup(27))), {MergeState.present: 8});
    });

    test('brings back what was deleted in Nikki only when ticked', () async {
      await import(monaBackup(27));
      await db.delete('medication_schedules',
          where: 'id = ?', whereArgs: [injections]);
      await db.delete('supply_items', where: 'id = ?', whereArgs: [vial]);
      final diary = await db.dump();

      expect(states(await import(monaBackup(27))),
          {MergeState.present: 6, MergeState.deletedHere: 2});
      expect(await db.dump(), diary);

      await import(monaBackup(27), tick: (row) => row.id == injections);
      expect((await db.schedules()).keys, contains(injections));
      expect((await db.supplies()).keys, isNot(contains(vial)));
    });
  });

  group('a newer file', () {
    late Map<String, dynamic> backup;

    setUp(() async {
      await import(monaBackup(27));
      backup = monaBackup(27);
    });

    test('changes a row only when it is ticked', () async {
      rowOf(backup, 'medication_schedules', injections)['dose'] = '5';
      rowOf(backup, 'medication_intakes', firstDose)['notes'] = 'Corrected';

      final merge = await import(backup, tick: (row) => row.id == firstDose);

      expect(states(merge), {MergeState.present: 6, MergeState.changed: 2});
      expect(
        {
          for (final row in merge.rows)
            if (row.state == MergeState.changed) row.id: row.differences,
        },
        {
          injections: ['dose'],
          firstDose: ['notes'],
        },
      );
      expect((await db.schedules())[injections]!.dose, Decimal.fromInt(4));
      final dose = (await db.intakes())[firstDose]!;
      expect(dose.notes, 'Corrected');
      expect(dose.scheduleId, injections);
      expect(dose.medicationSupplyItemId, vial);

      expect(states(await prepare(backup)),
          {MergeState.present: 7, MergeState.changed: 1});
    });

    test('updates a schedule and a vial without unlinking their doses',
        () async {
      rowOf(backup, 'medication_schedules', injections)['name'] = 'Shot';
      rowOf(backup, 'supply_items', vial)['name'] = 'Old vial';

      await import(backup, tick: (_) => true);

      expect((await db.schedules())[injections]!.name, 'Shot');
      expect((await db.supplies())[vial]!.name, 'Old vial');
      final doses = await db.intakes();
      expect(doses[firstDose]!.scheduleId, injections);
      expect(doses[lateDose]!.medicationSupplyItemId, vial);
    });

    test('never deletes what it no longer has', () async {
      for (final table in (backup['data'] as Map).values) {
        (table as List).clear();
      }

      final diary = await db.dump();
      await import(backup, tick: (_) => true);

      expect(await db.dump(), diary);
    });
  });

  group('stock', () {
    void addDose(Map<String, dynamic> backup) {
      rowsOf(backup, 'medication_intakes').add({
        ...rowOf(backup, 'medication_intakes', lateDose),
        'id': lateDose + 1000,
        'takenDateTime': '2026-01-11T19:00:00.000Z',
        'takenDose': '10',
      });
      final item = rowOf(backup, 'supply_items', vial);
      item['usedDose'] = '${int.parse(item['usedDose'] as String) + 10}';
      final box = rowOf(backup, 'supply_items', syringes);
      box['amount'] = (box['amount'] as int) - 1;
    }

    Future<(Decimal, int)> left() async {
      final supplies = await db.supplies();
      return (
        (supplies[vial] as MedicationSupplyItem).remainingDose,
        (supplies[syringes] as ConsumableSupplyItem).amount,
      );
    }

    test('keeps the part that no dose explains', () async {
      await import(monaBackup(27));

      expect(await left(), (Decimal.fromInt(350), 24));
      expect(
        {
          for (final row in await db.query('nikki_supply_adjustments'))
            row['supplyItemId']: (row['change'], row['reason']),
        },
        {vial: ('-36', 'import'), syringes: ('27', 'import')},
      );
    });

    test('follows new doses without a changed supply', () async {
      await import(monaBackup(27));
      final backup = monaBackup(27);
      addDose(backup);

      expect(states(await import(backup)),
          {MergeState.present: 8, MergeState.added: 1});
      expect(await left(), (Decimal.fromInt(340), 23));

      final diary = await db.dump();
      expect(states(await import(backup)), {MergeState.present: 9});
      expect(await db.dump(), diary);
    });

    test('counts the doses that only Nikki has', () async {
      await import(monaBackup(27));
      final (:schedules, :intakes, :supplies, bloodTests: _) =
          await db.providers(preferences);
      await MedicationIntakeManager(intakes, supplies, preferences)
          .takeMedication(
        takenDose: Decimal.fromInt(20),
        takenDateTime: DateTime.utc(2026, 1, 12),
        medicationItem: supplies.medicationItems.single,
        schedule: schedules.getScheduleById(injections)!,
      );
      expect(await left(), (Decimal.fromInt(330), 24));

      final backup = monaBackup(27);
      addDose(backup);
      rowOf(backup, 'supply_items', vial)
        ..['name'] = 'Second shelf'
        ..['usedDose'] = '65';
      final merge = await prepare(backup);
      final changed =
          merge.rows.singleWhere((row) => row.state == MergeState.changed);

      expect(changed.values['usedDose'], '85');
      await merge.apply({changed}, preferences);
      expect(await left(), (Decimal.fromInt(315), 23));
    });

    test('is asked for when somebody typed another amount', () async {
      await import(monaBackup(27));
      final backup = monaBackup(27);
      rowOf(backup, 'supply_items', syringes)['amount'] = 74;

      final merge = await import(backup, tick: (row) => row.id == syringes);

      expect(states(merge), {MergeState.present: 7, MergeState.changed: 1});
      expect(await left(), (Decimal.fromInt(350), 74));
      expect(states(await prepare(backup)), {MergeState.present: 8});
    });

    test('stops at empty, as in Mona', () async {
      final backup = monaBackup(27);
      rowOf(backup, 'supply_items', vial)['usedDose'] = '395';
      await import(backup);

      addDose(backup);
      rowOf(backup, 'supply_items', vial)['usedDose'] = '400';
      await import(backup);

      expect((await left()).$1, Decimal.zero);
    });
  });

  group('ids', () {
    test('of Mona stay when they say when a row was made', () async {
      final merge = await import(monaBackup(27));

      expect({
        for (final row in merge.rows) row.id
      }, {
        injections,
        pills,
        vial,
        syringes,
        firstDose,
        lateDose,
        pill,
        bloodTest,
      });
    });

    Map<String, dynamic> counted() =>
        jsonDecode(jsonEncode(monaBackup(27)).replaceAllMapped(
            RegExp('17672256000(\\d\\d)'),
            (match) => '${int.parse(match[1]!)}'));

    test('of a counter never replace a row that has the same', () async {
      await db.insert('medication_schedules', {
        ...rowOf(monaBackup(27), 'medication_schedules', injections),
        'id': 1,
        'name': 'Mine',
      });
      await db.insert('supply_items', {
        ...rowOf(monaBackup(27), 'supply_items', syringes),
        'id': 3,
        'name': 'My syringes',
      });

      final merge = await import(counted());

      expect(states(merge), {MergeState.added: 8});
      final schedules = await db.schedules();
      expect(schedules[1]!.name, 'Mine');
      final mine = (await db.supplies())[3]!;
      expect(mine.name, 'My syringes');
      final injection =
          schedules.values.singleWhere((it) => it.name == 'Injection');
      final supplies = (await db.supplies()).values;
      final dose = (await db.intakes())
          .values
          .singleWhere((it) => it.notes == 'First one');
      expect(dose.scheduleId, injection.id);
      expect(dose.medicationSupplyItemId,
          supplies.whereType<MedicationSupplyItem>().single.id);
      expect(dose.consumableSupplyItemIds.toSet().single,
          supplies.singleWhere((it) => it.name == 'Syringes').id);
      expect(states(await import(counted())), {MergeState.present: 8});
    });

    test('of a counter are recognized when the row is the same', () async {
      for (final MapEntry(key: table, value: rows)
          in (counted()['data'] as Map<String, dynamic>).entries.toList()
            ..sort((a, b) => b.key.compareTo(a.key))) {
        for (final row in rows as List) {
          await db.insert(table, Map<String, Object?>.from(row as Map));
        }
      }

      expect(states(await import(counted())), {MergeState.present: 8});
    });

    test('are the same on every device', () async {
      final merge = await prepare(counted());

      expect(
        merge.rows.first.id,
        idFor('mona/0/medication_schedules', '1'),
      );
    });

    test('are shared by a row and the one that describes it', () async {
      const supply = RowLink('supply_items', 'syringes, 1');
      final merge = await Merge.prepare(db, 'another app', [
        IncomingRow(
          table: supply.table,
          key: supply.key,
          values: {
            ...rowOf(monaBackup(27), 'supply_items', syringes)..remove('id'),
          },
        ),
        const IncomingRow(
          table: 'nikki_supply_adjustments',
          key: 'syringes, 1',
          describes: supply,
          values: {
            'supplyItemId': supply,
            'change': '3',
            'reason': 'found',
            'dateTime': '2026-01-20T18:30:00.000Z',
          },
        ),
      ]);
      await merge.apply({}, preferences);

      final id = idFor('another app/0/supply_items', supply.key);
      expect((await db.supplies()).keys, [id]);
      expect(
        await db.query('nikki_supply_adjustments',
            where: 'id = ?', whereArgs: [id]),
        [containsPair('supplyItemId', id)],
      );
    });

    test('of doses in one millisecond stay apart', () async {
      final merge = await import(monaBackup(27));

      expect({for (final row in merge.rows) row.id}, hasLength(8));
      expect(
        {
          for (final row in await db.query('nikki_imported_rows')) row['id'],
        },
        hasLength(8),
      );
    });
  });

  group('settings', () {
    test('take the sites from the doses', () async {
      await import(monaBackup(27));

      expect(preferences.placementsList, [
        aPlacement(),
        aPlacement(preset: PlacementPreset.right),
      ]);
    });

    test('keep the own sites in front', () async {
      final belly = aCustomPlacement();
      await preferences.setPlacementsList([belly, aPlacement()]);

      await import(monaBackup(27));

      expect(preferences.placementsList,
          [belly, aPlacement(), aPlacement(preset: PlacementPreset.right)]);
    });

    test('keep a deleted site deleted when nothing is new', () async {
      await import(monaBackup(27));
      await preferences.setPlacementsList([aPlacement()]);

      await import(monaBackup(27), tick: (_) => true);

      expect(preferences.placementsList, [aPlacement()]);
    });

    test('learn the molecules somebody typed in Mona', () async {
      final backup = monaBackup(27);
      rowOf(backup, 'medication_schedules', pills)['molecule'] =
          jsonEncode(aMolecule(name: 'nulcac2').toMap());

      await import(backup);

      expect(preferences.customMolecules, [aMolecule(name: 'nulcac2')]);
    });
  });

  test('the start of day decides about doses at night in older backups',
      () async {
    Future<Date?> scheduledDate(int dayStart) async =>
        (await prepare(monaBackup(25), dayStart: dayStart))
            .rows
            .map((row) => row.values)
            .where((values) => values['id'] == pill)
            .map((values) => (values['scheduledDate'] as String).toDate)
            .single;

    expect(await scheduledDate(240), Date(year: 2026, day: 2));
    expect(await scheduledDate(0), Date(year: 2026, day: 3));
    expect(logicalDayStartMinutes, 240);
  });

  group('another person', () {
    const sam = 7;

    setUp(() => db.insert('nikki_people', {'id': sam, 'name': 'Sam'}));

    test('gets rows of their own from the same file', () async {
      await import(monaBackup(27));

      preferences.selectPerson(sam);
      final merge = await import(monaBackup(27));

      expect(states(merge), {MergeState.added: 6, MergeState.present: 2});
      final intakes = (await db.providers(preferences)).intakes.intakes;
      expect(intakes, hasLength(3));
      expect(
          {for (final it in intakes) it.id}
              .intersection({firstDose, lateDose, pill}),
          isEmpty);
      expect((await db.intakes()), hasLength(6));
      expect(states(await import(monaBackup(27))), {MergeState.present: 8});
    });

    test('keeps the ids when nobody else has them', () async {
      preferences.selectPerson(sam);
      await import(monaBackup(27));

      preferences.selectPerson(yourself);
      final tests = (await db.providers(preferences)).bloodTests;

      expect((await db.bloodTests()).keys, [bloodTest]);
      expect(tests.bloodTestsSortedDesc, isEmpty);
      expect(await db.query('nikki_owners'), hasLength(6));
    });
  });
}
