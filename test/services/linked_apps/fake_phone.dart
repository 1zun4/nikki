import 'package:mona/data/model/measurement.dart';
import 'package:mona/services/linked_apps/health_records.dart';
import 'package:mona/services/linked_apps/linked_app.dart';

/// @agent claude-opus-5-6
typedef SleepRecord = ({
  String app,
  DateTime start,
  DateTime end,
  double awake,
});

/// @agent claude-opus-5-6
class FakePhone implements HealthRecords {
  HealthStore store = HealthStore.ready;
  Set<HealthValue> allowed = {...HealthValue.values};
  Set<HealthValue> refused = {};
  bool offersHistory = true;
  bool hasHistory = true;
  final totals = <String, Map<MeasurementKind, Object?>>{};
  final sleep = <SleepRecord>[];
  final asked = <String>[];
  bool revokesWhenClosed = false;
  bool isGivenBack = false;
  bool isInBackground = false;
  int? breaksAfter;
  Future<void> Function()? onRead;

  void put(String day, MeasurementKind kind, Object? value) =>
      (totals[day] ??= {})[kind] = value;

  void slept(String app, String start, String end, {double awake = 0}) =>
      sleep.add((
        app: app,
        start: DateTime.parse(start),
        end: DateTime.parse(end),
        awake: awake,
      ));

  Future<void> _read(String what, Set<HealthValue> values) async {
    asked.add(what);
    await onRead?.call();
    if (isInBackground || !allowed.containsAll(values)) {
      throw AppProblem.notAllowed;
    }
    if (breaksAfter case final left?) {
      if (left == 0) throw AppProblem.busy;
      breaksAfter = left - 1;
    }
  }

  @override
  Future<HealthAccess> access() async => (
        store: store,
        allowed: {...allowed},
        offersHistory: offersHistory,
        hasHistory: hasHistory,
      );

  @override
  Future<void> ask(Set<HealthValue> values, {required bool history}) async {
    asked.add('ask ${values.map((it) => it.name).join(' ')} $history');
    if (isGivenBack) throw AppProblem.needsRestart;
    allowed = {...allowed, ...values.difference(refused)};
    hasHistory = hasHistory || history && offersHistory;
  }

  @override
  Future<String?> firstDay(Set<HealthValue> values) async {
    await _read('first', values);
    final days = [
      for (final MapEntry(key: day, value: kinds) in totals.entries)
        if (values.any((value) => value.kinds.any(kinds.containsKey))) day,
      if (values.contains(HealthValue.sleep))
        for (final night in sleep) '${night.start}'.substring(0, 10),
    ]..sort();
    return days.firstOrNull;
  }

  @override
  Future<Map<String, Map<String, Object?>>> days(
      String from, String until, Set<HealthValue> values) async {
    await _read(
        '$from $until ${values.map((it) => it.name).join(' ')}', values);
    return {
      for (final MapEntry(key: day, value: kinds) in totals.entries)
        if (day.compareTo(from) >= 0 && day.compareTo(until) < 0)
          day: {
            for (final value in values)
              for (final kind in value.kinds)
                if (kinds[kind] != null) kind.dbName: kinds[kind],
          },
    };
  }

  @override
  Future<List<Night>> nights(String from, String until) async {
    await _read('nights $from $until', {HealthValue.sleep});
    return [
      for (final night in sleep)
        if (!night.start.isBefore(DateTime.parse(from)) &&
            night.start.isBefore(DateTime.parse(until)))
          Night(start: night.start, end: night.end),
    ];
  }

  @override
  Future<double?> minutesAsleep(DateTime start, DateTime end) async {
    final first = sleep
        .where((it) => it.start.isBefore(end) && it.end.isAfter(start))
        .first;
    return first.end.difference(first.start).inMinutes - first.awake;
  }

  @override
  Future<void> openSettings() async => asked.add('settings');

  @override
  Future<void> giveBack() async {
    asked.add('giveBack');
    isGivenBack = revokesWhenClosed;
    allowed = {};
  }
}
