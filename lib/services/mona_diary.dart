import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/owners.dart';
import 'package:sqflite/sqlite_api.dart';

const monaVersion = '1.28.0';

typedef _Row = Map<String, Object?>;

/// @agent claude-opus-5-6
enum Unreadable {
  scheduleRhythm,
  scheduleRoute,
  scheduleAmount,
  doseRoute,
  doseIntravenous,
  doseAmount,
  doseWaste,
  supplyRoute,
  supplyMeasure,
  supplyAmount,
}

/// @agent claude-opus-5-6
enum NikkisPart {
  scheduleChanges,
  scheduleNotes,
  scheduleColors,
  scheduleDetails,
  skippedDoses,
  doseDetails,
  furtherVials,
  siteGroups,
  vials,
  pens,
  sprays,
  packs,
  powders,
  liquids,
  batches,
  stockCorrections,
  supplyNotes,
  labValues,
  symptoms,
  symptomChecks,
  photos,
  files,
  bodyValues,
  meals,
  compounds,
  halfLives,
}

/// @agent claude-opus-5-6
extension on AdministrationRoute {
  bool get isMonas => switch (this) {
        AdministrationRoute.injection ||
        AdministrationRoute.oral ||
        AdministrationRoute.sublingual ||
        AdministrationRoute.patch ||
        AdministrationRoute.gel ||
        AdministrationRoute.implant ||
        AdministrationRoute.suppository ||
        AdministrationRoute.transdermalSpray ||
        AdministrationRoute.transdermalDrops =>
          true,
        AdministrationRoute.intranasal || AdministrationRoute.other => false,
      };
}

/// @agent claude-opus-5-6
extension on InjectionType {
  bool get isMonas => switch (this) {
        InjectionType.intramuscular || InjectionType.subcutaneous => true,
        InjectionType.intravenous => false,
      };
}

/// @agent claude-opus-5-6
extension on SchedulingStrategy {
  bool get isMonas => switch (this) {
        IntervalDaysSchedule() ||
        DynamicIntervalSchedule() ||
        DailySchedule() ||
        WeeklySchedule() ||
        MonthlySchedule() ||
        AsNeededSchedule() =>
          true,
        DatedSchedule() => false,
      };
}

/// @agent claude-opus-5-6
class MonaDiary {
  final Map<String, List<Map<String, Object?>>> tables;
  final Map<Unreadable, List<Map<String, Object?>>> unreadable;
  final Map<NikkisPart, int> staying;
  final List<String> endlessInMona;
  final int dosesWithoutSchedule;
  final int dosesWithoutSupply;

  const MonaDiary._({
    required this.tables,
    required this.unreadable,
    required this.staying,
    required this.endlessInMona,
    required this.dosesWithoutSchedule,
    required this.dosesWithoutSupply,
  });

  bool get isEmpty => tables.values.every((rows) => rows.isEmpty);

  static Future<MonaDiary> of(Database db, {required int person}) =>
      db.transaction((txn) => _read(txn, person));

  static Future<MonaDiary> _read(Transaction txn, int person) async {
    Future<List<_Row>> owned(String table) =>
        txn.query(table, where: visibleRows(table, person: person));
    final schedules = await owned('medication_schedules');
    final doses = await owned('medication_intakes');
    final supplies = await owned('supply_items');
    final bloodTests = await owned('blood_tests');
    final vials = await owned('nikki_vials');
    final liquids = await owned('nikki_mixing_liquids');
    final batches = await owned('nikki_batches');

    Set<Object?> idsOf(List<_Row> rows) => {for (final row in rows) row['id']};
    final scheduleIds = idsOf(schedules);
    final doseIds = idsOf(doses);
    final supplyIds = idsOf(supplies);
    Future<List<_Row>> linked(
      String table,
      String column,
      Set<Object?> ids, {
      String? orderBy,
    }) async =>
        [
          for (final row in await txn.query(table, orderBy: orderBy))
            if (ids.contains(row[column])) row,
        ];
    final states = [
      for (final row
          in await linked('nikki_schedule_states', 'id', scheduleIds))
        ScheduleState.fromMap(row),
    ];
    final changes = [
      for (final row in await linked(
          'nikki_schedule_changes', 'scheduleId', scheduleIds,
          orderBy: 'dateTime'))
        ScheduleChange.fromMap(row),
    ];
    final parts = [
      for (final row
          in await linked('nikki_intake_supplies', 'intakeId', doseIds))
        IntakeSupply.fromMap(row),
    ];

    final vialOf = {
      for (final row in vials)
        if (row['supplyItemId'] case final int id) id: Vial.fromMap(row),
    };
    final measureOf = {
      for (final row in supplies)
        if (SupplyItemMapper.fromMap(row) case final MedicationSupplyItem item)
          item.id: item.measureOf(vialOf[item.id]?.pen),
    };
    final wasteIn = {
      for (final part in parts)
        if (part.isMain) part.intakeId: part.measure,
    };
    final reminderOnly = {
      for (final state in states)
        if (state.reminderOnly) state.scheduleId,
    };

    final unreadable = <Unreadable, List<_Row>>{};
    List<_Row> readable(
      List<_Row> rows,
      Unreadable? Function(_Row row) whyNot,
    ) {
      final read = <_Row>[];
      for (final row in rows) {
        final reason = whyNot(row);
        (reason == null ? read : unreadable[reason] ??= []).add(row);
      }
      return read;
    }

    final monaSchedules = readable(schedules, (row) {
      final schedule = MedicationScheduleMapper.fromMap(row);
      if (!schedule.administrationRoute.isMonas) {
        return Unreadable.scheduleRoute;
      }
      if (!schedule.scheduling.isMonas) return Unreadable.scheduleRhythm;
      return schedule.dose <= Decimal.zero || reminderOnly.contains(schedule.id)
          ? Unreadable.scheduleAmount
          : null;
    });
    final monaSupplies = readable(supplies, (row) {
      final item = SupplyItemMapper.fromMap(row);
      if (item is! MedicationSupplyItem) return null;
      if (!item.administrationRoute.isMonas) return Unreadable.supplyRoute;
      if (measureOf[item.id] != item.measureOf(null)) {
        return Unreadable.supplyMeasure;
      }
      return item.isValid() ? null : Unreadable.supplyAmount;
    });
    final monaDoses = readable(doses, (row) {
      final dose = MedicationIntakeMapper.fromMap(row);
      if (!dose.administrationRoute.isMonas) return Unreadable.doseRoute;
      if (!(dose.injectionType?.isMonas ?? true)) {
        return Unreadable.doseIntravenous;
      }
      if (dose.takenDose <= Decimal.zero) return Unreadable.doseAmount;
      final measure = wasteIn[dose.id] ??
          measureOf[dose.medicationSupplyItemId] ??
          Measure.milliliters;
      return dose.administrationRoute == AdministrationRoute.injection &&
              (dose.wastedAmount ?? Decimal.zero) > Decimal.zero &&
              measure != Measure.milliliters
          ? Unreadable.doseWaste
          : null;
    });

    final readableSchedules = idsOf(monaSchedules);
    final readableSupplies = idsOf(monaSupplies);
    var dosesWithoutSchedule = 0;
    var dosesWithoutSupply = 0;
    final linkedDoses = <_Row>[];
    for (final row in monaDoses) {
      final schedule = row['scheduleId'];
      final supply = row['medicationSupplyItemId'];
      final losesSchedule =
          schedule != null && !readableSchedules.contains(schedule);
      final losesSupply = supply != null && !readableSupplies.contains(supply);
      if (losesSchedule) dosesWithoutSchedule++;
      if (losesSupply) dosesWithoutSupply++;
      linkedDoses.add({
        ...row,
        if (losesSchedule) 'scheduleId': null,
        if (losesSupply) 'medicationSupplyItemId': null,
      });
    }

    final status = {
      for (final change in changes) change.scheduleId: change.status,
    };
    final withEnd = {
      for (final state in states)
        if (state.endDate != null) state.scheduleId,
    };
    final ofPens = {
      for (final MapEntry(key: id, value: vial) in vialOf.entries)
        if (vial.pen != null) id,
    };
    int countedIn(Set<Measure> measures) => vialOf.keys
        .where((id) => !ofPens.contains(id) && measures.contains(measureOf[id]))
        .length;
    bool hasNote(_Row row) => (row['note'] as String?)?.isNotEmpty ?? false;
    final compounds = await txn.query('nikki_compounds');
    final bloodTestIds = idsOf(bloodTests);
    final holders = {
      'supplyItemId': supplyIds,
      'vialId': idsOf(vials),
      'bottleId': idsOf(liquids),
      'batchId': idsOf(batches),
      'bloodTestId': bloodTestIds,
    };
    final files = [
      for (final row in await txn.query('nikki_files'))
        if (holders.entries.any((it) => it.value.contains(row[it.key]))) row,
    ];

    final staying = {
      NikkisPart.scheduleChanges: changes.length,
      NikkisPart.scheduleNotes:
          states.where((it) => it.note?.isNotEmpty ?? false).length,
      NikkisPart.scheduleColors: states.where((it) => it.color != null).length,
      NikkisPart.scheduleDetails: states
          .where((it) =>
              it.mealTiming != null ||
              it.endDate != null ||
              it.draw != null ||
              it.siteGroup != null ||
              it.injectionType != null)
          .length,
      NikkisPart.skippedDoses:
          (await linked('nikki_skipped_doses', 'scheduleId', scheduleIds))
              .length,
      NikkisPart.doseDetails:
          (await linked('nikki_intake_details', 'id', doseIds)).length,
      NikkisPart.furtherVials: {
        for (final part in parts)
          if (!part.isMain) part.intakeId,
      }.length,
      NikkisPart.siteGroups: (await owned('nikki_site_groups')).length,
      NikkisPart.vials: countedIn({Measure.milliliters}),
      NikkisPart.pens: ofPens.length,
      NikkisPart.sprays: countedIn({Measure.sprays}),
      NikkisPart.packs: countedIn({Measure.pieces}),
      NikkisPart.powders:
          vials.where((row) => row['supplyItemId'] == null).length,
      NikkisPart.liquids: liquids.length,
      NikkisPart.batches: batches.length,
      NikkisPart.stockCorrections:
          (await linked('nikki_supply_adjustments', 'supplyItemId', supplyIds))
              .length,
      NikkisPart.supplyNotes:
          [...vials, ...liquids, ...batches].where(hasNote).length,
      NikkisPart.labValues:
          (await linked('nikki_lab_results', 'bloodTestId', bloodTestIds))
              .length,
      NikkisPart.symptoms: (await owned('nikki_symptoms')).length,
      NikkisPart.symptomChecks: (await owned('nikki_symptom_checks')).length,
      NikkisPart.photos: (await owned('nikki_photos')).length,
      NikkisPart.files: files.length,
      NikkisPart.bodyValues: (await owned('nikki_measurements')).length,
      NikkisPart.meals: (await owned('nikki_meals')).length,
      NikkisPart.compounds: compounds.length,
      NikkisPart.halfLives: compounds
          .where((row) =>
              row['halfLifeHours'] != null || row['halfLivesOfEsters'] != null)
          .length,
    };

    return MonaDiary._(
      tables: {
        'medication_intakes': linkedDoses,
        'medication_schedules': monaSchedules,
        'supply_items': monaSupplies,
        'blood_tests': bloodTests,
      },
      unreadable: unreadable,
      staying: {
        for (final MapEntry(key: part, value: count) in staying.entries)
          if (count > 0) part: count,
      },
      endlessInMona: [
        for (final row in monaSchedules)
          if ((status[row['id']] ?? RegimenStatus.active) !=
                  RegimenStatus.active ||
              withEnd.contains(row['id']))
            row['name'] as String,
      ],
      dosesWithoutSchedule: dosesWithoutSchedule,
      dosesWithoutSupply: dosesWithoutSupply,
    );
  }

  String json(DateTime now) => const JsonEncoder.withIndent('  ').convert({
        'metadata': {
          'app_version': monaVersion,
          'database_version': currentDatabaseVersion,
          'export_date': now.toIso8601String(),
        },
        'data': tables,
      });
}
