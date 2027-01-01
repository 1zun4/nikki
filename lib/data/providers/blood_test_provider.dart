// SPDX-FileCopyrightText: 2026 Alice Lorido "yakissa" <alice@lori.do>
// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Eva Tatarka "evant" <eva@tatarka.me>
// SPDX-FileContributor: Lesley Caramella "vani11agirl"
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/hormone.dart';
import 'package:mona/data/model/lab_marker.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/model/level_entry.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/units.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/services/repository.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent claude-opus-5-6
class BloodTestProvider extends ChangeNotifier {
  List<BloodTest> _bloodTestsSortedDesc = [];
  Map<int, List<LabResult>> _labResults = {};
  Map<String, List<LabEntry>> _labEntries = {};
  bool _isLoading = true;

  final Repository<BloodTest> repository;

  BloodTestProvider({
    Repository<BloodTest>? repository,
    int person = yourself,
  }) : repository = repository ?? _repositoryOf(person) {
    _init();
  }

  bool get isLoading => _isLoading;
  List<BloodTest> get bloodTestsSortedDesc => _bloodTestsSortedDesc;

  List<LabResult> labResultsOf(BloodTest bloodTest) =>
      _labResults[bloodTest.id] ?? const [];

  Map<String, List<LabEntry>> get labEntriesSortedDesc => _labEntries;

  List<BloodTest> get estradiolTestsSortedDesc =>
      _bloodTestsSortedDesc.where((t) => t.estradiolLevels != null).toList();

  List<BloodTest> get testosteroneTestsSortedDesc =>
      _bloodTestsSortedDesc.where((t) => t.testosteroneLevels != null).toList();

  UnitValue<EstradiolUnit>? latestEstradiolLevel(EstradiolUnit unit) {
    final latest = _bloodTestsSortedDesc
        .firstWhereOrNull((t) => t.estradiolLevels != null)
        ?.estradiolLevels;
    return latest?.convertTo(unit);
  }

  UnitValue<TestosteroneUnit>? latestTestosteroneLevel(TestosteroneUnit unit) {
    final latest = _bloodTestsSortedDesc
        .firstWhereOrNull((t) => t.testosteroneLevels != null)
        ?.testosteroneLevels;
    return latest?.convertTo(unit);
  }

  List<LevelEntry> levelEntries(Hormone hormone, EstradiolUnit estradiolUnit,
      TestosteroneUnit testosteroneUnit) {
    switch (hormone) {
      case Hormone.estradiol:
        return estradiolTestsSortedDesc
            .map((test) => (
                  localDate: test.localDate,
                  value: test.estradiolLevels!.convertTo(estradiolUnit),
                  notes: test.notes,
                ))
            .toList();
      case Hormone.testosterone:
        return testosteroneTestsSortedDesc
            .map((test) => (
                  localDate: test.localDate,
                  value: test.testosteroneLevels!.convertTo(testosteroneUnit),
                  notes: test.notes,
                ))
            .toList();
    }
  }

  Future<void> deleteBloodTestFromId(int id) async {
    await repository.delete(id);
    await fetchBloodTests();
    await (await FileStore.open(await repository.database)).sweep();
  }

  Future<void> deleteBloodTest(BloodTest bloodTest) =>
      deleteBloodTestFromId(bloodTest.id);

  Future<void> add(
    BloodTest bloodtest, {
    List<LabResult> labResults = const [],
  }) async {
    final db = await repository.database;
    await db.transaction((txn) async {
      await repository.insert(bloodtest, txn: txn);
      await _writeLabResults(txn, bloodtest, labResults);
    });
    await fetchBloodTests();
  }

  Future<void> updateBloodTest(
    BloodTest bloodtest, {
    List<LabResult>? labResults,
  }) async {
    final db = await repository.database;
    await db.transaction((txn) async {
      await repository.update(bloodtest, bloodtest.id, txn: txn);
      if (labResults != null) {
        await _writeLabResults(txn, bloodtest, labResults);
      }
    });
    await fetchBloodTests();
  }

  Future<void> _writeLabResults(
    Transaction txn,
    BloodTest bloodTest,
    List<LabResult> results,
  ) async {
    await txn.delete(
      'nikki_lab_results',
      where: 'bloodTestId = ?',
      whereArgs: [bloodTest.id],
    );
    for (final (position, result) in results.indexed) {
      await txn.insert('nikki_lab_results', {
        ...result.toMap(),
        'bloodTestId': bloodTest.id,
        'position': position,
      });
    }
  }

  static Repository<BloodTest> _repositoryOf(int person) => Repository(
        tableName: 'blood_tests',
        toMap: (BloodTest bloodtest) => bloodtest.toMap(),
        fromMap: (map) =>
            BloodTestMapper.fromMap(Map<String, dynamic>.from(map)),
        person: person,
      );

  Future<void> fetchBloodTests() async {
    await _load();
    notifyListeners();
  }

  Future<void> _init() async {
    await _load();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _load() async {
    final tests = (await repository.getAll())
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    final db = await repository.database;
    final rows = await db.query(
      'nikki_lab_results',
      where: 'bloodTestId IN '
          "(SELECT id FROM blood_tests WHERE ${visibleRows('blood_tests', person: repository.person)})",
      orderBy: 'position',
    );
    final results = groupBy(rows, (row) => row['bloodTestId'] as int)
        .map((id, rows) => MapEntry(id, rows.map(LabResult.fromMap).toList()));
    final entries = groupBy(
      <LabEntry>[
        for (final test in tests)
          for (final result in results[test.id] ?? const <LabResult>[])
            (test: test, result: result),
      ],
      (entry) => entry.result.markerKey,
    );
    _bloodTestsSortedDesc = tests;
    _labResults = results;
    _labEntries = {
      for (final marker in LabMarker.values)
        if (entries[marker.name] case final known?) marker.name: known,
      for (final key in entries.keys.sorted())
        if (LabMarker.named(key) == null) key: entries[key]!,
    };
  }
}
