import 'dart:convert';

import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dead_space.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/util/string_parsing.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Map<String, Object?> asMonaWrites(String table, Map<String, Object?> row) =>
    switch (table) {
      'medication_schedules' => MedicationScheduleMapper.fromMap(row).toMap(),
      'supply_items' => switch (SupplyItemMapper.fromMap(row)) {
          final MedicationSupplyItem item when !item.isValid() =>
            throw FormatException('supply_items: ${item.id}'),
          final ConsumableSupplyItem item when item.amount < 0 =>
            throw FormatException('supply_items: ${item.id}'),
          final item => item.toMap(),
        },
      'medication_intakes' => MedicationIntakeMapper.fromMap(row).toMap(),
      'blood_tests' => BloodTestMapper.fromMap(row).toMap(),
      _ => row,
    };

/// @agent gemini-4-neon
class MonaRowNormalizer {
  final _molecules = <String, String>{};
  final _placements = <String, String>{};
  final _deadSpaces = <String, String>{};
  final _consumables = <String, String>{};
  final _decimals = <String, String>{};
  final _times = <String, String>{};
  final _dates = <String, String>{};

  Map<String, Object?> call(String table, Map<String, Object?> row) =>
      table == 'medication_intakes' ? _intake(row) : asMonaWrites(table, row);

  Map<String, Object?> _intake(Map<String, Object?> row) {
    final id = row['id'] as int;
    final takenRaw = row['takenDateTime'] as String?;
    final takenZone = row['takenTimeZone'] as String?;
    String? takenDateTime;
    if (takenRaw != null) {
      final dt = DateTime.parse(takenRaw);
      if (!dt.isUtc) throw ArgumentError('takenDateTime must be UTC');
      if (takenZone == null) {
        throw ArgumentError('takenTimeZone must be provided');
      }
      takenDateTime = dt.toIso8601String();
    }
    final scheduledTimeRaw = row['scheduledTime'] as String?;
    final scheduledDateRaw = row['scheduledDate'] as String?;
    final wastedRaw = row['wastedAmount'] as String?;
    final deadSpaceRaw = row['deadSpace'] as String?;
    final esterRaw = row['ester'] as String?;
    final injectionRaw = row['injectionType'] as String?;
    final moleculeRaw = row['molecule'] as String;
    final placementsRaw = row['placements'] as String;
    final consumablesRaw = row['consumableSupplyItemIds'] as String;
    return {
      'id': id,
      'scheduledTime': scheduledTimeRaw == null
          ? null
          : _times.putIfAbsent(scheduledTimeRaw, () {
              final parts = scheduledTimeRaw.split(':');
              return '${int.parse(parts[0])}:${int.parse(parts[1])}';
            }),
      'scheduledDate': scheduledDateRaw == null
          ? null
          : _dates.putIfAbsent(
              scheduledDateRaw, () => '${Date.fromString(scheduledDateRaw)}'),
      'takenDateTime': takenDateTime,
      'takenTimeZone': takenZone,
      'takenDose': _decimal(row['takenDose'] as String),
      'wastedAmount': wastedRaw == null ? null : _decimal(wastedRaw),
      'deadSpace': deadSpaceRaw == null
          ? null
          : _deadSpaces.putIfAbsent(
              deadSpaceRaw,
              () => jsonEncode(
                  DeadSpaceMapper.fromMap(jsonDecode(deadSpaceRaw)).toMap()),
            ),
      'scheduleId': row['scheduleId'] as int?,
      'molecule': _molecules.putIfAbsent(
        moleculeRaw,
        () =>
            jsonEncode(MoleculeMapper.fromMap(jsonDecode(moleculeRaw)).toMap()),
      ),
      'administrationRoute': AdministrationRoute.values
          .byName(row['administrationRoute'] as String)
          .name,
      'ester': esterRaw == null ? null : Ester.values.byName(esterRaw).name,
      'medicationSupplyItemId': row['medicationSupplyItemId'] as int?,
      'consumableSupplyItemIds': _consumables.putIfAbsent(
        consumablesRaw,
        () => jsonEncode((jsonDecode(consumablesRaw) as List).cast<int>()),
      ),
      'notes': row['notes'] as String?,
      'placements': _placements.putIfAbsent(
        placementsRaw,
        () => jsonEncode([
          for (final item in jsonDecode(placementsRaw) as List)
            PlacementMapper.fromMap(item).toMap(),
        ]),
      ),
      'dosingBasis':
          DosingBasis.values.byName(row['dosingBasis'] as String).name,
      'injectionType': injectionRaw == null
          ? null
          : InjectionType.values.byName(injectionRaw).name,
    };
  }

  String _decimal(String raw) =>
      _decimals.putIfAbsent(raw, () => '${raw.toDecimal}');
}
