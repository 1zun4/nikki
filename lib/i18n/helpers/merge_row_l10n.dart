import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/custom_mappers.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/delivery_form.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/symptom_check.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/injection_type_l10n.dart';
import 'package:mona/i18n/helpers/medication_intake_l10n.dart';
import 'package:mona/i18n/helpers/medication_schedule_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';
import 'package:mona/i18n/helpers/schedule_color_l10n.dart';
import 'package:mona/i18n/helpers/supply_item_l10n.dart';
import 'package:mona/i18n/helpers/symptom_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/util/fractions.dart';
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
    table: 'nikki_people',
    icon: Symbols.group_rounded,
    label: () => t.importPeople,
    rowTitle: _nameTitle,
    groupSummary: _joinedTitles,
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_compounds',
    icon: Symbols.science_rounded,
    label: () => t.compounds,
    rowTitle: _nameTitle,
    groupSummary: _joinedTitles,
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
  ),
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
    table: 'nikki_schedule_states',
    icon: Symbols.tune_rounded,
    label: () => t.importScheduleStates,
    rowTitle: _noTitle,
    groupSummary: _joinedParents,
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_schedule_changes',
    icon: Symbols.history_rounded,
    label: () => t.importScheduleChanges,
    rowTitle: _dayTitle,
    groupSummary: (rows, format) => _dayRangeSummary([
      for (final row in rows) Date.fromString(row.values['date'] as String),
    ], format),
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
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
    table: 'nikki_skipped_doses',
    icon: Symbols.event_busy_rounded,
    label: () => t.importSkippedDoses,
    rowTitle: _skippedTitle,
    groupSummary: (rows, format) => _dayRangeSummary([
      for (final row in rows) Date.fromString(row.values['date'] as String),
    ], format),
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_intake_details',
    icon: Symbols.syringe_rounded,
    label: () => t.importIntakeDetails,
    rowTitle: _noTitle,
    groupSummary: _joinedParents,
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_intake_supplies',
    icon: Symbols.humidity_percentage_rounded,
    label: () => t.importIntakeSupplies,
    rowTitle: _noTitle,
    groupSummary: _joinedParents,
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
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
    table: 'nikki_vials',
    icon: Symbols.experiment_rounded,
    label: () => t.importVials,
    rowTitle: _vialTitle,
    groupSummary: _joinedTitles,
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_vial_liquids',
    icon: Symbols.water_drop_rounded,
    label: () => t.mixingLiquidAdded,
    rowTitle: _liquidTitle,
    groupSummary: _joinedParents,
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_supply_adjustments',
    icon: Symbols.balance_rounded,
    label: () => t.historyAdjustment,
    rowTitle: _noTitle,
    groupSummary: _joinedParents,
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_mixing_liquids',
    icon: Symbols.water_bottle_rounded,
    label: () => t.importLiquids,
    rowTitle: _bottleTitle,
    groupSummary: _joinedTitles,
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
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
    table: 'nikki_lab_results',
    icon: Symbols.lab_panel_rounded,
    label: () => t.labOtherValues,
    rowTitle: _noTitle,
    groupSummary: _joinedParents,
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_files',
    icon: Symbols.attach_file_rounded,
    label: () => t.importFiles,
    rowTitle: _nameTitle,
    groupSummary: _joinedTitles,
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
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
  MergeTableDisplay(
    table: 'nikki_foods',
    icon: Symbols.grocery_rounded,
    label: () => t.bodyFood,
    rowTitle: _nameTitle,
    groupSummary: _joinedTitles,
    columnLabels: _nikkiLabels,
    formatValue: _nikkiPlain,
  ),
  MergeTableDisplay(
    table: 'nikki_settings',
    icon: Symbols.settings_rounded,
    label: () => t.settingsTitle,
    rowTitle: _settingTitle,
    groupSummary: _joinedTitles,
    columnLabels: _nikkiLabels,
    formatValue: _settingPlain,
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
    final own = switch (mergeTableFor(table)) {
      final spec? => spec.rowTitle(values, format),
      null => '${values['name'] ?? id}',
    };
    return [
      if (parent case final parent?) parent.title(format),
      if (own.isNotEmpty) own,
    ].join('\n');
  }

  String localizedChange(DateFormat format) {
    final current = this.current;
    if (state == MergeState.similar) return t.importSimilar;
    if (current == null) return t.importDeleted;
    final spec = mergeTableFor(table);
    return {
      for (final column in differences)
        if (column == 'person' && isForAnother)
          t.importPerson
        else if (spec?.columnLabels[column]?.call() ?? column case final label)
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

/// @agent claude-opus-5-6
extension UnusedReasonL10n on UnusedReason {
  String get localizedName => switch (this) {
        UnusedReason.noPlace => t.importNoPlace,
        UnusedReason.unknownShape => t.importUnknownShape,
        UnusedReason.unknownWord => t.importUnknownWord,
        UnusedReason.unreadable => t.importPartUnreadable,
        UnusedReason.leftOut => t.importLeftOut,
        UnusedReason.unclear => t.importUnclear,
        UnusedReason.noDose => t.importNoDose,
        UnusedReason.doubled => t.importDoubled,
        UnusedReason.unanswered => t.importUnanswered,
      };
}

/// @agent claude-opus-5-6
extension UnusedPartsL10n on Iterable<UnusedPart> {
  String get localizedNames => [
        for (final MapEntry(key: section, value: parts)
            in groupListsBy((part) => part.section).entries)
          [
            section,
            if (parts.any((part) => part.field != null))
              parts.map((part) => part.field).nonNulls.toSet().join(', '),
          ].join(': '),
      ].join('\n');

  String get localizedReasons => [
        for (final MapEntry(key: (reason, count), value: parts)
            in groupListsBy((part) => (part.reason, part.count)).entries)
          [
            if (parts.any((part) => part.field != null))
              parts.map((part) => part.field).nonNulls.join(', '),
            count == 1
                ? reason.localizedName
                : t.importUnusedCount(
                    reason: reason.localizedName, count: count),
          ].join(': '),
      ].join('\n');
}

/// @agent claude-opus-5-6
String _noTitle(Map<String, Object?> values, DateFormat _) => '';

/// @agent claude-opus-5-6
String _dayTitle(Map<String, Object?> values, DateFormat format) =>
    Date.fromString(values['date'] as String).format(format);

/// @agent claude-opus-5-6
String _skippedTitle(Map<String, Object?> values, DateFormat format) => [
      _dayTitle(values, format),
      if (values['time'] case final String time) _clockTime(time, format),
      _nikkiPlain('state', values, format),
    ].join(', ');

/// @agent claude-opus-5-6
String _vialTitle(Map<String, Object?> values, DateFormat _) =>
    switch ((values['name'], values['molecule'])) {
      (final String name, _) => name,
      (_, final String raw) =>
        MoleculeMapper.fromMap(jsonDecode(raw)).localizedName,
      _ => '',
    };

/// @agent claude-opus-5-6
String _liquidTitle(Map<String, Object?> values, DateFormat format) => [
      _formatLocalTime('${values['time']}', format),
      _nikkiPlain('volume', values, format),
    ].join(', ');

/// @agent claude-opus-5-6
String _bottleTitle(Map<String, Object?> values, DateFormat format) => [
      if (values['brand'] case final String brand) brand,
      if (values['lot'] case final String lot) lot,
      _nikkiPlain('volume', values, format),
    ].join(', ');

/// @agent claude-opus-5-6
String _joinedParents(List<MergeRow> rows, DateFormat format) => {
      for (final row in rows)
        if (row.parent case final parent?) parent.title(format),
    }.join(', ');

/// @agent claude-opus-5-6
String _settingTitle(Map<String, Object?> values, DateFormat _) =>
    switch (values['key']) {
      PreferencesService.weekStartKey => t.weekStart,
      PreferencesService.weightUnitKey => t.bodyWeightUnit,
      PreferencesService.lengthUnitKey => t.bodyLengthUnit,
      PreferencesService.heightCmKey => t.bodyHeight,
      PreferencesService.goalWeightKgKey => t.bodyGoalWeight,
      PreferencesService.stockLimitsKey => t.stockLimits,
      PreferencesService.placementsListKey => t.importSectionInjectionLocations,
      _ => t.settingsTitle,
    };

/// @agent claude-opus-5-6
String? _settingPlain(
    String column, Map<String, Object?> row, DateFormat format) {
  final value = '${row['value']}';
  final number = int.tryParse(value) ?? -1;
  return switch ((column, row['key'])) {
    ('value', PreferencesService.weekStartKey) =>
      format.dateSymbols.STANDALONEWEEKDAYS[number % 7],
    ('value', PreferencesService.weightUnitKey) =>
      WeightUnit.values.elementAtOrNull(number)?.localizedName,
    ('value', PreferencesService.lengthUnitKey) =>
      LengthUnit.values.elementAtOrNull(number)?.localizedName,
    ('value', PreferencesService.heightCmKey) => switch (
          double.tryParse(value)) {
        final cm? => LengthUnit.cm.format(cm, format.locale),
        null => value,
      },
    ('value', PreferencesService.goalWeightKgKey) => switch (
          double.tryParse(value)) {
        final kg? => WeightUnit.kg.format(kg, format.locale),
        null => value,
      },
    ('value', PreferencesService.stockLimitsKey) => [
        if (StockLimits.parse(value) case final limits) ...[
          if (limits.vialPercent case final it?) t.limitVialsValue(value: it),
          if (limits.bottleMilliliters case final it?)
            t.limitBottlesValue(value: it),
          if (limits.pieces case final it?) t.limitPiecesValue(count: it),
        ],
      ].join(', '),
    ('value', PreferencesService.placementsListKey) =>
      placementsFromJson(value).localizedNames,
    _ => null,
  };
}

/// @agent claude-opus-5-6
String? _nikkiPlain(
    String column, Map<String, Object?> row, DateFormat format) {
  final value = row[column];
  if (value == null) return t.none;
  return switch (column) {
    'state' => value == DoseState.missed.name ? t.doseMissed : t.doseSkipped,
    'stage' => switch (VialStage.values.asNameMap()[value]) {
        final stage? => stage.localizedName,
        null => '$value',
      },
    'status' => switch (RegimenStatus.values.asNameMap()[value]) {
        RegimenStatus.paused => t.schedulePaused,
        RegimenStatus.ended => t.scheduleEnded,
        _ => null,
      },
    'injectionType' => InjectionType.values.asNameMap()[value]?.localizedName,
    'color' => ScheduleColor.values.asNameMap()[value]?.localizedName,
    'volume' => '$value'.toFraction.localizedVolume,
    'scheduling' =>
      SchedulingStrategyMapper.fromMap(jsonDecode('$value')).localizedFrequency,
    'mixedOn' => format.format(DateTime.parse('$value').toLocal()),
    'time' when row.containsKey('vialId') => _formatLocalTime('$value', format),
    'date' ||
    'startDate' ||
    'endDate' ||
    'openedOn' ||
    'expiresOn' ||
    'discardOn' =>
      Date.fromString('$value').format(format),
    'name' ||
    'draw' ||
    'reason' ||
    'symptoms' ||
    'brand' ||
    'lot' ||
    'pharmacy' ||
    'note' ||
    'notes' =>
      '$value',
    'time' => _clockTime('$value', format),
    _ => null,
  };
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

/// @agent claude-opus-5-6
String _clockTime(String stored, DateFormat format) {
  final time = const TimeOfDayMapper().decode(stored);
  return DateFormat.Hm(format.locale)
      .format(DateTime(2000, 1, 1, time.hour, time.minute));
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

final _nikkiLabels = <String, String Function()>{
  'name': () => t.name,
  'mealTiming': () => t.mealTiming,
  'injectionType': () => t.injectionType,
  'color': () => t.color,
  'endDate': () => t.endDate,
  'reminderOnly': () => t.reminderOnly,
  'draw': () => t.draw,
  'siteGroup': () => t.siteGroups,
  'date': () => t.date,
  'dateTime': () => t.date,
  'time': () => t.date,
  'addedOn': () => t.date,
  'status': () => t.scheduling,
  'startDate': () => t.startDate,
  'dose': () => t.amount,
  'scheduling': () => t.scheduling,
  'scheduleId': () => t.scheduling,
  'reason': () => t.reason,
  'symptoms': () => t.symptoms,
  'state': () => t.doseHistory,
  'extraDoseCounts': () => t.extraDoseCounts,
  'syringe': () => t.syringeSize,
  'intakeId': () => t.nav_intakes,
  'supplyItemId': () => t.vial,
  'vialId': () => t.vial,
  'amount': () => t.amount,
  'change': () => t.amount,
  'strength': () => t.concentration,
  'startStrength': () => t.concentration,
  'keepsStrengths': () => t.concentration,
  'measure': () => t.units,
  'unit': () => t.units,
  'displayUnit': () => t.units,
  'rateUnit': () => t.units,
  'stage': () => t.openPart,
  'molecule': () => t.molecule,
  'moleculeName': () => t.molecule,
  'normalizedName': () => t.name,
  'synonyms': () => t.compoundSynonyms,
  'halfLifeHours': () => t.halfLife,
  'halfLivesOfEsters': () => t.halfLife,
  'administrationRoute': () => t.adminRoute,
  'ester': () => t.ester,
  'parts': () => t.blendParts,
  'mixedOn': () => t.mixedOn,
  'openedOn': () => t.openedOn,
  'expiresOn': () => t.expiresOn,
  'discardOn': () => t.discardOn,
  'brand': () => t.brand,
  'producer': () => t.brand,
  'lot': () => t.lotNumber,
  'pharmacy': () => t.pharmacy,
  'batchId': () => t.batch,
  'bottleId': () => t.mixingLiquid,
  'pen': () => t.penKind,
  'sprayVolume': () => t.sprayVolume,
  'volume': () => t.mixingLiquid,
  'note': () => t.notes,
  'notes': () => t.notes,
  'nutrients': () => t.nutrients,
  'value': () => t.labValue,
  'marker': () => t.name,
  'type': () => t.supplyType,
  'key': () => t.name,
  'source': () => t.bodyColumnSource,
  'bloodTestId': () => t.bloodTestsTitle,
};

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
