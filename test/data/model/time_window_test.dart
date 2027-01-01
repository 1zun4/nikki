import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/time_window.dart';

/// @agent claude-opus-5-6
void main() {
  const outer = TimeWindow(0, 1000);

  test('moves without changing its length', () {
    expect(const TimeWindow(100, 130).moved(-5), const TimeWindow(95, 125));
  });

  test('keeps the day under the fingers where it is while zooming', () {
    final closer = const TimeWindow(100, 200).lasting(50, around: 125);
    expect(closer, const TimeWindow(112.5, 162.5));
    expect((125 - closer.from) / closer.days, 0.25);
  });

  test('stays inside the diary and keeps its length there', () {
    expect(const TimeWindow(-20, 10).within(outer), const TimeWindow(0, 30));
    expect(
        const TimeWindow(990, 1020).within(outer), const TimeWindow(970, 1000));
    expect(
        const TimeWindow(300, 330).within(outer), const TimeWindow(300, 330));
  });

  test('is never shorter than a week or longer than the diary', () {
    expect(const TimeWindow(500, 501).within(outer).days, 7);
    expect(const TimeWindow(-500, 5000).within(outer), outer);
    expect(const TimeWindow(3, 4).within(const TimeWindow(0, 2)).to, 2);
  });
}
