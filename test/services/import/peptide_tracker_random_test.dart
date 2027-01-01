import 'dart:math';

import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/peptide_tracker.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../diary.dart';
import 'peptide_tracker_exports.dart';

const _zones = [
  'Europe/Berlin',
  'America/New_York',
  'Asia/Kolkata',
  'Australia/Sydney',
  'America/Sao_Paulo',
];

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  initializeDateFormatting();

  for (var seed = 0; seed < 24; seed++) {
    test('a random diary comes in whole, $seed', () async {
      SharedPreferences.setMockInitialValues({});
      final random = Random(seed);
      final db = await AppDatabase.getInstance().database;
      final preferences = await PreferencesService.init();
      final diary = _Diary(random);

      Future<Merge> prepare() async {
        final incoming = await const PeptideTracker()
            .read(asExport(diary.export(random)), dayStart: 240);
        expect(incoming!.questions.where((it) => it.id.startsWith('vial')),
            isEmpty);
        for (final section in incoming.sections) {
          expect(section.read, section.inFile, reason: section.name);
        }
        return Merge.prepare(db, 'peptide_tracker', incoming.rows);
      }

      for (var round = 0; round < 3; round++) {
        final merge = await prepare();
        await merge.apply({
          for (final row in merge.rows)
            if (row.state == MergeState.changed) row,
        }, preferences);
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        await diary.expectIn(db);

        final before = await db.dump();
        final again = await prepare();
        expect({
          for (final row in again.rows)
            if (row.state != MergeState.present)
              '${row.table} ${row.state.name} ${row.differences}',
        }, isEmpty);
        await again.apply({}, preferences);
        expect(await db.dump(), before);
        diary.goOn(random);
      }
    });
  }
}

/// @agent claude-opus-5-6
class _Vial {
  final int number;
  final Decimal amount;
  final Decimal liquid;
  final DateTime mixed;
  final bool isShown;
  Decimal corrected = Decimal.zero;

  _Vial(this.number, this.amount, this.liquid, this.mixed, this.isShown);

  String get label => 'Vial $number';
}

/// @agent claude-opus-5-6
class _Given {
  final _Course course;
  DateTime wall;
  final DateTime? planned;
  final _Vial vial;
  Decimal volume;
  final String site;
  final String? notes;
  final Duration offset;
  final String zone;

  _Given(this.course, this.wall, this.planned, this.vial, this.volume,
      this.site, this.notes, this.offset, this.zone);

  Decimal get amount => (volume.toRational() *
          vial.amount.toRational() /
          vial.liquid.toRational())
      .toDecimal(scaleOnInfinitePrecision: 9);

  DateTime get utc =>
      DateTime.utc(wall.year, wall.month, wall.day, wall.hour, wall.minute)
          .subtract(offset);
}

/// @agent claude-opus-5-6
class _Course {
  final String compound;
  final String person;
  final DateTime starts;
  final DateTime? ends;
  final Set<int> weekdays;
  final int daysOn;
  final int daysOff;
  final DateTime countingFrom;
  final List<(int, int)> times;
  final Decimal volume;
  final List<_Vial> vials = [];
  final List<(DateTime, DateTime?)> pauses = [];
  final List<DateTime> skipped = [];
  final List<DateTime> missed = [];

  _Course({
    required this.compound,
    required this.person,
    required this.starts,
    required this.ends,
    required this.weekdays,
    required this.daysOn,
    required this.daysOff,
    required this.countingFrom,
    required this.times,
    required this.volume,
  });

  bool isDueOn(DateTime day) {
    if (day.isBefore(starts) || (ends != null && day.isAfter(ends!))) {
      return false;
    }
    if (weekdays.isNotEmpty) return weekdays.contains(day.weekday);
    return _daysBetween(countingFrom, day) % (daysOn + daysOff) < daysOn;
  }

  Iterable<DateTime> dueBefore(DateTime end) sync* {
    for (var day = starts;
        day.isBefore(end);
        day = DateTime(day.year, day.month, day.day + 1)) {
      if (!isDueOn(day)) continue;
      for (final (hour, minute) in times) {
        final due = DateTime(day.year, day.month, day.day, hour, minute);
        final logical = due.subtract(const Duration(hours: 4));
        final date = DateTime(logical.year, logical.month, logical.day);
        final isPaused = pauses.any((pause) =>
            !date.isBefore(pause.$1) &&
            (pause.$2 == null || date.isBefore(pause.$2!)));
        if (!isPaused) yield due;
      }
    }
  }
}

/// @agent claude-opus-5-6
int _daysBetween(DateTime from, DateTime to) =>
    (DateTime.utc(to.year, to.month, to.day)
            .difference(DateTime.utc(from.year, from.month, from.day))
            .inDays)
        .toInt();

/// @agent claude-opus-5-6
class _Diary {
  final tz.Location zone;
  final courses = <_Course>[];
  final given = <_Given>[];
  final sites = ['Left Thigh', 'Right Abdomen', 'Belly', 'Hüfte "links"'];
  var _vials = 0;
  DateTime _until = DateTime(2026, 4, 20);

  _Diary(Random random)
      : zone = tz.getLocation(_zones[random.nextInt(_zones.length)]) {
    for (var i = 0; i < 3 + random.nextInt(3); i++) {
      final starts = DateTime(2026, 2, 1 + random.nextInt(40));
      final isWeekly = random.nextBool();
      final daysOn = 1 + random.nextInt(5);
      courses.add(_Course(
        compound: 'Compound $i',
        person: i == 2 ? 'Kim' : 'Robin',
        starts: starts,
        ends: random.nextInt(4) == 0
            ? DateTime(starts.year, starts.month, starts.day + 50)
            : null,
        weekdays: isWeekly
            ? {for (var n = 0; n < 4; n++) 1 + random.nextInt(7)}
            : const {},
        daysOn: daysOn,
        daysOff: 1 + random.nextInt(4),
        countingFrom: DateTime(
            starts.year, starts.month, starts.day - random.nextInt(daysOn)),
        times: [
          if (isWeekly && random.nextInt(3) == 0) (1, 15),
          (8, 30),
          if (random.nextBool()) (21, 0),
        ],
        volume: _tenths(1 + random.nextInt(3)),
      ));
    }
    for (final course in courses) {
      if (random.nextInt(3) == 0) {
        final from = DateTime(
            course.starts.year, course.starts.month, course.starts.day + 10);
        course.pauses
            .add((from, DateTime(from.year, from.month, from.day + 9)));
      }
      _mix(course, course.starts, random);
    }
    _log(random, DateTime(2026));
  }

  static Decimal _tenths(int count) => Decimal.fromInt(count).shift(-1);

  void _mix(_Course course, DateTime day, Random random) {
    final date = DateTime(day.year, day.month, day.day);
    course.vials.add(_Vial(
      ++_vials,
      Decimal.fromInt(3 + random.nextInt(10)),
      Decimal.fromInt(3 + random.nextInt(4)),
      date,
      true,
    ));
  }

  Decimal _left(_Vial vial) => given.fold(vial.liquid + vial.corrected,
      (left, it) => identical(it.vial, vial) ? left - it.volume : left);

  (Duration, String) _zoneAt(DateTime wall) {
    final at = tz.TZDateTime(
        zone, wall.year, wall.month, wall.day, wall.hour, wall.minute);
    final minutes = at.timeZoneOffset.inMinutes;
    final sign = minutes < 0 ? '-' : '+';
    final rest = minutes.abs() % 60;
    return (
      at.timeZoneOffset,
      'GMT$sign${minutes.abs() ~/ 60}${rest == 0 ? '' : ':$rest'}',
    );
  }

  String _shown(DateTime wall, {bool has24Hours = false}) =>
      shown(wall, zone: _zoneAt(wall).$2, has24Hours: has24Hours);

  void _give(_Course course, DateTime wall, DateTime? planned, Random random) {
    if (_left(course.vials.last) < course.volume) _mix(course, wall, random);
    final (offset, name) = _zoneAt(wall);
    given.add(_Given(
      course,
      wall,
      planned,
      course.vials.last,
      course.volume,
      sites[random.nextInt(sites.length)],
      random.nextInt(4) == 0 ? 'note ${random.nextInt(9)}' : null,
      offset,
      name,
    ));
  }

  void _log(Random random, DateTime from) {
    for (final course in courses) {
      for (final due
          in course.dueBefore(_until).where((it) => !it.isBefore(from))) {
        switch (random.nextInt(12)) {
          case 0:
            course.skipped.add(due);
          case 1:
            course.missed.add(due);
          default:
            _give(course, due.add(Duration(minutes: random.nextInt(50))), due,
                random);
        }
      }
      if (random.nextInt(3) == 0) {
        _give(
            course,
            DateTime(_until.year, _until.month, _until.day - 1, 14,
                random.nextInt(60)),
            null,
            random);
      }
    }
  }

  void goOn(Random random) {
    final from = _until;
    _until = DateTime(from.year, from.month, from.day + 21);
    _log(random, from);
    for (var i = 0; i < 4; i++) {
      final it = given[random.nextInt(given.length)];
      if (_left(it.vial) >= _tenths(1)) it.volume += _tenths(1);
    }
    final vial = given[random.nextInt(given.length)].vial;
    if (_left(vial) >= _tenths(1)) vial.corrected -= _tenths(1);
  }

  Map<String, Object?> export(Random random) {
    final has24Hours = random.nextBool();
    List<T> mixed<T>(Iterable<T> rows) => rows.toList()..shuffle(random);
    String time((int, int) it) => has24Hours
        ? '${it.$1}:${'${it.$2}'.padLeft(2, '0')}'
        : shownTime(it.$1, it.$2);
    return anExport(
      timezone: zone.name,
      exportedAt: _shown(_until.add(const Duration(minutes: 30))),
      plans: mixed([
        for (final course in courses)
          aPlan(
            compound: course.compound,
            person: course.person,
            added: _shown(course.starts.add(const Duration(hours: 7))),
            lastUpdated: _shown(_until),
            dosing: [
              aDosing(
                pattern: course.weekdays.isEmpty ? 'Cycle' : 'Weekdays',
                weekdays: [
                  for (final day in course.weekdays)
                    const [
                      'Monday',
                      'Tuesday',
                      'Wednesday',
                      'Thursday',
                      'Friday',
                      'Saturday',
                      'Sunday',
                    ][day - 1],
                ],
                daysOn: course.weekdays.isEmpty ? course.daysOn : null,
                daysOff: course.weekdays.isEmpty ? course.daysOff : null,
                countingFrom: shownDate(course.countingFrom),
                times: mixed([for (final it in course.times) time(it)]),
                starts: shownDate(course.starts),
                ends: course.ends == null ? null : shownDate(course.ends!),
                amount: '1',
              ),
            ],
          ),
      ]),
      changes: mixed([
        for (final course in courses)
          for (final (from, to) in course.pauses) ...[
            aChange(
                compound: course.compound,
                person: course.person,
                to: 'Paused',
                changed: _shown(from.add(const Duration(hours: 5)),
                    has24Hours: has24Hours)),
            if (to != null)
              aChange(
                  compound: course.compound,
                  person: course.person,
                  from: 'Paused',
                  to: 'Active',
                  changed: _shown(to.add(const Duration(hours: 5)),
                      has24Hours: has24Hours)),
          ],
      ]),
      planned: mixed([
        for (final it in given)
          if (it.planned case final planned?)
            aPlannedDose(_shown(planned, has24Hours: has24Hours),
                compound: it.course.compound,
                person: it.course.person,
                amount: '1'),
        for (final course in courses)
          for (final (status, days) in [
            ('Skipped', course.skipped),
            ('Missed', course.missed),
          ])
            for (final due in days)
              aPlannedDose(_shown(due, has24Hours: has24Hours),
                  compound: course.compound,
                  person: course.person,
                  amount: '1',
                  status: status),
      ]),
      doses: mixed([
        for (final it in given)
          aLoggedDose(
            shown(it.wall, zone: it.zone, has24Hours: has24Hours),
            compound: it.course.compound,
            person: it.course.person,
            label: it.vial.label,
            site: it.site,
            amount: '${it.amount}',
            drawn: '${it.volume}',
            notes: it.notes,
          ),
      ]),
      inventory: mixed([
        for (final course in courses)
          for (final vial in course.vials)
            aStoredVial(
              compound: course.compound,
              person: course.person,
              label: vial.label,
              amount: '${vial.amount}',
              liquid: '${vial.liquid}',
              left: '${_left(vial)}',
              mixed: shownDate(vial.mixed),
              opened: shownDate(vial.mixed),
              added: _shown(vial.mixed.add(Duration(minutes: vial.number))),
            ),
      ]),
      sites: mixed([for (final site in sites) aSite(site)]),
    );
  }

  Future<void> expectIn(Database db) async {
    final schedules = await db.schedules();
    final byName = {for (final it in schedules.values) it.name: it};
    expect(byName, hasLength(courses.length));
    expect(schedules, hasLength(courses.length));
    final intakes = await db.intakes();
    final supplies = {
      for (final it in (await db.supplies()).values)
        it.id: it as MedicationSupplyItem,
    };
    final owners = {
      for (final row in await db.query('nikki_owners'))
        (row['tableName'], row['rowId']): row['person'],
    };
    final kim =
        (await db.query('nikki_people', where: 'id != 0')).single['id'] as int;
    String personOf(String table, int id) =>
        switch (owners[(table, id)] ?? yourself) {
          yourself => 'Robin',
          final it when it == kim => 'Kim',
          _ => 'nobody',
        };

    expect(
      [
        for (final it in intakes.values)
          [
            it.takenDateTime!.toIso8601String(),
            it.takenTimeZone,
            it.molecule.name,
            '${it.takenDose}',
            schedules[it.scheduleId]?.name,
            supplies[it.medicationSupplyItemId]?.name,
            personOf('medication_intakes', it.id),
            it.notes,
            placementsToJson(it.placements),
          ].join('|'),
      ]..sort(),
      [
        for (final it in given)
          [
            it.utc.toIso8601String(),
            zone.name,
            it.course.compound,
            '${it.amount}',
            it.course.compound,
            it.vial.label,
            it.course.person,
            it.notes,
            placementsToJson([
              switch (it.site) {
                'Left Thigh' =>
                  const PresetPlacement(PlacementPreset.leftThigh),
                'Right Abdomen' =>
                  const PresetPlacement(PlacementPreset.rightAbdomen),
                final name => CustomPlacement(name),
              },
            ]),
          ].join('|'),
      ]..sort(),
    );

    for (final vial in courses.expand((it) => it.vials)) {
      final item = supplies.values.singleWhere((it) => it.name == vial.label);
      final strength = vial.amount.toRational() / vial.liquid.toRational();
      final left = (_left(vial).toRational() * strength).toDouble();
      expect(item.remainingDose.toDouble(), closeTo(left, 1e-9));
      final history = (await readVialHistories(db, {item.id}))[item.id]!;
      expect(history.left.toDouble(), closeTo(left, 1e-9));
      expect(
        history.drawn.toDouble(),
        closeTo(
            given
                .where((it) => identical(it.vial, vial))
                .fold(0, (sum, it) => sum + it.amount.toDouble()),
            1e-9),
      );
    }

    for (final course in courses) {
      final schedule = byName[course.compound]!;
      expect(personOf('medication_schedules', schedule.id), course.person);
      await _expectDays(db, course, schedule);
    }
  }

  Future<void> _expectDays(
      Database db, _Course course, MedicationSchedule schedule) async {
    final regimen = await readRegimen(db, schedule);
    DateTime wallOf(Date date, TimeOfDay time) => DateTime(date.year,
        date.month, date.day + (time.hour < 4 ? 1 : 0), time.hour, time.minute);
    final end = Date(year: 2026, month: 8, day: 1);
    final due = [
      for (final (date, it)
          in regimen.dosesBetween(Date(year: 2026, month: 1, day: 1), end))
        wallOf(date, it.time!),
    ]..sort();
    final expected = course
        .dueBefore(DateTime(2026, 7, 31))
        .where((it) => it.isBefore(DateTime(2026, 7, 31)))
        .toList()
      ..sort();
    if (course.ends case final ends? when !ends.isBefore(_until)) {
      due.removeWhere((it) => it.isAfter(ends.add(const Duration(days: 1))));
    }
    expect(due.where((it) => it.isBefore(DateTime(2026, 7, 31))), expected,
        reason: '${course.compound} ${regimen.changes.length}');

    final intakes =
        (await db.intakes()).values.where((it) => it.scheduleId == schedule.id);
    final records = DoseHistory(regimen, intakes).between(
        Date(year: 2026, month: 1, day: 1),
        Date(year: _until.year, month: _until.month, day: _until.day - 1));
    List<DateTime> daysOf(DoseState state) => [
          for (final it in records)
            if (it.state == state && !it.isExtra)
              if (wallOf(it.date, it.due.time!) case final wall
                  when wall.isBefore(_until))
                wall,
        ]..sort();
    final mine = given.where((it) => identical(it.course, course));
    expect(daysOf(DoseState.taken),
        mine.map((it) => it.planned).nonNulls.sorted((a, b) => a.compareTo(b)));
    expect(daysOf(DoseState.skipped),
        course.skipped.sorted((a, b) => a.compareTo(b)));
    expect(daysOf(DoseState.missed),
        course.missed.sorted((a, b) => a.compareTo(b)));
    final extra = records.where((it) => it.isExtra);
    expect(extra.length, mine.where((it) => it.planned == null).length);
    expect(extra.any((it) => it.counts), isFalse);
  }
}
