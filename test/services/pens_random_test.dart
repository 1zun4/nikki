import 'dart:io';
import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/dead_space.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/util/fractions.dart';
import 'package:rational/rational.dart';

import '../fixtures.dart';
import '../vials.dart';

const _tirzepatide = Molecule(name: 'tirzepatide', massUnit: 'mg');
const _clicks = Molecule(name: 'tirzepatide', massUnit: 'pieces');

Rational _f(String raw) => raw.toFraction;

final _tolerance = _f('1/1000000000000');

/// @agent claude-opus-5-6
enum _Kind { vial, volumePen, dosePen, clickPen, countingPen, spray, pieces }

/// @agent claude-opus-5-6
class _Event {
  final int minute;
  final int id;
  Rational amount;
  final Rational lostCount;
  Rational strengthThen;
  final Rational addedMilliliters;

  _Event(
    this.minute,
    this.id, {
    Rational? amount,
    Rational? lostCount,
    Rational? strengthThen,
    Rational? addedMilliliters,
  })  : amount = amount ?? Rational.zero,
        lostCount = lostCount ?? Rational.zero,
        strengthThen = strengthThen ?? Rational.zero,
        addedMilliliters = addedMilliliters ?? Rational.zero;
}

/// @agent claude-opus-5-6
class _Container {
  final int id;
  final _Kind kind;
  Rational total;
  Rational perCount;
  final Rational millilitersPerCount;
  final events = <_Event>[];

  _Container(
    this.id,
    this.kind,
    this.total,
    this.perCount,
    this.millilitersPerCount,
  );

  bool get hasLiquid =>
      events.any((event) => event.addedMilliliters > Rational.zero);

  (Rational amount, Rational perCount)? stateAt([int? minute]) {
    var amount = total;
    var strength = perCount;
    final sorted = [...events]..sort((a, b) => a.minute.compareTo(b.minute));
    for (final event in sorted) {
      if (minute != null && event.minute >= minute) break;
      if (event.addedMilliliters > Rational.zero) {
        if (amount <= Rational.zero) return null;
        final count =
            amount / strength + event.addedMilliliters / millilitersPerCount;
        strength = amount / count;
      }
      amount -= event.amount +
          event.lostCount * (hasLiquid ? event.strengthThen : perCount);
    }
    return (amount, strength);
  }
}

/// @agent claude-opus-5-6
class _Sequence {
  final VialDiary diary;
  final Random random;
  final containers = <_Container>[];
  final seen = <String>{};
  int _next = 0;

  _Sequence(this.diary, this.random);

  int _minute() => random.nextInt(9000) * 100 + _next++;

  DateTime _time(int minute) =>
      DateTime.utc(2026, 3, 1).add(Duration(seconds: minute));

  T _any<T>(List<T> values) => values[random.nextInt(values.length)];

  Future<void> start() async {
    final kind = _any(_Kind.values);
    final other = switch (kind) {
      _Kind.countingPen || _Kind.spray || _Kind.pieces => kind,
      _ => _any(
          [_Kind.vial, _Kind.volumePen, _Kind.dosePen, _Kind.clickPen],
        ),
    };
    for (final kind in [kind, other]) {
      final factor = _f(_any(['1', '1/1000', '250']));
      final (count, perCount, milliliters) = switch (kind) {
        _Kind.vial || _Kind.volumePen => (
            _any(['3', '2.4', '1.5']),
            _f(_any(['5', '10/3', '20/7'])) * factor,
            '1'
          ),
        _Kind.dosePen => (_any(['4', '7']), _f(_any(['2.5', '1/3'])), '1'),
        _Kind.clickPen => (_any(['300', '74']), _f(_any(['15', '8'])), '1'),
        _Kind.countingPen => (_any(['300', '60']), Rational.one, '1'),
        _Kind.spray => (
            _any(['120', '50']),
            _f(_any(['0.1', '1/7'])) * factor,
            _any(['0.1', '7/50'])
          ),
        _Kind.pieces => (_any(['30', '100']), _f('25') * factor, '1'),
      };
      final strength = switch (kind) {
        _Kind.clickPen => perCount * factor / _f(count),
        _Kind.dosePen => perCount * factor,
        _ => perCount,
      };
      final total = _f(count) * strength;
      final before = {for (final it in diary.supplies.medicationItems) it.id};
      expect(
        await diary.supplies.changeVials((store) => store.addVials(Vial(
              id: 0,
              stage: VialStage.inUse,
              name: kind.name,
              molecule: kind == _Kind.countingPen ? _clicks : _tirzepatide,
              administrationRoute: _routeOf(kind),
              amount: total.stored,
              startStrength: strength,
              pen: switch (kind) {
                _Kind.volumePen => PenKind.volume,
                _Kind.dosePen => PenKind.doses,
                _Kind.clickPen || _Kind.countingPen => PenKind.clicks,
                _ => null,
              },
              sprayVolume: kind == _Kind.spray ? _f(milliliters) : null,
            ))),
        isNull,
      );
      containers.add(_Container(
        diary.supplies.medicationItems
            .singleWhere((it) => !before.contains(it.id))
            .id,
        kind,
        total.stored.toRational(),
        strength,
        _f(milliliters),
      ));
      seen.add(kind.name);
    }
  }

  AdministrationRoute _routeOf(_Kind kind) => switch (kind) {
        _Kind.spray => AdministrationRoute.intranasal,
        _Kind.pieces => AdministrationRoute.oral,
        _ => AdministrationRoute.injection,
      };

  Rational _countOf(_Container it, Rational amount) {
    final most = amount / it.stateAt()!.$2;
    final wanted = _f('${1 + random.nextInt(40)}/100') * most;
    return it.kind == _Kind.vial || it.kind == _Kind.volumePen
        ? wanted
        : Rational(wanted.truncate());
  }

  Future<String> next() async {
    final main = _any(containers);
    final other = containers.firstWhere((it) => it != main);
    final minute = _minute();
    final (left, strength) = main.stateAt()!;
    final intakes = diary.intakes.intakes;
    switch (random.nextInt(8)) {
      case 0 || 1 || 2:
        return _take(main, other, minute, left);
      case 3 when intakes.isNotEmpty:
        final intake = _any(intakes);
        await diary.manager.deleteIntake(intake);
        for (final it in containers) {
          it.events.removeWhere((event) => event.id == intake.id);
        }
        return 'delete';
      case 4 when intakes.isNotEmpty:
        return _edit(_any(intakes), minute);
      case 5 when main.kind == _Kind.spray:
        final added = _f('${1 + random.nextInt(9)}/${1 + random.nextInt(4)}');
        final event = _Event(minute, -1, addedMilliliters: added);
        main.events.add(event);
        final isPossible = main.stateAt() != null;
        final problem = await diary.addLiquid(VialLiquid(
          id: 1 + random.nextInt(1 << 30),
          vialId: main.id,
          volume: added,
          time: _time(minute),
        ));
        expect(problem == null, isPossible);
        if (!isPossible) main.events.remove(event);
        return isPossible ? 'liquid' : 'liquid refused';
      case 5:
        if (main.kind != _Kind.vial && main.kind != _Kind.pieces) {
          expect(
            await diary.addLiquid(VialLiquid(
              id: 5,
              vialId: main.id,
              volume: Rational.one,
              time: _time(minute),
            )),
            VialProblem.takesNoLiquid,
          );
        }
        return 'no liquid for it';
      case 6 when main.kind != _Kind.spray:
        final total = main.total * _f(_any(['3/2', '6/5']));
        final perCount = main.kind == _Kind.countingPen
            ? main.perCount
            : main.perCount * _f(_any(['1', '4/5', '5/7']));
        final drawn = main.events.fold(Rational.zero,
            (sum, it) => sum + it.amount + it.lostCount * perCount);
        if (drawn > total || main.events.any((it) => it.id == -2)) {
          return 'not corrected';
        }
        expect(
          await diary.store.correctStart(main.id,
              totalDose: total.stored, strength: perCount),
          isNull,
        );
        await diary.refresh();
        main
          ..total = total.stored.toRational()
          ..perCount = perCount;
        return 'correct';
      default:
        final target = (left * _f('9/10')).stored;
        expect(
          await diary.store.adjust(main.id,
              left: target,
              reason: AdjustmentReason.counted,
              time: _time(minute)),
          isNull,
        );
        await diary.refresh();
        main.events.add(_Event(minute, -2, amount: left - target.toRational()));
        return 'adjust';
    }
  }

  Future<String> _take(
    _Container main,
    _Container other,
    int minute,
    Rational left,
  ) async {
    if (left <= Rational.zero) return 'empty';
    final hasOther = random.nextInt(3) == 0;
    final fromOther = hasOther ? _countOf(other, other.stateAt()!.$1) : null;
    final strengthOther = other.stateAt(minute)!.$2;
    final amountOther = fromOther == null
        ? Rational.zero
        : (fromOther * strengthOther).stored.toRational();
    final strength = main.stateAt(minute)!.$2;
    final amount = (_countOf(main, left) * strength).stored.toRational();
    if (amount <= Rational.zero) return 'too little';
    final lost = random.nextInt(3) != 0 || main.kind == _Kind.pieces
        ? Rational.zero
        : main.kind == _Kind.vial || main.kind == _Kind.volumePen
            ? _f('0.02')
            : Rational.one;
    final deadSpace = random.nextInt(3) == 0;
    if (amount + (lost + _f('0.01')) * strength * _f('2') > left ||
        amountOther > other.stateAt()!.$1) {
      return 'not enough';
    }
    final hasOtherPart = amountOther > Rational.zero;
    final intake = await diary.manager.takeMedication(
      takenDose: (amount + amountOther).stored,
      takenDateTime: _time(minute),
      medicationItem: diary.item(main.id),
      schedule: aMedicationSchedule(
          id: diary.scheduleId, administrationRoute: _routeOf(main.kind)),
      wastedAmount: lost.stored,
      deadSpace: deadSpace ? CustomDeadSpace(Decimal.fromInt(10)) : null,
      otherVials: {if (hasOtherPart) other.id: amountOther.stored},
    );
    main.events.add(_Event(
      minute,
      intake.id,
      amount: amount,
      lostCount: lost +
          (deadSpace && main.kind == _Kind.vial ? _f('1/100') : Rational.zero),
      strengthThen: strength,
    ));
    if (hasOtherPart) {
      other.events.add(_Event(minute, intake.id,
          amount: amountOther, strengthThen: strengthOther));
    }
    return hasOtherPart ? 'take from two' : 'take';
  }

  Future<String> _edit(MedicationIntake intake, int minute) async {
    final main =
        containers.singleWhere((it) => it.id == intake.medicationSupplyItemId);
    final before = main.events.singleWhere((it) => it.id == intake.id);
    for (final it in containers) {
      it.events.removeWhere((event) => event.id == intake.id);
    }
    final strength = main.stateAt(minute)!.$2;
    final amount = (before.amount * _f('4/5')).stored.toRational();
    main.events.add(_Event(
      minute,
      intake.id,
      amount: amount,
      lostCount: before.lostCount,
      strengthThen: strength,
    ));
    await diary.manager.editIntake(
      intake,
      takenDose: amount.stored,
      wastedAmount: intake.wastedAmount,
      deadSpace: intake.deadSpace,
      takenDateTime: _time(minute),
      takenTimeZone: intake.takenTimeZone!,
      medicationItem: diary.item(main.id),
      otherVials: const {},
    );
    return 'edit';
  }

  bool check(String what) {
    void close(Rational shown, Rational counted, String of) => expect(
          (shown - counted).abs() <=
              _tolerance * (counted.abs() + Rational.one),
          isTrue,
          reason: '$what: $of is $shown, not $counted',
        );
    for (final it in containers) {
      final state = it.stateAt();
      if (state == null || state.$1 < Rational.zero) return false;
      final (amount, strength) = state;
      final item = diary.item(it.id);
      final contents = diary.supplies.contentsOf(item);
      close(item.remainingDose.toRational(), amount, 'the amount');
      close(contents.amount.toRational(), amount, 'the amount shown');
      close(contents.strength.value!, strength, 'the strength');
      close(item.dosePerUnit.toRational(), strength, 'the stored strength');
      close(contents.volume.value!, amount / strength, 'the count');
    }
    return true;
  }
}

/// @agent claude-opus-5-6
void main() {
  final sequences = int.parse(Platform.environment['PEN_SEQUENCES'] ?? '300');
  final seen = <String, int>{};
  var stopped = 0;
  tearDownAll(() {
    if (Platform.environment.containsKey('PEN_SEQUENCES')) {
      stdout.writeln('$seen, stopped $stopped');
    }
  });
  for (var part = 0; part < sequences / 100; part++) {
    test('100 random sequences, part $part', () async {
      final diary = await VialDiary.open(await VialDiary.fastDatabase());
      for (var seed = part * 100; seed < part * 100 + 100; seed++) {
        final sequence = _Sequence(diary, Random(seed));
        await diary.db.delete('medication_intakes');
        await diary.db.delete('supply_items');
        await diary.db.delete('nikki_intake_supplies');
        await diary.refresh();
        await sequence.start();
        expect(sequence.check('seed $seed, start'), isTrue);
        for (var step = 0; step < 7; step++) {
          final what = await sequence.next();
          seen.update(what, (count) => count + 1, ifAbsent: () => 1);
          if (!sequence.check('seed $seed, step $step, $what')) {
            stopped++;
            break;
          }
        }
        for (final kind in sequence.seen) {
          seen.update(kind, (count) => count + 1, ifAbsent: () => 1);
        }
      }
      expect(stopped, lessThan((part + 1) * 5));
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}
