import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/util/fractions.dart';
import 'package:mona/util/ids.dart';
import 'package:rational/rational.dart';
import 'package:sqflite/sqflite.dart';

import '../vials.dart';

const _tables = [
  'medication_intakes',
  'supply_items',
  'nikki_supply_adjustments',
  'nikki_vials',
  'nikki_vial_liquids',
  'nikki_intake_supplies',
];

Rational _f(Object? raw) => '$raw'.toFraction;

/// @agent claude-opus-5-6
void main() {
  final sequences = int.parse(Platform.environment['VIAL_SEQUENCES'] ?? '300');
  for (var part = 0; part < sequences / 100; part++) {
    test('100 random sequences, part $part', () async {
      final diary = await VialDiary.open(await VialDiary.fastDatabase());
      var steps = 0;
      var unknown = 0;
      for (var seed = part * 100; seed < part * 100 + 100; seed++) {
        final sequence = _Sequence(diary, Random(seed));
        await sequence.start();
        for (var step = 0; step < 6; step++) {
          final what = await sequence.next();
          steps++;
          if (!await sequence.check('seed $seed, step $step, $what')) {
            unknown++;
            break;
          }
        }
      }
      expect(unknown, lessThan(20));
      expect(steps, greaterThan(450));
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}

/// @agent claude-opus-5-6
class _Sequence {
  final VialDiary diary;
  final Random random;
  final Map<int, Rational> _starts = {};
  late Map<String, List<Map<String, Object?>>> _rows;

  _Sequence(this.diary, this.random);

  Database get db => diary.db;

  Future<void> start() async {
    final batch = db.batch();
    for (final table in _tables.reversed) {
      batch.delete(table);
    }
    await batch.commit(noResult: true);
    final factor = Decimal.parse(['1', '0.001', '100'][random.nextInt(3)]);
    for (final (id, total, strength) in [
      (1, '10', ['5', '10/3', '20/7'][random.nextInt(3)]),
      (2, '80', '20'),
    ]) {
      _starts[id] = _f(strength) * factor.toRational();
      await diary.addMonaVial(
        id,
        total: '${Decimal.parse(total) * factor}',
        strength: '${_starts[id]!.stored}',
      );
      await diary.store.saveVial(Vial(
        id: id,
        supplyItemId: id,
        stage: VialStage.inUse,
        startStrength: _starts[id],
      ));
    }
    await diary.refresh();
    _rows = await _dump();
  }

  int get _day => random.nextInt(12);

  int get _vial => random.nextInt(3) == 0 ? 2 : 1;

  String _part(Decimal of) =>
      '${of * Decimal.fromInt(1 + random.nextInt(25)) * Decimal.parse('0.01')}';

  Future<Map<String, List<Map<String, Object?>>>> _dump() async => {
        for (final table in _tables)
          table: await db.query(table, orderBy: 'id'),
      };

  Future<(MedicationIntake, Map<int, Decimal>)?> _take() async {
    final id = _vial;
    final item = diary.item(id);
    if (item.remainingDose == Decimal.zero) return null;
    final other = diary.item(3 - id);
    final dose = Decimal.parse(_part(item.remainingDose));
    final others = {
      if (random.nextInt(4) == 0 && other.remainingDose > dose)
        other.id: dose * Decimal.parse('0.4'),
    };
    final intake = await diary.take(
      id,
      _day,
      '$dose',
      wasted: random.nextInt(3) == 0 ? '0.0${1 + random.nextInt(9)}' : null,
      deadSpace: random.nextInt(3) == 0 ? '${1 + random.nextInt(92)}' : null,
      otherVials: others,
    );
    return (intake, others);
  }

  Future<String> next() async {
    final intakes = diary.intakes.intakes;
    MedicationIntake anIntake() => intakes[random.nextInt(intakes.length)];
    switch (random.nextInt(9)) {
      case 0 || 1:
        await _take();
        return 'dose';
      case 2:
        final before = _rows;
        final taken = await _take();
        if (taken == null) return 'nothing left';
        expect(await diary.manager.undoQuickTake(taken.$1), isTrue);
        expect(await _dump(), before);
        return 'dose undone';
      case 3 when intakes.isNotEmpty:
        await diary.manager.deleteIntake(anIntake());
        return 'dose deleted';
      case 4 when intakes.isNotEmpty:
        final intake = anIntake();
        final id = random.nextBool() ? intake.medicationSupplyItemId! : _vial;
        final item = diary.item(id);
        final keepsOthers =
            random.nextBool() && id == intake.medicationSupplyItemId;
        await diary.edit(
          intake,
          vialId: id,
          on: random.nextBool() ? _day : null,
          dose: keepsOthers ? null : _part(item.totalDose),
          otherVials: keepsOthers ? null : const {},
        );
        return 'dose edited';
      case 5:
        final id = _vial;
        final adjustments = (await diary.history(id)).adjustments;
        if (adjustments.isNotEmpty && random.nextBool()) {
          await diary.store.deleteAdjustment(adjustments.first);
        } else {
          final item = diary.item(id);
          final left = item.remainingDose * Decimal.parse('0.9');
          final reason = AdjustmentReason.values[random.nextInt(3)];
          await diary.store.adjust(id,
              left: left, reason: reason, time: VialDiary.day(_day));
        }
        await diary.refresh();
        return 'adjusted';
      case 6 when intakes.isNotEmpty:
        final id = _vial;
        final asked = (await diary.history(id)).dosesWithOtherStrength;
        if (asked.isEmpty) return 'nothing to ask';
        await (random.nextBool()
            ? diary.store.keepDose(id, asked.first)
            : diary.store.keepDrawnVolume(id, asked.first));
        await diary.refresh();
        return 'answered';
      default:
        return _changeLiquid();
    }
  }

  Future<String> _changeLiquid() async {
    final id = _vial;
    final before = _rows;
    final previous = await diary.history(id);
    final volume = '${1 + random.nextInt(9)}/${1 + random.nextInt(9)}';
    final liquid = diary.liquid(id, _day, volume, id: randomId());
    final expected = previous.liquids;
    final String what;
    final VialProblem? problem;
    final List<VialLiquid> liquids;
    switch (random.nextInt(4)) {
      case 0 when expected.isNotEmpty:
        what = 'liquid deleted';
        liquids = expected.sublist(1);
        problem = await diary.store.deleteLiquid(expected.first);
      case 1 when expected.isNotEmpty:
        what = 'liquid changed';
        final changed = diary.liquid(id, _day, volume, id: expected.first.id);
        liquids = [changed, ...expected.skip(1)];
        problem = await diary.store.changeLiquid(changed);
      default:
        what = 'liquid added';
        liquids = [...expected, liquid];
        problem = await diary.store.addLiquid(liquid);
    }
    await diary.refresh();
    if (problem != null) {
      expect(await _dump(), before);
      return '$what: refused $problem';
    }
    final after = await _dump();
    expect(after['medication_intakes'], before['medication_intakes']);
    expect(after['nikki_intake_supplies'], before['nikki_intake_supplies']);
    for (final row in after['supply_items']!) {
      final was =
          before['supply_items']!.singleWhere((it) => it['id'] == row['id']);
      expect({...row}..remove('dosePerUnit'), {...was}..remove('dosePerUnit'));
    }
    final shown = previous.withLiquids(liquids).now;
    final now = (await diary.history(id)).now;
    expect((shown.amount, shown.strength), (now.amount, now.strength));

    if (what == 'liquid added' && random.nextBool()) {
      expect(await diary.deleteLiquid(liquid), isNull);
      expect(await _dump(), before);
      return 'liquid added and deleted';
    }
    return what;
  }

  Future<bool> check(String what) async {
    _rows = await _dump();
    final histories = await readVialHistories(db, {1, 2});
    for (final id in [1, 2]) {
      final item = diary.item(id);
      final stored = MedicationSupplyItemMapper.fromMap(
          _rows['supply_items']!.singleWhere((row) => row['id'] == id));
      expect(item, stored, reason: what);
      final now = histories[id]!.now;
      final counted = _count(id);
      if (counted == null) {
        expect(now.strength.problem, VialProblem.emptyWhenLiquidCame,
            reason: what);
        return false;
      }
      final (amountIn, amountOut, volumeIn, volumeOut) = counted;
      final left = item.remainingDose.toRational();
      if (amountOut > amountIn) {
        expect(left, Rational.zero, reason: what);
        return false;
      }
      expect(amountIn, amountOut + left, reason: what);
      expect(now.amount, item.remainingDose, reason: what);
      expect(now.strength.problem, isNull, reason: what);
      expect(item.dosePerUnit, now.strength.value!.stored, reason: what);
      expect(volumeIn, volumeOut + now.volume.value!, reason: what);
    }
    return true;
  }

  Iterable<Map<String, Object?>> _rowsOf(String table, String column, int id) =>
      _rows[table]!.where((row) => row[column] == id);

  (Rational, Rational, Rational, Rational)? _count(int id) {
    final item = diary.item(id);
    final liquids = _rowsOf('nikki_vial_liquids', 'vialId', id);
    final keepsStrengths = liquids.isNotEmpty ||
        _rowsOf('nikki_vials', 'id', id).single['keepsStrengths'] == 1;
    final events = <(DateTime, int, int, Rational, Rational)>[
      for (final row in liquids)
        (
          DateTime.parse('${row['time']}'),
          0,
          row['id']! as int,
          Rational.zero,
          _f(row['volume']),
        ),
    ];
    for (final row in _rowsOf('nikki_supply_adjustments', 'supplyItemId', id)) {
      expect(row['reason'], isNot('edited'));
      events.add((
        DateTime.parse('${row['dateTime']}'),
        1,
        row['id']! as int,
        -_f(row['change']),
        Rational.zero,
      ));
    }
    for (final part in _rowsOf('nikki_intake_supplies', 'supplyItemId', id)) {
      final row = {
        ..._rowsOf('medication_intakes', 'id', part['intakeId']! as int).single,
        ...part,
      };
      var lost = Rational.zero;
      if (row['id'] == row['intakeId']) {
        lost = _f(row['wastedAmount'] ?? '0');
        if (row['deadSpace'] case final String raw) {
          lost += _f((jsonDecode(raw) as Map)['value']) * _f('1/1000');
        }
      }
      events.add((
        DateTime.parse('${row['takenDateTime']}'),
        2,
        row['id']! as int,
        _f(row['amount']) +
            lost *
                (!keepsStrengths ? _f(item.dosePerUnit) : _f(row['strength'])),
        Rational.zero,
      ));
    }
    events.sort((a, b) => a.$1 != b.$1
        ? a.$1.compareTo(b.$1)
        : a.$2 != b.$2
            ? a.$2.compareTo(b.$2)
            : a.$3.compareTo(b.$3));

    var strength = _starts[id]!;
    var amount = item.totalDose.toRational();
    var volume = amount / strength;
    var (amountOut, volumeIn, volumeOut) =
        (Rational.zero, volume, Rational.zero);
    for (final (_, _, _, out, added) in events) {
      if (added > Rational.zero) {
        if (amount <= Rational.zero) return null;
        volume += added;
        volumeIn += added;
        strength = amount / volume;
      }
      amount -= out;
      amountOut += out;
      volume -= out / strength;
      volumeOut += out / strength;
    }
    return (item.totalDose.toRational(), amountOut, volumeIn, volumeOut);
  }
}
