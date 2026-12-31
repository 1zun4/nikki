import 'dart:convert';
import 'dart:typed_data';

import 'package:mona/services/db/historical_schemas.dart';

const _tables = [
  'supply_items',
  'medication_intakes',
  'medication_schedules',
  'blood_tests',
];

const injections = 1767225600001;
const pills = 1767225600002;
const vial = 1767225600003;
const syringes = 1767225600004;
const firstDose = 1767225600005;
const lateDose = 1767225600006;
const pill = 1767225600007;
const bloodTest = 1767225600008;

/// @agent claude-opus-5-6
Map<String, dynamic> monaBackup(int version) {
  final schema = historicalSchemaFor(version);
  return jsonDecode(jsonEncode({
    'metadata': {
      'app_version': '1.$version.0',
      'database_version': version,
      'export_date': '2026-01-20T18:30:00.000',
    },
    'data': {
      for (final table in _tables)
        table: [
          for (final row in _rows[table]!)
            if (row['since'] case final int since when version < since)
              ...[]
            else
              {
                for (final column in _columns(
                    schema.singleWhere((sql) => sql.contains('TABLE $table('))))
                  column: _value(version, table, column, row),
              },
        ],
    },
  }));
}

/// @agent claude-opus-5-6
Uint8List asFile(Map<String, dynamic> backup) =>
    utf8.encode(const JsonEncoder.withIndent('  ').convert(backup));

/// @agent claude-opus-5-6
List<Map<String, dynamic>> rowsOf(Map<String, dynamic> backup, String table) =>
    ((backup['data'] as Map)[table] as List).cast();

/// @agent claude-opus-5-6
Map<String, dynamic> rowOf(Map<String, dynamic> backup, String table, int id) =>
    rowsOf(backup, table).singleWhere((row) => row['id'] == id);

/// @agent claude-opus-5-6
Iterable<String> _columns(String createTable) =>
    RegExp(r'^\s+(\w+) (?:TEXT|INTEGER)', multiLine: true)
        .allMatches(createTable)
        .map((match) => match[1]!);

const _rows = <String, List<Map<String, Object?>>>{
  'medication_schedules': [
    {
      'id': injections,
      'name': 'Injection',
      'dose': '4',
      'startDate': '2026-01-01T00:00:00.000Z',
      'days': 5,
      'times': <String>[],
    },
    {
      'id': pills,
      'name': 'Evening pill',
      'dose': '100',
      'startDate': '2026-01-02T00:00:00.000Z',
      'molecule': 'progesterone',
      'route': 'oral',
      'days': 1,
      'times': ['22:0'],
    },
  ],
  'supply_items': [
    {
      'id': vial,
      'type': 'medication',
      'name': 'Vial 40 mg/ml',
      'totalDose': '400',
      'usedDose': '50',
      'dosePerUnit': '40',
    },
    {
      'since': 10,
      'id': syringes,
      'type': 'syringe',
      'name': 'Syringes',
      'amount': 24,
    },
  ],
  'medication_intakes': [
    {
      'id': firstDose,
      'schedule': injections,
      'supply': vial,
      'consumables': [syringes, syringes],
      'taken': '2026-01-01T19:00:00.000Z',
      'dose': '4',
      'side': 'left',
      'notes': 'First one',
      'wastedAmount': '0.1',
      'deadSpace': '50',
    },
    {
      'id': lateDose,
      'schedule': injections,
      'supply': vial,
      'consumables': [syringes],
      'taken': '2026-01-06T19:00:00.000Z',
      'dose': '4',
      'side': 'right',
    },
    {
      'id': pill,
      'schedule': pills,
      'taken': '2026-01-03T01:30:00.000Z',
      'scheduledTime': '22:0',
      'dose': '100',
      'molecule': 'progesterone',
      'route': 'oral',
    },
  ],
  'blood_tests': [
    {'id': bloodTest, 'estradiol': '120', 'testosterone': '30'},
  ],
};

/// @agent claude-opus-5-6
Object? _value(
    int version, String table, String column, Map<String, Object?> row) {
  final isMedication = table != 'supply_items' || row['type'] == 'medication';
  final molecule = row['molecule'] ?? 'estradiol';
  final injected = isMedication && row['route'] == null;

  switch (column) {
    case 'type':
      return version < 24 && !isMedication ? 'generic' : row['type'];
    case 'genericSupplyType':
      return isMedication ? null : row['type'];
    case 'quantity':
      return 1;
    case 'concentration':
      return row['dosePerUnit'];
    case 'moleculeJson' || 'molecule':
      if (!isMedication) return null;
      return jsonEncode(version < 21
          ? {'name': molecule, 'unit': 'mg'}
          : {
              'name': molecule,
              'massUnit': 'mg',
              'rateUnit': molecule == 'estradiol' ? 'µg/day' : null,
            });
    case 'administrationRouteName' || 'administrationRoute':
      return isMedication ? row['route'] ?? 'injection' : null;
    case 'esterName' || 'ester':
      return injected ? 'valerate' : null;
    case 'dosingBasis':
      return isMedication ? 'mass' : null;
    case 'injectionType':
      return injected ? 'intramuscular' : null;

    case 'intervalDays':
      return row['days'];
    case 'notificationTimes':
      return jsonEncode(row['times']);
    case 'schedulingStrategy' || 'scheduling':
      final times = row['times'] as List;
      return jsonEncode(row['days'] == 1
          ? {'type': 'daily', 'intakeTimes': times, 'notify': true}
          : {
              'type': 'intervalDays',
              'intervalDays': row['days'],
              if (version < 9)
                'notificationTime': null
              else
                'notificationTimes': times,
            });

    case 'scheduleId':
      return row['schedule'];
    case 'supplyItemId' || 'medicationSupplyItemId':
      return row['supply'];
    case 'genericSupplyItemIds' || 'consumableSupplyItemIds':
      return jsonEncode(row['consumables'] ?? []);
    case 'takenDose':
      return row['dose'];
    case 'takenDateTime' || 'scheduledDateTime':
      return row['taken'];
    case 'takenTimeZone':
      return 'Europe/Berlin';
    case 'scheduledDate':
      return row['scheduledTime'] == null ? null : '2026-01-02T00:00:00.000Z';
    case 'placements':
      return jsonEncode([
        if (row['side'] case final side?) {'kind': 'preset', 'preset': side},
      ]);
    case 'deadSpace' when version >= 25 && row['deadSpace'] != null:
      return jsonEncode({'type': 'custom', 'value': row['deadSpace']});

    case 'dateTime':
      return '2026-01-15T08:00:00.000Z';
    case 'timeZone':
      return 'Europe/Berlin';
    case 'estradiolUnit':
      return 'pg/mL';
    case 'testosteroneUnit':
      return 'ng/dL';
    case 'estradiolLevels' when version >= 18:
      return jsonEncode({
        'value': row['estradiol'],
        'unit': 'pg/mL',
        if (version >= 27) 'comparison': 'equal',
      });
    case 'testosteroneLevels' when version >= 18:
      return jsonEncode({
        'value': row['testosterone'],
        'unit': 'ng/dL',
        if (version >= 27) 'comparison': 'equal',
      });
    case 'estradiolLevels':
      return row['estradiol'];
    case 'testosteroneLevels':
      return row['testosterone'];
  }
  return row[column];
}
