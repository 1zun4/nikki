// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Alice Lorido "yakissa" <alice@lori.do>
// SPDX-FileContributor: Thomas "Seremptos"
// SPDX-FileContributor: Lesley Caramella "vani11agirl"
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dead_space.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/site_group.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/util/ids.dart';
import 'package:sqflite/sqlite_api.dart';
import '../data/model/medication_intake.dart';
import '../data/providers/medication_intake_provider.dart';

final Decimal microlitersToMilliliters = Decimal.parse('0.001');

/// @agent gemini-4-neon
sealed class QuickTakeResult {
  const QuickTakeResult();
}

/// @agent gemini-4-neon
class QuickTakeLogged extends QuickTakeResult {
  final MedicationIntake intake;

  const QuickTakeLogged(this.intake);
}

/// @agent gemini-4-neon
class QuickTakeNeedsForm extends QuickTakeResult {
  const QuickTakeNeedsForm();
}

/// @agent gemini-4-neon
class QuickTakeAlreadyLogged extends QuickTakeResult {
  const QuickTakeAlreadyLogged();
}

/// @agent gemini-4-neon
class QuickTakeAmbiguous extends QuickTakeResult {
  final MedicationIntake existingIntake;

  const QuickTakeAmbiguous(this.existingIntake);
}

/// @agent claude-opus-5-6
class MedicationIntakeManager {
  static final Set<String> _inFlightSlots = {};
  static final Expando<Future<void>> _lastChange = Expando();

  final MedicationIntakeProvider _medicationIntakeProvider;
  final SupplyItemProvider _supplyItemProvider;
  final PreferencesService _preferencesService;
  final Regimen Function(MedicationSchedule schedule) _regimenOf;

  MedicationIntakeManager(this._medicationIntakeProvider,
      this._supplyItemProvider, this._preferencesService,
      [this._regimenOf = Regimen.new]);

  Future<MedicationIntake> takeMedication({
    required Decimal takenDose,
    Date? scheduledDate,
    TimeOfDay? scheduledTime,
    required DateTime takenDateTime,
    MedicationSupplyItem? medicationItem,
    List<ConsumableSupplyItem> consumableItems = const [],
    required MedicationSchedule schedule,
    DeadSpace? deadSpace,
    String? notes,
    Decimal? wastedAmount, // in mL
    List<Placement> placements = const [],
    InjectionType? injectionType,
    Map<int, Decimal> otherVials = const {},
  }) async {
    if (!takenDateTime.isUtc) {
      throw ArgumentError('takenDateTime must be in UTC');
    }
    final openedOn = takenDateTime.toLocal().toDate;
    final timezone = await FlutterTimezone.getLocalTimezone();
    final tzName = timezone.identifier;

    final intake = MedicationIntake(
      id: randomId(),
      takenDose: takenDose,
      scheduledDate: scheduledDate,
      scheduledTime: scheduledTime,
      takenDateTime: takenDateTime,
      takenTimeZone: tzName,
      scheduleId: schedule.id,
      molecule: schedule.molecule,
      administrationRoute: schedule.administrationRoute,
      ester: schedule.ester,
      medicationSupplyItemId: medicationItem?.id,
      consumableSupplyItemIds: consumableItems.map((item) => item.id).toList(),
      notes: notes,
      wastedAmount: wastedAmount,
      deadSpace: deadSpace,
      placements: placements,
      dosingBasis: schedule.dosingBasis,
      injectionType: injectionType,
    );
    await _change((txn) async {
      final parts = _partsFrom(intake.id, otherVials);
      _checkAmounts(takenDose, medicationItem, otherVials);
      await _checkVials(txn, medicationItem, otherVials.keys);
      final touched = {
        ...parts.map((part) => part.supplyItemId!),
        if (medicationItem != null) medicationItem.id,
        ...intake.consumableSupplyItemIds,
      };
      await recordUnexplainedStock(txn, touched);
      await openVials(txn, touched, on: openedOn);
      await _medicationIntakeProvider.repository.insert(intake, txn: txn);
      await _writeParts(txn, intake, parts);
      await settleStock(txn, touched);
      await shareCommonSupplies(txn);
    });
    return intake;
  }

  Future<void> _change(Future<void> Function(Transaction txn) change) async {
    final db = await _medicationIntakeProvider.repository.database;
    await db.transaction(change);
    await _medicationIntakeProvider.fetchIntakes();
    await _supplyItemProvider.fetchItems();
  }

  void _checkAmounts(
    Decimal takenDose,
    MedicationSupplyItem? medicationItem,
    Map<int, Decimal> otherVials,
  ) {
    if (otherVials.isEmpty) return;
    if (medicationItem == null ||
        otherVials.containsKey(medicationItem.id) ||
        otherVials.values.any((amount) => amount <= Decimal.zero) ||
        otherVials.values.reduce((a, b) => a + b) > takenDose) {
      throw ArgumentError.value(otherVials, 'otherVials');
    }
  }

  Future<void> _checkVials(
    Transaction txn,
    MedicationSupplyItem? medicationItem,
    Iterable<int> otherVials,
  ) async {
    if (medicationItem == null) return;
    final ids = {medicationItem.id, ...otherVials};
    final items = {
      for (final item in await readSupplies(txn, ids)) item.id: item,
    };
    final first = items[medicationItem.id];
    for (final id in ids) {
      final item = items[id];
      if (first is! MedicationSupplyItem ||
          item is! MedicationSupplyItem ||
          item.molecule != first.molecule ||
          item.administrationRoute != first.administrationRoute ||
          item.ester != first.ester ||
          item.dosingBasis != first.dosingBasis) {
        throw ArgumentError.value(id, 'otherVials');
      }
    }
  }

  List<IntakeSupply> _partsFrom(int intakeId, Map<int, Decimal> vials) => [
        for (final MapEntry(key: id, value: amount) in vials.entries)
          IntakeSupply(
            id: idFor('nikki_intake_supplies', '$intakeId/$id'),
            intakeId: intakeId,
            supplyItemId: id,
            amount: amount,
          ),
      ];

  Future<List<IntakeSupply>> _readParts(Transaction txn, int intakeId) async =>
      [
        for (final row in await txn.query(
          'nikki_intake_supplies',
          where: 'intakeId = ?',
          whereArgs: [intakeId],
        ))
          IntakeSupply.fromMap(row),
      ];

  Future<void> _writeParts(
    Transaction txn,
    MedicationIntake intake,
    List<IntakeSupply> others, {
    Map<int, Decimal?> strengths = const {},
    IntakeSupply? deletedMain,
  }) async {
    final fromMain =
        others.fold(intake.takenDose, (left, part) => left - part.amount);
    if (fromMain < Decimal.zero) {
      throw ArgumentError.value(intake.takenDose, 'takenDose');
    }
    final supplyId = intake.medicationSupplyItemId;
    final batch = txn.batch()
      ..delete('nikki_intake_supplies',
          where: 'intakeId = ?', whereArgs: [intake.id]);
    for (final part in [
      if (supplyId != null || deletedMain != null)
        IntakeSupply(
          id: intake.id,
          intakeId: intake.id,
          supplyItemId: supplyId,
          amount: fromMain,
          strength:
              supplyId == null ? deletedMain!.strength : strengths[supplyId],
          measure: deletedMain?.measure ?? Measure.milliliters,
        ),
      for (final part in others)
        IntakeSupply(
          id: part.id,
          intakeId: part.intakeId,
          supplyItemId: part.supplyItemId,
          amount: part.amount,
          strength: part.supplyItemId == null
              ? part.strength
              : strengths[part.supplyItemId],
          measure: part.measure,
        ),
    ]) {
      batch.insert('nikki_intake_supplies', part.toMap());
    }
    await batch.commit(noResult: true);
  }

  static bool routeAllowsQuickTake(AdministrationRoute route) =>
      !route.usesPlacements && route != AdministrationRoute.injection;

  bool canQuickTake(MedicationSchedule schedule, {Decimal? dose}) {
    if (dose == Decimal.zero) return true;
    if (!routeAllowsQuickTake(schedule.administrationRoute)) return false;
    final options = _supplyItemProvider.getItemsForMedication(
      schedule.molecule,
      schedule.administrationRoute,
      schedule.ester,
    );
    if (options.isNotEmpty && options.every(_supplyItemProvider.isSetAside)) {
      return false;
    }
    options.removeWhere(_supplyItemProvider.isSetAside);
    if (options.length > 1) {
      final lastIntake =
          _medicationIntakeProvider.getLastTakenIntakeForSchedule(schedule.id);
      final lastSupplyId = lastIntake?.medicationSupplyItemId;
      final lastUsedMatches = lastSupplyId != null &&
          options.any((item) => item.id == lastSupplyId);
      final usedCount = options.where((item) => item.isUsed).length;
      if (!lastUsedMatches && usedCount != 1) return false;
    }
    final suggested = suggestMedicationItem(schedule: schedule);
    if (suggested != null && !suggested.canUseDose(dose ?? schedule.dose)) {
      return false;
    }
    if (drawOf(schedule, dose ?? schedule.dose)
            ?.doesNotFit
            .contains(VialProblem.notWhole) ??
        false) {
      return false;
    }
    final consumables = suggestConsumableItems(schedule: schedule);
    for (final group in consumables.groupListsBy((g) => g.id).values) {
      if (group.first.amount < group.length) return false;
    }
    return true;
  }

  bool isSlotLogged(
    MedicationSchedule schedule,
    Date? scheduledDate,
    TimeOfDay? scheduledTime,
  ) {
    if (scheduledDate == null || schedule.scheduling is AsNeededSchedule) {
      return false;
    }
    return DoseHistory(
      _regimenOf(schedule),
      _medicationIntakeProvider.getTakenIntakesDescForSchedule(schedule.id),
    ).isLogged(scheduledDate, scheduledTime);
  }

  MedicationIntake? existingUnslottedIntakeOn(
    MedicationSchedule schedule,
    Date? scheduledDate,
  ) {
    if (scheduledDate == null || !schedule.scheduling.hasSlots) {
      return null;
    }
    return _medicationIntakeProvider
        .getIntakesForScheduleTakenOn(schedule.id, scheduledDate)
        .firstWhereOrNull(
          (intake) =>
              intake.scheduledDate == null &&
              intake.scheduledTime == null &&
              !_regimenOf(schedule).extraDoses.containsKey(intake.id),
        );
  }

  Future<QuickTakeResult> quickTake({
    required MedicationSchedule schedule,
    Decimal? dose,
    Date? scheduledDate,
    TimeOfDay? scheduledTime,
    DateTime? takenDateTime,
  }) async {
    final key =
        '${schedule.id}/${scheduledDate ?? ''}/${scheduledTime?.hour ?? ''}:${scheduledTime?.minute ?? ''}';
    if (!_inFlightSlots.add(key)) return const QuickTakeAlreadyLogged();
    try {
      return await _afterLastChange(
        () => _quickTake(
          schedule,
          dose,
          scheduledDate,
          scheduledTime,
          (takenDateTime ?? clock.now()).toUtc(),
        ),
      );
    } finally {
      _inFlightSlots.remove(key);
    }
  }

  Future<void> addPastDoses(Regimen regimen, {required Date before}) async {
    final timezone = await FlutterTimezone.getLocalTimezone();
    final schedule = regimen.schedule;
    await _medicationIntakeProvider.addAll([
      for (final (date, due)
          in regimen.dosesBetween(schedule.startDate, before))
        MedicationIntake(
          id: randomId(),
          takenDose: due.dose,
          scheduledDate: date,
          scheduledTime: due.time,
          takenDateTime: (due.time == null
                  ? date.toDateTime()
                  : date.toDateTimeAt(due.time!))
              .toUtc(),
          takenTimeZone: timezone.identifier,
          scheduleId: schedule.id,
          molecule: schedule.molecule,
          administrationRoute: schedule.administrationRoute,
          ester: schedule.ester,
          injectionType: regimen.state.injectionType,
          dosingBasis: schedule.dosingBasis,
        ),
    ]);
  }

  Future<T> _afterLastChange<T>(Future<T> Function() change) {
    final last = _lastChange[_supplyItemProvider] ?? Future.value();
    final result = last.then((_) => change());
    _lastChange[_supplyItemProvider] = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<QuickTakeResult> _quickTake(
    MedicationSchedule schedule,
    Decimal? dose,
    Date? scheduledDate,
    TimeOfDay? scheduledTime,
    DateTime takenDateTime,
  ) async {
    if (isSlotLogged(schedule, scheduledDate, scheduledTime)) {
      return const QuickTakeAlreadyLogged();
    }
    final unslotted = existingUnslottedIntakeOn(schedule, scheduledDate);
    if (unslotted != null) return QuickTakeAmbiguous(unslotted);
    if (!canQuickTake(schedule, dose: dose)) return const QuickTakeNeedsForm();

    final takenDose = dose ?? schedule.dose;
    final isMeasured = takenDose > Decimal.zero;
    final placement = isMeasured && schedule.administrationRoute.usesPlacements
        ? suggestNextPlacement(
            scheduleId: schedule.id,
            group: _regimenOf(schedule).siteGroup,
          )
        : null;
    return QuickTakeLogged(await takeMedication(
      takenDose: takenDose,
      scheduledDate: scheduledDate,
      scheduledTime: scheduledTime,
      takenDateTime: takenDateTime,
      medicationItem:
          isMeasured ? suggestMedicationItem(schedule: schedule) : null,
      consumableItems:
          isMeasured ? suggestConsumableItems(schedule: schedule) : const [],
      schedule: schedule,
      placements: placement == null ? const [] : [placement],
      injectionType: _regimenOf(schedule).state.injectionType ??
          suggestInjectionType(scheduleId: schedule.id),
      deadSpace: suggestDeadSpace(scheduleId: schedule.id),
    ));
  }

  Future<bool> undoQuickTake(MedicationIntake logged) =>
      _afterLastChange(() => _undoQuickTake(logged));

  Future<bool> _undoQuickTake(MedicationIntake logged) async {
    var isUndone = false;
    await _change((txn) async {
      final rows = await txn.query(
        'medication_intakes',
        where: 'id = ?',
        whereArgs: [logged.id],
      );
      if (rows.isEmpty) return;
      final live =
          MedicationIntakeMapper.fromMap(Map<String, dynamic>.from(rows.first));
      if (!_matchesLogged(live, logged)) return;
      await _deleteAndSettle(txn, live);
      isUndone = true;
    });
    return isUndone;
  }

  Future<void> _deleteAndSettle(
    Transaction txn,
    MedicationIntake intake,
  ) async {
    final touched = {
      if (intake.medicationSupplyItemId case final id?) id,
      for (final part in await _readParts(txn, intake.id))
        if (part.supplyItemId case final id?) id,
      ...intake.consumableSupplyItemIds,
    };
    await recordUnexplainedStock(txn, touched);
    await _medicationIntakeProvider.repository.delete(intake.id, txn: txn);
    await settleStock(txn, touched);
  }

  bool _matchesLogged(MedicationIntake live, MedicationIntake logged) =>
      live.takenDose == logged.takenDose &&
      live.takenDateTime == logged.takenDateTime &&
      live.scheduledDate == logged.scheduledDate &&
      live.scheduledTime == logged.scheduledTime &&
      live.medicationSupplyItemId == logged.medicationSupplyItemId &&
      const ListEquality<int>().equals(
        live.consumableSupplyItemIds,
        logged.consumableSupplyItemIds,
      ) &&
      live.wastedAmount == logged.wastedAmount &&
      live.deadSpace == logged.deadSpace &&
      live.notes == logged.notes;

  Future<void> deleteIntake(MedicationIntake intake) =>
      _change((txn) => _deleteAndSettle(txn, intake));

  Future<void> editIntake(
    MedicationIntake intake, {
    required Decimal takenDose,
    Decimal? wastedAmount,
    DeadSpace? deadSpace,
    required DateTime takenDateTime,
    required String takenTimeZone,
    MedicationSupplyItem? medicationItem,
    List<ConsumableSupplyItem> consumableItems = const [],
    String? notes,
    List<Placement> placements = const [],
    InjectionType? injectionType,
    Map<int, Decimal>? otherVials,
  }) async {
    if (!takenDateTime.isUtc) {
      throw ArgumentError('takenDateTime must be in UTC');
    }

    final openedOn = takenDateTime.toLocal().toDate;
    final edited = intake.copyWith(
      takenDateTime: takenDateTime,
      takenTimeZone: takenTimeZone,
      takenDose: takenDose,
      wastedAmount: wastedAmount,
      deadSpace: deadSpace,
      medicationSupplyItemId: medicationItem?.id,
      consumableSupplyItemIds: consumableItems.map((item) => item.id).toList(),
      notes: notes,
      placements: placements,
      injectionType: injectionType,
    );
    await _change((txn) async {
      final parts = await _readParts(txn, intake.id);
      final others = otherVials == null
          ? [
              for (final part in parts)
                if (!part.isMain &&
                    (part.supplyItemId == null ||
                        part.supplyItemId != medicationItem?.id))
                  part,
            ]
          : _partsFrom(intake.id, otherVials);
      _checkAmounts(takenDose, medicationItem, otherVials ?? const {});
      await _checkVials(txn, medicationItem, [
        if (otherVials != null ||
            medicationItem?.id != intake.medicationSupplyItemId)
          for (final part in others)
            if (part.supplyItemId case final id?) id,
      ]);
      final before = {
        if (intake.medicationSupplyItemId case final id?) id,
        for (final part in parts)
          if (part.supplyItemId case final id?) id,
        ...intake.consumableSupplyItemIds,
      };
      final after = {
        if (medicationItem != null) medicationItem.id,
        for (final part in others)
          if (part.supplyItemId case final id?) id,
        ...edited.consumableSupplyItemIds,
      };
      final strengths = await _keptStrengths(txn, intake, takenDateTime, parts);
      await recordUnexplainedStock(txn, {...before, ...after});
      await openVials(txn, after.difference(before), on: openedOn);
      await _medicationIntakeProvider.repository
          .update(edited, edited.id, txn: txn);
      await _writeParts(
        txn,
        edited,
        others,
        strengths: strengths,
        deletedMain: otherVials == null
            ? parts.firstWhereOrNull(
                (part) => part.isMain && part.supplyItemId == null)
            : null,
      );
      await settleStock(txn, {...before, ...after});
      await shareCommonSupplies(txn);
    });
  }

  Future<Map<int, Decimal?>> _keptStrengths(
    Transaction txn,
    MedicationIntake intake,
    DateTime takenDateTime,
    List<IntakeSupply> parts,
  ) async {
    final before = intake.takenDateTime;
    final strengths = {
      for (final part in parts)
        if (part.supplyItemId case final id?) id: part.strength,
    };
    if (strengths.isEmpty || before == null) return const {};
    if (before.isAtSameMomentAs(takenDateTime)) return strengths;
    final histories = await readVialHistories(txn, {...strengths.keys});
    return {
      for (final MapEntry(key: id, value: strength) in strengths.entries)
        if (histories[id] case final history?
            when history.at(before).strength ==
                history.at(takenDateTime).strength)
          id: strength,
    };
  }

  /// @agent claude-opus-5-6
  List<Placement> getOrderedPlacements({
    required int scheduleId,
    SiteGroup? group,
  }) {
    final allPlacements = _preferencesService.placementsList;
    final placementsList = switch (group?.sitesIn(allPlacements)) {
      final sites? when sites.isNotEmpty => sites,
      _ => allPlacements,
    };
    final perSchedule =
        group == null && _preferencesService.placementSuggestionPerSchedule;

    final history = perSchedule
        ? _medicationIntakeProvider.getTakenIntakesDescForSchedule(scheduleId)
        : _medicationIntakeProvider.takenIntakesSortedDesc;

    final lastIntakes = history.lastByPlacement;
    DateTime lastUsed(Placement placement) =>
        lastIntakes[placement]?.takenDateTime ??
        DateTime.fromMillisecondsSinceEpoch(0);

    final ordered = [...placementsList];
    ordered.sort((a, b) {
      final byLastUsed = lastUsed(a).compareTo(lastUsed(b));
      if (byLastUsed != 0) return byLastUsed;
      return placementsList.indexOf(a).compareTo(placementsList.indexOf(b));
    });
    return ordered;
  }

  /// @agent claude-opus-5-6
  Placement? suggestNextPlacement({
    required int scheduleId,
    SiteGroup? group,
  }) =>
      getOrderedPlacements(scheduleId: scheduleId, group: group).firstOrNull;

  InjectionType? suggestInjectionType({required int scheduleId}) {
    final lastIntake =
        _medicationIntakeProvider.getLastTakenIntakeForSchedule(scheduleId);

    if (lastIntake == null ||
        lastIntake.administrationRoute != AdministrationRoute.injection) {
      return null;
    }

    return lastIntake.injectionType;
  }

  DeadSpace? suggestDeadSpace({required int scheduleId}) {
    final lastIntake =
        _medicationIntakeProvider.getLastTakenIntakeForSchedule(scheduleId);

    if (lastIntake == null ||
        lastIntake.administrationRoute != AdministrationRoute.injection) {
      return null;
    }

    return lastIntake.deadSpace;
  }

  static DeadSpacePreset? deadSpacePresetFromConsumables(
      List<ConsumableSupplyItem> consumables) {
    final needleTypes = [
      null,
      for (final needle in consumables.whereType<Needle>()) needle.needleType,
    ];
    final presets = consumables
        .whereType<Syringe>()
        .expand((syringe) => needleTypes.map((needleType) =>
            DeadSpacePreset.of(syringe.syringeType, needleType)))
        .nonNulls;
    return minBy(presets, (preset) => preset.value);
  }

  static DeadSpace? updatedDeadSpaceWithConsumables(
      DeadSpace? current, List<ConsumableSupplyItem> consumables) {
    if (current is CustomDeadSpace) return current;
    final match = deadSpacePresetFromConsumables(consumables);
    return match == null ? current : PresetDeadSpace(match);
  }

  MedicationSupplyItem? suggestMedicationItem({
    required MedicationSchedule schedule,
  }) {
    final lastIntake =
        _medicationIntakeProvider.getLastTakenIntakeForSchedule(schedule.id);
    final previous =
        _supplyItemProvider.getItemById(lastIntake?.medicationSupplyItemId);

    if (previous is MedicationSupplyItem &&
        previous.molecule == schedule.molecule &&
        previous.administrationRoute == schedule.administrationRoute &&
        previous.ester == schedule.ester &&
        !_supplyItemProvider.isSetAside(previous)) {
      return previous;
    }

    return _supplyItemProvider.getMostUsedItemForMedication(
      schedule.molecule,
      schedule.administrationRoute,
      schedule.ester,
    );
  }

  Draw? drawOf(MedicationSchedule schedule, Decimal dose) {
    if (dose <= Decimal.zero) return null;
    final item = suggestMedicationItem(schedule: schedule);
    if (item == null ||
        !item.administrationRoute.usesContainers &&
            _supplyItemProvider.historyOf(item.id) == null) {
      return null;
    }
    final contents = _supplyItemProvider.contentsOf(item);
    return contents.countsOnly(item.molecule) ? null : contents.draw(dose);
  }

  Set<DueDose> comingDosesOf(MedicationSchedule schedule) {
    final regimen = _regimenOf(schedule);
    final today = Date.today();
    final doses = {
      for (final (_, due)
          in regimen.dosesBetween(today, today.add(const Duration(days: 365))))
        (time: null, dose: due.dose, draw: due.draw),
    };
    if (doses.isNotEmpty) return doses;
    final due = regimen.doseOn(today);
    return {(time: null, dose: due.dose, draw: due.draw)};
  }

  List<ConsumableSupplyItem> suggestConsumableItems({
    required MedicationSchedule schedule,
  }) {
    final lastIntake =
        _medicationIntakeProvider.getLastTakenIntakeForSchedule(schedule.id);
    if (lastIntake == null) return const [];
    return _consumableItemsByIds(lastIntake.consumableSupplyItemIds);
  }

  List<ConsumableSupplyItem> _consumableItemsByIds(List<int> ids) =>
      _supplyItemProvider
          .getItemsByIds(ids)
          .whereType<ConsumableSupplyItem>()
          .toList();
}
