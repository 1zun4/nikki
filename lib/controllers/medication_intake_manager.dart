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
import 'package:mona/controllers/supply_item_manager.dart';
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
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/util/ids.dart';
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
  }) async {
    if (!takenDateTime.isUtc) {
      throw ArgumentError('takenDateTime must be in UTC');
    }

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
    await _medicationIntakeProvider.add(intake);

    final itemManager = SupplyItemManager(_supplyItemProvider);

    for (final group in consumableItems.groupListsBy((g) => g.id).values) {
      await itemManager.use(group.first, quantity: group.length);
    }

    if (medicationItem != null) {
      var usedDose = takenDose;
      if (deadSpace != null && deadSpace.value > Decimal.zero) {
        usedDose +=
            medicationItem.getDose(deadSpace.value * microlitersToMilliliters);
      }
      if (wastedAmount != null && wastedAmount > Decimal.zero) {
        usedDose += medicationItem.getDose(wastedAmount);
      }
      await itemManager.useDose(medicationItem, usedDose);
    }

    return intake;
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
      injectionType: suggestInjectionType(scheduleId: schedule.id),
      deadSpace: suggestDeadSpace(scheduleId: schedule.id),
    ));
  }

  Future<bool> undoQuickTake(MedicationIntake logged) =>
      _afterLastChange(() => _undoQuickTake(logged));

  Future<bool> _undoQuickTake(MedicationIntake logged) async {
    final db = await _medicationIntakeProvider.repository.database;
    final rows = await db.query(
      'medication_intakes',
      where: 'id = ?',
      whereArgs: [logged.id],
    );
    if (rows.isEmpty) return false;
    final live =
        MedicationIntakeMapper.fromMap(Map<String, dynamic>.from(rows.first));
    if (!_matchesLogged(live, logged)) return false;

    final affectedSupplies = <int>{
      if (live.medicationSupplyItemId case final id?) id,
      ...live.consumableSupplyItemIds,
    };

    await recordUnexplainedStock(db);
    await _medicationIntakeProvider.deleteIntake(live);
    await settleStock(db, affectedSupplies);
    await _supplyItemProvider.fetchItems();
    return true;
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

  Future<void> deleteIntake(MedicationIntake intake) async {
    await _medicationIntakeProvider.deleteIntake(intake);

    final itemManager = SupplyItemManager(_supplyItemProvider);

    for (final group in _consumableItemsByIds(intake.consumableSupplyItemIds)
        .groupListsBy((g) => g.id)
        .values) {
      await itemManager.putBack(group.first, quantity: group.length);
    }

    final medicationItem = _supplyItemProvider
        .getItemById(intake.medicationSupplyItemId) as MedicationSupplyItem?;
    if (medicationItem != null) {
      final wastedDose =
          medicationItem.getDose(intake.wastedAmount ?? Decimal.zero);
      final deadSpaceDose = medicationItem.getDose(
          (intake.deadSpace?.value ?? Decimal.zero) * microlitersToMilliliters);
      await itemManager.useDose(
          medicationItem, -(intake.takenDose + wastedDose + deadSpaceDose));
    }
  }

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
  }) async {
    if (!takenDateTime.isUtc) {
      throw ArgumentError('takenDateTime must be in UTC');
    }

    final itemManager = SupplyItemManager(_supplyItemProvider);

    final previousCounts = _countById(intake.consumableSupplyItemIds);
    final newCounts = _countById(consumableItems.map((g) => g.id));

    final removedIds =
        previousCounts.keys.where((id) => !newCounts.containsKey(id)).toList();
    final itemById = {
      for (final consumable in consumableItems) consumable.id: consumable,
      for (final consumable in _consumableItemsByIds(removedIds))
        consumable.id: consumable,
    };

    for (final id in {...previousCounts.keys, ...newCounts.keys}) {
      final delta = (newCounts[id] ?? 0) - (previousCounts[id] ?? 0);
      final consumable = itemById[id];
      if (consumable == null || delta == 0) continue;
      if (delta > 0) {
        await itemManager.use(consumable, quantity: delta);
      } else {
        await itemManager.putBack(consumable, quantity: -delta);
      }
    }

    final previousMedication = _supplyItemProvider
        .getItemById(intake.medicationSupplyItemId) as MedicationSupplyItem?;
    final newMedication = medicationItem;

    final previousUsedDose = previousMedication == null
        ? Decimal.zero
        : intake.takenDose +
            previousMedication.getDose(intake.wastedAmount ?? Decimal.zero) +
            previousMedication.getDose(
                (intake.deadSpace?.value ?? Decimal.zero) *
                    microlitersToMilliliters);
    final newUsedDose = newMedication == null
        ? Decimal.zero
        : takenDose +
            newMedication.getDose(wastedAmount ?? Decimal.zero) +
            newMedication.getDose(
                (deadSpace?.value ?? Decimal.zero) * microlitersToMilliliters);

    await itemManager.switchDoses(
      previousMedication,
      newMedication,
      previousUsedDose,
      newUsedDose,
    );

    await _medicationIntakeProvider.updateIntake(intake.copyWith(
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
    ));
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
        previous.ester == schedule.ester) {
      return previous;
    }

    return _supplyItemProvider.getMostUsedItemForMedication(
      schedule.molecule,
      schedule.administrationRoute,
      schedule.ester,
    );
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

  Map<int, int> _countById(Iterable<int> ids) {
    final counts = <int, int>{};
    for (final id in ids) {
      counts[id] = (counts[id] ?? 0) + 1;
    }
    return counts;
  }
}
