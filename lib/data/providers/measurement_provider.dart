import 'package:flutter/material.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/services/repository.dart';

/// @agent gemini-4-neon
class MeasurementProvider extends ChangeNotifier {
  List<Measurement> _measurements = [];
  bool _isLoading = true;

  final Repository<Measurement> repository;

  MeasurementProvider({Repository<Measurement>? repository})
      : repository = repository ?? _measurementRepository {
    _init();
  }

  bool get isLoading => _isLoading;

  List<Measurement> get measurements => _measurements;

  Future<void> add(Measurement measurement) async {
    await repository.insert(measurement);
    await fetchMeasurements();
  }

  Future<void> addAll(Iterable<Measurement> items) async {
    for (final item in items) {
      await repository.insert(item);
    }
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

  Future<void> deleteByDayAndKinds(
      Date day, Iterable<MeasurementKind> kinds) async {
    final kindSet = kinds.toSet();
    final ids = [
      for (final m in _measurements)
        if (m.calendarDay == day && kindSet.contains(m.kind)) m.id,
    ];
    for (final id in ids) {
      await repository.delete(id);
    }
    await fetchMeasurements();
  }

  Future<void> replaceTapeForDay(
      Date day, List<Measurement> replacements) async {
    await deleteByDayAndKinds(day, MeasurementKind.tapeKinds);
    for (final item in replacements) {
      await repository.insert(item);
    }
    await fetchMeasurements();
  }

  Future<void> fetchMeasurements() async {
    _measurements = (await repository.getAll())
      ..sort((a, b) => b.time.compareTo(a.time));
    notifyListeners();
  }

  Future<void> _init() async {
    _measurements = (await repository.getAll())
      ..sort((a, b) => b.time.compareTo(a.time));
    _isLoading = false;
    notifyListeners();
  }

  static final _measurementRepository = Repository<Measurement>(
    tableName: 'nikki_measurements',
    toMap: (m) => m.toMap(),
    fromMap: Measurement.fromMap,
  );
}
