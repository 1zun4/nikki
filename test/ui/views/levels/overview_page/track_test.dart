import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/ui/views/levels/chart_time_axis.dart';
import 'package:mona/ui/views/levels/overview_page/diary_tracks.dart';
import 'package:mona/ui/views/levels/overview_page/track.dart';

final _first = Date(year: 2026, month: 1, day: 5);

/// @agent claude-opus-5-6
Date _day(int index) => _first.add(Duration(days: index));

/// @agent claude-opus-5-6
MarkTrack _marks(Map<int, Set<DoseState>> days) => MarkTrack(
      key: 'doses',
      group: TrackGroup.doses,
      name: 'Doses',
      valueOn: (_) => null,
      marks: {
        for (final MapEntry(key: index, value: states) in days.entries)
          _day(index): {for (final state in states) markOfDose(state)},
      },
    );

/// @agent claude-opus-5-6
LineTrack _row(String key, {List<DaySpot>? spots}) => LineTrack(
      key: key,
      group: TrackGroup.body,
      name: key,
      days: [_day(0), _day(7)],
      valueOn: (_) => null,
      lines: () => const [],
      spots: spots,
    );

/// @agent claude-opus-5-6
void main() {
  final start = dayX(_first);

  group('marks', () {
    test('stand in the middle of their day when nothing is near', () {
      final lone = _marks({
        0: {DoseState.taken},
        100: {DoseState.taken},
      });
      for (final length in [1, 2, 32]) {
        expect([
          for (final group in lone.marksPer(length)) group.x
        ], [
          start + 0.5,
          start + 100.5
        ], reason: '$length');
      }
    });

    test('of neighbouring days stand in the middle of their stretch', () {
      final track = _marks({
        for (var i = 0; i < 6; i++) i: {DoseState.taken},
      });
      expect(start % 2, 0);
      expect([for (final group in track.marksPer(2)) group.x],
          [start + 1, start + 3, start + 5]);
    });

    test('never stand closer than they are wide', () {
      final sets = [
        {for (var i = 0; i < 400; i++) i},
        {for (var i = 0; i < 400; i += 7) i},
        {0, 31, 33, 40, 64, 65, 190, 260, 263, 299},
      ];
      for (final days in sets) {
        final track = _marks({
          for (final day in days) day: {DoseState.taken},
        });
        for (final length in [1, 2, 4, 8, 16, 32, 64]) {
          final groups = track.marksPer(length);
          for (var i = 1; i < groups.length; i++) {
            expect(groups[i].x - groups[i - 1].x, greaterThanOrEqualTo(length));
          }
          expect([for (final group in groups) ...group.days], track.days);
        }
      }
    });

    test('of one group show every state once, the missed first', () {
      final track = _marks({
        for (var i = 0; i < 400; i++)
          i: {i == 200 ? DoseState.missed : DoseState.taken},
      });
      final groups = track.marksPer(64);
      final missed = groups.singleWhere((it) => it.marks.length == 2);
      expect(missed.days, contains(_day(200)));
      expect(missed.marks,
          [markOfDose(DoseState.missed), markOfDose(DoseState.taken)]);
    });
  });

  group('a tap', () {
    test('on a mark of many days opens one of them', () {
      final track = _marks({
        for (final day in [0, 1, 9, 30, 31, 32, 47]) day: {DoseState.taken},
      });
      for (final length in [1, 2, 4, 8, 16, 32]) {
        for (final group in track.marksPer(length)) {
          for (final off in [-0.4, 0.0, 0.4]) {
            final day = track.dayNear(
              group.x + off * length,
              reach: length.toDouble(),
              daysPerMark: length,
            );
            expect(group.days, contains(day), reason: '$length ${group.x}');
          }
        }
      }
    });

    test('opens the day under the finger far from everything', () {
      final track = _marks({
        0: {DoseState.taken}
      });
      expect(track.dayNear(start + 3.5, reach: 2, daysPerMark: 1), isNull);
    });

    test('on a curve is never drawn to another day', () {
      final curve = _row('curve', spots: const []);
      expect(curve.dayNear(start + 1.2, reach: 5, daysPerMark: 1), isNull);
      expect(_row('weight').dayNear(start + 1.2, reach: 5, daysPerMark: 1),
          _day(0));
    });
  });

  group('the kept rows', () {
    final all = [for (final key in 'abcd'.split('')) _row(key)];
    List<String> kept(String shown, List<String>? before) => rowsWith(
          [
            for (final key in shown.split(''))
              all.firstWhere((it) => it.key == key)
          ],
          tracks: all,
          before: before,
        );

    test('still name a row that has no values now', () {
      expect(
          kept('ba', ['gone', 'a', 'later', 'b']), ['gone', 'b', 'a', 'later']);
      expect(kept('a', ['a', 'b', 'gone', 'lost']), ['a', 'gone', 'lost']);
    });

    test('forget a row that was taken out', () {
      expect(kept('ac', ['a', 'b', 'c']), ['a', 'c']);
      expect(kept('ac', null), ['a', 'c']);
    });
  });
}
