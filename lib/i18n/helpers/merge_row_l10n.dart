import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/delivery_form.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/symptom_check.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/medication_intake_l10n.dart';
import 'package:mona/i18n/helpers/medication_schedule_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';
import 'package:mona/i18n/helpers/supply_item_l10n.dart';
import 'package:mona/i18n/helpers/symptom_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/util/timezone_location.dart';
import 'package:timezone/timezone.dart' as tz;

/// @agent gemini-4-neon
class MergeTableDisplay {
  final String table;
  final IconData icon;
  final String Function() label;
  final String Function(Map<String, Object?> values, DateFormat format)
      rowTitle;
  final String Function(List<MergeRow> rows, DateFormat format) groupSummary;
  final Map<String, String Function()> columnLabels;
  final String? Function(
      String column, Map<String, Object?> row, DateFormat format) formatValue;

  const MergeTableDisplay({
    required this.table,
    required this.icon,
    required this.label,
    required this.rowTitle,
    required this.groupSummary,
    required this.columnLabels,
    required this.formatValue,
  });
}

final List<MergeTableDisplay> mergeTables = [
  MergeTableDisplay(
    table: 'medication_schedules',
    icon: Symbols.event_repeat_rounded,
    label: () => t.schedules,
    rowTitle: _nameTitle,
    groupSummary: _joinedTitles,
    columnLabels: _monaLabels,
    formatValue: _monaPlain,
  ),
  MergeTableDisplay(
    table: 'medication_intakes',
    icon: Symbols.event_rounded,
    label: () => t.nav_intakes,
    rowTitle: _intakeTitle,
    groupSummary: (rows, format) => _dateRangeSummary(
      rows,
      format,
      dateColumn: 'takenDateTime',
      zoneColumn: 'takenTimeZone',
    ),
    columnLabels: _monaLabels,
    formatValue: _monaPlain,
  ),
  MergeTableDisplay(
    table: 'supply_items',
    icon: Symbols.medication_rounded,
    label: () => t.nav_supplies,
    rowTitle: _nameTitle,
    groupSummary: _joinedTitles,
    columnLabels: _monaLabels,
    formatValue: _monaPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_batches',
    icon: Symbols.package_2_rounded,
    label: () => t.batches,
    rowTitle: _nameTitle,
    groupSummary: _joinedTitles,
    columnLabels: {
      'name': () => t.name,
      'boughtOn': () => t.boughtOn,
      'note': () => t.notes,
    },
    formatValue: (column, row, format) => switch ((column, row[column])) {
      (_, null) => t.none,
      ('boughtOn', final value) => format.format(DateTime.parse('$value')),
      (_, final value) => '$value',
    },
  ),
  MergeTableDisplay(
    table: 'blood_tests',
    icon: Symbols.lab_profile_rounded,
    label: () => t.bloodTestsTitle,
    rowTitle: (values, format) =>
        format.format(BloodTestMapper.fromMap(values).localDateTime),
    groupSummary: (rows, format) => _dateRangeSummary(
      rows,
      format,
      dateColumn: 'dateTime',
      zoneColumn: 'timeZone',
    ),
    columnLabels: _monaLabels,
    formatValue: _monaPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_measurements',
    icon: Symbols.monitor_weight_rounded,
    label: () => t.bodyValuesTable,
    rowTitle: _measurementTitle,
    groupSummary: _measurementRangeSummary,
    columnLabels: _measurementLabels,
    formatValue: _measurementPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_site_groups',
    icon: Symbols.workspaces_rounded,
    label: () => t.siteGroups,
    rowTitle: _nameTitle,
    groupSummary: _joinedTitles,
    columnLabels: {
      'name': () => t.name,
      'sites': () => t.applicationSites,
    },
    formatValue: _siteGroupPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_symptom_checks',
    icon: Symbols.event_available_rounded,
    label: () => t.symptomChecks,
    rowTitle: _checkTitle,
    groupSummary: (rows, format) => _dayRangeSummary([
      for (final row in rows) SymptomCheck.fromMap(row.values).lastDay,
    ], format),
    columnLabels: _symptomLabels,
    formatValue: _symptomPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_symptoms',
    icon: Symbols.sick_rounded,
    label: () => t.symptoms,
    rowTitle: (values, format) => switch (Symptom.fromMap(values)) {
      final symptom =>
        '${symptom.lastDay.format(format)}\n${symptom.localizedName}',
    },
    groupSummary: (rows, format) => _dayRangeSummary([
      for (final row in rows) Symptom.fromMap(row.values).lastDay,
    ], format),
    columnLabels: _symptomLabels,
    formatValue: _symptomPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_meals',
    icon: Symbols.restaurant_rounded,
    label: () => t.meals,
    rowTitle: (values, format) =>
        '${format.format(DateTime.parse(values['day'] as String))}\n'
        '${values['name'] ?? t.meal}',
    groupSummary: (rows, format) {
      final days = [for (final row in rows) row.values['day'] as String]
        ..sort();
      return {
        for (final day in [days.first, days.last])
          format.format(DateTime.parse(day)),
      }.join(' – ');
    },
    columnLabels: _mealLabels,
    formatValue: (column, row, format) => switch ((column, row[column])) {
      ('name' || 'amount', null) => t.none,
      ('amount', final num value) =>
        formatTrimmedDecimal(value.toDouble(), format.locale),
      ('name', final value) => '$value',
      _ => null,
    },
  ),
];

final Map<String, MergeTableDisplay> _mergeTableByName = {
  for (final spec in mergeTables) spec.table: spec,
};

/// @agent gemini-4-neon
MergeTableDisplay? mergeTableFor(String table) => _mergeTableByName[table];

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
extension MergeRowL10n on MergeRow {
  String title(DateFormat format) {
    final spec = mergeTableFor(table);
    if (spec != null) return spec.rowTitle(values, format);
    return '${values['name'] ?? id}';
  }

  String localizedChange(DateFormat format) {
    final current = this.current;
    if (current == null) return t.importDeleted;
    final spec = mergeTableFor(table);
    return {
      for (final column in differences)
        if (spec?.columnLabels[column]?.call() ?? column case final label)
          switch ((
            spec?.formatValue(column, current, format),
            spec?.formatValue(column, values, format),
          )) {
            (final before?, final after?) => '$label: $before → $after',
            _ => label,
          },
    }.join('\n');
  }
}

/// @agent gemini-4-neon
String _nameTitle(Map<String, Object?> values, DateFormat _) =>
    '${values['name']}';

/// @agent gemini-4-neon
String _intakeTitle(Map<String, Object?> values, DateFormat format) {
  final intake = MedicationIntakeMapper.fromMap(values);
  return '${format.format(intake.takenLocalDateTime!)}\n'
      '${intake.localizedSummary}';
}

/// @agent gemini-4-neon
String _measurementTitle(Map<String, Object?> values, DateFormat format) {
  final parsedTime = DateTime.parse(values['time'] as String);
  final local = parsedTime.isUtc ? parsedTime.toLocal() : parsedTime;
  final kindRaw = values['kind'] as String;
  final kindLabel =
      MeasurementKind.fromDbName(kindRaw)?.localizedName ?? kindRaw;
  final val = (values['value'] as num).toDouble();
  final unit = (values['unit'] as String?) ?? '';
  final formattedVal = unit.isEmpty
      ? formatTrimmedDecimal(val, format.locale)
      : '${formatTrimmedDecimal(val, format.locale)} $unit';
  return '${format.format(local)}\n$kindLabel: $formattedVal';
}

/// @agent claude-opus-5-6
String _checkTitle(Map<String, Object?> values, DateFormat format) {
  final check = SymptomCheck.fromMap(values);
  return t.fromTo(
    from: check.firstDay.format(format),
    to: check.lastDay.format(format),
  );
}

/// @agent claude-opus-5-6
String _dayRangeSummary(List<Date> days, DateFormat format) {
  final sorted = days.sortedBy((it) => it.value);
  return {sorted.first.format(format), sorted.last.format(format)}.join(' – ');
}

/// @agent claude-opus-5-6
String? _symptomPlain(
    String column, Map<String, Object?> row, DateFormat format) {
  if (row[column] == null) return t.none;
  if (row case {'days': _}) {
    final symptom = Symptom.fromMap(row);
    return switch (column) {
      'name' => symptom.localizedName,
      'days' => symptom.days.localizedRanges(format.locale),
      'impact' => symptom.impact?.localizedName,
      'note' || 'compound' => '${row[column]}',
      _ => null,
    };
  }
  final check = SymptomCheck.fromMap(row);
  return switch (column) {
    'firstDay' => check.firstDay.format(format),
    'lastDay' => check.lastDay.format(format),
    _ => null,
  };
}

/// @agent gemini-4-neon
String _joinedTitles(List<MergeRow> rows, DateFormat format) =>
    rows.map((row) => row.title(format)).join(', ');

/// @agent gemini-4-neon
String _dateRangeSummary(
  List<MergeRow> rows,
  DateFormat format, {
  required String dateColumn,
  required String zoneColumn,
}) {
  var firstRow = rows.first;
  var lastRow = rows.first;
  var firstUtc = DateTime.parse(firstRow.values[dateColumn] as String);
  var lastUtc = firstUtc;
  for (var i = 1; i < rows.length; i++) {
    final row = rows[i];
    final utc = DateTime.parse(row.values[dateColumn] as String);
    if (utc.isBefore(firstUtc)) {
      firstUtc = utc;
      firstRow = row;
    }
    if (utc.isAfter(lastUtc)) {
      lastUtc = utc;
      lastRow = row;
    }
  }
  return {
    format.format(_entryLocal(firstRow, firstUtc, zoneColumn)),
    format.format(_entryLocal(lastRow, lastUtc, zoneColumn)),
  }.join(' – ');
}

/// @agent gemini-4-neon
String _measurementRangeSummary(List<MergeRow> rows, DateFormat format) {
  DateTime parseLocal(MergeRow row) {
    final dt = DateTime.parse(row.values['time'] as String);
    return dt.isUtc ? dt.toLocal() : dt;
  }

  var first = parseLocal(rows.first);
  var last = first;
  for (var i = 1; i < rows.length; i++) {
    final dt = parseLocal(rows[i]);
    if (dt.isBefore(first)) first = dt;
    if (dt.isAfter(last)) last = dt;
  }
  return {format.format(first), format.format(last)}.join(' – ');
}

/// @agent gemini-4-neon
DateTime _entryLocal(MergeRow row, DateTime utc, String zoneColumn) {
  final zone = row.values[zoneColumn] as String?;
  if (zone == null) return utc.toLocal();
  return tz.TZDateTime.from(utc, timeZoneLocation(zone));
}

/// @agent gemini-4-neon
String? _monaPlain(String column, Map<String, Object?> row, DateFormat format) {
  final value = row[column];
  if (value == null) return t.none;
  if (column == 'dosePerUnit') {
    final molecule =
        MoleculeMapper.fromMap(jsonDecode(row['molecule'] as String));
    final basis = DosingBasis.values.byName(row['dosingBasis'] as String);
    final route =
        AdministrationRoute.values.byName(row['administrationRoute'] as String);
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

/// @agent gemini-4-neon
String? _measurementPlain(
    String column, Map<String, Object?> row, DateFormat format) {
  final value = row[column];
  if (value == null) return t.none;
  return switch (column) {
    'value' => _formatMeasurementValue(
        value,
        row['unit'] as String?,
        format.locale,
      ),
    'kind' => MeasurementKind.fromDbName('$value')?.localizedName ?? '$value',
    'time' => _formatLocalTime('$value', format),
    'unit' || 'source' => value == '' ? '""' : '$value',
    _ => null,
  };
}

/// @agent gemini-4-neon
String _formatMeasurementValue(Object value, String? unit, String localeTag) {
  final numText = value is num
      ? formatTrimmedDecimal(value.toDouble(), localeTag)
      : '$value';
  if (unit == null || unit.isEmpty) return numText;
  return '$numText $unit';
}

/// @agent gemini-4-neon
String _formatLocalTime(String raw, DateFormat format) {
  final dt = DateTime.parse(raw);
  final local = dt.isUtc ? dt.toLocal() : dt;
  return DateFormat.yMMMd(format.locale).add_Hm().format(local);
}

/// @agent claude-opus-5-6
String? _siteGroupPlain(
        String column, Map<String, Object?> row, DateFormat format) =>
    column == 'sites'
        ? placementsFromJson(row['sites'] as String).localizedNames
        : '${row[column]}';

const _doses = {'dose', 'takenDose', 'totalDose', 'usedDose'};

final _measurementLabels = <String, String Function()>{
  'time': () => t.bodyColumnTime,
  'kind': () => t.bodyColumnKind,
  'value': () => t.bodyColumnValue,
  'unit': () => t.bodyColumnUnit,
  'source': () => t.bodyColumnSource,
};

final _symptomLabels = <String, String Function()>{
  'name': () => t.name,
  'days': () => t.date,
  'beganEarlier': () => t.beganEarlier,
  'impact': () => t.symptomColumnImpact,
  'note': () => t.notes,
  'compound': () => t.symptomColumnCompound,
  'checkId': () => t.symptomChecks,
  'enteredAt': () => t.date,
  'firstDay': () => t.date,
  'lastDay': () => t.date,
  'feltFine': () => t.feltFine,
  'answeredAt': () => t.date,
};

final _mealLabels = <String, String Function()>{
  'name': () => t.name,
  'amount': () => t.amount,
  'nutrients': () => t.nutrients,
  for (final column in [
    'time',
    'daytime',
    'food',
    'producer',
    'unit',
    'serving',
    'servingQuantity',
  ])
    column: () => t.meal,
};

final _monaLabels = <String, String Function()>{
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
