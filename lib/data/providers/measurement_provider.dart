import 'package:flutter/material.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/services/repository.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class MeasurementProvider extends ChangeNotifier {
  List<Measurement> _measurements = [];
  List<Measurement> _dayTotals = [];
  bool _isLoading = true;

  final Repository<Measurement> repository;

  MeasurementProvider({
    Repository<Measurement>? repository,
    int person = yourself,
  }) : repository = repository ?? _repositoryOf(person) {
    _init();
  }

  bool get isLoading => _isLoading;

  List<Measurement> get measurements => _measurements;

  List<Measurement> get dayTotals => _dayTotals;

  Future<void> add(Measurement measurement) async {
    await repository.insert(measurement);
    await fetchMeasurements();
  }

  Future<void> addAll(Iterable<Measurement> items) async {
    await repository.saveChanges(insert: items);
    await fetchMeasurements();
  }

  Future<void> update(Measurement measurement) async {
    await repository.update(measurement, measurement.id);
    await fetchMeasurements();
  }

  Future<void> delete(int id) async {
    await repository.delete(id);
    await fetchMeasurements();
  }

  Future<void> saveChanges({
    Iterable<Measurement> insert = const [],
    Iterable<Measurement> update = const [],
    Iterable<int> deleteIds = const [],
  }) async {
    if (insert.isEmpty && update.isEmpty && deleteIds.isEmpty) return;
    await repository.saveChanges(
      insert: insert,
      update: [for (final m in update) (m.id, m)],
      deleteIds: deleteIds,
    );
    await fetchMeasurements();
  }

  Future<void> fetchMeasurements() async {
    await _load();
    notifyListeners();
  }

  Future<void> _init() async {
    await _load();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _load() async {
    final rows = await repository.getAll()
      ..sort((a, b) => b.time.compareTo(a.time));
    _measurements = [...rows.where((m) => m.kind.isBody)];
    _dayTotals = [...rows.where((m) => !m.kind.isBody)];
  }

  static Repository<Measurement> _repositoryOf(int person) => Repository(
        tableName: 'nikki_measurements',
        toMap: (m) => m.toMap(),
        fromMap: Measurement.known,
        person: person,
      );
}
