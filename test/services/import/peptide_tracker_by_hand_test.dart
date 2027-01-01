import 'dart:convert';
import 'dart:math' show Random;

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/peptide_tracker.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../diary.dart';

const _plan = '''
{"compound": "Sermorelin", "name": "Sermorelin - evenings", "for": "Sam",
 "color": "blue", "delivery_method": "Injection (Subcutaneous)",
 "draw_unit": "units", "rotation_group": null, "dose_when_needed": null,
 "dosing_schedules": [
  {"dosing_pattern": "Every day", "repeat_every_days": null,
   "weekdays": ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"],
   "days_on": null, "days_off": null, "dose_times": ["10:00 PM"],
   "counting_from": null, "starts": "Feb 2, 2026", "ends": null,
   "dose": {"amount": "300", "unit": "mcg", "draw_amount": "10", "steps": []}}],
 "washouts": null, "status": "Active", "paused": null, "notes": null,
 "added": "Feb 1, 2026 6:00 PM CET", "last_updated": "Feb 1, 2026 6:00 PM CET"}''';

const _dose = '''
{"treatment_plan": "Sermorelin - evenings", "for": "Sam",
 "compound": "Sermorelin", "inventory_kind": "Vial", "inventory_label": null,
 "injection_location": "Left Abdomen",
 "dose": {"amount": "300", "unit": "mcg",
  "delivery_method": "Injection (Subcutaneous)", "draw_volume_ml": "0.1",
  "second_vial_label": null, "second_vial_draw_volume_ml": null,
  "quantity_used": null, "syringe_size_ml": "0.3", "device": "Syringe"},
 "taken": "Feb 2, 2026 10:05 PM CET", "notes": null,
 "added": "Feb 2, 2026 10:06 PM CET", "last_updated": "Feb 2, 2026 10:06 PM CET"}''';

const _vial = '''
{"kind": "Vial", "compound": "Sermorelin", "label": null, "used_for": "Anyone",
 "status": "Mixed", "powder": {"amount": "9", "unit": "mg"},
 "components": [{"compound": "Sermorelin", "amount": "9", "unit": "mg"}],
 "brand": "Clearwell", "pharmacy": null, "lot": null,
 "mixing_liquid_volume_ml": "3", "remaining_volume_ml": "2.9",
 "syringe_size_ml": "0.3", "device": "Syringe", "mixing_liquid_label": null,
 "mixing_liquid_contributions": [], "mixed": "Feb 1, 2026",
 "opened": "Feb 2, 2026", "expires": null, "notes": null, "batch_added": null,
 "added": "Feb 1, 2026 6:05 PM CET", "last_updated": "Feb 1, 2026 6:05 PM CET"}''';

const _planned = '''
{"treatment_plan": "Sermorelin - evenings", "for": "Sam",
 "compound": "Sermorelin", "scheduled_for": "Feb 2, 2026 10:00 PM CET",
 "dose": {"amount": "300", "unit": "mcg"}, "status": "Taken",
 "skip_reason": null, "skip_reason_text": null}''';

/// @agent claude-opus-5-6
Map<String, Object?> _entry(String json,
    [Map<String, Object?> changes = const {}]) {
  final entry = jsonDecode(json) as Map<String, Object?>;
  for (final MapEntry(:key, :value) in changes.entries) {
    final path = key.split('.');
    var target = entry;
    for (final step in path.take(path.length - 1)) {
      target = target[step] as Map<String, Object?>;
    }
    target[path.last] = value;
  }
  return entry;
}

/// @agent claude-opus-5-6
Uint8List _file(
  Map<String, List<Map<String, Object?>>> sections, {
  String exportedAt = 'Feb 3, 2026 9:00 AM CET',
  String timezone = 'Europe/Berlin',
  String? firstName = 'Sam',
}) =>
    utf8.encode(jsonEncode({
      'metadata': {
        'app': 'peptidetracker.ai',
        'format_version': 9,
        'exported_at': exportedAt,
      },
      'account': {'first_name': firstName, 'timezone': timezone},
      ...sections,
    }));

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

  Future<Incoming> read(Uint8List file,
          [Map<String, String> answers = const {}]) async =>
      (await const PeptideTracker()
          .read(file, dayStart: 240, answers: answers))!;

  Future<Merge> bring(Uint8List file,
      {Map<String, String> answers = const {},
      bool Function(MergeRow row)? tick}) async {
    final merge = await Merge.prepare(
        db, 'peptide_tracker', (await read(file, answers)).rows);
    await merge.apply({
      for (final row in merge.rows)
        if (row.state == MergeState.changed && (tick?.call(row) ?? false)) row,
    }, preferences);
    return merge;
  }

  List<(String, MergeState)> news(Merge merge) => [
        for (final row in merge.rows)
          if (row.state != MergeState.present) (row.table, row.state),
      ];

  Future<List<MedicationIntake>> intakes() async =>
      (await db.intakes()).values.sortedBy((it) => it.takenDateTime!);

  Future<Regimen> regimen() async =>
      readRegimen(db, (await db.schedules()).values.single);

  Date feb(int day) => Date(year: 2026, month: 2, day: day);

  group('a small export', () {
    final file = _file({
      'treatment_plans': [_entry(_plan)],
      'planned_dose_history': [_entry(_planned)],
      'dose_history': [_entry(_dose)],
      'inventory': [_entry(_vial)],
    });

    test('says what it says', () async {
      final incoming = await read(file);
      expect(incoming.questions, isEmpty);
      await bring(file);
      final dose = (await intakes()).single;
      expect('${dose.takenDose} ${dose.molecule.massUnit}', '0.3 mg');
      expect(dose.takenDateTime!.toUtc(), DateTime.utc(2026, 2, 2, 21, 5));
      expect(dose.scheduledDate, feb(2));
      final vial = (await db.supplies()).values.single as MedicationSupplyItem;
      expect(dose.medicationSupplyItemId, vial.id);
      expect('${vial.totalDose} ${vial.remainingDose} ${vial.dosePerUnit}',
          '9 8.7 3');
      final plan = await regimen();
      expect('${plan.dosesOn(feb(2)).single.dose}', '0.3');
      expect(DoseHistory(plan, [dose]).between(feb(2), feb(2)).single.state,
          DoseState.taken);
    });
  });

  group('amounts', () {
    for (final (raw, amount) in [
      ('0.5', '0.0005'),
      ('0,5', '0.0005'),
      ('1,000', null),
      ('1,000.5', null),
      ('12,345,678', null),
      ('1e999999999', null),
      ('250', '0.25'),
    ]) {
      test('$raw mcg', () async {
        await bring(_file({
          'dose_history': [
            _entry(_dose, {'dose.amount': raw})
          ],
        }));
        expect((await intakes()).map((it) => '${it.takenDose}'),
            amount == null ? isEmpty : [amount]);
      });
    }
  });

  group('a name that changed in the app', () {
    Uint8List file({
      Map<String, Object?> plan = const {},
      Map<String, Object?> dose = const {},
      Map<String, Object?> vial = const {},
    }) =>
        _file({
          'treatment_plans': [_entry(_plan, plan)],
          'planned_dose_history': [
            _entry(_planned, {
              for (final key in ['treatment_plan', 'for', 'compound'])
                if (dose.containsKey(key)) key: dose[key],
            }),
          ],
          'dose_history': [_entry(_dose, dose)],
          'inventory': [_entry(_vial, vial)],
        });

    Future<List<int>> counts() async => [
          for (final table in [
            'medication_schedules',
            'medication_intakes',
            'nikki_vials',
            'nikki_schedule_states',
          ])
            (await db.query(table)).length,
        ];

    for (final (what, newer) in [
      (
        'schedule',
        file(plan: {'name': 'Evenings'}, dose: {'treatment_plan': 'Evenings'})
      ),
      (
        'person',
        file(plan: {
          'for': 'Alex'
        }, dose: {
          'for': 'Alex'
        }, vial: {
          'used_for': 'Alex',
        })
      ),
      (
        'compound',
        file(
            plan: {'compound': 'Sermorelin X'},
            dose: {'compound': 'Sermorelin X'},
            vial: {'compound': 'Sermorelin X'})
      ),
    ]) {
      test('$what doubles nothing', () async {
        await bring(file());
        final merge = await bring(newer);
        expect(await counts(), [1, 1, 1, 1]);
        expect(news(merge).map((it) => it.$2), contains(MergeState.changed));
        await bring(newer, tick: (_) => true);
        expect(await counts(), [1, 1, 1, 1]);
        expect(news(await bring(newer)), isEmpty);
      });
    }

    test('label of a bottle doubles nothing', () async {
      Uint8List bottle(String? label, String person) => _file({
            'mixing_liquids': [
              {
                'kind': 'BAC water',
                'status': 'Active',
                'label': label,
                'used_for': person,
                'brand': 'Clearwell',
                'volume_ml': '30',
                'added': 'Feb 1, 2026 6:00 PM CET',
              },
            ],
          });
      await bring(bottle(null, 'Anyone'));
      await bring(bottle('Kitchen', 'Sam'), tick: (_) => true);
      final row = (await db.query('nikki_mixing_liquids')).single;
      expect(
          '${row['brand']}', allOf(contains('Kitchen'), contains('Clearwell')));
    });
  });

  test('an unused bottle is not empty', () async {
    for (final (index, (status, stage)) in const [
      ('Unused', 'reserve'),
      ('Unopened', 'reserve'),
      ('Empty', 'empty'),
      ('Used up', 'empty'),
      ('Discarded', 'discarded'),
    ].indexed) {
      await bring(_file({
        'mixing_liquids': [
          {
            'kind': 'BAC water',
            'status': status,
            'volume_ml': '30',
            'added': 'Feb ${index + 1}, 2026 6:00 PM CET',
          },
        ],
      }));
      expect(
          (await db.query('nikki_mixing_liquids', orderBy: 'id'))
              .map((it) => it['stage']),
          contains(stage),
          reason: status);
      await db.delete('nikki_mixing_liquids');
    }
  });

  group('somebody else', () {
    test('who is the only one named is not you unasked', () async {
      for (final firstName in ['Sam', null]) {
        final incoming = await read(_file({
          'dose_history': [
            _entry(_dose, {'for': 'Alex'})
          ],
        }, firstName: firstName));
        expect(incoming.questions.single.answer, isNot('me'));
      }
    });

    test('of your own name is pointed out', () async {
      Map<String, Object?> site(String person) => {
            'name': 'Left Abdomen',
            'for': person,
            'last_used': null,
            'added': 'Feb 1, 2026 6:00 PM CET',
          };
      Future<List<String>> notices(List<String> people) async =>
          (await read(_file({
            'injection_locations': [for (final it in people) site(it)],
          })))
              .notices;
      expect(await notices(['Sam', 'sam']),
          contains(contains('two people share')));
      expect(await notices(['Sam', 'Alex']),
          isNot(contains(contains('two people share'))));
    });
  });

  group('time zones', () {
    Future<Incoming> at(String timezone, String taken) => read(_file({
          'dose_history': [
            _entry(_dose, {'taken': taken, 'added': taken})
          ],
        }, timezone: timezone, exportedAt: 'Feb 3, 2026 9:00 AM'));

    for (final (zone, shown, utc) in [
      (
        'Asia/Kolkata',
        'Feb 2, 2026 1:00 AM GMT+5:30',
        DateTime.utc(2026, 2, 1, 19, 30)
      ),
      (
        'Asia/Kolkata',
        'Feb 2, 2026 1:00 AM IST',
        DateTime.utc(2026, 2, 1, 19, 30)
      ),
      (
        'America/St_Johns',
        'Jul 2, 2026 1:00 AM GMT-2:30',
        DateTime.utc(2026, 7, 2, 3, 30)
      ),
      (
        'America/St_Johns',
        'Jul 2, 2026 1:00 AM NDT',
        DateTime.utc(2026, 7, 2, 3, 30)
      ),
      (
        'America/New_York',
        'Nov 1, 2026 1:30 AM EST',
        DateTime.utc(2026, 11, 1, 6, 30)
      ),
      (
        'America/New_York',
        'Nov 1, 2026 1:30 AM EDT',
        DateTime.utc(2026, 11, 1, 5, 30)
      ),
      (
        'Europe/Berlin',
        'Dec 31, 2026 11:59 PM CET',
        DateTime.utc(2026, 12, 31, 22, 59)
      ),
    ]) {
      test('$shown in $zone', () async {
        final incoming = await at(zone, shown);
        final row =
            incoming.rows.firstWhere((it) => it.table == 'medication_intakes');
        expect(DateTime.parse('${row.values['takenDateTime']}').toUtc(), utc);
        expect(incoming.notices, isNot(contains(contains('EST'))));
      });
    }

    test('that do not fit the account are said', () async {
      final incoming = await at('Europe/Berlin', 'Feb 2, 2026 9:00 PM EST');
      expect(incoming.notices, contains(contains('EST')));
    });
  });

  group('a schedule', () {
    test('paused on a day without a time stops on that day', () async {
      await bring(_file({
        'treatment_plans': [
          _entry(_plan, {
            'paused': 'Feb 10, 2026',
            'last_updated': 'Feb 20, 2026 6:00 PM CET',
          }),
        ],
      }, exportedAt: 'Feb 25, 2026 9:00 AM CET'));
      final plan = await regimen();
      expect(plan.status.name, 'paused');
      expect(plan.statusSince, feb(10));
    });

    for (final end in [4, 18, 25]) {
      test('with doses on both sides of 04:00 ends on Feb $end', () async {
        final file = _file({
          'treatment_plans': [
            _entry(_plan, {
              'dosing_schedules': [
                {
                  'dosing_pattern': 'Days',
                  'weekdays': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
                  'dose_times': ['1:00 AM', '8:00 PM'],
                  'starts': 'Feb 2, 2026',
                  'ends': 'Feb $end, 2026',
                  'dose': {'amount': '300', 'unit': 'mcg'},
                },
              ],
            }),
          ],
        }, exportedAt: 'Feb 12, 2026 9:00 AM CET');
        await bring(file);
        final plan = await regimen();
        final due = [
          for (final (date, dose)
              in plan.dosesBetween(feb(1), Date(year: 2026, month: 3, day: 9)))
            (date.toDateTimeAt(dose.time!)),
        ];
        final expected = [
          for (var day = 2; day <= end; day++) ...[
            feb(day - 1).toDateTimeAt(const TimeOfDay(hour: 1, minute: 0)),
            feb(day).toDateTimeAt(const TimeOfDay(hour: 20, minute: 0)),
          ],
        ];
        expect(due.toSet(), expected.toSet());
        expect(news(await bring(file)), isEmpty);
      });
    }

    for (final end in [16, 18, 20, 28]) {
      test('that starts later and ends on Feb $end says which night is off',
          () async {
        final file = _file({
          'treatment_plans': [
            _entry(_plan, {
              'dosing_schedules': [
                {
                  'dosing_pattern': 'Days',
                  'weekdays': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
                  'dose_times': ['1:00 AM', '8:00 PM'],
                  'starts': 'Feb 16, 2026',
                  'ends': 'Feb $end, 2026',
                  'dose': {'amount': '300', 'unit': 'mcg'},
                },
              ],
            }),
          ],
        }, exportedAt: 'Feb 12, 2026 9:00 AM CET');
        final notices = (await read(file)).notices.join('\n');
        await bring(file);
        final plan = await regimen();
        DateTime at(int day, int hour) =>
            feb(day).toDateTimeAt(TimeOfDay(hour: hour, minute: 0));
        final due = {
          for (final (date, dose)
              in plan.dosesBetween(feb(1), Date(year: 2026, month: 4, day: 1)))
            date.toDateTimeAt(dose.time!),
        };
        final expected = {
          for (var day = 16; day <= end; day++) ...[at(day - 1, 1), at(day, 20)]
        };
        final missing = expected.difference(due);
        final tooMany = due.difference(expected);
        expect({at(15, 1)}.containsAll(missing), isTrue, reason: '$missing');
        expect({at(end, 1)}.containsAll(tooMany), isTrue, reason: '$tooMany');
        expect(notices.contains('night to Feb 16, 2026 gets no reminder'),
            missing.isNotEmpty);
        expect(notices.contains('one reminder too many'), tooMany.isNotEmpty);
        expect(news(await bring(file)), isEmpty);
      });
    }

    for (final (what, periods, expected) in [
      (
        'a dose time that ends before the other',
        [
          (['8:00 AM'], 2, 4),
          (['8:00 PM'], 2, 6),
        ],
        ['2 8', '2 20', '3 8', '3 20', '4 8', '4 20', '5 20', '6 20'],
      ),
      (
        'only at night',
        [
          (['1:00 AM'], 2, 5),
        ],
        ['2 1', '3 1', '4 1', '5 1'],
      ),
      (
        'two periods with days between',
        [
          (['8:00 AM'], 2, 3),
          (['8:00 AM'], 6, 7),
        ],
        ['2 8', '3 8', '6 8', '7 8'],
      ),
    ]) {
      test('with $what', () async {
        await bring(_file({
          'treatment_plans': [
            _entry(_plan, {
              'dosing_schedules': [
                for (final (times, starts, ends) in periods)
                  {
                    'dosing_pattern': 'Every day',
                    'weekdays': <Object?>[],
                    'dose_times': times,
                    'starts': 'Feb $starts, 2026',
                    'ends': 'Feb $ends, 2026',
                    'dose': {'amount': '300', 'unit': 'mcg'},
                  },
              ],
            }),
          ],
        }, exportedAt: 'Feb 20, 2026 9:00 AM CET'));
        final due = [
          for (final (date, dose)
              in (await regimen()).dosesBetween(feb(1), feb(28)))
            date.toDateTimeAt(dose.time!),
        ]..sort();
        expect([
          for (final it in due) '${it.day} ${it.hour}',
        ], expected);
      });
    }

    test('deleted in Nikki stays deleted, its new doses come', () async {
      Uint8List file({bool isNewer = false}) => _file({
            'treatment_plans': [_entry(_plan)],
            'dose_history': [
              _entry(_dose),
              if (isNewer)
                _entry(_dose, {
                  'taken': 'Feb 3, 2026 10:05 PM CET',
                  'added': 'Feb 3, 2026 10:06 PM CET',
                }),
            ],
          }, exportedAt: 'Feb ${isNewer ? 4 : 3}, 2026 9:00 AM CET');
      await bring(file());
      final lists = await db.providers(preferences);
      await lists.schedules
          .deleteSchedule((await db.schedules()).values.single);
      await bring(file(isNewer: true));
      expect(await db.schedules(), isEmpty);
      expect(await intakes(), hasLength(2));
      expect((await intakes()).map((it) => it.scheduleId), everyElement(null));
    });
  });

  group('the vial of a dose', () {
    test('is asked for when a rounded draw fits two', () async {
      final incoming = await read(_file({
        'dose_history': [
          _entry(_dose, {
            'dose.amount': '250',
            'dose.draw_volume_ml': '0.03',
          }),
        ],
        'inventory': [
          _entry(_vial, {
            'powder.amount': '30',
            'label': 'ten',
            'components': <Object?>[],
          }),
          _entry(_vial, {
            'powder.amount': '25',
            'label': 'eight',
            'components': <Object?>[],
          }),
        ],
      }));
      expect(incoming.questions, hasLength(1));
    });

    test('is asked for in a handful of questions', () async {
      final file = _file({
        'dose_history': [
          for (var day = 2; day <= 12; day++)
            _entry(_dose, {
              'taken': 'Feb $day, 2026 10:05 PM CET',
              'added': 'Feb $day, 2026 10:05 PM CET',
            }),
        ],
        'inventory': [
          for (var day = 1; day <= 12; day++)
            _entry(_vial, {
              'mixed': 'Feb $day, 2026',
              'added': 'Feb $day, 2026 6:05 PM CET',
            }),
        ],
      });
      final incoming = await read(file);
      expect(incoming.questions, hasLength(5));
      final answers = {for (final it in incoming.questions) it.id: ''};
      expect((await read(file, answers)).questions, hasLength(10));
    });

    test('is none that was mixed a day later', () async {
      await bring(_file({
        'dose_history': [_entry(_dose)],
        'inventory': [
          _entry(_vial, {'mixed': 'Feb 3, 2026', 'opened': 'Feb 3, 2026'}),
        ],
      }));
      expect((await intakes()).single.medicationSupplyItemId, isNull);
    });
  });

  group('a vial', () {
    Future<MedicationSupplyItem> only() async =>
        (await db.supplies()).values.single as MedicationSupplyItem;

    test('without a person is everybody\'s', () async {
      await bring(_file({
        'dose_history': [
          _entry(_dose, {'for': 'Alex'})
        ],
        'inventory': [
          _entry(_vial, {'used_for': null})
        ],
      }));
      final dose = (await db.query('medication_intakes')).single;
      expect(dose['medicationSupplyItemId'], (await only()).id);
    });

    test('fits a dose up to 6 % beside its draw', () async {
      for (final (drawn, fits) in [
        ('0.095', true),
        ('0.105', true),
        ('0.092', false),
        ('0.109', false),
      ]) {
        final incoming = await read(_file({
          'dose_history': [
            _entry(_dose, {'dose.draw_volume_ml': drawn})
          ],
          'inventory': [_entry(_vial)],
        }));
        final dose =
            incoming.rows.singleWhere((it) => it.table == 'medication_intakes');
        expect(dose.values['medicationSupplyItemId'], fits ? isNotNull : isNull,
            reason: drawn);
      }
    });

    test('in mg is not what a dose in IU came from', () async {
      final incoming = await read(_file({
        'dose_history': [
          _entry(_dose, {
            'dose.amount': '3',
            'dose.unit': 'IU',
            'dose.draw_volume_ml': null,
          }),
        ],
        'inventory': [_entry(_vial)],
      }));
      final dose =
          incoming.rows.singleWhere((it) => it.table == 'medication_intakes');
      expect(dose.values['medicationSupplyItemId'], isNull);
      expect('${dose.values['takenDose']}', '3');
    });

    test('never gives more to a dose than the dose holds', () async {
      for (final (drawn, isShared) in [('0.06', true), ('0.12', false)]) {
        final incoming = await read(_file({
          'dose_history': [
            _entry(_dose, {
              'inventory_label': 'old',
              'dose.second_vial_label': 'new',
              'dose.second_vial_draw_volume_ml': drawn,
            }),
          ],
          'inventory': [
            _entry(_vial, {'label': 'old'}),
            _entry(_vial, {'label': 'new', 'added': 'Feb 1, 2026 6:07 PM CET'}),
          ],
        }));
        expect(incoming.rows.any((it) => it.table == 'nikki_intake_supplies'),
            isShared);
      }
    });

    test('is never fuller than full or emptier than empty', () async {
      for (final (left, remaining) in [('3.4', '9'), ('0', '0')]) {
        await bring(
          _file({
            'inventory': [
              _entry(_vial, {'remaining_volume_ml': left})
            ],
          }),
          tick: (_) => true,
        );
        final vial = await only();
        expect('${vial.totalDose} ${vial.remainingDose}', '9 $remaining');
        expect('${vial.usedDose}', left == '0' ? '9' : '0');
      }
    });

    test('has no blend where the parts do not fit', () async {
      for (final (amount, unit, fits) in [
        ('5', 'mg', true),
        ('4', 'mg', false),
        ('6', 'mg', false),
        ('5', 'IU', false),
      ]) {
        final incoming = await read(_file({
          'inventory': [
            _entry(_vial, {
              'components': [
                {'compound': 'Sermorelin', 'amount': '4', 'unit': 'mg'},
                {'compound': 'Ipamorelin', 'amount': amount, 'unit': unit},
              ],
            }),
          ],
        }));
        final vial =
            incoming.rows.singleWhere((it) => it.table == 'nikki_vials');
        expect('${vial.values['parts'] ?? ''}'.contains('Ipamorelin'), fits,
            reason: '$amount $unit');
        expect(
            incoming.unusedParts
                .any((it) => it.field == t.importFieldComponents),
            !fits);
      }
    });

    test('bought with two packs in one minute is in neither', () async {
      for (final (count, isLinked) in [(1, true), (2, false)]) {
        final incoming = await read(_file({
          'batches': [
            for (var i = 0; i < count; i++)
              {
                'compound': 'Sermorelin',
                'kind': 'Vial',
                'lot': 'L$i',
                'added': 'Feb 1, 2026 6:00 PM CET',
              },
          ],
          'inventory': [
            _entry(_vial, {'batch_added': 'Feb 1, 2026 6:00 PM CET'})
          ],
        }));
        final vial =
            incoming.rows.singleWhere((it) => it.table == 'nikki_vials');
        expect(vial.values['batchId'], isLinked ? isNotNull : isNull);
      }
    });

    test('mixed from one of two bottles with one label names neither',
        () async {
      for (final (count, isLinked) in [(1, true), (2, false)]) {
        final incoming = await read(_file({
          'mixing_liquids': [
            for (var i = 0; i < count; i++)
              {
                'kind': 'BAC water',
                'status': 'Active',
                'label': 'Kitchen',
                'volume_ml': '30',
                'added': 'Feb 1, 2026 6:0$i PM CET',
              },
          ],
          'inventory': [
            _entry(_vial, {'mixing_liquid_label': 'Kitchen'})
          ],
        }));
        final liquid =
            incoming.rows.singleWhere((it) => it.table == 'nikki_vial_liquids');
        expect(liquid.values['bottleId'], isLinked ? isNotNull : isNull);
        expect(
            incoming.unusedParts
                .any((it) => it.field == t.importFieldMixingLiquidLabel),
            !isLinked);
      }
    });

    test('with an unknown rest lost only its own part of a dose', () async {
      await bring(_file({
        'dose_history': [
          _entry(_dose, {
            'inventory_label': 'old',
            'dose.draw_volume_ml': '0.04',
            'dose.second_vial_label': 'new',
            'dose.second_vial_draw_volume_ml': '0.06',
          }),
        ],
        'inventory': [
          _entry(_vial, {'label': 'old', 'remaining_volume_ml': null}),
          _entry(_vial, {
            'label': 'new',
            'remaining_volume_ml': null,
            'added': 'Feb 1, 2026 6:07 PM CET',
          }),
        ],
      }));
      expect({
        for (final it in (await db.supplies()).values)
          it.name: '${(it as MedicationSupplyItem).remainingDose}',
      }, {
        'old': '8.88',
        'new': '8.82',
      });
    });
  });

  test('a schedule is as paused as the file says, whatever changed before',
      () async {
    await bring(_file({
      'treatment_plans': [
        _entry(_plan, {'paused': 'Feb 4, 2026 8:00 AM CET', 'status': 'Paused'})
      ],
      'treatment_plan_changes': [
        {
          'treatment_plan': 'Sermorelin - evenings',
          'for': 'Sam',
          'compound': 'Sermorelin',
          'from': 'Paused',
          'to': 'Active',
          'changed': 'Feb 6, 2026 8:00 AM CET',
        },
      ],
    }, exportedAt: 'Feb 12, 2026 9:00 AM CET'));
    expect((await regimen()).status.name, 'paused');
  });

  test('a dose logged days late is the planned one, not weeks late', () async {
    for (final (day, scheduled) in [(6, feb(2)), (12, null)]) {
      final incoming = await read(_file({
        'treatment_plans': [_entry(_plan)],
        'planned_dose_history': [_entry(_planned)],
        'dose_history': [
          _entry(_dose, {'taken': 'Feb $day, 2026 10:05 PM CET'})
        ],
      }, exportedAt: 'Feb 20, 2026 9:00 AM CET'));
      final dose =
          incoming.rows.singleWhere((it) => it.table == 'medication_intakes');
      expect(dose.values['scheduledDate'], scheduled?.toString());
    }
  });

  test('a time the clocks skipped is the one after the change', () async {
    await bring(_file({
      'dose_history': [
        _entry(_dose, {'taken': 'Mar 29, 2026 2:30 AM'})
      ],
    }, exportedAt: 'Apr 2, 2026 9:00 AM CEST'));
    expect((await intakes()).single.takenDateTime!.toUtc(),
        DateTime.utc(2026, 3, 29, 1, 30));
  });

  test('a dose of two running schedules with one name has none', () async {
    for (final (count, isLinked) in [(1, true), (2, false)]) {
      final incoming = await read(_file({
        'treatment_plans': [
          for (var i = 0; i < count; i++)
            _entry(_plan, {'added': 'Feb 1, 2026 6:0$i PM CET'}),
        ],
        'dose_history': [_entry(_dose)],
      }));
      final dose =
          incoming.rows.singleWhere((it) => it.table == 'medication_intakes');
      expect(dose.values['scheduleId'], isLinked ? isNotNull : isNull);
      expect(
          incoming.unusedParts
              .any((it) => it.field == t.importFieldTreatmentPlan),
          !isLinked);
    }
  });

  test('a schedule with two doses at one time says it is not known', () async {
    final period = (_entry(_plan)['dosing_schedules'] as List).single;
    final file = _file({
      'treatment_plans': [
        _entry(_plan, {
          'dosing_schedules': [
            period,
            {
              ...period as Map<String, Object?>,
              'weekdays': ['Mon'],
            },
          ],
        }),
      ],
    });
    expect((await read(file)).notices,
        contains(t.importRhythmUnknown(name: 'Sermorelin - evenings')));
    await bring(file);
    expect((await regimen()).dosesOn(feb(9)).map((it) => it.time),
        everyElement(isNull));
  });

  test('a schedule never mixes two units', () async {
    Map<String, Object?> period(String from, String amount, String unit) => {
          ...((_entry(_plan)['dosing_schedules'] as List).single as Map)
              .cast<String, Object?>(),
          'dose_times': [from],
          'dose': {'amount': amount, 'unit': unit},
        };
    final file = _file({
      'treatment_plans': [
        _entry(_plan, {
          'dosing_schedules': [
            period('8:00 AM', '300', 'mcg'),
            period('8:00 PM', '5', 'IU'),
          ],
        }),
      ],
    });
    expect((await read(file)).unusedParts.map((it) => it.field),
        contains(t.importFieldUnit));
    await bring(file);
    expect((await regimen()).dosesOn(feb(5)).map((it) => '${it.dose}').toSet(),
        {'0.3', '0'});
  });

  test('a schedule goes on after a pause, also without a "from"', () async {
    await bring(_file({
      'treatment_plans': [_entry(_plan)],
      'treatment_plan_changes': [
        for (final (day, status) in [(4, 'Paused'), (7, 'Active')])
          {
            'treatment_plan': 'Sermorelin - evenings',
            'for': 'Sam',
            'compound': 'Sermorelin',
            'from': null,
            'to': status,
            'changed': 'Feb $day, 2026 8:00 AM CET',
          },
      ],
    }, exportedAt: 'Feb 12, 2026 9:00 AM CET'));
    final plan = await regimen();
    expect(plan.status.name, 'active');
    expect([
      for (var day = 2; day <= 9; day++)
        if (plan.dosesOn(feb(day)).isNotEmpty) day,
    ], [
      2,
      3,
      7,
      8,
      9,
    ]);
  });

  group('equal rows', () {
    final one = _entry(_dose);
    final two = _entry(_dose, {'notes': 'second', 'compound': 'Ipamorelin'});

    test('one less in the file deletes and doubles nothing', () async {
      await bring(_file({
        'dose_history': [one, one, two, one]
      }));
      final before = await db.dump();
      for (final doses in [
        [one, two, one],
        [two, one, one, one],
        [two],
        [one],
      ]) {
        expect(news(await bring(_file({'dose_history': doses}))), isEmpty);
      }
      expect(await db.dump(), before);
      expect(
          news(await bring(_file({
            'dose_history': [one, one, one, one, two]
          }))),
          contains(('medication_intakes', MergeState.added)));
      expect(await intakes(), hasLength(5));
    });

    test('one deleted in Nikki does not come back', () async {
      final file = _file({
        'dose_history': [one, one, one]
      });
      await bring(file);
      await db.delete('medication_intakes',
          where: 'id = ?', whereArgs: [(await intakes())[1].id]);
      await bring(file);
      await bring(_file({
        'dose_history': [one, one]
      }));
      expect(await intakes(), hasLength(2));
    });

    test('thousands made in one minute are compared in time', () async {
      final file = _file({
        'dose_history': [
          for (var i = 0; i < 3000; i++)
            _entry(_dose, {
              'taken':
                  'Feb ${1 + i % 28}, 2026 ${1 + i % 12}:${10 + i % 50} PM CET',
              'notes': '$i',
            }),
        ],
      });
      await bring(file);
      final watch = Stopwatch()..start();
      expect(news(await bring(file)), isEmpty);
      expect(watch.elapsed, lessThan(const Duration(seconds: 15)));
    });
  });

  test('an older file after a newer one takes nothing back', () async {
    final older = _file({
      'treatment_plans': [_entry(_plan)],
      'dose_history': [_entry(_dose)],
      'inventory': [_entry(_vial)],
    });
    final newer = _file({
      'treatment_plans': [
        _entry(_plan, {
          'name': 'Later',
          'dosing_schedules': [
            {
              'dosing_pattern': 'Every day',
              'weekdays': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
              'dose_times': ['9:00 PM'],
              'starts': 'Feb 2, 2026',
              'dose': {'amount': '500', 'unit': 'mcg'},
            },
          ],
        }),
      ],
      'dose_history': [
        _entry(_dose, {'treatment_plan': 'Later', 'notes': 'sore'}),
        _entry(_dose, {
          'treatment_plan': 'Later',
          'taken': 'Feb 3, 2026 9:05 PM CET',
          'added': 'Feb 3, 2026 9:05 PM CET',
        }),
      ],
      'inventory': [
        _entry(_vial, {'remaining_volume_ml': '2.8'})
      ],
    }, exportedAt: 'Feb 4, 2026 9:00 AM CET');
    await bring(newer);
    final before = await db.dump();
    await bring(older);
    final after = await db.dump();
    for (final table in before.keys) {
      if (table == 'nikki_imported_rows') continue;
      expect(after[table], before[table], reason: table);
    }
  });

  group('a damaged file', () {
    Map<String, Object?> whole() => jsonDecode(utf8.decode(_file({
          'treatment_plans': [
            _entry(_plan),
            _entry(_plan, {
              'name': 'Nights',
              'dosing_schedules': [
                {
                  'dosing_pattern': 'Cycle',
                  'days_on': 5,
                  'days_off': 2,
                  'dose_times': ['8:00 AM'],
                  'starts': 'Jan 5, 2026',
                  'counting_from': 'Jan 7, 2026',
                  'ends': 'Mar 5, 2026',
                  'dose': {'amount': '0.3', 'unit': 'mg', 'draw_amount': '10'},
                },
              ],
            }),
            _entry(_plan, {
              'name': 'When needed',
              'dosing_schedules': <Object?>[],
              'dose_when_needed': {'amount': '1', 'unit': 'mg'},
            }),
          ],
          'treatment_plan_changes': [
            {
              'treatment_plan': 'Sermorelin - evenings',
              'for': 'Sam',
              'compound': 'Sermorelin',
              'from': 'Active',
              'to': 'Paused',
              'reason': 'Break',
              'symptoms_named': ['Headache'],
              'changed': 'Feb 2, 2026 11:00 PM CET',
            },
          ],
          'planned_dose_history': [
            _entry(_planned),
            _entry(_planned, {
              'scheduled_for': 'Feb 1, 2026 10:00 PM CET',
              'status': 'Skipped',
              'skip_reason': 'Travel',
            }),
          ],
          'dose_history': [
            _entry(_dose),
            _entry(_dose, {
              'for': 'Alex',
              'inventory_label': 'a',
              'dose.second_vial_label': 'b',
              'dose.second_vial_draw_volume_ml': '0.05',
            }),
          ],
          'inventory': [
            _entry(_vial, {'label': 'a'}),
            _entry(_vial, {'label': 'b'}),
            _entry(_vial, {
              'status': 'Powder only',
              'mixing_liquid_volume_ml': null,
              'remaining_volume_ml': null,
              'mixed': null,
            }),
          ],
          'low_inventory_thresholds': [
            {
              'container': 'Vial',
              'amount': '20',
              'unit': '%',
              'customized': true,
            },
          ],
          'mixing_liquids': [
            {
              'kind': 'BAC water',
              'status': 'Active',
              'label': 'Kitchen',
              'used_for': 'Sam',
              'volume_ml': '30',
              'added': 'Feb 1, 2026 6:00 PM CET',
            },
          ],
          'batches': [
            {
              'kind': 'BAC water',
              'brand': 'Clearwell',
              'containers': 2,
              'added': 'Feb 1, 2026 6:00 PM CET',
            },
          ],
          'injection_locations': [
            {'name': 'Left Abdomen', 'for': 'Sam'},
          ],
          'symptom_checks': [
            {
              'kind': 'Baseline',
              'week_from': 'Jan 26, 2026',
              'week_to': 'Feb 1, 2026',
              'answered': 'Feb 2, 2026 8:00 AM CET',
              'answer': 'Felt fine',
            },
          ],
          'reminders': [
            {'type': 'dose', 'enabled': true},
          ],
        }))) as Map<String, Object?>;

    Future<void> comesInOrSaysWhy(Uint8List bytes, String what) async {
      final before = await db.dump();
      try {
        final incoming =
            await const PeptideTracker().read(bytes, dayStart: 240);
        if (incoming == null) return;
        final merge = await Merge.prepare(db, 'peptide_tracker', incoming.rows);
        await merge.apply({...merge.rows}, preferences);
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty,
            reason: what);
        for (final schedule in (await db.schedules()).values) {
          DoseHistory(await readRegimen(db, schedule), const [])
              .between(feb(1), feb(20));
        }
        await intakes();
        await db.supplies();
        final again =
            (await const PeptideTracker().read(bytes, dayStart: 240))!;
        expect(news(await Merge.prepare(db, 'peptide_tracker', again.rows)),
            isEmpty,
            reason: what);
      } on FormatException catch (error) {
        expect(error.message, isNotEmpty);
        expect(await db.dump(), before, reason: what);
      } catch (error, stack) {
        fail('$what: $error\n$stack');
      }
    }

    Future<void> clear() async {
      await db.execute('PRAGMA foreign_keys = OFF');
      for (final table in await db.dump().then((it) => it.keys.toList())) {
        await db.delete(table,
            where: table == 'nikki_people' ? 'id != 0' : null);
      }
      await db.execute('PRAGMA foreign_keys = ON');
      await preferences.reload(person: 0);
    }

    for (var seed = 0; seed < 12; seed++) {
      test('in one field or more, $seed', () async {
        final random = Random(seed);
        for (var i = 0; i < 25; i++) {
          final file = whole();
          final said = <String>[];
          for (var n = 0; n <= random.nextInt(3); n++) {
            final places = <(Object, Object, String)>[];
            void walk(Object? node, String path) {
              if (node is Map) {
                for (final key in node.keys) {
                  places.add((node, key as Object, '$path/$key'));
                  walk(node[key], '$path/$key');
                }
              } else if (node is List) {
                for (var at = 0; at < node.length; at++) {
                  places.add((node, at, '$path/$at'));
                  walk(node[at], '$path/$at');
                }
              }
            }

            walk(file, '');
            final (parent, key, path) = places[random.nextInt(places.length)];
            final old = (parent as dynamic)[key];
            final value = [
              null,
              '',
              ' ',
              true,
              -1,
              0,
              1e308,
              123456789012345,
              'NaN',
              '-5',
              '1e99',
              '0',
              'Feb 30, 2026 9:00 PM CET',
              'Jan 1, 0000 9:00 PM CET',
              'Dec 31, 9999 9:00 PM CET',
              'Feb 2, 2026 99:99 PM CET',
              '💉\u0000|#1/part',
              <Object?>[],
              <String, Object?>{},
              [null],
              [old],
              {'x': old},
              '$old$old',
              if (old is List) [...old, ...old],
              'x' * 5000,
            ];
            final chosen = value[random.nextInt(value.length)];
            if (random.nextInt(6) == 0 && parent is Map) {
              parent.remove(key);
              said.add('$path gone');
            } else {
              (parent as dynamic)[key] = chosen;
              said.add('$path = '
                  '${jsonEncode(chosen).split('').take(60).join()}');
            }
          }
          await comesInOrSaysWhy(
              utf8.encode(jsonEncode(file)), 'seed $seed.$i: $said');
          await clear();
        }
      });
    }

    test('in its bytes', () async {
      final random = Random(1);
      final bytes = utf8.encode(jsonEncode(whole()));
      for (var i = 0; i < 120; i++) {
        final damaged = Uint8List.fromList(random.nextBool()
            ? bytes.sublist(0, random.nextInt(bytes.length))
            : bytes);
        for (var n = 0; n < random.nextInt(4) && damaged.isNotEmpty; n++) {
          damaged[random.nextInt(damaged.length)] = random.nextInt(256);
        }
        await comesInOrSaysWhy(damaged, 'bytes $i');
        await clear();
      }
    });

    test('nested without end', () async {
      const depth = 200000;
      final nested = '${'[' * depth}${']' * depth}';
      for (final json in [
        '{"metadata": {"app": "peptidetracker.ai"}, "x": $nested}',
        '{"metadata": {"app": "peptidetracker.ai"}, "account": '
            '{"timezone": "Europe/Berlin", "x": $nested}}',
      ]) {
        await expectLater(
            const PeptideTracker().read(utf8.encode(json), dayStart: 240),
            throwsFormatException);
      }
    });
  });

  group('the calendar on the day of the export', () {
    for (var seed = 0; seed < 60; seed++) {
      test('shows what the file says, $seed', () async {
        final random = Random(seed);
        final start = DateTime(2026, 1, 1 + random.nextInt(20));
        final exported = start.add(Duration(days: 3 + random.nextInt(40)));
        final times = [
          for (final hour in {
            random.nextInt(24),
            if (random.nextBool()) random.nextInt(24),
          })
            (hour, 5 * random.nextInt(12)),
        ];
        final isEarlyBesideLate =
            times.any((it) => it.$1 < 4) && times.any((it) => it.$1 >= 4);
        final kind = isEarlyBesideLate ? 0 : random.nextInt(3);
        final weekdays = {
          for (var i = 0; i < 1 + random.nextInt(6); i++) 1 + random.nextInt(7),
        };
        final on = 1 + random.nextInt(5);
        final off = 1 + random.nextInt(4);
        final every = 1 + random.nextInt(6);
        bool isOn(DateTime day) => switch (kind) {
              0 => weekdays.contains(day.weekday),
              1 => _days(start, day) % every == 0,
              _ => _days(start, day) % (on + off) < on,
            };
        const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        String time(int hour, int minute) =>
            '${hour % 12 == 0 ? 12 : hour % 12}:'
            '${'$minute'.padLeft(2, '0')} ${hour < 12 ? 'AM' : 'PM'}';
        String date(DateTime day) => '${const [
              'Jan',
              'Feb',
              'Mar',
              'Apr'
            ][day.month - 1]} ${day.day}, ${day.year}';
        final end = random.nextInt(3) == 0
            ? start.add(Duration(days: 2 + random.nextInt(60)))
            : null;
        final now = DateTime(exported.year, exported.month, exported.day, 12);
        final doses = <Map<String, Object?>>[];
        final planned = <Map<String, Object?>>[];
        final expected = <DateTime, DoseState>{};
        final coming = <DateTime>{};
        for (var i = 0; i < 120; i++) {
          final day = DateTime(start.year, start.month, start.day + i);
          if (!isOn(day) || end != null && day.isAfter(end)) continue;
          for (final (hour, minute) in times) {
            final at = DateTime(day.year, day.month, day.day, hour, minute);
            if (at.isAfter(now)) {
              coming.add(at);
              continue;
            }
            final state = [
              DoseState.taken,
              DoseState.taken,
              DoseState.skipped,
              DoseState.missed,
            ][random.nextInt(4)];
            expected[at] = state;
            final shown = '${date(at)} ${time(hour, minute)}';
            planned.add(_entry(_planned, {
              'scheduled_for': shown,
              'status':
                  '${state.name[0].toUpperCase()}${state.name.substring(1)}',
            }));
            if (state == DoseState.taken) {
              final late = at.add(Duration(minutes: random.nextInt(90)));
              doses.add(_entry(_dose, {
                'taken': '${date(late)} ${time(late.hour, late.minute)}',
                'added': '${date(late)} ${time(late.hour, late.minute)}',
              }));
            }
          }
        }
        final file = _file({
          'treatment_plans': [
            _entry(_plan, {
              'added': '${date(start)} 12:00 AM',
              'dosing_schedules': [
                {
                  'dosing_pattern': ['Days', 'Interval', 'Cycle'][kind],
                  'repeat_every_days': kind == 1 ? every : null,
                  'weekdays': [
                    if (kind == 0)
                      for (final it in weekdays) names[it - 1],
                  ],
                  'days_on': kind == 2 ? on : null,
                  'days_off': kind == 2 ? off : null,
                  'dose_times': [for (final (h, m) in times) time(h, m)],
                  'counting_from': null,
                  'starts': date(start),
                  'ends': end == null ? null : date(end),
                  'dose': {'amount': '300', 'unit': 'mcg'},
                },
              ],
            }),
          ],
          'planned_dose_history': planned,
          'dose_history': doses,
        }, exportedAt: '${date(now)} 12:00 PM', timezone: 'Europe/Paris');
        await withClock(Clock.fixed(now), () async {
          await bring(file);
          final history = DoseHistory(await regimen(), await intakes());
          final from = history.firstDate.subtract(const Duration(days: 9));
          final records = history.between(
              from, DateTime(start.year, start.month, start.day + 100).toDate);
          expect({
            for (final it in records)
              if (it.state != DoseState.planned && !it.dateTime.isAfter(now))
                it.dateTime: it.state,
          }, expected);
          expect(history.overdue, isEmpty);
          final limit = DateTime(start.year, start.month, start.day + 100, 4);
          expect({
            for (final it in records)
              if (it.dateTime.isAfter(now)) it.dateTime,
          }, {
            for (final it in coming)
              if (it.isBefore(limit)) it,
          });
          expect(news(await bring(file)), isEmpty);
        });
      });
    }
  });
}

/// @agent claude-opus-5-6
int _days(DateTime from, DateTime to) => DateTime.utc(to.year, to.month, to.day)
    .difference(DateTime.utc(from.year, from.month, from.day))
    .inDays;
