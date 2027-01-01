import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/util/fractions.dart';
import 'package:mona/util/ids.dart';
import 'package:rational/rational.dart';
import 'package:sqflite/sqlite_api.dart';

const _archivedKey = 'archived';

/// @agent claude-opus-5-6
typedef Belongings = ({
  int schedules,
  int doses,
  int supplies,
  int siteGroups,
  int bloodTests,
  int symptoms,
});

/// @agent claude-opus-5-6
typedef HandOver = ({int doses, Set<int> supplies, Set<int> used});

/// @agent claude-opus-5-6
class PeopleStore {
  final Database _db;

  const PeopleStore(this._db);

  Future<List<Person>> people() async {
    final archived = {
      for (final row in await _db.query(
        'nikki_settings',
        columns: ['person'],
        where: 'key = ?',
        whereArgs: [_archivedKey],
      ))
        row['person'],
    };
    return [
      for (final row in await _db.query('nikki_people'))
        Person(
          id: row['id'] as int,
          name: row['name'] as String,
          isArchived:
              row['id'] != yourself && archived.contains(row['id'] as int),
        ),
    ]..sort((a, b) => a.isYourself
        ? -1
        : b.isYourself
            ? 1
            : switch (a.name.toLowerCase().compareTo(b.name.toLowerCase())) {
                0 => a.id.compareTo(b.id),
                final order => order,
              });
  }

  Future<int> add(
    String name, {
    Set<int> schedules = const {},
    Set<int> supplies = const {},
  }) =>
      _db.transaction((txn) async {
        final id = randomId();
        await txn.insert('nikki_people', {'id': id, 'name': name});
        await handOverIn(txn, schedules, supplies, to: id);
        return id;
      });

  Future<void> rename(int person, String name) => _db.update(
        'nikki_people',
        {'name': name},
        where: 'id = ?',
        whereArgs: [person],
      );

  Future<void> archive(int person) async {
    if (person == yourself) throw ArgumentError.value(person, 'person');
    await _db.insert(
      'nikki_settings',
      {
        'id': idFor('nikki_settings', '$person/$_archivedKey'),
        'person': person,
        'key': _archivedKey,
        'value': clock.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> restore(int person) => _db.delete(
        'nikki_settings',
        where: 'person = ? AND key = ?',
        whereArgs: [person, _archivedKey],
      );

  Future<HandOver> handOverOf(Set<int> schedules) async {
    final moved = await _dosesOf(_db, schedules);
    final doses = await dosesBySupply(_db);
    return (
      doses: moved.length,
      supplies: {
        for (final MapEntry(key: id, value: doses) in doses.entries)
          if (moved.containsAll(doses)) id,
      },
      used: doses.keys.toSet(),
    );
  }

  Future<void> handOver(
    Set<int> schedules,
    Set<int> supplies, {
    required int to,
  }) =>
      _db.transaction((txn) => handOverIn(txn, schedules, supplies, to: to));

  Future<void> keep(Stocked part, {required int? person}) =>
      _db.transaction((txn) async {
        await keepFor(
          txn,
          switch (part) {
            StockedItem() => 'supply_items',
            StockedPowder() => 'nikki_vials',
            StockedBottle() => 'nikki_mixing_liquids',
          },
          part.id,
          person: person,
        );
        if (part.batchId case final batchId?) {
          final owner = (await ownersIn(txn, 'nikki_batches'))[batchId];
          if (owner != person) {
            await keepFor(txn, 'nikki_batches', batchId, person: null);
          }
        }
        await shareCommonSupplies(txn);
      });

  Future<Set<int>> usersOf(int supplyId) async {
    final people = await ownersIn(_db, 'medication_intakes');
    return {
      for (final dose in (await dosesBySupply(_db))[supplyId] ?? const <int>[])
        people[dose] ?? yourself,
    };
  }

  Future<Belongings> belongingsOf(int person) async {
    Future<int> count(String table) async => (await _db.query(
          table,
          columns: ['COUNT(*) AS count'],
          where: visibleRows(table, person: person),
        ))
            .single['count'] as int;
    Future<int> owned(String table) async =>
        (await ownersIn(_db, table)).values.where((it) => it == person).length;
    return (
      schedules: await count('medication_schedules'),
      doses: await count('medication_intakes'),
      supplies: await owned('supply_items') +
          await owned('nikki_vials') +
          await owned('nikki_mixing_liquids'),
      siteGroups: await count('nikki_site_groups'),
      bloodTests: await count('blood_tests'),
      symptoms: await count('nikki_symptoms'),
    );
  }

  Future<void> delete(int person) async {
    if (person == yourself) throw ArgumentError.value(person, 'person');
    await _db.transaction((txn) async {
      final drawn = await _keepStockWithout(txn, person);
      for (final table in ownedTables) {
        await txn.delete(
          table,
          where: 'id IN (SELECT rowId FROM nikki_owners '
              'WHERE tableName = ? AND person = ?)',
          whereArgs: [table, person],
        );
      }
      await settleStock(txn, drawn);
      for (final table in [
        'nikki_owners',
        'nikki_settings',
        'nikki_imported_rows',
      ]) {
        await txn.delete(table, where: 'person = ?', whereArgs: [person]);
      }
      await txn.delete('nikki_people', where: 'id = ?', whereArgs: [person]);
    });
  }

  Future<Set<int>> _keepStockWithout(Transaction txn, int person) async {
    final owners = await ownersIn(txn, 'medication_intakes');
    final supplyOwners = await ownersIn(txn, 'supply_items');
    await _keepBottlesWithout(txn, {
      for (final MapEntry(key: id, value: owner) in supplyOwners.entries)
        if (owner == person) id,
    });
    final dosesIn = {
      for (final MapEntry(key: id, value: doses)
          in (await dosesBySupply(txn)).entries)
        if (supplyOwners[id] != person)
          if (doses.where((dose) => owners[dose] == person) case final theirs
              when theirs.isNotEmpty)
            id: theirs.length,
    };
    final drawn = dosesIn.keys.toSet();
    if (drawn.isEmpty) return drawn;
    await recordUnexplainedStock(txn, drawn);
    await recordIntakeSupplies(txn, drawn);
    final now = clock.now();
    SupplyAdjustment adjustment(int id, Decimal change, DateTime? time) =>
        SupplyAdjustment(
          id: randomId(),
          supplyItemId: id,
          change: change,
          reason: time == null ? 'edited' : AdjustmentReason.other.name,
          dateTime: time ?? now,
        );
    final histories = await readVialHistories(txn, drawn);
    final adjustments = [
      for (final MapEntry(key: id, value: history) in histories.entries)
        for (final step in history.steps)
          if (owners[step.dose?.intakeId] == person)
            adjustment(id, step.change, step.time),
      for (final MapEntry(key: id, value: count) in dosesIn.entries)
        if (!histories.containsKey(id))
          adjustment(id, Decimal.fromInt(-count), now),
    ];
    final batch = txn.batch();
    for (final it in adjustments) {
      batch.insert('nikki_supply_adjustments', it.toMap());
    }
    await batch.commit(noResult: true);
    return drawn;
  }

  Future<void> _keepBottlesWithout(Transaction txn, Set<int> vials) async {
    final used = <int, Rational>{};
    for (final row in await txn.query(
      'nikki_vial_liquids',
      where: 'bottleId IS NOT NULL AND vialId IN (${vials.join(',')})',
    )) {
      final liquid = VialLiquid.fromMap(row);
      final bottle = liquid.bottleId!;
      used[bottle] = (used[bottle] ?? Rational.zero) + liquid.volume;
    }
    for (final MapEntry(key: id, value: volume) in used.entries) {
      final bottle = MixingLiquid.fromMap((await txn.query(
        'nikki_mixing_liquids',
        where: 'id = ?',
        whereArgs: [id],
      ))
          .single);
      await txn.update(
        'nikki_mixing_liquids',
        {'volume': '${(bottle.volume.toRational() - volume).stored}'},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }
}

/// @agent claude-opus-5-6
Future<void> handOverIn(
  Transaction txn,
  Set<int> schedules,
  Set<int> supplies, {
  required int to,
}) async {
  final moved = await _dosesOf(txn, schedules);
  final batch = txn.batch();
  for (final id in schedules) {
    batchSetOwner(batch, 'medication_schedules', id, person: to);
  }
  for (final id in moved) {
    batchSetOwner(batch, 'medication_intakes', id, person: to);
  }
  await batch.commit(noResult: true);
  await _copySites(txn, schedules, moved, to: to);

  final powders = {
    for (final row in await txn.query(
      'nikki_vials',
      columns: ['id'],
      where: 'supplyItemId IS NULL',
    ))
      row['id'],
  };
  for (final id in supplies) {
    await keepFor(
      txn,
      powders.contains(id) ? 'nikki_vials' : 'supply_items',
      id,
      person: to,
    );
  }
  await shareCommonSupplies(txn);
}

/// @agent claude-opus-5-6
Future<void> _copySites(
  Transaction txn,
  Set<int> schedules,
  Set<int> doses, {
  required int to,
}) async {
  final groups = {
    for (final row in await txn.query('nikki_site_groups'))
      row['id'] as int: row,
  };
  final groupOf = {
    for (final row in await txn.query(
      'nikki_schedule_states',
      columns: ['id', 'siteGroup'],
      where: 'siteGroup IS NOT NULL',
    ))
      row['id'] as int: row['siteGroup'] as int,
  };
  final sites = <Placement>{
    for (final row in await txn.query(
      'medication_intakes',
      columns: ['id', 'placements'],
      where: "placements != '[]'",
      orderBy: 'takenDateTime',
    ))
      if (doses.contains(row['id']))
        ...placementsFromJson(row['placements'] as String),
  };
  final copies = <int, int>{};
  for (final schedule in schedules) {
    final group = groups[groupOf[schedule]];
    if (group == null) continue;
    final id = group['id'] as int;
    sites.addAll(placementsFromJson(group['sites'] as String));
    final isOnlyTheirs = groupOf.entries
        .where((it) => it.value == id)
        .every((it) => schedules.contains(it.key));
    if (isOnlyTheirs) {
      await setOwner(txn, 'nikki_site_groups', id, person: to);
      continue;
    }
    if (!copies.containsKey(id)) {
      final copy = copies[id] = randomId();
      await txn.insert('nikki_site_groups', {...group, 'id': copy});
      await setOwner(txn, 'nikki_site_groups', copy, person: to);
    }
    await txn.update(
      'nikki_schedule_states',
      {'siteGroup': copies[id]},
      where: 'id = ?',
      whereArgs: [schedule],
    );
  }
  await PreferencesService.addStoredPlacements(txn, sites, person: to);
}

/// @agent claude-opus-5-6
Future<Set<int>> _dosesOf(DatabaseExecutor db, Set<int> schedules) async => {
      for (final row in await db.query(
        'medication_intakes',
        columns: ['id'],
        where: 'scheduleId IN (${schedules.join(',')})',
      ))
        row['id'] as int,
    };
