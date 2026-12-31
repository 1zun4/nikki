import 'package:flutter/services.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/services/linked_apps/answer.dart';
import 'package:mona/services/linked_apps/linked_app.dart';

/// @agent claude-opus-5-6
enum HealthValue {
  sleep({MeasurementKind.sleep}),
  heartRate({MeasurementKind.heartRate}),
  restingHeartRate({MeasurementKind.restingHeartRate}),
  hrv({MeasurementKind.hrv}),
  bloodPressure({MeasurementKind.systolic, MeasurementKind.diastolic}),
  steps({MeasurementKind.steps}),
  activeEnergy({MeasurementKind.activeEnergy}),
  weight({MeasurementKind.weight}),
  food({
    MeasurementKind.energy,
    MeasurementKind.carbs,
    MeasurementKind.protein,
    MeasurementKind.fat,
  }),
  water({MeasurementKind.water});

  final Set<MeasurementKind> kinds;

  const HealthValue(this.kinds);

  static Set<HealthValue> named(Iterable<Object?> names) => {
        for (final name in names)
          if (values.asNameMap()[name] case final value?) value,
      };
}

/// @agent claude-opus-5-6
enum HealthStore { ready, outdated, missing }

/// @agent claude-opus-5-6
typedef HealthAccess = ({
  HealthStore store,
  Set<HealthValue> allowed,
  bool offersHistory,
  bool hasHistory,
});

/// @agent claude-opus-5-6
class Night {
  final DateTime start;
  final DateTime end;
  final Duration? offset;

  Night({required DateTime start, required DateTime end, this.offset})
      : start = start.toUtc(),
        end = end.toUtc();

  String get wakeDay => dayOf(switch (offset) {
        final offset? => end.add(offset),
        null => end.toLocal(),
      });
}

/// @agent claude-opus-5-6
abstract interface class HealthRecords {
  Future<HealthAccess> access();

  Future<void> ask(Set<HealthValue> values, {required bool history});

  Future<String?> firstDay(Set<HealthValue> values);

  Future<Map<String, Map<String, Object?>>> days(
      String from, String until, Set<HealthValue> values);

  Future<List<Night>> nights(String from, String until);

  Future<double?> minutesAsleep(DateTime start, DateTime end);

  Future<void> openSettings();

  Future<void> giveBack();
}

/// @agent claude-opus-5-6
class PhoneHealthRecords implements HealthRecords {
  static const _channel = MethodChannel('net.ccbluex.nikki/health_connect');

  const PhoneHealthRecords();

  @override
  Future<HealthAccess> access() async {
    final Map<String, Object?> answer;
    try {
      answer = await _ask('access') ?? const {};
    } on MissingPluginException {
      return (
        store: HealthStore.missing,
        allowed: const <HealthValue>{},
        offersHistory: false,
        hasHistory: false,
      );
    }
    return (
      store: HealthStore.values.asNameMap()[answer['store']] ??
          HealthStore.missing,
      allowed: HealthValue.named(answer['allowed'] as List? ?? const []),
      offersHistory: answer['offersHistory'] == true,
      hasHistory: answer['hasHistory'] == true,
    );
  }

  @override
  Future<void> ask(Set<HealthValue> values, {required bool history}) =>
      _call<void>('ask', {'values': _names(values), 'history': history});

  @override
  Future<String?> firstDay(Set<HealthValue> values) =>
      _call('firstDay', {'values': _names(values)});

  @override
  Future<Map<String, Map<String, Object?>>> days(
      String from, String until, Set<HealthValue> values) async {
    final answer = await _ask('days', {
      'from': from,
      'until': until,
      'values': _names(values),
    });
    return {
      for (final MapEntry(key: day, value: totals)
          in (answer ?? const {}).entries)
        day: Map<String, Object?>.from(totals! as Map),
    };
  }

  @override
  Future<List<Night>> nights(String from, String until) async => [
        for (final night in await _call<List<Object?>>(
                'nights', {'from': from, 'until': until}) ??
            const [])
          if (night case {'start': final int start, 'end': final int end})
            Night(
              start: DateTime.fromMillisecondsSinceEpoch(start, isUtc: true),
              end: DateTime.fromMillisecondsSinceEpoch(end, isUtc: true),
              offset: switch (night) {
                {'offset': final int seconds} => Duration(seconds: seconds),
                _ => null,
              },
            ),
      ];

  @override
  Future<double?> minutesAsleep(DateTime start, DateTime end) =>
      _call('minutesAsleep', {
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
      });

  @override
  Future<void> openSettings() => _call<void>('openSettings');

  @override
  Future<void> giveBack() => _call<void>('giveBack');

  List<String> _names(Set<HealthValue> values) =>
      [for (final value in values) value.name];

  Future<Map<String, Object?>?> _ask(String method,
          [Map<String, Object?>? arguments]) async =>
      switch (await _call<Map<Object?, Object?>>(method, arguments)) {
        final answer? => Map<String, Object?>.from(answer),
        null => null,
      };

  Future<T?> _call<T>(String method, [Map<String, Object?>? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      throw switch (error.code) {
        'denied' => AppProblem.notAllowed,
        'busy' => AppProblem.busy,
        'restart' => AppProblem.needsRestart,
        _ => AppProblem.failed,
      };
    }
  }
}
