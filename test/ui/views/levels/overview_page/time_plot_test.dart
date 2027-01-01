import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/time_window.dart';
import 'package:mona/ui/views/levels/chart_time_axis.dart';
import 'package:mona/ui/views/levels/overview_page/time_plot.dart';
import 'package:mona/ui/views/levels/overview_page/track_tile.dart';

/// @agent claude-opus-5-6
Date _date(int year, int month, int day) =>
    Date(year: year, month: month, day: day);

/// @agent claude-opus-5-6
void main() {
  group('the axis', () {
    test('counts whole days across both clock changes and the new year', () {
      for (final (year, month, day) in [
        (2026, 3, 28),
        (2026, 10, 24),
        (2026, 12, 30),
        (2028, 2, 28),
      ]) {
        final first = _date(year, month, day);
        for (var i = 0; i < 4; i++) {
          final date = first.add(Duration(days: i));
          final x = dayX(first) + i;
          expect(dayX(date), x);
          expect(dayAt(x), date);
          expect(dayAt(x + 0.999), date);
          expect(
            wallClockX(DateTime(date.year, date.month, date.day, 12)),
            x + 0.5,
          );
        }
      }
    });

    test('puts noon in the middle of its day for the day in question', () {
      expect(DateTime(2026, 3, 29, 12).timeZoneOffset,
          isNot(DateTime(2026, 3, 29).timeZoneOffset));
      expect(wallClockX(DateTime(2026, 3, 29, 18)) % 1, 0.75);
    });
  });

  group('the dates', () {
    test('get steps that leave room for their labels', () {
      expect(dateStepsFor(7, most: 4), (days: 2, months: 0));
      expect(dateStepsFor(30, most: 4), (days: 14, months: 0));
      expect(dateStepsFor(90, most: 4), (days: 0, months: 1));
      expect(dateStepsFor(365, most: 4), (days: 0, months: 6));
      expect(dateStepsFor(1826, most: 4), (days: 0, months: 24));
      for (var days = 7.0; days < 20000; days *= 1.3) {
        for (final most in [1.0, 2.5, 4.0, 7.0]) {
          final steps = dateStepsFor(days, most: most);
          final shown = TimeWindow(20000, 20000 + days);
          expect(datesIn(shown, steps).length, lessThanOrEqualTo(most + 2));
        }
      }
    });

    test('are Mondays, first days of a month or of a year', () {
      final shown = TimeWindow(
        dayX(_date(2026, 12, 20)) + 0.3,
        dayX(_date(2027, 1, 20)),
      );
      expect(datesIn(shown, (days: 7, months: 0)), [
        _date(2026, 12, 21),
        _date(2026, 12, 28),
        _date(2027, 1, 4),
        _date(2027, 1, 11),
        _date(2027, 1, 18),
      ]);
      expect(datesIn(shown, (days: 0, months: 1)), [_date(2027, 1, 1)]);
      expect(
        datesIn(
          TimeWindow(dayX(_date(2023, 5, 5)), dayX(_date(2027, 2, 1))),
          (days: 0, months: 24),
        ),
        [_date(2024, 1, 1), _date(2026, 1, 1)],
      );
    });

    test('do not jump while the window moves', () {
      final first =
          datesIn(const TimeWindow(20000, 20030), (days: 7, months: 0));
      final moved =
          datesIn(const TimeWindow(20003, 20033), (days: 7, months: 0));
      expect(moved.toSet().intersection(first.toSet()), hasLength(4));
    });
  });

  test('a range covers its last day and ends at the window', () {
    final first = _date(2026, 12, 5);
    final shown = TimeWindow(dayX(first) - 1, dayX(first) + 9);
    const size = Size(100, 10);
    expect(
      shown.rectsOf([(first: first, last: first)], size).single,
      const Rect.fromLTRB(10, 0, 20, 10),
    );
    expect(
      shown.rectsOf([
        (first: _date(2026, 11, 1), last: _date(2026, 12, 3)),
        (first: _date(2026, 12, 13), last: _date(2027, 1, 3)),
      ], size).single,
      const Rect.fromLTRB(90, 0, 100, 10),
    );
  });

  test('marks never overlap', () {
    expect(daysPerMark(7, 300, 16), 1);
    expect(daysPerMark(30, 300, 16), 2);
    for (var days = 7.0; days < 9999; days *= 1.7) {
      expect(daysPerMark(days, 300, 16) * 300 / days, greaterThanOrEqualTo(16));
    }
  });
}
