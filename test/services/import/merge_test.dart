import 'dart:convert';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/administration_route.dart';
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
import 'package:mona/i18n/helpers/merge_row_l10n.dart';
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
/// @agent gemini-4-neon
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
    return Merge.prepare(db, 'mona', incoming!.rows,
        person: preferences.person);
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
          demo.schedules
              .where((it) =>
                  it.administrationRoute == AdministrationRoute.injection)
              .length +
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

      expect(states(merge), {MergeState.present: 9});
      expect(await db.dump(), diary);
    });

    test('is recognized when an older version of Mona wrote it', () async {
      await import(monaBackup(20));

      expect(states(await prepare(monaBackup(27))), {MergeState.present: 9});
    });

    test('brings back what was deleted in Nikki only when ticked', () async {
      await import(monaBackup(27));
      await db.delete('medication_schedules',
          where: 'id = ?', whereArgs: [injections]);
      await db.delete('supply_items', where: 'id = ?', whereArgs: [vial]);
      final diary = await db.dump();

      expect(states(await import(monaBackup(27))),
          {MergeState.present: 6, MergeState.deletedHere: 3});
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

      expect(states(merge), {MergeState.present: 7, MergeState.changed: 2});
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
          {MergeState.present: 8, MergeState.changed: 1});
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
          {MergeState.present: 9, MergeState.added: 1});
      expect(await left(), (Decimal.fromInt(340), 23));

      final diary = await db.dump();
      expect(states(await import(backup)), {MergeState.present: 10});
      expect(await db.dump(), diary);
    });

    test('counts the doses that only Nikki has', () async {
      await import(monaBackup(27));
      final (
        :schedules,
        :intakes,
        :supplies,
        bloodTests: _,
        measurements: _,
        meals: _
      ) = await db.providers(preferences);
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

      expect(states(merge), {MergeState.present: 8, MergeState.changed: 1});
      expect(await left(), (Decimal.fromInt(350), 74));
      expect(states(await prepare(backup)), {MergeState.present: 9});
    });

    test('stops at empty, as in Mona', () async {
      final backup = monaBackup(27);
      rowOf(backup, 'supply_items', vial)['usedDose'] = '395';
      await import(backup);

      addDose(backup);
      rowOf(backup, 'supply_items', vial)['usedDose'] = '400';
      final merge = await import(backup);

      expect(states(merge), {MergeState.present: 9, MergeState.added: 1});
      expect((await left()).$1, Decimal.zero);
    });

    test('notices a manual stock change even when usedDose matches Nikki',
        () async {
      await import(monaBackup(27));
      final (
        :schedules,
        :intakes,
        :supplies,
        bloodTests: _,
        measurements: _,
        meals: _
      ) = await db.providers(preferences);
      await MedicationIntakeManager(intakes, supplies, preferences)
          .takeMedication(
        takenDose: Decimal.fromInt(10),
        takenDateTime: DateTime.utc(2026, 1, 12),
        medicationItem: supplies.medicationItems.single,
        schedule: schedules.getScheduleById(injections)!,
      );
      final backup = monaBackup(27);
      rowOf(backup, 'supply_items', vial)['usedDose'] = '60';

      final merge = await import(backup);

      final row = merge.rows.singleWhere((r) => r.id == vial);
      expect(row.state, MergeState.changed);
      expect(row.values['usedDose'], '70');
      expect((await left()).$1, Decimal.fromInt(340));
    });

    test('keeps the stock right when restoring a deleted vial and dose',
        () async {
      await import(monaBackup(27));
      await db.delete('supply_items', where: 'id = ?', whereArgs: [vial]);
      await db.delete('medication_intakes',
          where: 'id = ?', whereArgs: [firstDose]);

      await import(monaBackup(27), tick: (_) => true);

      expect((await left()).$1, Decimal.fromInt(350));
      final doses = await db.intakes();
      expect(doses[firstDose]!.medicationSupplyItemId, vial);
      expect(doses[lateDose]!.medicationSupplyItemId, vial);
    });

    test('does not duplicate adjustments across two sources', () async {
      final incoming = (await const MonaBackup()
          .read(asFile(monaBackup(27)), dayStart: 240))!;
      await (await Merge.prepare(db, 'sourceA', incoming.rows))
          .apply({}, preferences);
      await (await Merge.prepare(db, 'sourceB', incoming.rows))
          .apply({}, preferences);

      expect(
        await db.query('nikki_supply_adjustments',
            where: 'supplyItemId = ?', whereArgs: [vial]),
        hasLength(1),
      );
    });

    test('keeps a renamed vial quiet when Mona only took a dose', () async {
      await import(monaBackup(27));
      await db.update('supply_items', {'name': 'Fridge vial'},
          where: 'id = ?', whereArgs: [vial]);
      final backup = monaBackup(27);
      addDose(backup);

      final merge = await prepare(backup);

      expect(merge.rows.singleWhere((r) => r.id == vial).state,
          MergeState.present);
    });

    test('stays present when both sides end at zero', () async {
      final backup = monaBackup(27);
      rowOf(backup, 'supply_items', vial)['usedDose'] = '400';
      await import(backup);
      rowOf(backup, 'supply_items', vial)['usedDose'] = '395';
      await db.update('supply_items', {'usedDose': '400'},
          where: 'id = ?', whereArgs: [vial]);
      addDose(backup);
      rowOf(backup, 'supply_items', vial)['usedDose'] = '400';

      final merge = await prepare(backup);
      final row = merge.rows.singleWhere((r) => r.id == vial);

      expect(row.state, MergeState.present);
    });

    test('previews the final usedDose when concentration changes', () async {
      await import(monaBackup(27));
      final backup = monaBackup(27);
      rowOf(backup, 'supply_items', vial)['dosePerUnit'] = '20';

      final merge = await prepare(backup);
      final row = merge.rows.singleWhere((r) => r.id == vial);

      expect(row.state, MergeState.changed);
      expect(row.values['usedDose'], '50');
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

      expect(states(merge), {MergeState.added: 9});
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
      expect(states(await import(counted())), {MergeState.present: 9});
    });

    test('of a counter are recognized when the row is the same', () async {
      for (final MapEntry(key: table, value: rows)
          in (counted()['data'] as Map<String, dynamic>).entries.toList()
            ..sort((a, b) => b.key.compareTo(a.key))) {
        for (final row in rows as List) {
          await db.insert(table, Map<String, Object?>.from(row as Map));
        }
      }

      expect(states(await import(counted())),
          {MergeState.present: 8, MergeState.added: 1});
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
        hasLength(9),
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

      preferences = preferences.select(sam);
      final merge = await import(monaBackup(27));

      expect(states(merge), {MergeState.added: 7, MergeState.present: 2});
      final intakes = (await db.providers(preferences)).intakes.intakes;
      expect(intakes, hasLength(3));
      expect(
          {for (final it in intakes) it.id}
              .intersection({firstDose, lateDose, pill}),
          isEmpty);
      expect((await db.intakes()), hasLength(6));
      expect(states(await import(monaBackup(27))), {MergeState.present: 9});
    });

    test('keeps the ids when nobody else has them', () async {
      preferences = preferences.select(sam);
      await import(monaBackup(27));

      preferences = preferences.select(yourself);
      final tests = (await db.providers(preferences)).bloodTests;

      expect((await db.bloodTests()).keys, [bloodTest]);
      expect(tests.bloodTestsSortedDesc, isEmpty);
      expect(await db.query('nikki_owners'), hasLength(6));
    });
  });

  group('rules and edge cases', () {
    test('formats dosePerUnit with concentration unit and empty notes visibly',
        () async {
      await import(monaBackup(27));
      final b2 = monaBackup(27);
      rowOf(b2, 'supply_items', vial)['dosePerUnit'] = '20';
      rowOf(b2, 'medication_intakes', lateDose)['notes'] = '';

      final merge = await prepare(b2);
      final vialRow = merge.rows.singleWhere((r) => r.id == vial);
      final doseRow = merge.rows.singleWhere((r) => r.id == lateDose);

      expect(vialRow.localizedChange(DateFormat.yMMMd()),
          'Concentration: 40 mg/ml → 20 mg/ml');
      expect(doseRow.localizedChange(DateFormat.yMMMd()), 'Notes: None → ""');
    });

    test('dangling consumable id in Mona backup does not touch Nikki supply',
        () async {
      await db.insert('supply_items', {
        ...rowOf(monaBackup(27), 'supply_items', syringes),
        'id': 3,
        'name': 'My Wipes',
        'amount': 50,
      });
      final backup = monaBackup(27);
      rowOf(backup, 'medication_intakes', firstDose)[
          'consumableSupplyItemIds'] = '[3]';

      await import(backup);

      expect(((await db.supplies())[3] as ConsumableSupplyItem).amount, 50);
    });

    test('non-Mona table with plain text molecule and atomic settings apply',
        () async {
      await db.execute(
          'CREATE TABLE nikki_test_compounds(id INTEGER PRIMARY KEY, molecule TEXT NOT NULL)');
      final merge = await Merge.prepare(db, 'pt', [
        const IncomingRow(
          table: 'nikki_test_compounds',
          key: 'bpc',
          values: {'molecule': 'BPC-157'},
        ),
      ]);

      await merge.apply(
        {},
        preferences,
        hrtStart: Date(year: 2025, month: 3, day: 15),
        updateHrtStart: true,
        dayStart: const TimeOfDay(hour: 5, minute: 30),
      );

      expect(await db.query('nikki_test_compounds'), hasLength(1));
      expect(preferences.hrtStartDate, Date(year: 2025, month: 3, day: 15));
      expect(preferences.logicalDayStart, const TimeOfDay(hour: 5, minute: 30));
    });

    test('a batch comes with its owner and its texts', () async {
      await initializeDateFormatting('en');
      final merge = await Merge.prepare(db, 'pt', [
        const IncomingRow(
          table: 'nikki_batches',
          key: 'march',
          values: {
            'name': 'March order',
            'boughtOn': '2026-03-01T00:00:00.000Z',
          },
        ),
      ]);
      final format = DateFormat.yMMMd('en');
      expect(merge.rows.single.title(format), 'March order');
      expect(mergeTableFor('nikki_batches')!.label(), 'Packs');

      await merge.apply({}, preferences);

      final row = (await db.query('nikki_batches')).single;
      expect(row['name'], 'March order');
      final again = await Merge.prepare(db, 'pt', [
        const IncomingRow(
          table: 'nikki_batches',
          key: 'march',
          values: {'name': 'April order', 'boughtOn': null},
        ),
      ]);
      expect(
        again.rows.single.localizedChange(format).split('\n').toSet(),
        {
          'Name: March order → April order',
          'Bought on: Mar 1, 2026 → None',
        },
      );
    });

    test('child of deleted NOT NULL parent follows parent decision', () async {
      const supply = RowLink('supply_items', 'v1');
      final supplyRow = IncomingRow(
        table: supply.table,
        key: supply.key,
        values: {
          ...rowOf(monaBackup(27), 'supply_items', syringes)..remove('id')
        },
      );
      await (await Merge.prepare(db, 'pt', [supplyRow])).apply({}, preferences);
      final supplyId = idFor('pt/0/supply_items', 'v1');
      await db.delete('supply_items', where: 'id = ?', whereArgs: [supplyId]);

      final childRow = const IncomingRow(
        table: 'nikki_supply_adjustments',
        key: 'a1',
        values: {
          'supplyItemId': supply,
          'change': '-1',
          'reason': 'spill',
          'dateTime': '2026-01-21T18:30:00.000Z',
        },
      );

      final skipped = await Merge.prepare(db, 'pt', [supplyRow, childRow]);
      expect(skipped.rows.last.followsParent, isTrue);
      await skipped.apply({}, preferences);
      expect(await db.query('nikki_supply_adjustments'), isEmpty);

      final restored = await Merge.prepare(db, 'pt', [supplyRow, childRow]);
      await restored.apply({restored.rows.first}, preferences);
      expect(await db.supplies(), contains(supplyId));
      expect(
        await db.query('nikki_supply_adjustments',
            where: 'reason = ?', whereArgs: ['spill']),
        hasLength(1),
      );
    });

    test('rejects duplicate key and forward link with key in error message',
        () async {
      final row = IncomingRow(
        table: 'medication_schedules',
        key: 'dup-sched',
        values: {
          ...rowOf(monaBackup(27), 'medication_schedules', injections)
            ..remove('id'),
        },
      );
      await expectLater(
        Merge.prepare(db, 'pt', [row, row]),
        throwsA(isA<FormatException>()
            .having((e) => e.message, 'message', contains('dup-sched'))),
      );

      final intakeFirst = IncomingRow(
        table: 'medication_intakes',
        key: 'dose-1',
        values: {
          ...rowOf(monaBackup(27), 'medication_intakes', firstDose)
            ..remove('id')
            ..['scheduleId'] =
                const RowLink('medication_schedules', 'late-sched')
            ..['medicationSupplyItemId'] = null
            ..['consumableSupplyItemIds'] = const <Object>[],
        },
      );
      final lateSchedule = IncomingRow(
        table: 'medication_schedules',
        key: 'late-sched',
        values: {
          ...rowOf(monaBackup(27), 'medication_schedules', injections)
            ..remove('id'),
        },
      );
      await expectLater(
        Merge.prepare(db, 'pt', [intakeFirst, lateSchedule]),
        throwsA(isA<FormatException>()
            .having((e) => e.message, 'message', contains('late-sched'))),
      );
    });

    test('a column a source does not name is no difference', () async {
      await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
      final merge = await Merge.prepare(db, 'pt', const [
        IncomingRow(table: 'nikki_people', key: '7', id: 7, values: {}),
      ]);

      expect(merge.rows.single.state, MergeState.present);
      expect(merge.rows.single.differences, isEmpty);
    });

    test('remembers hash for present rows whose content now matches Nikki',
        () async {
      await import(monaBackup(27));
      await db.update('medication_schedules', {'name': 'Weekly'},
          where: 'id = ?', whereArgs: [injections]);

      final b2 = monaBackup(27);
      rowOf(b2, 'medication_schedules', injections)['name'] = 'Weekly';
      final first = await import(b2);
      expect(first.rows.firstWhere((r) => r.id == injections).state,
          MergeState.present);

      await db.update('medication_schedules', {'name': 'My Weekly'},
          where: 'id = ?', whereArgs: [injections]);
      final second = await prepare(b2);
      expect(second.rows.firstWhere((r) => r.id == injections).state,
          MergeState.present);
    });

    test('keeps other adjustments in preview and settle, and clears zero rest',
        () async {
      await import(monaBackup(27));
      await db.update('supply_items', {'usedDose': '70'},
          where: 'id = ?', whereArgs: [vial]);

      final b2 = monaBackup(27);
      rowOf(b2, 'supply_items', vial)['usedDose'] = '60';
      final merge = await prepare(b2);
      final row = merge.rows.singleWhere((r) => r.id == vial);
      expect(row.state, MergeState.changed);
      expect(row.values['usedDose'], '80');

      await merge.apply({row}, preferences);
      expect((await db.supplies())[vial]!.left, Decimal.fromInt(320));

      final b3 = monaBackup(27);
      rowOf(b3, 'supply_items', vial)['usedDose'] = '14';
      final m3 = await prepare(b3);
      final r3 = m3.rows.singleWhere((r) => r.id == vial);
      expect(r3.state, MergeState.changed);
      await m3.apply({r3}, preferences);
      expect(
        await db.query('nikki_supply_adjustments',
            where: 'supplyItemId = ? AND reason = ?',
            whereArgs: [vial, 'import']),
        isEmpty,
      );
    });

    test('strips deletedHere link in preview and restores it when ticked',
        () async {
      await import(monaBackup(27));
      await db.delete('supply_items', where: 'id = ?', whereArgs: [vial]);
      final b2 = monaBackup(27);
      rowsOf(b2, 'medication_intakes').add({
        ...rowOf(b2, 'medication_intakes', lateDose),
        'id': lateDose + 1000,
        'takenDateTime': '2026-01-11T19:00:00.000Z',
        'takenDose': '10',
      });
      final item = rowOf(b2, 'supply_items', vial);
      item['usedDose'] = '${int.parse(item['usedDose'] as String) + 10}';

      final merge = await prepare(b2);
      final newDose = merge.rows.singleWhere((r) => r.id == lateDose + 1000);
      expect(newDose.values['medicationSupplyItemId'], isNull);

      final vialRow = merge.rows.singleWhere((r) => r.id == vial);
      await merge.apply({vialRow}, preferences);
      final intakes = await db.intakes();
      expect(intakes[lateDose + 1000]!.medicationSupplyItemId, vial);
      expect(intakes[firstDose]!.medicationSupplyItemId, vial);
    });

    test('Stock.withLeft clamps between zero and startedWith', () async {
      await import(monaBackup(27));
      final item = (await db.supplies())[vial] as MedicationSupplyItem;

      expect(item.withLeft(Decimal.fromInt(999)).left, item.startedWith);
      expect(item.withLeft(Decimal.fromInt(-5)).left, Decimal.zero);
    });

    test('52-bit idFor is not matched as a creation-time id', () async {
      final id = idFor('other', 'sched-1');
      await db.insert('medication_schedules', {
        ...rowOf(monaBackup(27), 'medication_schedules', injections),
        'id': id,
        'name': 'Mine',
      });
      final b = monaBackup(27);
      rowOf(b, 'medication_schedules', injections)['id'] = id;

      final merge = await prepare(b);

      expect(
        merge.rows.firstWhere((r) => r.values['name'] == 'Injection').state,
        MergeState.added,
      );
    });

    test('same file again after an edit in Nikki, nothing unexplained before',
        () async {
      final b1 = monaBackup(27);
      rowOf(b1, 'supply_items', vial)['usedDose'] = '14';
      await import(b1);
      await db.update('supply_items', {'usedDose': '50'},
          where: 'id = ?', whereArgs: [vial]);

      final again = await prepare(b1);
      expect(again.rows.singleWhere((r) => r.id == vial).state,
          MergeState.present);

      final b2 = monaBackup(27);
      rowOf(b2, 'supply_items', vial)['usedDose'] = '24';
      final changed = await prepare(b2);
      final row = changed.rows.singleWhere((r) => r.id == vial);
      expect(row.state, MergeState.changed);
      expect(row.values['usedDose'], '60');
      await changed.apply({row}, preferences);
      expect((await db.supplies())[vial]!.left, Decimal.fromInt(340));
    });

    for (final (name, edit) in [
      ('name', {'name': 'Renamed'}),
      ('total', {'totalDose': '500'}),
      ('strength', {'dosePerUnit': '33'}),
    ]) {
      test('same file again after the $name was edited in Nikki', () async {
        final backup = monaBackup(27);
        await import(backup);
        await db
            .update('supply_items', edit, where: 'id = ?', whereArgs: [vial]);

        final again = await prepare(backup);
        expect(again.rows.singleWhere((r) => r.id == vial).state,
            MergeState.present);
      });
    }

    test('keeps the total edited in Nikki when only more was used in Mona',
        () async {
      final backup = monaBackup(27);
      rowOf(backup, 'supply_items', vial)['usedDose'] = '14';
      await import(backup);
      await db.update('supply_items', {'totalDose': '500'},
          where: 'id = ?', whereArgs: [vial]);

      rowOf(backup, 'supply_items', vial)['usedDose'] = '24';
      final row = (await prepare(backup)).rows.singleWhere((r) => r.id == vial);
      expect(row.differences, ['usedDose']);
      expect(row.values['usedDose'], '24');
    });

    test('shows for restored supplies what is stored afterwards', () async {
      final backup = monaBackup(27);
      await import(backup);
      await db.delete('supply_items',
          where: 'id IN (?, ?)', whereArgs: [vial, syringes]);

      rowsOf(backup, 'medication_intakes').add({
        ...rowOf(backup, 'medication_intakes', firstDose),
        'id': 1767225609999,
        'takenDose': '10',
      });
      rowOf(backup, 'supply_items', vial)['usedDose'] = '60';
      final merge = await prepare(backup);
      final restored = {
        for (final row in merge.rows)
          if (row.id == vial || row.id == syringes) row,
      };
      expect({for (final row in restored) row.state}, {MergeState.deletedHere});
      await merge.apply(restored, preferences);

      final stored = await db.supplies();
      for (final row in restored) {
        expect(stored[row.id]!.toMap(), row.values);
      }
    });

    test('sees another needle type beside other consumables', () async {
      Map<String, dynamic> withNeedle(String type) {
        final backup = monaBackup(27);
        rowsOf(backup, 'supply_items').add({
          'id': 1767225600020,
          'type': 'needle',
          'name': 'Needles',
          'amount': 20,
          'needleType': type,
        });
        return backup;
      }

      await import(withNeedle('standard'));
      final merge = await prepare(withNeedle('lowDeadSpace'));
      expect(merge.rows.singleWhere((r) => r.id == 1767225600020).state,
          MergeState.changed);
    });

    test('imports every column declared in db_tables.dart without loss',
        () async {
      final sql = File('lib/services/db/db_tables.dart').readAsStringSync();
      final declared = <String, Set<String>>{};
      for (final match
          in RegExp(r'CREATE TABLE (\w+)\(([\s\S]*?)\)\s*;?$', multiLine: true)
              .allMatches(sql)) {
        final table = match.group(1)!;
        final cols = <String>{};
        for (final raw in match.group(2)!.split('\n')) {
          final line = raw.trim();
          if (line.isEmpty || line.startsWith('FOREIGN KEY')) continue;
          cols.add(line.split(RegExp(r'\s+')).first);
        }
        declared[table] = cols;
      }
      expect(
          declared.keys,
          unorderedEquals([
            'supply_items',
            'medication_schedules',
            'medication_intakes',
            'blood_tests',
          ]));

      final backup = monaBackup(27);
      rowOf(backup, 'supply_items', vial)['deliveryForm'] = 'pump';
      rowOf(backup, 'supply_items', syringes)['syringeType'] = 'lowDeadSpace';
      rowsOf(backup, 'supply_items').addAll([
        {
          'id': 1767225600020,
          'type': 'needle',
          'name': 'Needles',
          'amount': 20,
          'needleType': 'standard',
        },
        {
          'id': 1767225600021,
          'type': 'other',
          'name': 'Wipes',
          'amount': 30,
          'otherSupplyType': 'wipe',
        },
      ]);
      rowOf(backup, 'medication_intakes', firstDose)
        ..['scheduledDate'] = '2026-01-01T00:00:00.000Z'
        ..['scheduledTime'] = '18:30'
        ..['wastedAmount'] = '0.02'
        ..['injectionType'] = 'intramuscular';
      rowsOf(backup, 'blood_tests').first['notes'] = 'fasting';

      await import(backup);

      for (final MapEntry(key: table, value: expectedColumns)
          in declared.entries) {
        final stored = await db.query(table);
        final nonNull = <String>{};
        for (final row in stored) {
          for (final MapEntry(key: col, :value) in row.entries) {
            if (value != null) nonNull.add(col);
          }
        }
        expect(nonNull, containsAll(expectedColumns), reason: table);
      }
      final storedDose = (await db.query('medication_intakes',
              where: 'id = ?', whereArgs: [firstDose]))
          .single;
      expect(storedDose['scheduledTime'], '18:30');
      expect(storedDose['wastedAmount'], '0.02');
      expect(storedDose['injectionType'], 'intramuscular');
    });

    test('imports 10,000 doses', () async {
      final backup = monaBackup(27);
      final base = rowOf(backup, 'medication_intakes', firstDose);
      (backup['data'] as Map)['medication_intakes'] = [
        for (var i = 0; i < 10000; i++) {...base, 'id': 1767225600000 + i},
      ];

      await import(backup);

      expect(await db.intakes(), hasLength(10000));
    });
  });

  test('a group of sites brings its sites and belongs to who imports it',
      () async {
    const sam = 7;
    await db.insert('nikki_people', {'id': sam, 'name': 'Sam'});
    preferences = preferences.select(sam);
    addTearDown(() => preferences = preferences.select(yourself));
    Future<Merge> prepareGroup(List<Placement> sites) => Merge.prepare(
          db,
          'other',
          [
            IncomingRow(table: 'nikki_site_groups', key: 'Belly', values: {
              'name': 'Belly',
              'sites': placementsToJson(sites),
            }),
          ],
          person: sam,
        );
    await initializeDateFormatting('en');
    const navel = CustomPlacement('Navel');
    final side = aPlacement();

    await (await prepareGroup([navel])).apply({}, preferences);

    expect(preferences.placementsList, [navel]);
    expect((await db.query('nikki_owners')).single['person'], sam);
    expect((await prepareGroup([navel])).rows.single.state, MergeState.present);
    final changed = (await prepareGroup([navel, side])).rows.single;
    expect(changed.state, MergeState.changed);
    expect(changed.localizedChange(DateFormat.yMMMd('en')),
        'Application sites: Navel → Navel, Left side');
  });
}
