// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'dart:io';

import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/supply_batch.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/services/repository.dart';
import 'package:mona/services/vial_store.dart';
import 'package:rational/rational.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent claude-opus-5-6
class SupplyItemProvider extends ChangeNotifier {
  List<SupplyItem> _items = [];
  List<Vial> _powders = [];
  List<(MixingLiquid, Rational)> _bottles = [];
  List<SupplyBatch> _batches = [];
  List<Stocked> _stock = [];
  List<StoredFile> _files = [];
  Set<int> _missingFiles = {};
  List<(Regimen, List<MedicationIntake>)> _othersRegimens = [];
  FileStore? _fileStore;
  Map<int, VialHistory> _histories = {};
  List<IntakeSupply> _partsOfDeletedVials = [];
  bool _isLoading = true;
  final Repository<SupplyItem> repository;

  static final defaultRepository = Repository<SupplyItem>(
    tableName: 'supply_items',
    toMap: (item) => item.toMap(),
    fromMap: (map) => SupplyItemMapper.fromMap(Map<String, dynamic>.from(map)),
  );

  bool get isLoading => _isLoading;

  List<SupplyItem> get items => _items;

  List<MedicationSupplyItem> get medicationItems =>
      _items.whereType<MedicationSupplyItem>().toList();

  List<ConsumableSupplyItem> get consumableItems =>
      _items.whereType<ConsumableSupplyItem>().toList();

  List<MedicationSupplyItem> get medicationItemsOrderedByRatio =>
      [...medicationItems]..sort(
          (a, b) => a.getRatio().compareTo(b.getRatio()),
        );

  List<SupplyItem> get allItemsOrderedByName => [..._items]
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  List<SupplyItem> get medicationItemsOrderedByName => medicationItems
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  List<SupplyItem> get consumableItemsOrderedByName => consumableItems
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  SupplyItem? getItemById(int? id) {
    try {
      return items.firstWhere((item) => item.id == id);
    } catch (e) {
      return null;
    }
  }

  List<SupplyItem> getItemsByIds(List<int> ids) =>
      ids.map(getItemById).whereType<SupplyItem>().toList();

  SupplyItemProvider({Repository<SupplyItem>? repository})
      : repository = repository ?? defaultRepository {
    _init();
  }

  List<Vial> get powders => _powders;

  List<(MixingLiquid, Rational)> get bottles => _bottles;

  List<SupplyBatch> get batches => _batches;

  List<Stocked> get stock => _stock;

  List<Stocked> membersOf(int batchId) => [
        for (final part in _stock)
          if (part.batchId == batchId) part,
      ];

  List<StockedBottle> get bottlesToMixWith => [
        for (final part in _stock)
          if (part is StockedBottle && part.isUsable) part,
      ];

  Stocked? partOf(FileHolder holder, int id) =>
      _stock.firstWhereOrNull((part) => part.holder == holder && part.id == id);

  List<DoseHistory> get othersHistories => [
        for (final (regimen, intakes) in _othersRegimens)
          DoseHistory(regimen, intakes),
      ];

  List<StoredFile> filesOf(FileHolder holder, int id) => [
        for (final file in _files)
          if (file.holderId == id &&
              (file.holder == holder ||
                  holder == FileHolder.supplyItem &&
                      file.holder == FileHolder.vial))
            file,
      ];

  File? contentOf(StoredFile file) =>
      _missingFiles.contains(file.id) ? null : _fileStore?.on(file);

  VialHistory? historyOf(int supplyItemId) => _histories[supplyItemId];

  VialContents contentsOf(MedicationSupplyItem item) =>
      historyOf(item.id)?.now ?? item.contents;

  VialContents contentsAt(
    MedicationSupplyItem item,
    DateTime time, {
    int? withoutIntake,
  }) {
    final history = historyOf(item.id);
    if (history == null) return item.contents;
    final step = withoutIntake == null ? null : history.stepOf(withoutIntake);
    if (step == null) return history.at(time).withAmount(history.now.amount);
    final rest = history.withDose(withoutIntake!, null);
    final contents = step.time?.isAtSameMomentAs(time) ?? false
        ? step.hasOtherStrength
            ? VialContents.ofStrength(
                step.after.amount, step.dose!.strength!.toRational(),
                count: step.after.count)
            : step.after
        : rest.at(time);
    return contents.withAmount(rest.now.amount);
  }

  List<(MedicationSupplyItem, VialStep)> vialsOfDose(int intakeId) => [
        for (final history in _histories.values)
          if (history.stepOf(intakeId) case final step?) (history.item, step),
      ]..sort((a, b) => (a.$2.dose!.id == intakeId ? 1 : 0)
          .compareTo(b.$2.dose!.id == intakeId ? 1 : 0));

  List<IntakeSupply> deletedVialsOfDose(int intakeId) => [
        for (final part in _partsOfDeletedVials)
          if (part.intakeId == intakeId && !part.isMain) part,
      ];

  Measure? measureOfDeletedVial(int intakeId) => _partsOfDeletedVials
      .firstWhereOrNull((part) => part.isMain && part.intakeId == intakeId)
      ?.measure;

  VialStage stageOf(MedicationSupplyItem item) {
    final stage = historyOf(item.id)?.vial?.stage ?? VialStage.inUse;
    return stage != VialStage.discarded &&
            historyOf(item.id) != null &&
            item.remainingDose <= Decimal.zero
        ? VialStage.empty
        : stage;
  }

  bool isSetAside(MedicationSupplyItem item) =>
      stageOf(item) != VialStage.inUse;

  bool isUsedUp(MedicationSupplyItem item) => switch (stageOf(item)) {
        VialStage.empty || VialStage.discarded => true,
        _ => false,
      };

  Map<int, int> get dosesToAnswer => {
        for (final MapEntry(key: id, value: history) in _histories.entries)
          for (final step in history.dosesWithOtherStrength)
            step.dose!.intakeId: id,
      };

  Future<void> _init() async {
    await _load();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchItems() async {
    await _load();
    notifyListeners();
  }

  Future<void> _load() async {
    final items = await repository.getAll();
    final db = await repository.database;
    final store = VialStore(db);
    final fileStore = _fileStore ?? await FileStore.open(db);
    if (_fileStore == null) await fileStore.sweep();
    final files = await fileStore.files();
    final batches = await store.batches();
    final othersRegimens = await _readOthersRegimens(db);
    final vials = await store.vials();
    final bottles = [
      for (final bottle in await store.bottles())
        (bottle, await store.leftIn(bottle)),
    ];
    final partsOfDeletedVials = await store.partsOfDeletedVials();
    final contained = {
      for (final item in items.whereType<MedicationSupplyItem>())
        if (item.administrationRoute.usesContainers) item.id,
      for (final vial in vials)
        if (vial.supplyItemId case final id?) id,
    };
    final histories = contained.isEmpty
        ? const <int, VialHistory>{}
        : await readVialHistories(db, contained);
    _items = items;
    _powders = [
      for (final vial in vials)
        if (vial.supplyItemId == null) vial
    ];
    _bottles = bottles;
    _histories = histories;
    _partsOfDeletedVials = partsOfDeletedVials;
    _batches = batches;
    _stock = [
      for (final item in items) _stocked(item),
      for (final powder in _powders) StockedPowder(powder),
      for (final (bottle, left) in bottles) StockedBottle(bottle, left),
    ];
    _fileStore = fileStore;
    _files = files;
    _missingFiles = {
      for (final file in files)
        if (!fileStore.on(file).existsSync()) file.id,
    };
    _othersRegimens = othersRegimens;
  }

  Stocked _stocked(SupplyItem item) {
    if (item is! MedicationSupplyItem) return StockedItem(item);
    final history = historyOf(item.id);
    return StockedItem(
      item,
      vial: history?.vial,
      stage: stageOf(item),
      isUntouched: history != null &&
          history.vial?.openedOn == null &&
          history.doses.isEmpty &&
          !item.isUsed,
    );
  }

  Future<List<(Regimen, List<MedicationIntake>)>> _readOthersRegimens(
    Database db,
  ) async {
    final regimens = <(Regimen, List<MedicationIntake>)>[];
    for (final row in await db.query(
      'medication_schedules',
      where: 'NOT (${visibleRows('medication_schedules')})',
    )) {
      final schedule = MedicationScheduleMapper.fromMap(row);
      regimens.add((
        await readRegimen(db, schedule),
        [
          for (final intake in await db.query(
            'medication_intakes',
            where: 'scheduleId = ?',
            whereArgs: [schedule.id],
          ))
            MedicationIntakeMapper.fromMap(intake),
        ],
      ));
    }
    return regimens;
  }

  Future<VialProblem?> changeVials(
    Future<VialProblem?> Function(VialStore store) change,
  ) async {
    try {
      return await change(VialStore(await repository.database));
    } finally {
      await fetchItems();
      await _fileStore?.sweep();
    }
  }

  Future<StoredFile?> addFile(
    FileHolder holder,
    int id, {
    required String path,
    required String name,
  }) async {
    final file = await _fileStore!.add(holder, id, path: path, name: name);
    if (file != null) await fetchItems();
    return file;
  }

  Future<void> deleteFile(StoredFile file) async {
    await _fileStore!.delete(file);
    await fetchItems();
  }

  MedicationSupplyItem? getMostUsedItemForMedication(Molecule molecule,
      AdministrationRoute administrationRoute, Ester? ester) {
    if (medicationItems.isEmpty) return null;

    final filtered = medicationItemsOrderedByRatio.where(
      (item) =>
          item.molecule == molecule &&
          item.administrationRoute == administrationRoute &&
          item.ester == ester &&
          !isSetAside(item),
    );

    return filtered.isEmpty ? null : filtered.first;
  }

  List<MedicationSupplyItem> getItemsForMedication(Molecule molecule,
      AdministrationRoute administrationRoute, Ester? ester) {
    if (medicationItems.isEmpty) return [];

    return medicationItemsOrderedByRatio
        .where(
          (item) =>
              item.molecule == molecule &&
              item.administrationRoute == administrationRoute &&
              item.ester == ester &&
              !isUsedUp(item),
        )
        .toList();
  }

  List<MedicationSupplyItem> getItemsInOtherUnit(Molecule molecule,
          AdministrationRoute administrationRoute, Ester? ester) =>
      [
        for (final item in medicationItemsOrderedByRatio)
          if (item.molecule.normalizedName == molecule.normalizedName &&
              item.molecule.massUnit != molecule.massUnit &&
              item.administrationRoute == administrationRoute &&
              item.ester == ester &&
              historyOf(item.id) != null &&
              !isUsedUp(item))
            item,
      ];

  Future<void> deleteItem(SupplyItem item) async {
    await repository.delete(item.id);
    await fetchItems();
    await _fileStore?.sweep();
  }

  Future<SupplyItem> add(SupplyItem supplyItem) async {
    final id = await repository.insert(supplyItem);
    await fetchItems();
    return _items.firstWhere((item) => item.id == id);
  }

  Future<void> updateItem(SupplyItem item) async {
    await repository.update(item, item.id);
    await fetchItems();
  }
}
