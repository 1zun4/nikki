import 'dart:convert';
import 'dart:typed_data';

import 'package:mona/data/model/date.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_file.dart';
import 'package:mona/services/import/source.dart';

/// @agent claude-opus-5-6
class MonaBackup implements Source {
  const MonaBackup();

  @override
  String get id => 'mona';

  @override
  String get name => 'Mona';

  @override
  Future<Incoming?> read(Uint8List file, {required int dayStart}) async {
    final backup = BackupFile.parse(file);
    if (backup == null) return null;
    if (backup.isNikkis) throw FormatException(t.importIsNikkiBackup);
    if (backup.isTooNew) throw FormatException(t.importNewerMona);
    if (backup.isTooOld) throw FormatException(t.importOlderMona);

    return Incoming(
      rows: _rows(await _tables(backup, dayStart)),
      unknownParts: backup.unknownParts,
      appVersion: backup.appVersion,
      savedAt: backup.savedAt,
    );
  }

  Future<Map<String, List<Map<String, Object?>>>> _tables(
      BackupFile backup, int dayStart) async {
    final own = logicalDayStartMinutes;
    logicalDayStartMinutes = dayStart;
    try {
      return await backup.read();
    } finally {
      logicalDayStartMinutes = own;
    }
  }

  List<IncomingRow> _rows(Map<String, List<Map<String, Object?>>> tables) {
    RowLink? link(String table, Object? id) =>
        tables[table]!.any((row) => row['id'] == id)
            ? RowLink(table, '$id')
            : null;

    return [
      for (final table in ['medication_schedules', 'supply_items'])
        for (final row in tables[table]!) _row(table, row),
      for (final row in tables['medication_intakes']!)
        _row('medication_intakes', {
          ...row,
          'scheduleId': link('medication_schedules', row['scheduleId']),
          'medicationSupplyItemId':
              link('supply_items', row['medicationSupplyItemId']),
          'consumableSupplyItemIds': [
            for (final id
                in jsonDecode(row['consumableSupplyItemIds'] as String) as List)
              link('supply_items', id) ?? id,
          ],
        }),
      for (final row in tables['blood_tests']!) _row('blood_tests', row),
    ];
  }

  IncomingRow _row(String table, Map<String, Object?> row) => IncomingRow(
        table: table,
        key: '${row['id']}',
        id: row['id'] as int,
        values: {...row}..remove('id'),
      );
}
