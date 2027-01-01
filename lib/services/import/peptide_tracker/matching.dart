import 'package:decimal/decimal.dart';

const _mostDaysApart = 7.0;
const _leftAlone = 5.0;
const _otherAmount = 0.5;
const _room = 40;

/// @agent claude-opus-5-6
typedef TimedAmount = ({DateTime time, Decimal amount});

/// @agent claude-opus-5-6
Map<int, int> pairByTime(List<TimedAmount> planned, List<TimedAmount> taken) {
  if (planned.isEmpty || taken.isEmpty) return const {};
  final order = _sorted(planned);
  final takenOrder = _sorted(taken);
  final width = (planned.length - taken.length).abs() + _room;
  final size = 2 * width + 1;
  List<double> row() => List.filled(size, double.infinity);

  final steps = <List<int>>[];
  var before = row();
  for (var i = 0; i <= planned.length; i++) {
    final costs = row();
    final step = List.filled(size, 0);
    for (var column = 0; column < size; column++) {
      final j = i - width + column;
      if (j < 0 || j > taken.length) continue;
      if (i == 0 && j == 0) {
        costs[column] = 0;
        continue;
      }
      var best = double.infinity;
      var chosen = 0;
      void consider(double cost, int step) {
        if (cost < best) {
          best = cost;
          chosen = step;
        }
      }

      if (i > 0 && j > 0) {
        final (:time, :amount) = planned[order[i - 1]];
        final dose = taken[takenOrder[j - 1]];
        final apart = dose.time.difference(time).inMinutes.abs() / (24 * 60);
        if (apart <= _mostDaysApart) {
          consider(
            before[column] + apart + (dose.amount == amount ? 0 : _otherAmount),
            1,
          );
        }
      }
      if (i > 0 && column + 1 < size) {
        consider(before[column + 1] + _leftAlone, 2);
      }
      if (j > 0 && column > 0) consider(costs[column - 1] + _leftAlone, 3);
      costs[column] = best;
      step[column] = chosen;
    }
    steps.add(step);
    before = costs;
  }

  final pairs = <int, int>{};
  var i = planned.length;
  var j = taken.length;
  while (i > 0 || j > 0) {
    switch (steps[i][j - i + width]) {
      case 1:
        pairs[order[--i]] = takenOrder[--j];
      case 2:
        i--;
      case 3:
        j--;
      default:
        return pairs;
    }
  }
  return pairs;
}

/// @agent claude-opus-5-6
List<int> _sorted(List<TimedAmount> list) =>
    [for (var i = 0; i < list.length; i++) i]..sort((a, b) {
        final byTime = list[a].time.compareTo(list[b].time);
        if (byTime != 0) return byTime;
        final byAmount = list[a].amount.compareTo(list[b].amount);
        return byAmount != 0 ? byAmount : a.compareTo(b);
      });
