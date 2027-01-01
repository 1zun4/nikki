import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/symptom_check.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/repository.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent claude-opus-5-6
class SymptomProvider extends ChangeNotifier {
  final int person;
  final Repository<Symptom> _symptomRepository;
  final Repository<SymptomCheck> _checkRepository;
  List<Symptom> _symptoms = [];
  List<SymptomCheck> _checks = [];
  bool _isLoading = true;

  SymptomProvider({Database? db, this.person = yourself})
      : _symptomRepository = Repository(
          db: db,
          tableName: 'nikki_symptoms',
          toMap: (it) => it.toMap(),
          fromMap: Symptom.fromMap,
          person: person,
        ),
        _checkRepository = Repository(
          db: db,
          tableName: 'nikki_symptom_checks',
          toMap: (it) => it.toMap(),
          fromMap: SymptomCheck.fromMap,
          person: person,
        ) {
    fetchSymptoms();
  }

  bool get isLoading => _isLoading;

  bool get isEmpty => _symptoms.isEmpty && _checks.isEmpty;

  List<Symptom> get symptoms => _symptoms;

  List<SymptomCheck> get checks => _checks;

  Symptom? symptomById(int id) =>
      _symptoms.firstWhereOrNull((it) => it.id == id);

  SymptomCheck? checkById(int? id) =>
      _checks.firstWhereOrNull((it) => it.id == id);

  ({Date firstDay, Date lastDay})? questionOn(Date today, {Date? firstDose}) =>
      SymptomCheck.due(
        today: today,
        lastAnswer: _checks.firstOrNull?.lastDay,
        firstDose: firstDose,
      );

  Future<void> fetchSymptoms() async {
    final symptoms = await _symptomRepository.getAll();
    final checks = await _checkRepository.getAll();
    _symptoms = symptoms
        .sorted((a, b) => switch (b.lastDay.value.compareTo(a.lastDay.value)) {
              0 => b.enteredAt.compareTo(a.enteredAt),
              final order => order,
            });
    _checks =
        checks.sorted((a, b) => b.lastDay.value.compareTo(a.lastDay.value));
    _isLoading = false;
    notifyListeners();
  }

  Future<void> answerFeltFine(SymptomCheck check) async {
    final db = await _checkRepository.database;
    await db.transaction((txn) => _insertCheck(txn, check));
    await fetchSymptoms();
  }

  Future<void> add(Symptom symptom, {SymptomCheck? check}) async {
    final db = await _symptomRepository.database;
    await db.transaction((txn) async {
      if (check != null) await _insertCheck(txn, check);
      await txn.insert('nikki_symptoms', symptom.toMap());
      await setOwner(txn, 'nikki_symptoms', symptom.id, person: person);
    });
    await fetchSymptoms();
  }

  Future<void> update(Symptom symptom) async {
    await _symptomRepository.update(symptom, symptom.id);
    await fetchSymptoms();
  }

  Future<void> delete(Symptom symptom) async {
    await _symptomRepository.delete(symptom.id);
    await fetchSymptoms();
  }

  Future<void> deleteCheck(SymptomCheck check) async {
    await _checkRepository.delete(check.id);
    await fetchSymptoms();
  }

  Future<void> _insertCheck(Transaction txn, SymptomCheck check) async {
    await txn.insert(
      'nikki_symptom_checks',
      check.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    await setOwner(txn, 'nikki_symptom_checks', check.id, person: person);
  }
}
