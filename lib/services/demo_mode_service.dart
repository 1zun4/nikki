// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/demo_data.dart';
import 'package:mona/util/ids.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent claude-opus-5-6
class DemoModeService {
  final SupplyItemProvider supplyItemProvider;
  final MedicationScheduleProvider medicationScheduleProvider;
  final MedicationIntakeProvider medicationIntakeProvider;
  final BloodTestProvider bloodTestProvider;

  DemoModeService({
    required this.supplyItemProvider,
    required this.medicationScheduleProvider,
    required this.medicationIntakeProvider,
    required this.bloodTestProvider,
  });

  int get _person => medicationIntakeProvider.repository.person;

  Future<bool> _isUsedByOthers(
    DatabaseExecutor db,
    Iterable<int> doses,
  ) async {
    final people = await ownersIn(db, 'medication_intakes');
    return doses.any((it) => (people[it] ?? yourself) != _person);
  }

  Future<void> load() async {
    final timeZone = await FlutterTimezone.getLocalTimezone();
    final data = DemoData.generate(
      timeZone.identifier,
      firstId: randomId(),
    );

    final db = await AppDatabase.getInstance().database;
    await db.transaction((txn) async {
      final shared = {
        for (final MapEntry(key: id, value: doses)
            in (await dosesBySupply(txn)).entries)
          if (await _isUsedByOthers(txn, doses)) id,
      };
      final batch = txn.batch();
      for (final table in [
        'medication_intakes',
        'medication_schedules',
        'supply_items',
        'blood_tests',
      ]) {
        batch.delete(
          table,
          where: [
            visibleRows(table, person: _person),
            if (table == 'supply_items') 'id NOT IN (${shared.join(',')})',
          ].join(' AND '),
        );
      }
      void insert(String table, Map<String, Object?> row) {
        batch.insert(table, row);
        batchSetOwner(batch, table, row['id'] as int, person: _person);
      }

      for (final item in data.supplyItems) {
        insert('supply_items', item.toMap());
      }
      for (final schedule in data.schedules) {
        insert('medication_schedules', schedule.toMap());
      }
      for (final intake in data.intakes) {
        insert('medication_intakes', intake.toMap());
      }
      for (final bloodTest in data.bloodTests) {
        insert('blood_tests', bloodTest.toMap());
      }
      await batch.commit(noResult: true);
    });

    await supplyItemProvider.fetchItems();
    await bloodTestProvider.fetchBloodTests();
    await medicationScheduleProvider.fetchSchedules();
    await medicationIntakeProvider.fetchIntakes();
  }
}
