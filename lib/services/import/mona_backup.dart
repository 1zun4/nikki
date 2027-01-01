import 'dart:convert';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_file.dart';
import 'package:mona/services/import/source.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class MonaBackup implements Source {
  const MonaBackup();

  @override
  String get id => 'mona';

  @override
  String get name => 'Mona';

  @override
  bool get usesDayStart => true;

  @override
  Future<Incoming?> read(
    Uint8List file, {
    required int dayStart,
    Map<String, String> answers = const {},
  }) async {
    final backup = await BackupFile.parseAsync(file);
    if (backup == null) return null;
    if (backup.isNikkis) throw FormatException(t.importIsNikkiBackup);
    if (backup.isTooNew) throw FormatException(t.importNewerMona);
    if (backup.isTooOld) throw FormatException(t.importOlderMona);

    return Incoming(
      rows: _rows(await backup.read(dayStart: dayStart)),
      unknownParts: backup.unknownParts,
      appVersion: backup.appVersion,
      savedAt: backup.savedAt,
    );
  }

  List<IncomingRow> _rows(Map<String, List<Map<String, Object?>>> tables) {
    final ids = {
      for (final table in const ['medication_schedules', 'supply_items'])
        table: {for (final row in tables[table]!) row['id']},
    };
    RowLink? link(String table, Object? id) =>
        ids[table]!.contains(id) ? RowLink(table, '$id') : null;
    final consumablesCache = <String, List<RowLink>>{};

    return [
      for (final table in const ['medication_schedules', 'supply_items'])
        for (final row in tables[table]!) _row(table, row),
      for (final schedule in tables['medication_schedules']!)
        if (_lastInjectionType(schedule, tables['medication_intakes']!)
            case final type?)
          IncomingRow(
            table: 'nikki_schedule_states',
            key: '${schedule['id']}',
            describes: RowLink('medication_schedules', '${schedule['id']}'),
            values: {'injectionType': type},
          ),
      for (final row in tables['medication_intakes']!)
        _row('medication_intakes', {
          ...row,
          'scheduleId': link('medication_schedules', row['scheduleId']),
          'medicationSupplyItemId':
              link('supply_items', row['medicationSupplyItemId']),
          'consumableSupplyItemIds': switch (row['consumableSupplyItemIds']) {
            '[]' => const <RowLink>[],
            final String raw => consumablesCache.putIfAbsent(
                raw,
                () => [
                  for (final id in jsonDecode(raw) as List)
                    if (link('supply_items', id) case final target?) target,
                ],
              ),
            _ => const <RowLink>[],
          },
        }),
      for (final row in tables['blood_tests']!) _row('blood_tests', row),
    ];
  }

  Object? _lastInjectionType(
    Map<String, Object?> schedule,
    List<Map<String, Object?>> intakes,
  ) {
    final injection = AdministrationRoute.injection.name;
    if (schedule['administrationRoute'] != injection) return null;
    return maxBy(
      intakes.where((it) =>
          it['scheduleId'] == schedule['id'] &&
          it['administrationRoute'] == injection &&
          it['takenDateTime'] != null &&
          it['injectionType'] != null),
      (it) => it['takenDateTime'] as String,
    )?['injectionType'];
  }

  IncomingRow _row(String table, Map<String, Object?> row) => IncomingRow(
        table: table,
        key: '${row['id']}',
        id: row['id'] as int,
        values: {...row}..remove('id'),
      );
}
