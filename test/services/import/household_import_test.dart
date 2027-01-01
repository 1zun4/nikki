import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/controllers/notification_planner.dart';
import 'package:mona/controllers/placement_manager.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/personal_diary.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/mona_backup.dart';
import 'package:mona/services/import/peptide_tracker.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/vial_store.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../diary.dart';
import 'mona_backups.dart';
import 'peptide_tracker_exports.dart';

const _tablesOfPeople = {
  'medication_schedules',
  'medication_intakes',
  'supply_items',
  'nikki_vials',
  'nikki_mixing_liquids',
};

String _at(int day, {int hour = 21, int minute = 0}) =>
    shown(DateTime(2026, 1, day, hour, minute));

/// @agent claude-opus-5-6
Map<String, Object?> _export({
  String keeper = 'Kim',
  String kimsAmount = '0.5',
  List<Map<String, Object?>> morePlans = const [],
  List<Map<String, Object?>> moreDoses = const [],
  List<Map<String, Object?>> moreStock = const [],
  List<Map<String, Object?>> liquids = const [],
  List<Map<String, Object?>> sites = const [],
  String left = '1.5',
}) =>
    anExport(
      plans: [
        aPlan(),
        aPlan(
          compound: 'Semaglutide',
          person: 'Kim',
          dosing: [aDosing(amount: kimsAmount)],
        ),
        ...morePlans,
      ],
      doses: [
        aLoggedDose(_at(5), label: 'Mine'),
        aLoggedDose(_at(5, minute: 20),
            compound: 'Semaglutide',
            person: 'Kim',
            label: 'Theirs',
            site: 'Left Abdomen'),
        ...moreDoses,
      ],
      inventory: [
        aStoredVial(label: 'Mine'),
        aStoredVial(
          compound: 'Semaglutide',
          person: keeper,
          label: 'Theirs',
          left: left,
        ),
        ...moreStock,
      ],
      liquids: liquids,
      sites: sites,
    );

Map<String, Object?> _kimsDose(int day, {String site = 'Left Abdomen'}) =>
    aLoggedDose(_at(day),
        compound: 'Semaglutide', person: 'Kim', label: 'Theirs', site: site);

/// @agent claude-opus-5-6
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  initializeDateFormatting();

  late Database db;
  late Household household;

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (call) async => call.method == 'getLocalTimezone' ? 'Etc/UTC' : null,
    );
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Nikki',
      packageName: 'net.ccbluex.nikki',
      version: '0.5.0',
      buildNumber: '500',
      buildSignature: '',
    );
    db = await AppDatabase.getInstance().database;
    household = await Household.open(await PreferencesService.init());
    await household.settled();
  });

  PersonalDiary diaryOf(int person) => household.diaryOf(person)!;

  Future<Merge> prepare(
    Map<String, Object?> export, {
    int person = yourself,
    Map<String, String> answers = const {},
  }) async {
    final preferences = diaryOf(person).preferences;
    final incoming = await const PeptideTracker().read(
      asExport(export),
      dayStart: 240,
      answers: {...preferences.importAnswers('peptide_tracker'), ...answers},
    );
    return Merge.prepare(db, 'peptide_tracker', incoming!.rows, person: person);
  }

  Future<void> apply(
    Merge merge, {
    int person = yourself,
    bool Function(MergeRow row)? tick,
  }) async {
    await merge.apply({
      for (final row in merge.rows)
        if (row.state != MergeState.added &&
            row.state != MergeState.present &&
            (tick?.call(row) ?? false))
          row,
    }, diaryOf(person).preferences);
    await household.reload();
    await household.settled();
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  }

  Future<void> bring(
    Map<String, Object?> export, {
    int person = yourself,
    bool Function(MergeRow row)? tick,
  }) async =>
      apply(await prepare(export, person: person), person: person, tick: tick);

  Set<String> changesIn(Merge merge) => {
        for (final row in merge.rows)
          if (row.state != MergeState.present)
            '${row.table} ${row.state.name} ${row.differences.join(',')}',
      };

  int kim() => household.people.singleWhere((it) => it.name == 'Kim').id;

  Set<String> schedulesOf(int person) =>
      {for (final it in diaryOf(person).schedules.schedules) it.name};

  List<int> daysOf(int person) => [
        for (final it in diaryOf(person).intakes.intakes)
          it.takenDateTime!.toLocal().day,
      ]..sort();

  int idOf(String schedule) => household.diaries
      .expand((it) => it.schedules.schedules)
      .singleWhere((it) => it.name == schedule)
      .id;

  Stocked part(String name) => household.diaries
      .expand((it) => it.supplies.stock)
      .firstWhere((it) => switch (it) {
            StockedItem(:final item) => item.name == name,
            StockedPowder(:final vial) => vial.name == name,
            StockedBottle(:final bottle) => bottle.brand == name,
          });

  Decimal leftIn(String vial) =>
      ((part(vial) as StockedItem).item as MedicationSupplyItem).remainingDose;

  Future<MedicationIntake> take(
    int person,
    String schedule,
    int day, {
    String? vial,
    String amount = '0.25',
  }) async {
    final diary = diaryOf(person);
    final intake = await diary.manager.takeMedication(
      takenDose: Decimal.parse(amount),
      takenDateTime: DateTime.utc(2026, 1, day, 20),
      scheduledDate: Date(year: 2026, month: 1, day: day),
      scheduledTime: const TimeOfDay(hour: 21, minute: 0),
      schedule: diary.schedules.getScheduleById(idOf(schedule))!,
      medicationItem: vial == null
          ? null
          : (part(vial) as StockedItem).item as MedicationSupplyItem,
      consumableItems: const [],
      placements: const [],
    );
    await household.settled();
    return intake;
  }

  group('a person from a file', () {
    test('is there like one added by hand', () async {
      await bring(_export());
      final id = kim();
      expect(household.hasOthers, isTrue);
      expect(schedulesOf(yourself), {'Ipamorelin'});
      expect(schedulesOf(id), {'Semaglutide'});
      expect(daysOf(id), [5]);
      expect(diaryOf(id).preferences.placementsList,
          const [PresetPlacement(PlacementPreset.leftAbdomen)]);
      expect(diaryOf(yourself).preferences.placementsList,
          const [PresetPlacement(PlacementPreset.leftThigh)]);

      final diary = diaryOf(id);
      withClock(Clock.fixed(DateTime(2026, 1, 20, 12)), () {
        final planned = NotificationPlanner(
          diary.intakes,
          diary.schedules,
          diary.states.regimenOf,
        ).planNotifications(maxScheduled: 5);
        expect(planned, isNotEmpty);
        expect({for (final it in planned) it.schedule.name}, {'Semaglutide'});
      });

      await diaryOf(id)
          .preferences
          .setLogicalDayStart(const TimeOfDay(hour: 6, minute: 0));
      expect(diaryOf(yourself).preferences.logicalDayStartMinutesRaw, 240);

      await household.archive(id);
      expect(household.hasOthers, isFalse);
      await household.restore(id);
      expect(daysOf(id), [5]);
    });

    test('takes everything along when deleted', () async {
      final everything = _export(moreStock: [
        aPowder(compound: 'Semaglutide', label: 'Their powder', person: 'Kim'),
      ], liquids: [
        aLiquid(brand: 'Their water', person: 'Kim'),
      ], sites: [
        aSite('Belly', person: 'Kim'),
      ]);
      await bring(everything);
      expect(part('Their water').owner, kim());
      await household.delete(kim());
      expect(await db.query('nikki_owners'),
          everyElement(containsPair('person', yourself)));
      for (final table in _tablesOfPeople) {
        expect(
          await db.query(table),
          hasLength(switch (table) {
            'nikki_mixing_liquids' => 0,
            _ => 1,
          }),
          reason: table,
        );
      }
      expect(await db.query('nikki_settings', where: 'person != 0'), isEmpty);
      expect(daysOf(yourself), [5]);
      expect(leftIn('Mine'), Decimal.parse('3.75'));

      final before = await db.dump();
      final again = await prepare(everything);
      expect(again.rows.where((row) => row.state == MergeState.added), isEmpty);
      await apply(again);
      expect(await db.dump(), before);

      await bring(everything, tick: (_) => true);
      expect(daysOf(kim()), [5]);
      expect(schedulesOf(kim()), {'Semaglutide'});
      expect(part('Theirs').owner, kim());
      expect(leftIn('Theirs'), Decimal.parse('3.75'));
    });

    test('new doses of a deleted person do not slip in', () async {
      await bring(_export());
      await household.delete(kim());
      final merge = await prepare(_export(moreDoses: [_kimsDose(7)]));
      await apply(merge);
      expect(daysOf(yourself), [5]);
      expect(await db.query('medication_intakes'), hasLength(1));
    });

    test('keeps a new name, and the old one is free', () async {
      await bring(_export());
      final id = kim();
      await household.rename(id, 'Sam');
      await bring(_export(moreDoses: [
        _kimsDose(7),
        aLoggedDose(_at(9), person: 'Sam', kind: null),
      ]));
      expect(household.personOf(id)!.name, 'Sam');
      expect(daysOf(id), [5, 7]);
      final other = household.people
          .singleWhere((it) => it.name == 'Sam' && it.id != id)
          .id;
      expect(daysOf(other), [9]);
    });

    test('stays archived and gets new doses', () async {
      await bring(_export());
      final id = kim();
      await household.archive(id);
      await bring(_export(moreDoses: [_kimsDose(7)]));
      expect(household.hasOthers, isFalse);
      await household.restore(id);
      expect(daysOf(id), [5, 7]);
      expect(changesIn(await prepare(_export(moreDoses: [_kimsDose(7)]))),
          isEmpty);
    });
  });

  group('notes', () {
    Map<String, Object?> noted(String note, {String? amount}) => _export(
          kimsAmount: amount ?? '0.5',
          morePlans: [
            aPlan(compound: 'Retatrutide', person: 'Kim', notes: 'Plan $note'),
          ],
          moreStock: [
            aStoredVial(
                compound: 'Retatrutide',
                person: 'Kim',
                label: 'Noted vial',
                notes: 'Vial $note'),
            aPowder(
                compound: 'Retatrutide',
                person: 'Kim',
                label: 'Noted powder',
                notes: 'Powder $note'),
          ],
          liquids: [
            aLiquid(brand: 'Noted water', person: 'Kim', notes: 'Water $note'),
          ],
        );

    Map<String, String?> notes() {
      final supplies = household.diaries
          .firstWhere((it) => it.schedules.schedules
              .any((schedule) => schedule.name == 'Retatrutide'))
          .supplies;
      final diary = household.diaries.firstWhere((it) => it.schedules.schedules
          .any((schedule) => schedule.name == 'Retatrutide'));
      return {
        'schedule': diary.states
            .regimenOf(diary.schedules.getScheduleById(idOf('Retatrutide'))!)
            .state
            .note,
        for (final part in supplies.stock)
          if (switch (part) {
            StockedItem(:final item) => item.name,
            StockedPowder(:final vial) => vial.name!,
            StockedBottle(:final bottle) => bottle.brand!,
          }
              .startsWith('Noted'))
            part.runtimeType.toString(): switch (part) {
              StockedItem(:final item) =>
                supplies.historyOf(item.id)!.vial?.note,
              StockedPowder(:final vial) => vial.note,
              StockedBottle(:final bottle) => bottle.note,
            },
      };
    }

    Map<String, String> all(String note) => {
          'schedule': 'Plan $note',
          'StockedItem': 'Vial $note',
          'StockedPowder': 'Powder $note',
          'StockedBottle': 'Water $note',
        };

    test('come with the file, once', () async {
      await bring(noted('one'));
      expect(notes(), all('one'));
      expect(changesIn(await prepare(noted('one'))), isEmpty);
    });

    test('changed in the file are offered, mine stays', () async {
      await bring(noted('one'));
      final diary = diaryOf(kim());
      final state = diary.states
          .regimenOf(diary.schedules.getScheduleById(idOf('Retatrutide'))!)
          .state;
      await diary.states.setState(state.copyWith(note: () => 'Mine'));
      await bring(noted('one'));
      expect(notes()['schedule'], 'Mine');

      final merge = await prepare(noted('two'));
      expect(
        merge.rows
            .where((row) => row.state != MergeState.present)
            .expand((row) => row.differences)
            .toSet(),
        {'note'},
      );
      await apply(merge);
      expect(notes(), {...all('one'), 'schedule': 'Mine'});
      await bring(noted('two'), tick: (_) => true);
      expect(notes(), all('two'));
    });

    test('follow a schedule and its supplies', () async {
      await bring(noted('one'));
      final before = notes();
      await household.handOver(
          {idOf('Retatrutide')}, {(part('Noted vial') as StockedItem).item.id},
          to: yourself);
      expect(schedulesOf(yourself), contains('Retatrutide'));
      expect(notes()['schedule'], before['schedule']);
      expect(notes()['StockedItem'], before['StockedItem']);
      expect(changesIn(await prepare(noted('one'))), isEmpty);

      await household.delete(kim());
      expect(
        {
          for (final table in ['nikki_vials', 'nikki_mixing_liquids'])
            for (final row in await db.query(table)) row['note'],
        }.nonNulls,
        ['Vial one'],
      );
    });

    test('come back from a backup', () async {
      await bring(noted('one'));
      final preferences = diaryOf(yourself).preferences;
      final saved = await BackupService(preferences).backupJson();
      final before = await db.dump();
      await household.delete(kim());
      await BackupService(preferences)
          .restore(BackupService.restorable(utf8.encode(saved)));
      await household.reload();
      expect(await db.dump(), before);
      expect(notes(), all('one'));
      expect(changesIn(await prepare(noted('one'))), isEmpty);
    });
  });

  group('a schedule handed over stays there', () {
    setUp(() async {
      await bring(_export());
      await household.handOver({idOf('Semaglutide')}, const {}, to: yourself);
    });

    test('with the same file', () async {
      expect(daysOf(yourself), [5, 5]);
      final before = await db.dump();
      final merge = await prepare(_export());
      expect(changesIn(merge), isEmpty);
      await apply(merge, tick: (_) => true);
      expect(await db.dump(), before);
    });

    test('with new doses and a changed amount', () async {
      final newer = _export(kimsAmount: '1', moreDoses: [_kimsDose(7)]);
      final merge = await prepare(newer);
      expect(
        merge.rows
            .where((row) => row.state == MergeState.changed)
            .expand((row) => row.differences),
        isNot(contains('person')),
      );
      await apply(merge, tick: (_) => true);
      expect(schedulesOf(yourself), {'Ipamorelin', 'Semaglutide'});
      expect(
          diaryOf(yourself)
              .schedules
              .getScheduleById(idOf('Semaglutide'))!
              .dose,
          Decimal.one);
      expect(daysOf(yourself), [5, 5, 7]);
      expect(daysOf(kim()), isEmpty);
      expect(changesIn(await prepare(newer)), isEmpty);
    });

    test('also when the person is gone', () async {
      await household.delete(kim());
      await bring(_export(moreDoses: [_kimsDose(7)]));
      expect(daysOf(yourself), [5, 5, 7]);
      expect(household.hasOthers, isFalse);
    });

    test('and a dose logged by hand is not doubled', () async {
      await take(yourself, 'Semaglutide', 7);
      final newer = _export(moreDoses: [_kimsDose(7)]);
      final merge = await prepare(newer);
      expect(merge.rows.map((row) => row.state), contains(MergeState.similar));
      await apply(merge);
      expect(daysOf(yourself), [5, 5, 7]);
    });

    test('and its new sites come along', () async {
      await bring(_export(moreDoses: [_kimsDose(7, site: 'Calf')]));
      expect(diaryOf(yourself).preferences.placementsList,
          contains(const CustomPlacement('Calf')));
      expect(diaryOf(kim()).preferences.placementsList,
          isNot(contains(const CustomPlacement('Calf'))));
    });
  });

  group('who a supply is for', () {
    test('comes from the file', () async {
      await bring(_export(moreStock: [
        aStoredVial(compound: 'Semaglutide', person: 'Anyone', label: 'Ours'),
        aPowder(label: 'My powder'),
        aPowder(compound: 'Semaglutide', label: 'Their powder', person: 'Kim'),
        aPowder(compound: 'BPC-157', label: 'Our powder', person: 'Anyone'),
      ], liquids: [
        aLiquid(brand: 'My water'),
        aLiquid(
            brand: 'Our water',
            person: 'Anyone',
            added: 'Jan 2, 2026 8:00 AM GMT+1'),
        aLiquid(
            brand: 'Their water',
            person: 'Kim',
            added: 'Jan 3, 2026 8:00 AM GMT+1'),
      ]));
      expect({
        for (final name in [
          'Mine',
          'Theirs',
          'Ours',
          'My powder',
          'Their powder',
          'Our powder',
          'My water',
          'Our water',
          'Their water',
        ])
          name: part(name).owner,
      }, {
        'Mine': yourself,
        'Theirs': kim(),
        'Ours': null,
        'My powder': yourself,
        'Their powder': kim(),
        'Our powder': null,
        'My water': yourself,
        'Our water': null,
        'Their water': kim(),
      });
      for (final (person, others) in [(yourself, 'Theirs'), (kim(), 'Mine')]) {
        final vials = await VialStore(db, person: person).vials();
        final supplies = {for (final it in vials) it.supplyItemId};
        expect(supplies, isNot(contains(part(others).id)));
        expect(supplies, contains(part('Ours').id));
      }
    });

    for (final (before, after) in [('Kim', null), ('Anyone', 'Kim')]) {
      test('$before stays what somebody made of it', () async {
        await bring(_export(keeper: before));
        await household.keep(part('Theirs'),
            person: after == null ? null : kim());
        expect(changesIn(await prepare(_export(keeper: before))), isEmpty);
        await bring(
          _export(keeper: before, moreDoses: [_kimsDose(7)], left: '1.4'),
          tick: (_) => true,
        );
        expect(part('Theirs').owner, after == null ? null : kim());
        expect(leftIn('Theirs'), Decimal.parse('3.5'));
      });
    }

    test('changes when the file says so and somebody agrees', () async {
      await bring(_export());
      final merge = await prepare(_export(keeper: 'Anyone'));
      expect(changesIn(merge), {'supply_items changed person'});
      await apply(merge);
      expect(part('Theirs').owner, kim());
      await bring(_export(keeper: 'Anyone'), tick: (_) => true);
      expect(part('Theirs').owner, isNull);
      expect(changesIn(await prepare(_export(keeper: 'Anyone'))), isEmpty);
    });

    test('two who used it share it, and the next file leaves that', () async {
      final both = _export(moreDoses: [
        aLoggedDose(_at(9), compound: 'Semaglutide', label: 'Theirs'),
      ]);
      await bring(both);
      await take(yourself, 'Ipamorelin', 12, vial: 'Theirs');
      expect(part('Theirs').owner, isNull);
      final before = await db.dump();
      await bring(both, tick: (_) => true);
      expect(await db.dump(), before);
    });

    test('a used supply that alone moves on belongs to everybody', () async {
      await bring(_export());
      final merge =
          await prepare(_export(), answers: const {'person/kim': 'me'});
      await apply(merge, tick: (row) => row.table == 'supply_items');
      expect(schedulesOf(kim()), {'Semaglutide'});
      expect(part('Theirs').owner, isNull);
    });

    test('a powder keeps its person when the file has it mixed', () async {
      final powder =
          aPowder(compound: 'Semaglutide', label: 'Powder', person: 'Kim');
      final mixed =
          aStoredVial(compound: 'Semaglutide', label: 'Powder', person: 'Kim');
      await bring(_export(moreStock: [powder]));
      final id = part('Powder').id;
      await bring(_export(moreStock: [mixed]));
      expect(part('Powder'), isA<StockedItem>());
      expect(part('Powder').id, id);
      expect(part('Powder').owner, kim());
      await household.keep(part('Powder'), person: null);
      for (final person in [yourself, kim()]) {
        final vials = await VialStore(db, person: person).vials();
        expect(vials.map((it) => it.id), contains(id), reason: '$person');
      }
    });

    test('a powder made for everybody stays so when mixed', () async {
      await bring(_export(moreStock: [
        aPowder(compound: 'Semaglutide', label: 'Powder', person: 'Kim'),
      ]));
      await household.keep(part('Powder'), person: null);
      await bring(_export(moreStock: [
        aStoredVial(compound: 'Semaglutide', label: 'Powder', person: 'Kim'),
      ]));
      expect(part('Powder'), isA<StockedItem>());
      expect(part('Powder').owner, isNull);
    });
  });

  test('a site somebody renamed is renamed only for them', () async {
    final file = _export();
    await bring(file);
    final id = kim();
    await PlacementManager(
      diaryOf(id).intakes,
      diaryOf(id).preferences,
      diaryOf(id).states,
    ).rename(
      const PresetPlacement(PlacementPreset.leftAbdomen),
      const CustomPlacement('Belly'),
    );
    await household.reload();
    await bring(_export(moreDoses: [
      _kimsDose(7),
      aLoggedDose(_at(7), site: 'Left Abdomen', label: 'Mine'),
    ]));
    List<Placement> sitesOn(int person, int day) => diaryOf(person)
        .intakes
        .intakes
        .singleWhere((it) => it.takenDateTime!.toLocal().day == day)
        .placements
        .toList();
    expect(sitesOn(id, 7), const [CustomPlacement('Belly')]);
    expect(sitesOn(yourself, 7),
        const [PresetPlacement(PlacementPreset.leftAbdomen)]);
    expect(diaryOf(yourself).preferences.placementsList,
        contains(const PresetPlacement(PlacementPreset.leftAbdomen)));
  });

  test('an answer that changes moves the schedule with all it has', () async {
    await bring(_export());
    final id = kim();
    await take(id, 'Semaglutide', 12, vial: 'Theirs');
    final merge = await prepare(_export(), answers: const {'person/kim': 'me'});
    expect(changesIn(merge),
        {'medication_schedules changed person', 'supply_items changed person'});
    await apply(merge, tick: (_) => true);
    expect(daysOf(yourself), [5, 5, 12]);
    expect(daysOf(id), isEmpty);
    expect(part('Theirs').owner, yourself);
    expect(diaryOf(yourself).preferences.placementsList,
        contains(const PresetPlacement(PlacementPreset.leftAbdomen)));
  });

  test('stays with the person it began with', () async {
    final sam = await household.add('Sam');
    household.show(sam);
    final merge = await prepare(
      {
        ..._export(),
        'account': {
          'first_name': 'Robin',
          'timezone': 'Europe/Berlin',
          'calendar_week_starts_on': 'Sunday',
        },
        'low_inventory_thresholds': [aLimit('Vial', '35', '%')],
      },
      person: sam,
    );
    household.show(yourself);
    final applied = apply(merge, person: sam);
    household
      ..show(sam)
      ..show(yourself);
    await applied;
    expect(schedulesOf(sam), {'Ipamorelin'});
    expect(daysOf(sam), [5]);
    expect(part('Mine').owner, sam);
    expect(diaryOf(sam).preferences.weekStart, DateTime.sunday);
    expect(schedulesOf(yourself), isEmpty);
    expect(daysOf(yourself), isEmpty);
    expect(diaryOf(yourself).preferences.weekStart, isNull);
    expect(diaryOf(yourself).preferences.stockLimits.vialPercent, 35);
    expect(schedulesOf(kim()), {'Semaglutide'});
    expect(changesIn(await prepare(_export(), person: sam)), isEmpty);
  });

  test('an answer that says what is already so changes nothing', () async {
    await bring(_export());
    await household
        .handOver({idOf('Semaglutide')}, {part('Theirs').id}, to: yourself);
    final merge = await prepare(_export(), answers: const {'person/kim': 'me'});
    expect(changesIn(merge), isEmpty);
  });

  test("one of Mona's backups fills several diaries, each once", () async {
    final sam = await household.add('Sam');
    Future<Merge> read(int person) async {
      final incoming =
          await const MonaBackup().read(asFile(monaBackup(27)), dayStart: 240);
      return Merge.prepare(
        db,
        'mona',
        [
          for (final row in incoming!.rows)
            if (row.table != 'nikki_measurements') row,
        ],
        person: person,
      );
    }

    await apply(await read(sam), person: sam);
    expect(schedulesOf(yourself), isEmpty);
    expect(daysOf(yourself), isEmpty);
    expect(diaryOf(yourself).bloodTests.bloodTestsSortedDesc, isEmpty);
    final (schedules, days) = (schedulesOf(sam), daysOf(sam));
    expect(days, isNotEmpty);

    await apply(await read(yourself));
    expect(schedulesOf(yourself), schedules);
    expect(daysOf(yourself), days);
    expect(daysOf(sam), days);
    expect(diaryOf(sam).bloodTests.bloodTestsSortedDesc,
        hasLength(diaryOf(yourself).bloodTests.bloodTestsSortedDesc.length));
    final supplies = (await db.query('supply_items')).length;
    final alex = await household.add('Alex');
    await apply(await read(alex), person: alex);
    expect(daysOf(alex), days);
    expect(await db.query('supply_items'), hasLength(supplies));
    for (final person in [yourself, sam, alex]) {
      expect(changesIn(await read(person)), isEmpty);
    }

    final gone = diaryOf(sam).intakes.takenIntakes.first;
    await diaryOf(sam).manager.deleteIntake(gone);
    await household.settled();
    await apply(await read(sam), person: sam);
    expect(daysOf(sam), hasLength(days.length - 1));
    expect(daysOf(yourself), days);
  });

  for (var seed = 0; seed < 12; seed++) {
    test('household and import in any order, $seed', () async {
      final random = Random(seed);
      const compounds = ['Ipamorelin', 'Semaglutide', 'BPC-157'];
      const inFile = {
        'Ipamorelin': 'Robin',
        'Semaglutide': 'Kim',
        'BPC-157': 'Robin',
      };
      const keepers = {
        'Ipamorelin': 'Robin',
        'Semaglutide': 'Kim',
        'BPC-157': 'Anyone',
      };
      final logged = <({String compound, int minute})>[];
      final byHand = <int, String>{};
      final removed = <int>{};
      final removedFrom = <String>[];
      var minutes = 0;

      String timeOf(int minute) =>
          shown(DateTime(2026, 1, 5, 9).add(Duration(minutes: minute * 97)),
              zone: 'GMT+1');
      Map<String, Object?> file() => anExport(
            exportedAt: 'Mar 20, 2026 9:00 AM GMT+1',
            plans: [
              for (final it in compounds)
                aPlan(compound: it, person: inFile[it]!),
            ]..shuffle(random),
            doses: [
              for (final it in logged)
                aLoggedDose(timeOf(it.minute),
                    compound: it.compound,
                    person: inFile[it.compound]!,
                    label: it.compound),
            ]..shuffle(random),
            inventory: [
              for (final it in compounds)
                aStoredVial(
                  compound: it,
                  person: keepers[it]!,
                  label: it,
                  amount: '50',
                  liquid: '20',
                  left:
                      '${Decimal.fromInt(20) - Decimal.parse('0.1') * Decimal.fromInt(logged.where((dose) => dose.compound == it).length)}',
                ),
            ]..shuffle(random),
          );
      void log() {
        for (var i = 0; i < 4; i++) {
          logged.add((
            compound: compounds[random.nextInt(3)],
            minute: ++minutes,
          ));
        }
      }

      final sam = await household.add('Sam');
      log();
      await bring(file());
      var imported = [...logged];
      final ownerOf = {
        for (final it in compounds) it: it == 'Semaglutide' ? kim() : yourself,
      };
      final id = ownerOf['Semaglutide']!;
      final people = [yourself, sam, id];

      for (var step = 0; step < 30; step++) {
        final compound = compounds[random.nextInt(3)];
        final to = people[random.nextInt(3)];
        switch (random.nextInt(9)) {
          case 0 || 1:
            log();
            final merge = await prepare(file());
            household.show(to);
            await apply(merge, tick: (row) => row.state == MergeState.changed);
            imported = [...logged];
          case 2:
            final merge = await prepare(file());
            await apply(merge, tick: (row) => row.state == MergeState.changed);
            imported = [...logged];
          case 3:
            await household.handOver({idOf(compound)}, const {}, to: to);
            ownerOf[compound] = to;
          case 4:
            final intake = await take(
                ownerOf[compound]!, compound, 1 + random.nextInt(27),
                vial: compound);
            byHand[intake.id] = compound;
          case 5:
            await household.rename(to == yourself ? sam : to, 'Name $step');
          case 6:
            final other = to == yourself ? sam : to;
            await household.archive(other);
            await bring(file(), tick: (row) => row.state == MergeState.changed);
            imported = [...logged];
            await household.restore(other);
          case 7:
            final users = await household.usersOf(part(compound).id);
            if (users.length == 1) {
              await household.keep(part(compound),
                  person: random.nextBool() ? users.single : null);
            }
          default:
            final diary = diaryOf(ownerOf[compound]!);
            final all = diary.intakes.intakes
                .where((it) =>
                    it.scheduleId == idOf(compound) &&
                    !byHand.containsKey(it.id))
                .toList();
            if (all.isNotEmpty) {
              final gone = all[random.nextInt(all.length)];
              removed.add(gone.id);
              removedFrom.add(compound);
              await diary.manager.deleteIntake(gone);
              await household.settled();
            }
        }

        for (final person in people) {
          expect(
              schedulesOf(person),
              {
                for (final MapEntry(key: it, value: owner) in ownerOf.entries)
                  if (owner == person) it,
              },
              reason: 'step $step');
        }
        final schedules = {for (final it in compounds) idOf(it): it};
        final counts = <String, int>{};
        for (final person in people) {
          for (final dose in diaryOf(person).intakes.intakes) {
            final name = schedules[dose.scheduleId]!;
            expect(ownerOf[name], person, reason: 'step $step');
            expect(removed, isNot(contains(dose.id)));
            counts[name] = (counts[name] ?? 0) + 1;
          }
        }
        for (final it in compounds) {
          final expected =
              imported.where((dose) => dose.compound == it).length +
                  byHand.values.where((name) => name == it).length -
                  removedFrom.where((name) => name == it).length;
          expect(counts[it] ?? 0, expected, reason: 'step $step $it');
          expect(
              leftIn(it),
              Decimal.fromInt(50) -
                  Decimal.parse('0.25') * Decimal.fromInt(expected),
              reason: 'step $step $it');
        }
      }

      final mine = daysOf(yourself);
      await household.delete(id);
      await bring(file());
      expect(daysOf(yourself), mine);
      expect(household.diaryOf(id), isNull);
    });
  }
}
