import 'dart:convert';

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
}
