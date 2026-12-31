import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/delivery_form.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/i18n/helpers/medication_intake_l10n.dart';
import 'package:mona/i18n/helpers/medication_schedule_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/supply_item_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/import/merge.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
extension MergeRowL10n on MergeRow {
  String title(DateFormat format) => switch (table) {
        'medication_intakes' => _intakeTitle(format),
        'blood_tests' =>
          format.format(BloodTestMapper.fromMap(values).localDateTime),
        _ => '${values['name']}',
      };

  String _intakeTitle(DateFormat format) {
    final intake = MedicationIntakeMapper.fromMap(values);
    return '${format.format(intake.takenLocalDateTime!)}\n'
        '${intake.localizedSummary}';
  }

  String localizedChange(DateFormat format) {
    final current = this.current;
    if (current == null) return t.importDeleted;
    return {
      for (final column in differences)
        if (_labels[column]?.call() ?? column case final label)
          switch ((
            _plain(column, current, format),
            _plain(column, values, format),
          )) {
            (final before?, final after?) => '$label: $before → $after',
            _ => label,
          },
    }.join('\n');
  }

  String? _plain(String column, Map<String, Object?> row, DateFormat format) {
    final value = row[column];
    if (value == null) return t.none;
    if (column == 'dosePerUnit') {
      final molecule =
          MoleculeMapper.fromMap(jsonDecode(row['molecule'] as String));
      final basis = DosingBasis.values.byName(row['dosingBasis'] as String);
      final route = AdministrationRoute.values
          .byName(row['administrationRoute'] as String);
      final deliveryForm = switch (row['deliveryForm']) {
        final String name => DeliveryForm.values.byName(name),
        _ => null,
      };
      final number =
          molecule.localizedAmountNumber(Decimal.parse('$value'), basis);
      return '$number ${doseUnitLabel(molecule, basis, route, deliveryForm)}';
    }
    if (_doses.contains(column)) {
      final molecule =
          MoleculeMapper.fromMap(jsonDecode(row['molecule'] as String));
      final basis = DosingBasis.values.byName(row['dosingBasis'] as String);
      return molecule.localizedAmount(Decimal.parse('$value'), basis);
    }
    return switch (column) {
      'name' || 'notes' || 'amount' => value == '' ? '""' : '$value',
      'scheduling' =>
        SchedulingStrategyMapper.fromMap(jsonDecode(value as String))
            .localizedFrequency,
      'startDate' => format.format(DateTime.parse(value as String)),
      _ => null,
    };
  }
}

const _doses = {'dose', 'takenDose', 'totalDose', 'usedDose'};

final _labels = <String, String Function()>{
  'name': () => t.name,
  'type': () => t.supplyType,
  'otherSupplyType': () => t.supplyType,
  'dose': () => t.amount,
  'takenDose': () => t.takenAmount,
  'totalDose': () => t.totalAmount,
  'usedDose': () => t.usedAmount,
  'amount': () => t.amount,
  'dosePerUnit': () => t.concentration,
  'dosingBasis': () => t.units,
  'wastedAmount': () => t.wastedAmount,
  'deadSpace': () => t.deadSpace,
  'molecule': () => t.molecule,
  'ester': () => t.ester,
  'administrationRoute': () => t.adminRoute,
  'injectionType': () => t.injectionType,
  'deliveryForm': () => t.deliveryForm,
  'syringeType': () => t.syringeType,
  'needleType': () => t.needleType,
  'placements': () => t.applicationSites,
  'startDate': () => t.startDate,
  'scheduling': () => t.scheduling,
  'scheduleId': () => t.scheduling,
  'scheduledDate': () => t.scheduling,
  'scheduledTime': () => t.scheduling,
  'takenDateTime': () => t.date,
  'takenTimeZone': () => t.date,
  'dateTime': () => t.date,
  'timeZone': () => t.date,
  'medicationSupplyItemId': () => t.supplyItem,
  'consumableSupplyItemIds': () => t.genericItems,
  'estradiolLevels': () => t.estradiol,
  'testosteroneLevels': () => t.testosterone,
  'notes': () => t.notes,
};
