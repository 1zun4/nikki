import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/services/linked_apps/answer.dart';
import 'package:mona/services/linked_apps/fetched_days.dart';
import 'package:mona/services/linked_apps/health_records.dart';
import 'package:mona/services/linked_apps/linked_app.dart';
import 'package:mona/services/linked_apps/nutrients.dart';

const _daysAtOnce = 30;
const _firstEver = '2000-01-01';
const _macros = {
  MeasurementKind.carbs,
  MeasurementKind.protein,
  MeasurementKind.fat,
};

/// @agent claude-opus-5-6
typedef _Read = ({String back, String until});

/// @agent claude-opus-5-6
class HealthConnect implements LinkedApp {
  final HealthRecords records;

  const HealthConnect([this.records = const PhoneHealthRecords()]);

  @override
  String get id => 'health_connect';

  @override
  String get name => 'Health Connect';

  @override
  String get source => 'health_connect';

  Map<String, String> tokensFor(Set<HealthValue> values) =>
      {'values': values.map((value) => value.name).join(',')};

  Set<HealthValue> chosenIn(Tokens tokens) =>
      HealthValue.named((tokens['values'] ?? '').split(','));

  @override
  Future<AppReport> sync(Tokens tokens, FetchedDays days,
      {void Function(int done, int total)? onProgress}) async {
    final access = await records.access();
    final readable = chosenIn(tokens).intersection(access.allowed);
    if (access.store != HealthStore.ready || readable.isEmpty) {
      throw AppProblem.notAllowed;
    }
    try {
      return await _read(tokens, days, readable,
          hasHistory: access.hasHistory, onProgress: onProgress);
    } on AppProblem catch (problem) {
      if (problem != AppProblem.notAllowed) rethrow;
      final (:allowed, store: _, offersHistory: _, hasHistory: _) =
          await records.access();
      throw allowed.containsAll(readable)
          ? AppProblem.unreachable
          : AppProblem.notAllowed;
    }
  }

  Future<AppReport> _read(
    Tokens tokens,
    FetchedDays days,
    Set<HealthValue> readable, {
    required bool hasHistory,
    void Function(int done, int total)? onProgress,
  }) async {
    final sieve = Sieve();
    final known = await days.measured();
    final today = dayOf(clock.now());
    final tomorrow = _plus(today, 1);
    final read = {
      for (final value in readable) value: _readIn(tokens, value),
    };

    Future<void> window(int number, Set<HealthValue> values) async {
      final until = _plus(tomorrow, -number * _daysAtOnce);
      final from = _plus(until, -_daysAtOnce);
      await _store(days, known, from, until, values, sieve);
      for (final value in values) {
        final earlier = read[value];
        read[value] = (
          back: earlier != null &&
                  from.compareTo(earlier.until) <= 0 &&
                  earlier.back.compareTo(from) < 0
              ? earlier.back
              : from,
          until: today,
        );
      }
      await tokens.renew(_tokensOf(read, values));
    }

    await window(0, readable);
    if (hasHistory) {
      final open = {
        for (final value in readable)
          if (read[value]!.back != _firstEver) value,
      };
      if (open.isNotEmpty) {
        final first =
            _latest(await records.firstDay(open) ?? today, _firstEver);
        final total = _daysBetween(first, tomorrow);
        for (var number = 1; number * _daysAtOnce < total; number++) {
          onProgress?.call(number * _daysAtOnce, total);
          final from = _plus(tomorrow, -(number + 1) * _daysAtOnce);
          final values = {
            for (final value in readable)
              if (read[value]!.back.compareTo(from) > 0) value,
          };
          if (values.isNotEmpty) await window(number, values);
        }
        for (final value in open) {
          read[value] = (back: _firstEver, until: today);
        }
        await tokens.renew(_tokensOf(read, open));
      }
    }
    return (leftOut: sieve.leftOut, skippedDays: 0);
  }

  Future<void> _store(
    FetchedDays days,
    Map<String, String> known,
    String from,
    String until,
    Set<HealthValue> values,
    Sieve sieve,
  ) async {
    final found = <String, Map<MeasurementKind, double>>{};
    final summed = values.difference({HealthValue.sleep});
    if (summed.isNotEmpty) {
      final kinds = {for (final value in summed) ...value.kinds};
      final answer = await records.days(from, until, summed);
      for (final MapEntry(key: day, value: totals) in answer.entries) {
        final values = _plausible(kinds, totals, sieve);
        if (values.isNotEmpty) found[day] = values;
      }
    }
    if (values.contains(HealthValue.sleep)) {
      final asleep = await _asleep(from, until);
      for (final MapEntry(key: day, value: minutes) in asleep.entries) {
        if (sieve.positive(minutes, max: MeasurementKind.sleep.highest)
            case final minutes?) {
          (found[day] ??= {})[MeasurementKind.sleep] = rounded(minutes);
        }
      }
    }

    final answered = {for (final values in found.values) ...values.keys};
    if (answered.isEmpty) return;
    final changed = <FetchedDay>[];
    for (var day = from; day != until; day = _plus(day, 1)) {
      final values = found[day] ?? const {};
      if (values.isEmpty && !known.containsKey(day)) continue;
      final content = contentOf([
        for (final kind in MeasurementKind.values)
          if (answered.contains(kind)) [kind.dbName, values[kind]],
      ]);
      if (known[day] == content) continue;
      known[day] = content;
      changed.add(FetchedDay(
        day,
        kinds: answered,
        measured: content,
        measurements: [
          for (final MapEntry(key: kind, :value) in values.entries)
            Measurement(
              id: 0,
              time: DateTime.parse('${day}T12:00:00'),
              kind: kind,
              value: value,
              unit: kind == MeasurementKind.weight ? 'kg' : kind.dayTotalUnit,
              source: source,
              key: '$day/${kind.dbName}',
            ),
        ],
      ));
    }
    if (changed.isNotEmpty) await days.store(changed);
  }

  Map<MeasurementKind, double> _plausible(
      Set<MeasurementKind> kinds, Map<String, Object?> totals, Sieve sieve) {
    final hasEaten = totals[MeasurementKind.energy.dbName] != null;
    return {
      for (final kind in kinds)
        if (!_macros.contains(kind) || hasEaten)
          if (_macros.contains(kind)
                  ? sieve.number(totals[kind.dbName])
                  : sieve.positive(totals[kind.dbName], max: kind.highest)
              case final value?)
            kind: rounded(value),
    };
  }

  Future<Map<String, double>> _asleep(String from, String until) async {
    final nights = [...await records.nights(_plus(from, -1), until)]
      ..removeWhere((night) => !night.end.isAfter(night.start))
      ..sort((a, b) => a.start.compareTo(b.start));
    final spans = <Night>[];
    for (final night in nights) {
      final last = spans.lastOrNull;
      if (last == null || !night.start.isBefore(last.end)) {
        spans.add(night);
      } else if (night.end.isAfter(last.end)) {
        spans.last =
            Night(start: last.start, end: night.end, offset: night.offset);
      }
    }
    final asleep = <String, double>{};
    for (final span in spans) {
      final day = span.wakeDay;
      if (day.compareTo(from) < 0 || day.compareTo(until) >= 0) continue;
      if (await records.minutesAsleep(span.start, span.end)
          case final minutes?) {
        asleep.update(day, (earlier) => earlier + minutes,
            ifAbsent: () => minutes);
      }
    }
    return asleep;
  }

  _Read? _readIn(Tokens tokens, HealthValue value) =>
      switch (tokens['read/${value.name}']?.split(' ')) {
        [final back, final until] => (back: back, until: until),
        _ => null,
      };

  Map<String, String> _tokensOf(
          Map<HealthValue, _Read?> read, Set<HealthValue> values) =>
      {
        for (final value in values)
          if (read[value] case (:final back, :final until))
            'read/${value.name}': '$back $until',
      };
}

/// @agent claude-opus-5-6
String _plus(String day, int days) =>
    dayOf(DateTime.parse('${day}T00:00:00Z').add(Duration(days: days)));

/// @agent claude-opus-5-6
int _daysBetween(String from, String until) => math.max(
    0,
    DateTime.parse('${until}T00:00:00Z')
        .difference(DateTime.parse('${from}T00:00:00Z'))
        .inDays);

/// @agent claude-opus-5-6
String _latest(String a, String b) => a.compareTo(b) < 0 ? b : a;
