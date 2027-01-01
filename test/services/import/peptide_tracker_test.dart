import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/controllers/schedule_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/i18n/helpers/merge_row_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/nikki_schema.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/peptide_tracker.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/import/sources.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/vial_store.dart';
import 'package:mona/util/ids.dart';
import 'package:rational/rational.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../diary.dart';
import 'peptide_tracker_exports.dart';

/// @agent claude-opus-5-6
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  initializeDateFormatting();
  late Database db;
  late PreferencesService preferences;

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_timezone'),
            (_) async => {'identifier': 'Europe/Berlin'});
    SharedPreferences.setMockInitialValues({});
    LocaleSettings.setLocaleSync(AppLocale.en);
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
  });

  Future<Incoming> read(
    Map<String, Object?> export, {
    Map<String, String> answers = const {},
  }) async =>
      (await const PeptideTracker()
          .read(asExport(export), dayStart: 240, answers: answers))!;

  Future<Merge> prepare(
    Map<String, Object?> export, {
    Map<String, String> answers = const {},
  }) async =>
      Merge.prepare(
          db, 'peptide_tracker', (await read(export, answers: answers)).rows);

  Future<Merge> import(
    Map<String, Object?> export, {
    Map<String, String> answers = const {},
    bool Function(MergeRow row)? tick,
  }) async {
    final merge = await prepare(export, answers: answers);
    await merge.apply({
      if (tick != null)
        for (final row in merge.rows)
          if (row.state != MergeState.present &&
              row.state != MergeState.added &&
              tick(row))
            row,
    }, preferences);
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    return merge;
  }

  Set<(String, MergeState)> news(Merge merge) => {
        for (final row in merge.rows)
          if (row.state != MergeState.present) (row.table, row.state),
      };

  Future<Regimen> regimen([String? name]) async {
    final schedules = (await db.schedules()).values;
    return readRegimen(
        db, schedules.firstWhere((it) => name == null || it.name == name));
  }

  Future<List<MedicationIntake>> intakes() async =>
      (await db.intakes()).values.sortedBy((it) => it.takenDateTime!);

  Future<List<MedicationSupplyItem>> vials() async => [
        for (final item in (await db.supplies()).values)
          item as MedicationSupplyItem,
      ];

  Date day(int month, int day) => Date(year: 2026, month: month, day: day);

  Decimal number(String raw) => Decimal.parse(raw);

  List<(UnusedReason, String?)> unusedIn(Incoming incoming) =>
      [for (final part in incoming.unusedParts) (part.reason, part.field)];

  group('times', () {
    Future<MedicationIntake> doseAt(String taken, {String? timezone}) async {
      await import(anExport(
        timezone: timezone ?? 'Europe/Berlin',
        doses: [aLoggedDose(taken)],
      ));
      return (await intakes()).single;
    }

    for (final (shown, utc) in [
      ('Jan 5, 2026 9:10 PM GMT+1', DateTime.utc(2026, 1, 5, 20, 10)),
      ('Jan 5, 2026 21:10 GMT+1', DateTime.utc(2026, 1, 5, 20, 10)),
      ('Jan 5, 2026 9:10\u202FPM GMT+1', DateTime.utc(2026, 1, 5, 20, 10)),
      ('Jan 5, 2026, 9:10 PM CET', DateTime.utc(2026, 1, 5, 20, 10)),
      ('Jan 5, 2026 12:10 AM GMT+1', DateTime.utc(2026, 1, 4, 23, 10)),
      ('Jan 5, 2026 12:10 PM GMT+1', DateTime.utc(2026, 1, 5, 11, 10)),
      ('Jul 5, 2026 9:10 PM GMT+2', DateTime.utc(2026, 7, 5, 19, 10)),
      ('Oct 25, 2026 2:30 AM CEST', DateTime.utc(2026, 10, 25, 0, 30)),
      ('Oct 25, 2026 2:30 AM CET', DateTime.utc(2026, 10, 25, 1, 30)),
      ('Oct 25, 2026 2:30 AM GMT+2', DateTime.utc(2026, 10, 25, 0, 30)),
      ('Oct 25, 2026 2:30 AM GMT+1', DateTime.utc(2026, 10, 25, 1, 30)),
      ('Mar 29, 2026 3:30 AM GMT+2', DateTime.utc(2026, 3, 29, 1, 30)),
      ('Mar 29, 2026 1:30 AM GMT+1', DateTime.utc(2026, 3, 29, 0, 30)),
    ]) {
      test(shown, () async {
        final dose = await doseAt(shown);
        expect(dose.takenDateTime, utc);
        expect(dose.takenTimeZone, 'Europe/Berlin');
      });
    }

    test('in the zone of the account', () async {
      final dose =
          await doseAt('Jul 5, 2026 9:10 PM EDT', timezone: 'America/New_York');
      expect(dose.takenDateTime, DateTime.utc(2026, 7, 6, 1, 10));
      expect(dose.takenTimeZone, 'America/New_York');
    });

    test('both sides of the clock change in New York', () async {
      await import(anExport(timezone: 'America/New_York', doses: [
        aLoggedDose('Nov 1, 2026 1:30 AM EDT'),
        aLoggedDose('Nov 1, 2026 1:30 AM EST'),
      ]));
      expect([
        for (final it in await intakes()) it.takenDateTime
      ], [
        DateTime.utc(2026, 11, 1, 5, 30),
        DateTime.utc(2026, 11, 1, 6, 30),
      ]);
    });

    for (final zone in [null, '', 'Atlantis/Poseidonis']) {
      test('$zone is no zone', () {
        expect(
          () => read(anExport(timezone: zone)),
          throwsA(isA<FormatException>().having((it) => it.message, 'message',
              contains('Set your time zone in Peptide Tracker'))),
        );
      });
    }

    for (final shown in [
      'Feb 30, 2026 9:10 PM GMT+1',
      'Foo 5, 2026 9:10 PM GMT+1',
      'Jan 5, 2026 13:10 PM GMT+1',
      'Jan 5, 2026 9:75 PM GMT+1',
      'Jan 5, 2026',
      '2026-01-05',
    ]) {
      test('$shown is listed, not guessed', () async {
        final incoming = await read(anExport(
          doses: [aLoggedDose(shown, added: 'Jan 5, 2026 9:10 PM GMT+1')],
        ));
        expect(incoming.rows, isEmpty);
        expect(incoming.sections.single.read, 0);
        expect(unusedIn(incoming), contains((UnusedReason.unreadable, 'time')));
      });
    }

    test('before 04:00 belongs to the day before', () async {
      await import(anExport(
        plans: [
          aPlan(dosing: [
            aDosing(
                weekdays: ['Tue'], times: ['1:30 AM'], starts: 'Jan 6, 2026')
          ]),
        ],
        planned: [aPlannedDose('Jan 6, 2026 1:30 AM GMT+1')],
        doses: [aLoggedDose('Jan 6, 2026 1:40 AM GMT+1')],
      ));
      final it = await regimen();
      expect(it.schedule.startDate, day(1, 5));
      expect(
          (it.schedule.scheduling as BlocksSchedule).blocks.single.daysOfWeek,
          [DateTime.monday]);
      final dose = (await intakes()).single;
      expect(dose.scheduledDate, day(1, 5));
      expect(dose.scheduledTime, const TimeOfDay(hour: 1, minute: 30));
      expect(
        DoseHistory(it, [dose]).between(day(1, 5), day(1, 5)).single.state,
        DoseState.taken,
      );
    });
  });

  group('amounts', () {
    for (final (amount, unit, compound, stored, massUnit) in [
      ('250', 'mcg', 'Ipamorelin', '0.25', 'mg'),
      ('250', 'µg', 'Ipamorelin', '0.25', 'mg'),
      ('1', 'g', 'Glutathione', '1000', 'mg'),
      ('2', 'IU', 'Somatropin', '2', 'IU'),
      ('400', 'IU', 'Vitamin D3', '0.01', 'mg'),
      ('2', 'capsules', 'Magnesium', '2', 'pieces'),
      ('0.5', 'mL', 'Magnesium', '0.5', 'mL'),
    ]) {
      test('$amount $unit $compound', () async {
        await import(anExport(doses: [
          aLoggedDose('Jan 5, 2026 9:10 PM GMT+1',
              compound: compound, amount: amount, unit: unit),
        ]));
        final dose = (await intakes()).single;
        expect(dose.takenDose, number(stored));
        expect(dose.molecule.massUnit, massUnit);
      });
    }

    test('an ester is an ester', () async {
      await import(anExport(
        plans: [aPlan(compound: 'Testosterone Cypionate')],
        doses: [
          aLoggedDose('Jan 5, 2026 9:10 PM GMT+1',
              compound: 'Testosterone Cypionate', amount: '50'),
        ],
      ));
      final schedule = (await regimen()).schedule;
      expect(schedule.molecule, KnownMolecules.testosterone);
      expect(schedule.ester, Ester.cypionate);
      expect(schedule.name, 'Testosterone Cypionate');
      expect((await intakes()).single.ester, Ester.cypionate);
    });

    for (final raw in ['a lot', '-1', '0']) {
      test('$raw is no amount', () async {
        final incoming = await read(anExport(doses: [
          aLoggedDose('Jan 5, 2026 9:10 PM GMT+1', amount: raw),
        ]));
        expect(incoming.rows, isEmpty);
        expect(
            unusedIn(incoming), contains((UnusedReason.unreadable, 'amount')));
      });
    }
  });

  group('schedules', () {
    Future<Regimen> planned(
      List<Map<String, Object?>> dosing, {
      Map<String, Object?>? whenNeeded,
    }) async {
      await import(
          anExport(plans: [aPlan(dosing: dosing, whenNeeded: whenNeeded)]));
      return regimen();
    }

    List<(Date, String, String)> dosesOf(Regimen regimen, Date from, Date to) =>
        [
          for (final (date, due) in regimen.dosesBetween(from, to))
            (date, '${due.time?.hour}', '${due.dose}'),
        ];

    test('days of the week', () async {
      final it = await planned([aDosing()]);
      expect(dosesOf(it, day(1, 1), day(1, 13)), [
        for (final date in [5, 7, 9, 12]) (day(1, date), '21', '0.25'),
      ]);
      expect(it.state.draw, '10 units');
      expect(it.status, RegimenStatus.active);
    });

    for (final weekdays in [
      const <String>[],
      const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'],
    ]) {
      test('every day with ${weekdays.length} days', () async {
        final it = await planned([
          aDosing(
              pattern: 'Daily',
              weekdays: weekdays,
              times: ['8:00 AM', '9:00 PM']),
        ]);
        expect(dosesOf(it, day(1, 5), day(1, 7)), [
          for (final date in [5, 6])
            for (final time in ['8', '21']) (day(1, date), time, '0.25'),
        ]);
      });
    }

    test('an interval counts from its own day', () async {
      final it = await planned([
        aDosing(
            pattern: 'Interval',
            weekdays: [],
            every: 3,
            countingFrom: 'Jan 2, 2026'),
      ]);
      expect(dosesOf(it, day(1, 1), day(1, 15)), [
        for (final date in [5, 8, 11, 14]) (day(1, date), '21', '0.25'),
      ]);
    });

    test('a cycle that starts in its middle', () async {
      final it = await planned([
        aDosing(
            pattern: 'Cycle',
            weekdays: [],
            daysOn: 5,
            daysOff: 2,
            countingFrom: 'Jan 2, 2026'),
      ]);
      expect([
        for (final (date, _, _) in dosesOf(it, day(1, 1), day(1, 17))) date
      ], [
        for (final date in [5, 6, 9, 10, 11, 12, 13, 16]) day(1, date),
      ]);
    });

    test('a cycle that was set anew', () async {
      final it = await planned([
        aDosing(
            pattern: 'Cycle',
            weekdays: [],
            daysOn: 2,
            daysOff: 2,
            countingFrom: 'Jan 8, 2026'),
      ]);
      expect([
        for (final (date, _, _) in dosesOf(it, day(1, 8), day(1, 14))) date
      ], [
        for (final date in [8, 9, 12, 13]) day(1, date),
      ]);
    });

    test('blocks with their own doses', () async {
      final it = await planned([
        aDosing(
            weekdays: ['Mon'], times: ['8:00 AM'], amount: '0.1', draw: '4'),
        aDosing(weekdays: ['Thu'], amount: '0.3', draw: '12'),
      ]);
      expect(dosesOf(it, day(1, 5), day(1, 12)), [
        (day(1, 5), '8', '0.1'),
        (day(1, 8), '21', '0.3'),
      ]);
      expect(it.dosesOn(day(1, 8)).single.draw, '12 units');
    });

    test('doses before 04:00 beside later ones', () async {
      final it = await planned([
        aDosing(weekdays: ['Mon'], times: ['1:00 AM', '9:00 PM']),
      ]);
      expect(dosesOf(it, day(1, 1), day(1, 13)), [
        (day(1, 4), '1', '0.25'),
        (day(1, 5), '21', '0.25'),
        (day(1, 11), '1', '0.25'),
        (day(1, 12), '21', '0.25'),
      ]);
    });

    test('doses before 04:00 up to the last day', () async {
      final it = await planned([
        aDosing(
            weekdays: ['Mon', 'Tue'],
            times: ['1:00 AM', '9:00 PM'],
            ends: 'Jan 12, 2026'),
      ]);
      expect(dosesOf(it, day(1, 1), day(1, 31)), [
        (day(1, 4), '1', '0.25'),
        (day(1, 5), '21', '0.25'),
        (day(1, 5), '1', '0.25'),
        (day(1, 6), '21', '0.25'),
        (day(1, 11), '1', '0.25'),
        (day(1, 12), '21', '0.25'),
      ]);
      expect(it.schedule.scheduling, isA<TitrationSchedule>());
    });

    test('one after the other', () async {
      final it = await planned([
        aDosing(ends: 'Jan 18, 2026'),
        aDosing(starts: 'Jan 19, 2026', amount: '0.5', draw: '20'),
      ]);
      expect(it.schedule.dose, number('0.5'));
      expect(it.schedule.startDate, day(1, 19));
      expect(it.changes.single.date, day(1, 19));
      expect(it.changes.single.status, RegimenStatus.active);
      expect(dosesOf(it, day(1, 14), day(1, 22)), [
        (day(1, 14), '21', '0.25'),
        (day(1, 16), '21', '0.25'),
        (day(1, 19), '21', '0.5'),
        (day(1, 21), '21', '0.5'),
      ]);
    });

    test('steps still to come become steps in Nikki', () async {
      final it = await planned([
        aDosing(starts: 'Feb 23, 2026', ends: 'Mar 8, 2026'),
        aDosing(starts: 'Mar 9, 2026', amount: '0.5', draw: '20'),
      ]);
      final titration = it.schedule.scheduling as TitrationSchedule;
      expect([
        for (final step in titration.steps) (step.startWeek, '${step.dose}')
      ], [
        (1, '0.25'),
        (3, '0.5')
      ]);
      expect(dosesOf(it, day(3, 6), day(3, 10)), [
        (day(3, 6), '21', '0.25'),
        (day(3, 9), '21', '0.5'),
      ]);
      expect(it.changes, isEmpty);
    });

    test('a later rule that is no step is listed', () async {
      final incoming = await read(anExport(plans: [
        aPlan(dosing: [
          aDosing(starts: 'Feb 23, 2026', ends: 'Mar 3, 2026'),
          aDosing(starts: 'Mar 4, 2026', amount: '0.5'),
        ]),
      ]));
      expect(unusedIn(incoming), contains((UnusedReason.noPlace, 'start')));
    });

    test('an end', () async {
      final it = await planned([aDosing(ends: 'Jan 9, 2026')]);
      expect(it.state.endDate, day(1, 9));
      expect(dosesOf(it, day(1, 1), day(1, 31)), hasLength(3));
    });

    test('as needed', () async {
      final it = await planned([], whenNeeded: {
        'amount': '0.5',
        'unit': 'mg',
        'draw_amount': '20',
        'steps': const <Object?>[],
      });
      expect(it.schedule.scheduling, const AsNeededSchedule());
      expect(it.schedule.dose, number('0.5'));
      expect(it.state.draw, '20 units');
      expect(it.state.reminderOnly, isFalse);
    });

    test('a reminder without an amount', () async {
      final it = await planned([aDosing(amount: null)]);
      expect(it.state.reminderOnly, isTrue);
      expect(it.schedule.dose, Decimal.zero);
      expect(it.dosesOn(day(1, 5)).single.dose, Decimal.zero);
    });

    for (final (what, dosing, washouts) in [
      ('unknown steps', aDosing(steps: const ['later']), null),
      ('an unknown rhythm', aDosing(pattern: 'Lunar', weekdays: []), null),
      ('a break', aDosing(), const ['two weeks']),
      (
        'a cycle with early and late doses',
        aDosing(
            pattern: 'Cycle',
            weekdays: [],
            daysOn: 5,
            daysOff: 2,
            times: ['1:00 AM', '9:00 PM']),
        null,
      ),
    ]) {
      test('$what comes in as needed and says so', () async {
        final export = anExport(plans: [
          aPlan(dosing: [dosing], washouts: washouts)
        ]);
        final incoming = await read(export);
        expect(incoming.notices, contains(contains('rhythm of Ipamorelin')));
        await import(export);
        expect((await regimen()).schedule.scheduling, const AsNeededSchedule());
        expect((await regimen()).schedule.dose, number('0.25'));
      });
    }

    for (final (word, route, type) in [
      (
        'Injection (Subcutaneous)',
        AdministrationRoute.injection,
        InjectionType.subcutaneous
      ),
      (
        'Injection (Intramuscular)',
        AdministrationRoute.injection,
        InjectionType.intramuscular
      ),
      ('Intranasal', AdministrationRoute.intranasal, null),
      ('Oral', AdministrationRoute.oral, null),
    ]) {
      test('$word is known', () async {
        await import(anExport(
          plans: [aPlan(deliveryMethod: word)],
          doses: [
            aLoggedDose('Jan 5, 2026 9:10 PM GMT+1', deliveryMethod: word)
          ],
        ));
        expect((await regimen()).schedule.administrationRoute, route);
        expect((await intakes()).single.administrationRoute, route);
        expect((await intakes()).single.injectionType, type);
      });
    }

    test('an unknown way of taking is listed', () async {
      final incoming =
          await read(anExport(plans: [aPlan(deliveryMethod: 'Telepathy')]));
      expect(unusedIn(incoming),
          contains((UnusedReason.unknownWord, 'way of taking')));
    });
  });

  group('history of a schedule', () {
    test('paused, resumed and ended with reasons', () async {
      await import(anExport(
        plans: [
          aPlan(status: 'Ended', lastUpdated: 'Feb 1, 2026 9:00 AM GMT+1'),
        ],
        changes: [
          aChange(
              to: 'Ended',
              reason: 'Side effects',
              reasonText: 'too tired',
              symptoms: ['Tiredness', 'Headache'],
              changed: 'Feb 1, 2026 9:00 AM GMT+1'),
          aChange(to: 'Paused', changed: 'Jan 8, 2026 9:00 AM GMT+1'),
          aChange(
              from: 'Paused',
              to: 'Active',
              changed: 'Jan 15, 2026 9:00 AM GMT+1'),
        ],
      ));
      final it = await regimen();
      expect([
        for (final change in it.changes) (change.date, change.status)
      ], [
        (day(1, 8), RegimenStatus.paused),
        (day(1, 15), RegimenStatus.active),
        (day(2, 1), RegimenStatus.ended),
      ]);
      expect(it.changes.last.reason, 'Side effects: too tired');
      expect(it.changes.last.symptoms, 'Tiredness, Headache');
      expect([
        for (final (date, _) in it.dosesBetween(day(1, 1), day(2, 20))) date
      ], [
        for (final date in [5, 7, 16, 19, 21, 23, 26, 28, 30]) day(1, date),
      ]);
    });

    test('ended without a change ends when it was last touched', () async {
      final export = anExport(plans: [
        aPlan(status: 'Ended', lastUpdated: 'Feb 1, 2026 9:00 AM GMT+1'),
      ]);
      expect(unusedIn(await read(export)),
          contains((UnusedReason.unclear, 'time')));
      await import(export);
      expect((await regimen()).status, RegimenStatus.ended);
      expect((await regimen()).statusSince, day(2, 1));
    });

    test('paused on a day', () async {
      await import(
          anExport(plans: [aPlan(paused: 'Jan 20, 2026 9:00 AM GMT+1')]));
      expect((await regimen()).status, RegimenStatus.paused);
      expect((await regimen()).statusSince, day(1, 20));
    });

    test('past days keep the rule they had', () async {
      final wall = [
        for (var date = 5; date < 19; date++) DateTime(2026, 1, date, 8),
        for (final date in [19, 21, 23, 26, 28, 30])
          DateTime(2026, 1, date, 21),
      ];
      await import(anExport(
        plans: [
          aPlan(
            dosing: [aDosing(starts: 'Jan 19, 2026')],
            added: 'Jan 5, 2026 7:00 AM GMT+1',
          ),
        ],
        planned: [
          for (final (index, it) in wall.indexed)
            aPlannedDose(shown(it),
                amount: it.hour == 8 ? '0.1' : '0.25',
                status: index == 3 ? 'Missed' : 'Taken'),
        ],
        doses: [
          for (final (index, it) in wall.indexed)
            if (index != 3)
              aLoggedDose(shown(it.add(const Duration(minutes: 20))),
                  amount: it.hour == 8 ? '0.1' : '0.25'),
        ],
      ));
      final it = await regimen();
      expect(it.changes.single.date, day(1, 19));
      expect(it.changes.single.dose, number('0.1'));
      final records =
          DoseHistory(it, await intakes()).between(day(1, 1), day(1, 31));
      expect([for (final record in records) record.date],
          [for (final it in wall) day(1, it.day)]);
      expect(records.map((it) => it.state).toList()..removeAt(3),
          everyElement(DoseState.taken));
      expect(records[3].state, DoseState.missed);
      expect(records.any((it) => it.isExtra), isFalse);
    });

    test('a file that only keeps taken doses does not bend the rule', () async {
      await import(anExport(
        plans: [aPlan()],
        planned: [
          for (final date in [5, 9, 12])
            aPlannedDose('Jan $date, 2026 9:00 PM GMT+1'),
        ],
        doses: [
          for (final date in [5, 9, 12])
            aLoggedDose('Jan $date, 2026 9:00 PM GMT+1'),
        ],
      ));
      final it = await regimen();
      expect(it.changes, isEmpty);
      expect(
        DoseHistory(it, await intakes())
            .between(day(1, 5), day(1, 12))
            .map((it) => it.state),
        [
          DoseState.taken,
          DoseState.missed,
          DoseState.taken,
          DoseState.taken,
        ],
      );
    });
  });

  group('doses', () {
    test('keep what was entered', () async {
      await import(anExport(
        plans: [aPlan()],
        doses: [
          aLoggedDose('Jan 5, 2026 9:10 PM GMT+1',
              site: 'Left Thigh', syringe: '0.5', notes: 'stung a bit'),
        ],
      ));
      final dose = (await intakes()).single;
      expect(dose.notes, 'stung a bit');
      expect(
          dose.placements, const [PresetPlacement(PlacementPreset.leftThigh)]);
      expect(dose.scheduleId, (await regimen()).schedule.id);
      expect((await db.query('nikki_intake_details')).single['syringe'],
          SyringeSize.units50.name);
    });

    test('tell the kind of injection when the schedule does not', () async {
      for (final (i, (plan, kinds, type, doseTypes)) in const [
        (
          'Injection (Intramuscular)',
          ['Injection (Subcutaneous)', ''],
          'intramuscular',
          ['subcutaneous', 'intramuscular'],
        ),
        (
          'Injection',
          ['Injection (Intramuscular)', 'Injection (Subcutaneous)'],
          'subcutaneous',
          ['intramuscular', 'subcutaneous'],
        ),
        ('Injection', ['Injection', ''], null, [null, null]),
        ('Oral', ['Oral', ''], null, [null, null]),
      ].indexed) {
        final name = 'Plan $i';
        final incoming = await read(anExport(
          plans: [aPlan(name: name, deliveryMethod: plan)],
          doses: [
            for (final (day, kind) in kinds.indexed)
              aLoggedDose('Jan ${5 + day}, 2026 9:10 PM GMT+1',
                  plan: name, deliveryMethod: kind, kind: null, drawn: null),
          ],
        ));
        List<Map<String, Object?>> valuesOf(String table) => [
              for (final row in incoming.rows)
                if (row.table == table) row.values,
            ];
        final state = valuesOf('nikki_schedule_states').single;
        expect(state['injectionType'], type, reason: '$plan $kinds');
        expect(state.containsKey('injectionType'), type != null);
        expect(
          [
            for (final dose in valuesOf('medication_intakes'))
              dose['injectionType'],
          ],
          doseTypes,
          reason: '$plan $kinds',
        );
      }
    });

    test('bring the colors that Nikki has', () async {
      for (final (color, stored) in const [
        ('Blue', 'blue'),
        (' turquoise ', 'teal'),
        ('violet', 'purple'),
        ('plaid', null),
        ('#00ff00', null),
        (null, null),
      ]) {
        final incoming = await read(anExport(plans: [aPlan(color: color)]));
        final state = incoming.rows
            .singleWhere((it) => it.table == 'nikki_schedule_states')
            .values;
        expect(state['color'], stored, reason: '$color');
        expect(state.containsKey('color'), stored != null);
        expect(incoming.unusedParts.map((it) => it.field).contains('color'),
            color != null && stored == null);
      }
    });

    test('belong to the planned dose they were logged for', () async {
      await import(anExport(
        plans: [aPlan()],
        planned: [
          aPlannedDose('Jan 5, 2026 9:00 PM GMT+1'),
          aPlannedDose('Jan 7, 2026 9:00 PM GMT+1',
              status: 'Skipped', reason: 'Sick', reasonText: 'a cold'),
          aPlannedDose('Jan 9, 2026 9:00 PM GMT+1'),
        ],
        doses: [
          aLoggedDose('Jan 6, 2026 11:00 AM GMT+1'),
          aLoggedDose('Jan 10, 2026 9:00 AM GMT+1'),
          aLoggedDose('Jan 7, 2026 10:00 AM GMT+1', amount: '0.1'),
        ],
      ));
      final records = DoseHistory(await regimen(), await intakes())
          .between(day(1, 5), day(1, 10));
      expect([
        for (final it in records) (it.date, it.state, it.isExtra, it.counts),
      ], [
        (day(1, 5), DoseState.taken, false, true),
        (day(1, 7), DoseState.taken, true, false),
        (day(1, 7), DoseState.skipped, false, true),
        (day(1, 9), DoseState.taken, false, true),
      ]);
      expect(records[2].skipped!.reason, 'Sick: a cold');
    });

    test('of the planned amount come before nearer ones of another', () async {
      await import(anExport(
        plans: [aPlan()],
        planned: [aPlannedDose('Jan 5, 2026 9:00 PM GMT+1')],
        doses: [
          aLoggedDose('Jan 5, 2026 8:55 PM GMT+1', amount: '0.1', drawn: null),
          aLoggedDose('Jan 5, 2026 9:30 PM GMT+1'),
        ],
      ));
      expect([
        for (final it in await intakes()) ('${it.takenDose}', it.scheduledDate),
      ], [
        ('0.1', null),
        ('0.25', day(1, 5)),
      ]);
    });

    test('planned but without a dose are listed', () async {
      final incoming = await read(anExport(
        plans: [aPlan()],
        planned: [aPlannedDose('Jan 5, 2026 9:00 PM GMT+1')],
      ));
      expect(unusedIn(incoming), contains((UnusedReason.noDose, null)));
      expect(incoming.sections.last.read, 0);
    });

    test('with an unknown status are listed', () async {
      final incoming = await read(anExport(
        plans: [aPlan()],
        planned: [
          aPlannedDose('Jan 5, 2026 9:00 PM GMT+1', status: 'Rescheduled')
        ],
      ));
      expect(
          unusedIn(incoming), contains((UnusedReason.unknownWord, 'status')));
    });

    test('the same twice stays twice', () async {
      final export = anExport(doses: [
        for (var i = 0; i < 2; i++) aLoggedDose('Jan 5, 2026 9:10 PM GMT+1'),
      ]);
      await import(export);
      expect(await intakes(), hasLength(2));
      expect(news(await prepare(export)), isEmpty);
    });

    test('of two schedules with one name go to the one that ran', () async {
      await import(anExport(
        plans: [
          aPlan(
              status: 'Ended',
              lastUpdated: 'Jan 18, 2026 9:00 AM GMT+1',
              dosing: [aDosing(ends: 'Jan 18, 2026')]),
          aPlan(
              added: 'Jan 26, 2026 9:00 AM GMT+1',
              dosing: [aDosing(starts: 'Jan 26, 2026', amount: '0.5')]),
        ],
        doses: [
          aLoggedDose('Jan 5, 2026 9:10 PM GMT+1'),
          aLoggedDose('Jan 26, 2026 9:10 PM GMT+1', amount: '0.5'),
        ],
      ));
      final schedules = await db.schedules();
      expect([
        for (final it in await intakes()) schedules[it.scheduleId]!.dose,
      ], [
        number('0.25'),
        number('0.5')
      ]);
    });

    test('that fit no schedule come in without one', () async {
      final export = anExport(
          doses: [aLoggedDose('Jan 5, 2026 9:10 PM GMT+1', plan: 'Gone')]);
      expect(unusedIn(await read(export)),
          contains((UnusedReason.unclear, 'schedule')));
      await import(export);
      expect((await intakes()).single.scheduleId, isNull);
    });
  });

  group('vials', () {
    Future<VialHistory> history(int id) async =>
        (await readVialHistories(db, {id}))[id]!;

    test('what is left is what the file says', () async {
      await import(anExport(
        doses: [
          aLoggedDose('Jan 5, 2026 9:10 PM GMT+1'),
          aLoggedDose('Jan 7, 2026 9:10 PM GMT+1'),
        ],
        inventory: [aStoredVial(left: '1.5')],
      ));
      final vial = (await vials()).single;
      expect(vial.remainingDose, number('3.75'));
      expect(vial.dosePerUnit, number('2.5'));
      final it = await history(vial.id);
      expect(it.left, number('3.75'));
      expect(it.drawn, number('0.5'));
      expect(it.now.volume.value, Rational.parse('1.5'));
      expect([for (final dose in await intakes()) dose.medicationSupplyItemId],
          [vial.id, vial.id]);

      await settleStock(db, {vial.id});
      expect((await vials()).single.remainingDose, number('3.75'));
    });

    test('a dose taken afterwards is drawn from it', () async {
      final export = anExport(
        doses: [aLoggedDose('Jan 5, 2026 9:10 PM GMT+1')],
        inventory: [aStoredVial(left: '1.5')],
      );
      await import(export);
      final vial = (await vials()).single;
      await db.insert(
        'medication_intakes',
        (await intakes())
            .single
            .copyWith(
                id: randomId(), takenDateTime: DateTime.utc(2026, 3, 2, 20))
            .toMap(),
      );
      await settleStock(db, {vial.id});
      expect((await vials()).single.remainingDose, number('3.5'));
      expect(news(await prepare(export)), isEmpty);
    });

    test('an unknown rest is what the doses leave', () async {
      final export = anExport(
        doses: [aLoggedDose('Jan 5, 2026 9:10 PM GMT+1')],
        inventory: [aStoredVial(left: null)],
      );
      expect(unusedIn(await read(export)),
          contains((UnusedReason.unanswered, 'what is left')));
      await import(export);
      expect((await vials()).single.remainingDose, number('4.75'));
      expect(await db.query('nikki_supply_adjustments'), isEmpty);
    });

    test('strength that never ends', () async {
      await import(anExport(
          inventory: [aStoredVial(amount: '10', liquid: '3', left: '3')]));
      final vial = (await vials()).single;
      expect(vial.usedDose, Decimal.zero);
      expect((await history(vial.id)).startStrength,
          Rational(BigInt.from(10), BigInt.from(3)));
      await settleStock(db, {vial.id});
      expect((await vials()).single.remainingDose, Decimal.fromInt(10));
    });

    test('without a mixing day keep their strength', () async {
      await import(anExport(inventory: [
        aStoredVial(amount: '10', liquid: '3', left: '3', mixed: null),
      ]));
      final vial = (await vials()).single;
      expect(await db.query('nikki_vial_liquids'), isEmpty);
      expect((await history(vial.id)).startStrength,
          Rational(BigInt.from(10), BigInt.from(3)));
    });

    test('details, blend, pack and bottle', () async {
      const bought = 'Jan 2, 2026 8:00 AM GMT+1';
      await import(anExport(
        inventory: [
          aStoredVial(
            compound: 'CJC/Ipa',
            label: 'Blue cap',
            amount: '10',
            components: [
              {'compound': 'CJC-1295', 'amount': '4', 'unit': 'mg'},
              {'compound': 'Ipamorelin', 'amount': '6000', 'unit': 'mcg'},
            ],
            brand: 'Nordlab',
            lot: 'N-12',
            pharmacy: 'Corner',
            syringe: '1',
            expires: 'Jun 1, 2027',
            liquidLabel: 'Kitchen',
            batchAdded: bought,
          ),
        ],
        liquids: [aLiquid(label: 'Kitchen', brand: null)],
        batches: [
          aStoredBatch(
              kind: 'Vial',
              compound: 'CJC/Ipa',
              brand: 'Nordlab',
              lot: 'N-12',
              notes: 'from the fair',
              added: bought),
        ],
      ));
      final item = (await vials()).single;
      expect(item.name, 'Blue cap');
      expect(item.molecule.name, 'CJC/Ipa');
      final vial = Vial.fromMap((await db.query('nikki_vials')).single);
      expect([for (final part in vial.parts) ('${part.amount}', part.compound)],
          [('4', 'CJC-1295'), ('6', 'Ipamorelin')]);
      expect(vial.brand, 'Nordlab');
      expect(vial.lot, 'N-12');
      expect(vial.pharmacy, 'Corner');
      expect(vial.syringe, SyringeSize.units100);
      expect(vial.expiresOn, Date(year: 2027, month: 6));
      expect(vial.openedOn, day(1, 4));
      final batch = (await db.query('nikki_batches')).single;
      expect(vial.batchId, batch['id']);
      expect(batch['name'], 'Nordlab CJC/Ipa N-12');
      expect(batch['note'], 'from the fair');
      final bottle = (await db.query('nikki_mixing_liquids')).single;
      expect(bottle['brand'], 'Kitchen');
      expect((await db.query('nikki_vial_liquids')).single['bottleId'],
          bottle['id']);
    });

    test('a blend becomes a compound with its shares', () async {
      final blend = anExport(inventory: [
        aStoredVial(
          compound: 'CJC/Ipa',
          amount: '10',
          components: [
            {'compound': 'CJC-1295', 'amount': '4', 'unit': 'mg'},
            {'compound': 'Ipamorelin', 'amount': '6000', 'unit': 'mcg'},
          ],
        ),
        aStoredVial(
          compound: 'Wolverine Blend',
          label: 'Second',
          amount: '10',
          components: [
            {'compound': 'TB-500', 'amount': '4', 'unit': 'mg'},
            {'compound': 'BPC-157', 'amount': '6', 'unit': 'mg'},
          ],
        ),
      ]);
      List<(String, String)> shares(String key) => [
            for (final part in preferences.compoundByName(key)!.parts)
              (part.normalizedCompound, '${part.amount}'),
          ];
      await import(blend);
      expect(shares('cjc/ipa'), [('cjc-1295', '4'), ('ipamorelin', '6')]);
      expect(shares('wolverine blend'), [('bpc-157', '6'), ('tb-500', '4')]);

      await preferences
          .saveCompound(preferences.compoundByName('cjc/ipa')!.copyWith(parts: [
        CompoundPart(compound: 'CJC-1295', amount: Decimal.fromInt(5)),
        CompoundPart(compound: 'Ipamorelin', amount: Decimal.fromInt(5)),
      ]));
      final before = await db.query('nikki_vials', columns: ['id', 'parts']);
      await import(blend);
      expect(shares('cjc/ipa'), [('cjc-1295', '5'), ('ipamorelin', '5')]);
      expect(await db.query('nikki_vials', columns: ['id', 'parts']), before);

      await preferences.saveCompound(
          Compound(name: 'CJC/Ipa', key: 'cjc/ipa', rawUnit: 'mg'));
      await import(blend);
      expect(shares('cjc/ipa'), [('cjc-1295', '4'), ('ipamorelin', '6')]);
    });

    test('parts that do not add up are listed', () async {
      final incoming = await read(anExport(inventory: [
        aStoredVial(components: [
          {'compound': 'A', 'amount': '4', 'unit': 'mg'},
          {'compound': 'B', 'amount': '4', 'unit': 'mg'},
        ]),
      ]));
      expect(
          unusedIn(incoming), contains((UnusedReason.unclear, 'ingredients')));
    });

    test('other containers are listed', () async {
      final incoming =
          await read(anExport(inventory: [aStoredVial(kind: 'Nasal spray')]));
      expect(incoming.rows, isEmpty);
      expect(unusedIn(incoming), [(UnusedReason.unknownShape, null)]);
      expect(incoming.sections.single.read, 0);
    });

    group('that could be the one', () {
      final export = anExport(
        doses: [
          for (final date in [20, 22])
            aLoggedDose('Jan $date, 2026 9:10 PM GMT+1', drawn: null),
        ],
        inventory: [
          aStoredVial(label: 'First', left: '1'),
          aStoredVial(
              label: 'Second', mixed: 'Jan 10, 2026', opened: 'Jan 10, 2026'),
        ],
      );

      test('are asked for', () async {
        final incoming = await read(export);
        final question = incoming.questions.single;
        expect(question.answerLabel, "I don't know");
        expect(question.hint, '2 doses, Jan 20, 2026 – Jan 22, 2026');
        expect([
          for (final option in question.options) option.label
        ], [
          'First, mixed on Jan 4, 2026, 1\u00A0mL left',
          'Second, mixed on Jan 10, 2026, 1.5\u00A0mL left',
          "I don't know",
        ]);
        await import(export);
        expect((await intakes()).map((it) => it.medicationSupplyItemId),
            [null, null]);
      });

      test('are taken as answered, without touching what is left', () async {
        final question = (await read(export)).questions.single;
        await import(export, answers: {question.id: question.options[1].value});
        final second = (await vials()).singleWhere((it) => it.name == 'Second');
        expect((await intakes()).map((it) => it.medicationSupplyItemId),
            [second.id, second.id]);
        expect(second.remainingDose, number('3.75'));
      });

      test('are the same ones in a newer file', () async {
        final question = (await read(export)).questions.single;
        final answers = {question.id: question.options[1].value};
        await import(export, answers: answers);
        final newer = {
          ...export,
          'inventory': [
            aStoredVial(
                label: 'Second',
                left: '0.2',
                mixed: 'Jan 10, 2026',
                opened: 'Jan 10, 2026'),
            aStoredVial(compound: 'Semaglutide'),
            aStoredVial(label: 'First', left: '0.9'),
          ],
        };
        expect(
            (await read(newer, answers: answers)).questions.single.answerLabel,
            startsWith('Second'));
        final merge = await prepare(newer, answers: answers);
        expect(news(merge), {
          ('supply_items', MergeState.added),
          ('supply_items', MergeState.changed),
          ('nikki_vials', MergeState.added),
          ('nikki_vial_liquids', MergeState.added),
        });
      });

      test('can be answered later', () async {
        await import(export);
        final question = (await read(export)).questions.single;
        final answers = {question.id: question.options[1].value};
        final merge = await import(export, answers: answers, tick: (_) => true);
        expect(news(merge), {('medication_intakes', MergeState.changed)});
        final second = (await vials()).singleWhere((it) => it.name == 'Second');
        expect(second.remainingDose, number('3.75'));
        expect((await readVialHistories(db, {second.id}))[second.id]!.drawn,
            number('0.5'));
        await settleStock(db, {second.id});
        expect(
            (await db.supplies())[second.id],
            isA<MedicationSupplyItem>()
                .having((it) => it.remainingDose, 'left', number('3.75')));
        expect(news(await prepare(export, answers: answers)), isEmpty);
      });
    });

    test('are told apart by label, day, strength, use and person', () async {
      await import(
        anExport(
          doses: [
            aLoggedDose('Jan 20, 2026 9:00 PM GMT+1', label: 'Named'),
            aLoggedDose('Jan 5, 2026 9:00 PM GMT+1', notes: 'early'),
            aLoggedDose('Jan 21, 2026 9:00 PM GMT+1', drawn: '0.05'),
            aLoggedDose('Jan 22, 2026 9:00 PM GMT+1', person: 'Kim'),
          ],
          inventory: [
            aStoredVial(label: 'Old'),
            aStoredVial(
                label: 'Named', mixed: 'Jan 19, 2026', opened: 'Jan 19, 2026'),
            aStoredVial(
                label: 'Strong',
                liquid: '1',
                left: '0.5',
                mixed: 'Jan 19, 2026',
                opened: 'Jan 19, 2026'),
            aStoredVial(label: 'Theirs', person: 'Kim'),
          ],
        ),
      );
      final names = {for (final it in await vials()) it.id: it.name};
      expect([
        for (final it in await intakes()) names[it.medicationSupplyItemId],
      ], [
        'Old',
        'Named',
        'Strong',
        'Theirs'
      ]);
    });

    test('a full one cannot be the one', () async {
      final export = anExport(
        doses: [aLoggedDose('Jan 20, 2026 9:10 PM GMT+1')],
        inventory: [
          aStoredVial(label: 'Used'),
          aStoredVial(label: 'Full', left: '2'),
        ],
      );
      expect((await read(export)).questions, isEmpty);
      await import(export);
      final names = {for (final it in await vials()) it.id: it.name};
      expect(names[(await intakes()).single.medicationSupplyItemId], 'Used');
    });

    test('two for one dose', () async {
      final export = anExport(
        doses: [
          aLoggedDose('Jan 20, 2026 9:00 PM GMT+1',
              label: 'Old',
              amount: '0.5',
              drawn: '0.06',
              secondLabel: 'New',
              secondDrawn: '0.07'),
        ],
        inventory: [
          aStoredVial(label: 'Old', left: '0'),
          aStoredVial(
              label: 'New',
              liquid: '1',
              left: '0.93',
              mixed: 'Jan 20, 2026',
              opened: 'Jan 20, 2026'),
        ],
      );
      await import(export);
      final byName = {for (final it in await vials()) it.name: it};
      expect(byName['Old']!.remainingDose, Decimal.zero);
      expect(byName['New']!.remainingDose, number('4.65'));
      final parts = [
        for (final row
            in await db.query('nikki_intake_supplies', orderBy: 'amount'))
          IntakeSupply.fromMap(row),
      ];
      expect([
        for (final it in parts) (it.supplyItemId, '${it.amount}')
      ], [
        (byName['Old']!.id, '0.15'),
        (byName['New']!.id, '0.35'),
      ]);
      await settleStock(db, {for (final it in byName.values) it.id});
      expect([for (final it in await vials()) '${it.remainingDose}']..sort(),
          ['0', '4.65']);
      expect(news(await prepare(export)), isEmpty);
    });

    test('a powder that was mixed since stays one vial', () async {
      await import(anExport(inventory: [aPowder(brand: 'Nordlab')]));
      final powder = (await db.query('nikki_vials')).single;
      expect(powder['stage'], 'powder');
      expect(await db.supplies(), isEmpty);

      final later = anExport(inventory: [
        aStoredVial(
            brand: 'Nordlab', mixed: 'Feb 2, 2026', opened: 'Feb 2, 2026'),
      ]);
      await import(later);
      final vial = Vial.fromMap((await db.query('nikki_vials')).single);
      expect(vial.id, powder['id']);
      expect(vial.supplyItemId, powder['id']);
      expect(vial.stage, VialStage.inUse);
      expect((await vials()).single.remainingDose, number('3.75'));
      expect(news(await prepare(later)), isEmpty);
    });

    test('a powder mixed in Nikki is left alone', () async {
      final export = anExport(inventory: [aPowder()]);
      await import(export);
      final powder = Vial.fromMap((await db.query('nikki_vials')).single);
      await VialStore(db).mix(
        powder,
        [
          VialLiquid(
              id: randomId(),
              vialId: powder.id,
              volume: Rational.fromInt(2),
              time: DateTime.utc(2026, 2, 2)),
        ],
        mixedOn: DateTime.utc(2026, 2, 2),
      );
      final before = await db.dump();
      final merge = await import(export);
      expect(news(merge), isEmpty);
      expect(await db.dump(), before);
      final relabelled = anExport(inventory: [aPowder(brand: 'Nordlab')]);
      expect(news(await prepare(relabelled)), isEmpty);
    });

    test('a powder deleted in Nikki does not come back mixed', () async {
      await import(anExport(inventory: [aPowder()]));
      await db.delete('nikki_vials');
      final merge = await import(anExport(inventory: [aStoredVial()]));
      expect(news(merge), {
        ('supply_items', MergeState.deletedHere),
        ('nikki_vials', MergeState.deletedHere),
        ('nikki_vial_liquids', MergeState.added),
      });
      expect(await db.supplies(), isEmpty);
      final back =
          await import(anExport(inventory: [aStoredVial()]), tick: (row) {
        return row.table == 'supply_items';
      });
      expect(back.rows, isNotEmpty);
      expect((await vials()).single.remainingDose, number('3.75'));
      expect(await db.query('nikki_vials'), hasLength(1));
      expect(await db.query('nikki_vial_liquids'), hasLength(1));
    });

    test('liquid added in Nikki survives the same file', () async {
      final export = anExport(
        doses: [aLoggedDose('Jan 5, 2026 9:10 PM GMT+1')],
        inventory: [aStoredVial(left: '1.5')],
      );
      await import(export);
      final id = (await vials()).single.id;
      await VialStore(db).addLiquid(VialLiquid(
          id: randomId(),
          vialId: id,
          volume: Rational.one,
          time: DateTime.utc(2026, 3, 2)));
      final before = await db.dump();
      expect((await vials()).single.dosePerUnit, number('1.5'));
      expect(news(await import(export)), isEmpty);
      expect(await db.dump(), before);
    });
  });

  group('liquids', () {
    test('know where they are', () async {
      await import(anExport(liquids: [
        aLiquid(
            lot: '1',
            opened: 'Jan 3, 2026',
            expires: 'Jun 1, 2027',
            discardAfter: 'Jan 31, 2026'),
        aLiquid(lot: '2', added: 'Jan 2, 2026 8:00 AM GMT+1'),
        aLiquid(lot: '3', status: 'Empty', added: 'Jan 3, 2026 8:00 AM GMT+1'),
        aLiquid(
            lot: '4', status: 'Discarded', added: 'Jan 4, 2026 8:00 AM GMT+1'),
      ]));
      final bottles = [
        for (final row
            in await db.query('nikki_mixing_liquids', orderBy: 'lot'))
          MixingLiquid.fromMap(row),
      ];
      expect([
        for (final it in bottles) it.stage
      ], [
        VialStage.inUse,
        VialStage.reserve,
        VialStage.empty,
        VialStage.discarded,
      ]);
      expect(bottles.first.openedOn, day(1, 3));
      expect(bottles.first.expiresOn, Date(year: 2027, month: 6));
      expect(bottles.first.discardOn, day(1, 31));
      expect(bottles.first.volume, Decimal.fromInt(30));
    });
  });

  group('people', () {
    final export = anExport(
      plans: [aPlan(), aPlan(compound: 'Semaglutide', person: 'Kim')],
      doses: [
        aLoggedDose('Jan 5, 2026 9:10 PM GMT+1'),
        aLoggedDose('Jan 5, 2026 9:20 PM GMT+1',
            compound: 'Semaglutide', person: 'Kim'),
      ],
      inventory: [
        aStoredVial(),
        aStoredVial(compound: 'Semaglutide', person: 'Kim')
      ],
      sites: [
        aSite('Left Thigh'),
        aSite('Left Abdomen', person: 'Kim'),
      ],
    );

    Future<Map<int, int>> owners(String table) async => {
          for (final row in await db.query('nikki_owners',
              where: 'tableName = ?', whereArgs: [table]))
            row['rowId'] as int: row['person'] as int,
        };

    test('somebody else is added', () async {
      final question = (await read(export)).questions.single;
      expect(question.title, 'Who is Kim?');
      expect(question.answerLabel, 'Someone else, add as a person');
      await import(export);
      final kim = (await db.query('nikki_people', where: 'id != 0')).single;
      expect(kim['name'], 'Kim');
      expect((await owners('medication_schedules')).values, [kim['id']]);
      final theirs = await owners('medication_intakes');
      expect(theirs.values, [kim['id']]);
      expect((await db.intakes())[theirs.keys.single]!.takenDateTime,
          DateTime.utc(2026, 1, 5, 20, 20));
      final sites = {
        for (final row in await db.query('nikki_settings',
            where: 'key = ?',
            whereArgs: [PreferencesService.placementsListKey]))
          row['person']: placementsFromJson(row['value'] as String).toSet(),
      };
      expect(
          sites[yourself], {const PresetPlacement(PlacementPreset.leftThigh)});
      expect(sites[kim['id']], {
        const PresetPlacement(PlacementPreset.leftThigh),
        const PresetPlacement(PlacementPreset.leftAbdomen),
      });
      expect(news(await prepare(export)), isEmpty);
    });

    test('somebody already there is not added again', () async {
      await db.insert('nikki_people', {'id': 7, 'name': 'KIM'});
      await import(export);
      expect(await db.query('nikki_people'), hasLength(2));
      expect((await owners('medication_schedules')).values, [7]);
    });

    test('left out', () async {
      const answers = {'person/kim': 'leaveOut'};
      final incoming = await read(export, answers: answers);
      expect(unusedIn(incoming), contains((UnusedReason.leftOut, null)));
      await import(export, answers: answers);
      expect(await db.query('nikki_people'), hasLength(1));
      expect(await db.schedules(), hasLength(1));
      expect(await intakes(), hasLength(1));
      expect(await vials(), hasLength(1));
    });

    test('that is me, after all', () async {
      await import(export);
      final merge = await prepare(export, answers: {'person/kim': 'me'});
      final changed = [
        for (final row in merge.rows)
          if (row.state == MergeState.changed) row,
      ];
      expect([for (final row in changed) row.differences],
          everyElement(['person']));
      await merge
          .apply(changed.toSet(), preferences, answers: {'person/kim': 'me'});
      expect(await owners('medication_schedules'), isEmpty);
      expect(
          preferences.importAnswers('peptide_tracker'), {'person/kim': 'me'});
      expect(
          news(await prepare(export, answers: {'person/kim': 'me'})), isEmpty);
    });

    test('a single unknown name is asked for', () async {
      final export = anExport(plans: [aPlan(person: 'Sunny')]);
      expect((await read(export)).questions.single.answerLabel,
          'Someone else, add as a person');
      await import(export, answers: {'person/sunny': 'me'});
      expect(await db.query('nikki_owners'), isEmpty);
    });
  });

  group('settings', () {
    test('week, units and limits', () async {
      await import(anExport(
        account: {
          'measurement_system': 'Imperial',
          'calendar_week_starts_on': 'Sunday',
        },
        limits: [
          aLimit('Vials', '25', '%'),
          aLimit('Mixing liquid', '4', 'mL', customized: true),
          aLimit('Capsules', '12', 'capsules', customized: true),
          aLimit('Tablets', '9', 'tablets'),
        ],
      ));
      expect(preferences.weekStart, DateTime.sunday);
      expect(preferences.weightUnit.name, 'lb');
      expect(preferences.lengthUnit.name, 'inch');
      final limits = preferences.stockLimits;
      expect(limits.vialPercent, 25);
      expect(limits.bottleMilliliters, 4);
      expect(limits.pieces, 12);
      expect(limits.daysBefore, 7);
    });

    for (final (raw, cm) in [
      ('178 cm', 178.0),
      ('178,5cm', 178.5),
      ('5\'10"', 177.8),
      ('5 ft 10 in', 177.8),
      ('6 ft', 182.88),
      ('70 inches', 177.8),
    ]) {
      test('height "$raw"', () async {
        final export = anExport(account: {'height': raw});
        expect((await read(export)).questions, isEmpty);
        await import(export);
        expect(preferences.heightCm, closeTo(cm, 0.001));
      });
    }

    for (final (raw, kg) in [('64.5 kg', 64.5), ('150 lbs', 68.0389)]) {
      test('goal weight "$raw"', () async {
        await import(anExport(account: {'goal_weight': raw}));
        expect(preferences.goalWeightKg, closeTo(kg, 0.001));
      });
    }

    for (final raw in ['tall', '12 apples', '0 cm', '-4', "0'0"]) {
      test('a height of "$raw" is listed, not guessed', () async {
        final export =
            anExport(account: {'height': raw, 'measurement_system': 'Metric'});
        final incoming = await read(export);
        expect(unusedIn(incoming), {(UnusedReason.unreadable, 'height')});
        await import(export);
        expect(preferences.heightCm, isNull);
      });
    }

    test('a number without a unit is asked about', () async {
      final account = {'height': '70', 'goal_weight': '150'};
      final unknown = await read(anExport(account: account));
      expect({for (final it in unknown.questions) it.id: it.answer},
          {'unit/height': 'leaveOut', 'unit/goal_weight': 'leaveOut'});
      expect(unknown.rows, isEmpty);

      final imperial =
          anExport(account: {...account, 'measurement_system': 'Imperial'});
      await import(imperial);
      expect(preferences.heightCm, closeTo(177.8, 0.001));
      expect(preferences.goalWeightKg, closeTo(68.0389, 0.001));

      await import(
        imperial,
        answers: {'unit/height': 'cm', 'unit/goal_weight': 'kg'},
        tick: (_) => true,
      );
      expect(preferences.heightCm, 70);
      expect(preferences.goalWeightKg, 150);
    });

    test('height and goal never replace yours unasked', () async {
      await preferences.setHeightCm(180);
      await preferences.setGoalWeightKg(70, startKg: 90);
      final export =
          anExport(account: {'height': '178 cm', 'goal_weight': '65 kg'});
      final merge = await import(export);
      expect([for (final it in merge.rows) it.state],
          [MergeState.changed, MergeState.changed]);
      expect(preferences.heightCm, 180);
      expect(preferences.goalWeightKg, 70);
      expect(preferences.goalStartKg, 90);

      await import(export, tick: (_) => true);
      expect(preferences.heightCm, 178);
      expect(preferences.goalWeightKg, 65);
      expect(preferences.goalStartKg, isNull);

      final again = await import(export, tick: (_) => true);
      expect([for (final it in again.rows) it.state],
          everyElement(MergeState.present));
    });

    test('never replace yours unasked', () async {
      await preferences.setWeekStart(DateTime.saturday);
      await preferences.setStockLimits(
          preferences.stockLimits.copyWith(daysBefore: () => 21));
      final export = anExport(
        account: {'calendar_week_starts_on': 'Monday'},
        limits: [aLimit('Vials', '25', '%')],
      );
      final merge = await import(export);
      expect(news(merge), {('nikki_settings', MergeState.changed)});
      expect(preferences.weekStart, DateTime.saturday);
      await import(export, tick: (_) => true);
      expect(preferences.weekStart, DateTime.monday);
      expect(preferences.stockLimits.vialPercent, 25);
      expect(preferences.stockLimits.daysBefore, 21);
    });

    test('sites are added to yours', () async {
      await preferences.addPlacements(const [CustomPlacement('Hip')]);
      await import(anExport(sites: [aSite('Right Thigh'), aSite('Belly')]));
      expect(
        preferences.placementsList,
        containsAll(const [
          CustomPlacement('Hip'),
          CustomPlacement('Belly'),
          PresetPlacement(PlacementPreset.rightThigh),
        ]),
      );
    });
  });

  group('weekly questions', () {
    test('felt fine', () async {
      await import(anExport(checks: [
        aCheck(answered: 'Jan 12, 2026 9:00 AM GMT+1', answer: 'Felt fine'),
      ]));
      final check = (await db.query('nikki_symptom_checks')).single;
      expect(check['feltFine'], 1);
      expect(check['firstDay'], '${day(1, 5)}');
      expect(check['lastDay'], '${day(1, 11)}');
    });

    test('answered twice for one week are kept once and listed', () async {
      final export = anExport(checks: [
        for (final time in ['9:00 AM', '10:00 AM'])
          aCheck(answered: 'Jan 12, 2026 $time GMT+1', answer: 'Felt fine'),
      ]);
      expect(
          unusedIn(await read(export)), contains((UnusedReason.unclear, null)));
      await import(export);
      expect(await db.query('nikki_symptom_checks'), hasLength(1));
    });

    test('without or with another answer are listed', () async {
      final incoming = await read(anExport(checks: [
        aCheck(),
        aCheck(
            to: 'Jan 18, 2026',
            answered: 'Jan 19, 2026 9:00 AM GMT+1',
            answer: 'Something to note'),
      ]));
      expect(incoming.rows, isEmpty);
      expect(unusedIn(incoming).toSet(), {
        (UnusedReason.unanswered, null),
        (UnusedReason.unknownWord, 'answer'),
      });
    });
  });

  group('the same diary again', () {
    Map<String, Object?> export({
      List<Map<String, Object?>> moreDoses = const [],
      List<Map<String, Object?>> morePlanned = const [],
      String firstAmount = '0.25',
      String left = '1.5',
      String planAmount = '0.25',
    }) =>
        anExport(
          plans: [
            aPlan(dosing: [aDosing(amount: planAmount)]),
            aPlan(compound: 'Semaglutide'),
          ],
          changes: [
            aChange(
                compound: 'Semaglutide',
                to: 'Paused',
                changed: 'Jan 20, 2026 8:00 AM GMT+1'),
            aChange(
                compound: 'Semaglutide',
                from: 'Paused',
                to: 'Active',
                changed: 'Jan 27, 2026 8:00 AM GMT+1'),
          ],
          planned: [
            aPlannedDose('Jan 5, 2026 9:00 PM GMT+1'),
            aPlannedDose('Jan 7, 2026 9:00 PM GMT+1', status: 'Skipped'),
            aPlannedDose('Jan 9, 2026 9:00 PM GMT+1'),
            ...morePlanned,
          ],
          doses: [
            aLoggedDose('Jan 5, 2026 9:10 PM GMT+1', amount: firstAmount),
            aLoggedDose('Jan 9, 2026 9:10 PM GMT+1', syringe: '1'),
            ...moreDoses,
          ],
          inventory: [
            aStoredVial(left: left),
            for (var i = 0; i < 3; i++) aPowder(compound: 'Semaglutide'),
          ],
          liquids: [aLiquid(), aLiquid()],
          batches: [aStoredBatch()],
          sites: [aSite('Left Thigh'), aSite('Belly')],
          limits: [aLimit('Vials', '25', '%')],
          checks: [
            aCheck(answered: 'Jan 12, 2026 9:00 AM GMT+1', answer: 'Felt fine'),
          ],
        );

    for (final locale in AppLocale.values) {
      if (!const {AppLocale.en, AppLocale.de}.contains(locale)) continue;
      test('is shown in words, ${locale.languageCode}', () async {
        LocaleSettings.setLocaleSync(locale);
        final format = DateFormat.yMMMd(locale.languageCode);
        final raw = RegExp(r'[{}\[\]|]|T\d\d:|null|\d{4}-\d\d|\d:\d\b|true');
        final merge = await prepare(export());
        for (final row in merge.rows) {
          final words = '${row.title(format)}\n'
              '${row.localizedChange(format)}';
          expect(words.trim(), isNotEmpty, reason: row.table);
          expect(words, isNot(contains(raw)), reason: row.table);
        }
      });
    }

    test('has words for every table a source can fill', () async {
      final shown = {for (final display in mergeTables) display.table};
      expect(
          await diaryTables(db),
          everyElement(isIn({
            ...shown,
            'nikki_imported_rows',
            'nikki_owners',
            'nikki_photos',
          })));
    });

    test('twice changes nothing', () async {
      await import(export());
      final before = await db.dump();
      expect(news(await import(export())), isEmpty);
      expect(await db.dump(), before);
    });

    test('in another order gives the same rows', () async {
      Future<Set<String>> rowsOf(Map<String, Object?> export) async => {
            for (final row in (await read(export)).rows)
              [
                row.table,
                row.key,
                row.twin,
                row.part,
                for (final MapEntry(:key, :value) in row.values.entries)
                  value is RowLink
                      ? '$key ${value.table} ${value.key}'
                      : '$key $value',
              ].join('|'),
          };
      final alike = export(moreDoses: [
        for (final amount in ['0.1', '0.2', '0.3'])
          aLoggedDose('Jan 12, 2026 9:05 PM GMT+1', amount: amount),
      ]);
      expect(
        await rowsOf({
          for (final MapEntry(:key, :value) in alike.entries)
            key: value is List ? value.reversed.toList() : value,
        }),
        await rowsOf(alike),
      );
    });

    test('in another order and another clock changes nothing', () async {
      await import(export());
      final before = await db.dump();
      final turned = {
        for (final MapEntry(:key, :value) in export().entries)
          key: value is List ? value.reversed.toList() : value,
      };
      expect(news(await prepare(turned)), isEmpty);
      await import(turned);
      expect(await db.dump(), before);

      final in24Hours = jsonDecode(jsonEncode(export())
          .replaceAll('9:10 PM', '21:10')
          .replaceAll('8:00 AM', '8:00')) as Map<String, Object?>;
      expect(news(await prepare(in24Hours)), isEmpty);
    });

    test('a newer one brings what is new', () async {
      await import(export());
      final merge = await import(export(
        moreDoses: [aLoggedDose('Jan 12, 2026 9:05 PM GMT+1')],
        morePlanned: [aPlannedDose('Jan 12, 2026 9:00 PM GMT+1')],
        left: '1.4',
      ));
      expect(await intakes(), hasLength(3));
      expect((await vials()).single.remainingDose, number('3.5'));
      expect({for (final (table, _) in news(merge)) table},
          {'medication_intakes'});
    });

    test('a new dose does not lower a level that stayed', () async {
      await import(export());
      final more = export(
        moreDoses: [aLoggedDose('Jan 12, 2026 9:05 PM GMT+1')],
        morePlanned: [aPlannedDose('Jan 12, 2026 9:00 PM GMT+1')],
      );
      final merge = await import(more);
      expect(news(merge), {('medication_intakes', MergeState.added)});
      final vial = (await vials()).single;
      expect(vial.remainingDose, number('3.75'));
      expect((await readVialHistories(db, {vial.id}))[vial.id]!.left,
          number('3.75'));
      expect(news(await prepare(more)), isEmpty);
    });

    test('a dose changed there is offered', () async {
      await import(export());
      final merge = await import(export(firstAmount: '0.3'));
      expect(news(merge), {('medication_intakes', MergeState.changed)});
      expect((await intakes()).first.takenDose, number('0.25'));
      await import(export(firstAmount: '0.3'), tick: (_) => true);
      expect((await intakes()).first.takenDose, number('0.3'));
      expect((await vials()).single.remainingDose, number('3.75'));
      expect(news(await prepare(export(firstAmount: '0.3'))), isEmpty);
    });

    test('only the level is taken when only the vial is ticked', () async {
      await import(export());
      final newer = export(firstAmount: '0.3', left: '1');
      final merge =
          await import(newer, tick: (row) => row.table == 'supply_items');
      expect(news(merge), {
        ('medication_intakes', MergeState.changed),
        ('supply_items', MergeState.changed),
      });
      expect((await intakes()).first.takenDose, number('0.25'));
      expect((await vials()).single.remainingDose, number('2.5'));
      expect(news(await prepare(newer)),
          {('medication_intakes', MergeState.changed)});

      await import(newer, tick: (_) => true);
      expect((await intakes()).first.takenDose, number('0.3'));
      expect((await vials()).single.remainingDose, number('2.5'));
      expect(news(await prepare(newer)), isEmpty);
    });

    test('what was edited or deleted in Nikki stays so', () async {
      await import(export());
      final doses = await intakes();
      await db.update('medication_intakes', {'notes': 'mine'},
          where: 'id = ?', whereArgs: [doses.first.id]);
      await db.delete('medication_intakes',
          where: 'id = ?', whereArgs: [doses.last.id]);
      await settleStock(db, {(await vials()).single.id});
      final vial = (await vials()).single;
      expect(vial.remainingDose, number('4'));
      final before = await db.dump();
      final merge = await import(export());
      expect(news(merge), {
        ('medication_intakes', MergeState.deletedHere),
        ('nikki_intake_details', MergeState.deletedHere),
      });
      expect(await db.dump(), before);

      await import(export(), tick: (row) => row.table == 'medication_intakes');
      expect(await intakes(), hasLength(2));
      expect(await db.query('nikki_intake_details'), hasLength(1));
      expect((await vials()).single.remainingDose, number('3.75'));
    });

    test('a schedule changed in Nikki stays so, past days too', () async {
      await import(export());
      final (
        :schedules,
        intakes: _,
        supplies: _,
        bloodTests: _,
        measurements: _,
        meals: _
      ) = await db.providers(preferences);
      final states = ScheduleStateProvider(db: db);
      await states.fetchStates();
      final it = await regimen('Ipamorelin');
      await ScheduleManager(schedules, states).change(
        it,
        schedule: it.schedule.copyWith(dose: number('0.75')),
        reason: 'mine',
      );
      final before = await db.dump();
      expect(news(await import(export())), isEmpty);
      expect(await db.dump(), before);
      expect((await regimen('Ipamorelin')).dosesOn(day(1, 9)).single.dose,
          number('0.25'));
    });

    test('a dose changed in the schedule keeps the old rule', () async {
      await import(export());
      await import(export(planAmount: '0.5'), tick: (_) => true);
      final it = await regimen('Ipamorelin');
      expect(it.schedule.dose, number('0.5'));
      expect(it.changes, isNotEmpty);
      expect(it.dosesOn(day(1, 9)).single.dose, number('0.25'));
      final changes = it.changes.length;
      expect(news(await import(export(planAmount: '0.5'))), isEmpty);
      expect((await regimen('Ipamorelin')).changes, hasLength(changes));
    });

    test('a dose also entered in Nikki is not doubled', () async {
      await db.insert(
        'medication_intakes',
        MedicationIntake(
          id: 77,
          takenDose: number('0.25'),
          takenDateTime: DateTime.utc(2026, 1, 5, 20, 10, 30),
          takenTimeZone: 'Europe/Berlin',
          molecule: const Molecule(name: 'Ipamorelin', massUnit: 'mg'),
          administrationRoute: AdministrationRoute.injection,
          dosingBasis: DosingBasis.mass,
        ).toMap(),
      );
      final merge = await import(export());
      expect(news(merge), contains(('medication_intakes', MergeState.similar)));
      expect(await intakes(), hasLength(2));
      expect((await vials()).single.remainingDose, number('3.75'));
      await settleStock(db, {(await vials()).single.id});
      expect((await vials()).single.remainingDose, number('3.75'));
      expect(news(await import(export())), {
        ('medication_intakes', MergeState.similar),
      });
      expect((await vials()).single.remainingDose, number('3.75'));
    });
  });

  group('files', () {
    test('of other apps are left to others', () async {
      for (final text in [
        '',
        '{}',
        '[]',
        '{"metadata": {"app": "other"}}',
        '{"note": "peptidetracker.ai"}',
        '{"metadata": "peptidetracker.ai"}',
        'time,weight\npeptidetracker.ai,1',
      ]) {
        expect(
          await const PeptideTracker().read(utf8.encode(text), dayStart: 240),
          isNull,
          reason: text,
        );
      }
    });

    test('only one source reads an export', () async {
      final found = [
        for (final source in sources)
          if (await source.read(asExport(anExport()), dayStart: 240) != null)
            source.id,
      ];
      expect(found, ['peptide_tracker']);
    });

    test('that are broken say so', () async {
      final whole = asExport(anExport(plans: [aPlan()]));
      for (final file in [
        whole.sublist(0, whole.length ~/ 2),
        asExport(anExport(more: {'dose_history': 'gone'})),
        asExport(anExport(more: {
          'treatment_plans': const ['gone']
        })),
        asExport(anExport(more: {'account': 3})),
      ]) {
        expect(
          () => const PeptideTracker().read(file, dayStart: 240),
          throwsA(isA<FormatException>()
              .having((it) => it.message, 'message', contains('damaged'))),
        );
      }
    });

    test('of a newer version say so and give what they can', () async {
      final incoming =
          await read(anExport(formatVersion: 10, plans: [aPlan()]));
      expect(incoming.notices.first, contains('newer'));
      expect(incoming.sections.single.read, 1);
      expect((await read(anExport())).notices,
          isNot(contains(t.importNewerExport)));
    });

    test('that fail while they are written leave nothing behind', () async {
      final merge = await prepare(anExport(
        plans: [aPlan()],
        doses: [aLoggedDose('Jan 5, 2026 9:10 PM GMT+1')],
        inventory: [aStoredVial()],
        sites: [aSite('Left Thigh')],
      ));
      await db.execute('''
        CREATE TEMP TRIGGER refuse BEFORE INSERT ON nikki_settings
        BEGIN SELECT RAISE(ABORT, 'full'); END
      ''');
      final before = await db.dump();
      await expectLater(
          merge.apply({}, preferences), throwsA(isA<DatabaseException>()));
      expect(await db.dump(), before);
      await db.execute('DROP TRIGGER refuse');
    });

    test('say whose account it is and that supplies are missing', () async {
      final bare = await read(anExport(
        account: {'email': 'robin@example.org'},
        doses: [aLoggedDose('Jan 5, 2026 9:10 PM GMT+1')],
      ));
      expect(bare.notices.take(2), [
        t.importFromAccount(email: 'robin@example.org'),
        t.importNoSupplies,
      ]);
      final stocked = await read(anExport(inventory: [aStoredVial()]));
      expect(stocked.notices, isNot(contains(t.importNoSupplies)));
      expect(stocked.notices.join(), isNot(contains('from the account')));
    });

    test('list every filled field that has no place', () async {
      final incoming = await read(anExport(
        account: {
          'email': 'robin@example.org',
          'gender': 'x',
          'height': '170',
          'shoe_size': '39',
        },
        plans: [
          {...aPlan(notes: 'n', color: 'plaid'), 'mood': 'good'},
          aPlan(compound: 'Tesamorelin', color: 'teal'),
        ],
        doses: [
          aLoggedDose('Jan 5, 2026 9:10 PM GMT+1', kind: null, device: 'Pen 4'),
        ],
        inventory: [aStoredVial(notes: 'n')],
        batches: [aStoredBatch(country: 'DE')],
        more: {
          'volume_adjustments': const [
            {'amount': '1'}
          ],
          'profile_answers': const {
            'responses': {'goal': 'sleep', 'sourcing': null},
            'completed': 'Jan 1, 2026 8:00 AM GMT+1',
          },
          'reminders': const [
            {'type': 'Dose', 'enabled': true}
          ],
          'moon_phases': const ['full'],
          'community_intro': 'hello',
          'rotation_groups': const <Object?>[],
        },
      ));
      expect(
        {
          for (final it in incoming.unusedParts)
            (it.section, it.field, it.reason),
        },
        {
          ('Account', 'e-mail', UnusedReason.noPlace),
          ('Account', 'gender', UnusedReason.noPlace),
          ('Account', 'height', UnusedReason.leftOut),
          ('Account', 'shoe size', UnusedReason.unknownShape),
          ('Schedules', 'color', UnusedReason.noPlace),
          ('Schedules', 'mood', UnusedReason.unknownShape),
          ('Logged doses', 'device', UnusedReason.noPlace),
          ('Packs', 'country of origin', UnusedReason.noPlace),
          ('Packs', 'number of containers', UnusedReason.noPlace),
          ('Corrected amounts', null, UnusedReason.unknownShape),
          ('Answers about you', 'goal', UnusedReason.noPlace),
          ('Answers about you', 'answered on', UnusedReason.noPlace),
          ('Reminder settings', null, UnusedReason.noPlace),
          ('moon phases', null, UnusedReason.unknownShape),
          ('Community introduction', null, UnusedReason.unknownShape),
        },
      );
    });

    test('with 5,000 doses take a few seconds', () async {
      final start = DateTime(2024, 1, 1, 9);
      final export = anExport(
        plans: [
          for (var i = 0; i < 5; i++)
            aPlan(compound: 'Compound $i', dosing: [
              aDosing(
                  pattern: 'Daily',
                  weekdays: [],
                  times: ['9:00 AM'],
                  starts: 'Jan 1, 2024'),
            ]),
        ],
        planned: [
          for (var i = 0; i < 5000; i++)
            aPlannedDose(
                shown(DateTime(start.year, 1, 1 + i ~/ 5, 9), zone: ''),
                compound: 'Compound ${i % 5}',
                status: i % 50 == 7 ? 'Missed' : 'Taken'),
        ],
        doses: [
          for (var i = 0; i < 5000; i++)
            if (i % 50 != 7)
              aLoggedDose(
                  shown(DateTime(start.year, 1, 1 + i ~/ 5, 9, i % 30),
                      zone: ''),
                  compound: 'Compound ${i % 5}'),
        ],
        inventory: [
          for (var i = 0; i < 5; i++)
            aStoredVial(
                compound: 'Compound $i',
                mixed: 'Jan 1, 2024',
                opened: 'Jan 1, 2024'),
        ],
      );
      final watch = Stopwatch()..start();
      await import(export);
      expect(watch.elapsed, lessThan(const Duration(seconds: 15)));
      expect(await intakes(), hasLength(4900));
      watch.reset();
      expect(news(await prepare(export)), isEmpty);
      expect(watch.elapsed, lessThan(const Duration(seconds: 10)));
    });
  });
}
