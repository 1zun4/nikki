import 'dart:math';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/schedule_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/site_group.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/symptom_check.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/personal_diary.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/demo_mode_service.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/doses_of_others.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:rational/rational.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../diary.dart';
import '../../fixtures.dart';
import '../../photos.dart';

const _left = PresetPlacement(PlacementPreset.left);
const _belly = CustomPlacement('Belly');
const _hip = CustomPlacement('Hip');
const _morning = TimeOfDay(hour: 8, minute: 0);

Date _june(int day) => Date(year: 2026, month: 6, day: day);

DateTime _at(int day) => DateTime.utc(2026, 6, day, 6);

MedicationSchedule _injection(int id, {String name = 'Injection'}) =>
    aMedicationSchedule(
      id: id,
      name: name,
      administrationRoute: AdministrationRoute.injection,
      ester: Ester.valerate,
      startDate: _june(1),
      scheduling: const DailySchedule(intakeTimes: [_morning]),
    );

MedicationSupplyItem _vial(int id, {String total = '100'}) =>
    aMedicationSupplyItem(
      id: id,
      name: 'Vial $id',
      totalDose: Decimal.parse(total),
      usedDose: Decimal.zero,
      dosePerUnit: Decimal.fromInt(10),
      administrationRoute: AdministrationRoute.injection,
      ester: Ester.valerate,
    );

/// @agent claude-opus-5-6
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();

  late Database db;
  late Household household;

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (call) async => call.method == 'getLocalTimezone' ? 'Etc/UTC' : null,
    );
    PackageInfo.setMockInitialValues(
      appName: 'Nikki',
      packageName: 'net.ccbluex.nikki',
      version: '1',
      buildNumber: '1',
      buildSignature: '',
    );
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    household = await Household.open(await PreferencesService.init());
    await household.settled();
  });

  PersonalDiary diaryOf(int person) => household.diaryOf(person)!;

  Decimal left(int supply, {int person = yourself}) =>
      (diaryOf(person).supplies.getItemById(supply)! as MedicationSupplyItem)
          .remainingDose;

  Future<MedicationIntake> take(
    PersonalDiary diary,
    int schedule,
    int day, {
    int? supply,
    Map<int, Decimal> others = const {},
    List<int> consumables = const [],
    List<Placement> at = const [],
    int dose = 1,
  }) async {
    final intake = await diary.manager.takeMedication(
      takenDose: Decimal.fromInt(dose),
      takenDateTime: _at(day),
      scheduledDate: _june(day),
      scheduledTime: _morning,
      schedule: diary.schedules.getScheduleById(schedule)!,
      medicationItem:
          diary.supplies.getItemById(supply) as MedicationSupplyItem?,
      consumableItems: [
        for (final id in consumables)
          diary.supplies.getItemById(id)! as ConsumableSupplyItem,
      ],
      otherVials: others,
      placements: at,
    );
    await household.settled();
    return intake;
  }

  Set<int> dosesOf(int person) =>
      {for (final it in diaryOf(person).intakes.intakes) it.id};

  Stocked part(int id, {int person = yourself}) =>
      diaryOf(person).supplies.stock.firstWhere((it) => it.id == id);

  test('alone, nobody is asked anything', () {
    expect(household.hasOthers, isFalse);
    expect(household.people.single.isYourself, isTrue);
    expect(household.shown, household.yours);
  });

  group('handing a schedule over', () {
    late SiteGroup shared;
    late SiteGroup onlyTheirs;

    setUp(() async {
      final yours = household.yours;
      await yours.preferences.setPlacementsList([_left, _belly]);
      for (final id in [1, 2]) {
        await yours.schedules.add(_injection(id));
      }
      for (final id in [11, 12, 13, 14]) {
        await yours.supplies.add(_vial(id));
      }
      await yours.supplies.add(Needle(id: 15, name: 'Needles', amount: 20));
      shared = SiteGroup(name: 'Shared', sites: const [_left]);
      onlyTheirs = SiteGroup(name: 'Theirs', sites: const [_hip]);
      await yours.states.saveSiteGroup(shared);
      await yours.states.saveSiteGroup(onlyTheirs);
    });

    test('takes its doses, its history, its sites and its own supplies',
        () async {
      final yours = household.yours;
      await yours.states.setState(ScheduleState(
        scheduleId: 1,
        mealTiming: MealTiming.withMeal,
        siteGroup: onlyTheirs.id,
      ));
      await ScheduleManager(yours.schedules, yours.states).change(
        yours.states.regimenOf(yours.schedules.schedules.first),
        status: RegimenStatus.paused,
        reason: 'Travel',
      );
      await yours.states.skip(SkippedDose(
          scheduleId: 1, date: _june(3), time: _morning, reason: 'Ill'));
      final alone = await take(yours, 1, 1, supply: 11, at: [_hip]);
      final split = await take(yours, 1, 2,
          supply: 11, others: {12: Decimal.one}, dose: 3, consumables: [15]);
      final mine = await take(yours, 2, 2, supply: 12, consumables: [15]);

      final handed = await household.handOverOf({1});
      expect(handed.doses, 2);
      expect(handed.supplies, {11});
      expect(handed.used, {11, 12, 15});
      final before = await db.dump();
      final sam = await household.add('Sam', schedules: {1}, supplies: {11});

      final sams = diaryOf(sam);
      expect(sams.schedules.schedules.single.id, 1);
      expect(yours.schedules.schedules.single.id, 2);
      expect(dosesOf(sam), {alone.id, split.id});
      expect(dosesOf(yourself), {mine.id});
      final theirs = sams.states.regimenOf(sams.schedules.schedules.single);
      expect(theirs.state.mealTiming, MealTiming.withMeal);
      expect(theirs.siteGroup, onlyTheirs);
      expect(theirs.changes.single.reason, 'Travel');
      expect(theirs.skippedDoses.single.reason, 'Ill');
      expect(sams.states.siteGroups, [onlyTheirs]);
      expect(yours.states.siteGroups, [shared]);
      expect(sams.preferences.placementsList, contains(_hip));
      expect(yours.preferences.placementsList, [_left, _belly]);

      expect(yours.supplies.getItemById(11), isNull);
      expect(left(11, person: sam), Decimal.fromInt(97));
      expect(left(12, person: sam), Decimal.fromInt(98));
      expect(left(12), Decimal.fromInt(98));
      expect(yours.supplies.consumableItems.single.amount, 18);

      final after = await db.dump();
      for (final table in before.keys) {
        if (!{'nikki_people', 'nikki_owners', 'nikki_settings'}
            .contains(table)) {
          expect(after[table], before[table], reason: table);
        }
      }
      await household.handOver({1}, {11}, to: yourself);
      expect(dosesOf(yourself), {alone.id, split.id, mine.id});
      expect(dosesOf(sam), isEmpty);
      expect(left(11), Decimal.fromInt(97));
      expect(left(11), Decimal.fromInt(97));
    });

    test('copies a site group that another schedule still uses', () async {
      final yours = household.yours;
      for (final id in [1, 2]) {
        await yours.states
            .setState(ScheduleState(scheduleId: id, siteGroup: shared.id));
      }

      final sam = await household.add('Sam', schedules: {1});

      final copy = diaryOf(sam).states.siteGroups.single;
      expect(copy.id, isNot(shared.id));
      expect(copy.sites, shared.sites);
      expect(diaryOf(sam).states.stateOf(1)!.siteGroup, copy.id);
      expect(yours.states.stateOf(2)!.siteGroup, shared.id);
      expect(yours.states.siteGroups, contains(shared));
    });

    test('a supply two people took from belongs to everybody', () async {
      await take(household.yours, 1, 1, supply: 11);
      await take(household.yours, 2, 1, supply: 11);

      final sam = await household.add('Sam', schedules: {1}, supplies: {11});

      expect(part(11).owner, isNull);
      expect(left(11, person: sam), Decimal.fromInt(98));
    });

    test('fails as a whole', () async {
      await take(household.yours, 1, 1, supply: 11);
      final before = await db.dump();
      await db.execute('CREATE TEMP TRIGGER refuse BEFORE INSERT ON '
          "nikki_owners WHEN NEW.tableName = 'supply_items' "
          "BEGIN SELECT RAISE(ABORT, 'refused'); END");

      await expectLater(
        household.add('Sam', schedules: {1}, supplies: {11}),
        throwsA(isA<DatabaseException>()),
      );

      expect(await db.dump(), before);
    });

    test('a form that is still open writes to the new owner', () async {
      final schedule = household.yours.schedules.schedules.first;
      final sam = await household.add('Sam', schedules: {1});

      final late = await household.yours.manager.takeMedication(
        takenDose: Decimal.one,
        takenDateTime: _at(5),
        schedule: schedule,
      );
      await household.settled();

      expect(dosesOf(yourself), isEmpty);
      expect(dosesOf(sam), {late.id});
    });
  });

  group('two people', () {
    late int alex;

    setUp(() async {
      await household.yours.schedules.add(_injection(1, name: 'Mine'));
      await household.yours.supplies.add(_vial(11));
      alex = await household.add('Alex');
      await diaryOf(alex).schedules.add(_injection(2, name: 'Theirs'));
    });

    test('a save that runs while the person changes stays with its person',
        () async {
      household.show(alex);
      final running = household.shown.manager.takeMedication(
        takenDose: Decimal.one,
        takenDateTime: _at(1),
        schedule: diaryOf(alex).schedules.schedules.single,
        medicationItem:
            diaryOf(alex).supplies.getItemById(11)! as MedicationSupplyItem,
      );
      household.show(yourself);
      final dose = await running;
      await household.settled();

      expect(dosesOf(alex), {dose.id});
      expect(dosesOf(yourself), isEmpty);
      expect(left(11), Decimal.fromInt(99));
    });

    test('each has a start of day, and the shown one counts', () async {
      await diaryOf(alex)
          .preferences
          .setLogicalDayStart(const TimeOfDay(hour: 9, minute: 0));
      expect(logicalDayStartMinutes, 240);

      household.show(alex);
      expect(logicalDayStartMinutes, 540);
      expect(household.yours.preferences.inOwnDay(() => logicalDayStartMinutes),
          240);
      await household.yours.preferences.reload();
      expect(logicalDayStartMinutes, 540);

      household.show(yourself);
      expect(logicalDayStartMinutes, 240);
    });

    test('each sees the doses of the own day, whoever is shown', () async {
      await diaryOf(alex)
          .preferences
          .setLogicalDayStart(const TimeOfDay(hour: 9, minute: 0));
      await household.yours.schedules.add(_injection(81));
      await diaryOf(alex).schedules.add(_injection(82));
      await household.settled();
      List<Date> datesOf(List<DoseOf> doses, int schedule) => [
            for (final it in doses)
              if (it.slot.schedule.id == schedule) it.slot.date,
          ];
      withClock(Clock.fixed(DateTime(2026, 6, 2, 8, 30)), () {
        for (final shown in [yourself, alex]) {
          household.show(shown);
          expect(
            datesOf(household.yours.todaysDoses, 81),
            [_june(2)],
          );
          expect(
            datesOf(diaryOf(alex).todaysDoses, 82),
            [_june(1)],
          );
          expect(datesOf(household.yours.overdueDoses, 81), [_june(1)]);
          expect(datesOf(diaryOf(alex).overdueDoses, 82), isEmpty);
        }
      });
      household.show(yourself);
    });

    test('a dose is due from its time on, until it is answered', () async {
      final diary = diaryOf(await household.add('Robin'));
      await diary.schedules.add(_injection(83));
      await household.settled();
      bool isDueAt(int hour) => withClock(
          Clock.fixed(DateTime(2026, 6, 1, hour)), () => diary.hasDoseDue);
      expect([isDueAt(7), isDueAt(9)], [false, true]);
      await diary.manager.takeMedication(
        takenDose: Decimal.one,
        takenDateTime: _at(1),
        scheduledDate: _june(1),
        scheduledTime: _morning,
        schedule: diary.schedules.getScheduleById(83)!,
      );
      await household.settled();
      expect(isDueAt(9), isFalse);
    });

    test('a shared supply is counted in every diary at once', () async {
      await take(household.yours, 1, 1, supply: 11, dose: 3);
      await take(diaryOf(alex), 2, 1, supply: 11, dose: 4);

      expect(left(11), Decimal.fromInt(93));
      expect(left(11, person: alex), Decimal.fromInt(93));
    });

    test('a supply kept for one person is only theirs', () async {
      await household.keep(part(11), person: alex);
      expect(household.yours.supplies.items, isEmpty);
      expect(part(11, person: alex).owner, alex);

      await household.keep(part(11, person: alex), person: null);
      expect(household.yours.supplies.items.single.id, 11);
    });

    test('a dose from a supply kept meanwhile shares it again', () async {
      final item =
          diaryOf(alex).supplies.getItemById(11)! as MedicationSupplyItem;
      Future<MedicationIntake> takeFrom(MedicationSupplyItem? item) =>
          diaryOf(alex).manager.takeMedication(
                takenDose: Decimal.one,
                takenDateTime: _at(1),
                schedule: diaryOf(alex).schedules.schedules.single,
                medicationItem: item,
              );
      await household.keep(part(11), person: yourself);
      final dose = await takeFrom(item);
      await household.settled();
      expect(part(11).owner, isNull);

      await diaryOf(alex).manager.deleteIntake(dose);
      await household.settled();
      await household.keep(part(11), person: yourself);
      final without = await takeFrom(null);
      expect(part(11).owner, yourself);
      await diaryOf(alex).manager.editIntake(
            without,
            takenDose: Decimal.one,
            takenDateTime: _at(1),
            takenTimeZone: 'Etc/UTC',
            medicationItem: item,
          );
      await household.settled();
      expect(part(11).owner, isNull);
      expect(left(11), Decimal.fromInt(99));
    });

    test('a powder goes along with its schedule', () async {
      await household.yours.supplies.changeVials((store) => store.addVials(
            Vial(
              id: 0,
              stage: VialStage.powder,
              name: 'Powder',
              molecule: aMolecule(),
              administrationRoute: AdministrationRoute.injection,
              amount: Decimal.ten,
            ),
          ));
      final powder = household.yours.supplies.powders.single;

      await household.handOver({1}, {powder.id}, to: alex);

      expect(household.yours.supplies.powders, isEmpty);
      expect(part(powder.id, person: alex).owner, alex);
    });

    test('values saved together belong to their person', () async {
      await diaryOf(alex).measurements.addAll([
        for (final day in [1, 2])
          Measurement(
            time: _at(day),
            kind: MeasurementKind.weight,
            value: 60,
            unit: 'kg',
          ),
      ]);
      await household.reload();
      expect(household.yours.measurements.measurements, isEmpty);
      expect(diaryOf(alex).measurements.measurements, hasLength(2));
    });

    test('a supply somebody else took from stays shared', () async {
      final asked = part(11);
      await take(diaryOf(alex), 2, 1, supply: 11);

      await household.keep(asked, person: yourself);

      expect(part(11).owner, isNull);
      expect(part(11, person: alex).owner, isNull);
    });

    test('weight, food and photos are only in the own diary', () async {
      final yours = household.yours;
      await yours.measurements.add(Measurement(
        time: _at(2),
        kind: MeasurementKind.weight,
        value: 71,
        unit: 'kg',
      ));
      await yours.meals.repository.insert(const Meal(
        day: '2026-06-02',
        daytime: 'lunch',
        source: 'yazio',
        key: 'soup',
      ));
      await db.insert('nikki_photos', {
        'id': 81,
        'pose': 'front',
        'takenOn': '2026-06-02T00:00:00.000Z',
        'enteredAt': '2026-06-02T10:00:00.000Z',
      });
      await household.reload();

      expect(yours.measurements.measurements, hasLength(1));
      expect(yours.meals.meals, hasLength(1));
      expect(yours.photos.photos, hasLength(1));
      expect(diaryOf(alex).measurements.measurements, isEmpty);
      expect(diaryOf(alex).meals.meals, isEmpty);
      expect(diaryOf(alex).photos.photos, isEmpty);
    });

    test('both can fill their diary with the demo', () async {
      Future<void> demoFor(int person) {
        final diary = diaryOf(person);
        return DemoModeService(
          supplyItemProvider: diary.supplies,
          medicationScheduleProvider: diary.schedules,
          medicationIntakeProvider: diary.intakes,
          bloodTestProvider: diary.bloodTests,
        ).load();
      }

      await demoFor(yourself);
      final yours = dosesOf(yourself);
      await demoFor(alex);
      await household.settled();

      expect(dosesOf(yourself), yours);
      expect(dosesOf(alex), hasLength(yours.length));
    });

    test('a page of a schedule that moved on saves it where it is now',
        () async {
      final opened = household.yours.schedules.schedules.single;
      await household.handOver({1}, const {}, to: alex);

      await household.yours.schedules
          .updateSchedule(opened.copyWith(name: 'Renamed'));
      final dose = await household.yours.manager.takeMedication(
        takenDose: Decimal.one,
        takenDateTime: _at(3),
        schedule: opened,
      );
      await household.reload();

      expect(household.yours.schedules.schedules, isEmpty);
      expect(diaryOf(alex).schedules.getScheduleById(1)!.name, 'Renamed');
      expect(dosesOf(yourself), isEmpty);
      expect(dosesOf(alex), {dose.id});
    });

    test('the limits of the stock are the same for everybody', () async {
      await diaryOf(alex)
          .preferences
          .setStockLimits(const StockLimits(daysBefore: 3));
      for (final person in [yourself, alex]) {
        expect(diaryOf(person).preferences.stockLimits.daysBefore, 3);
      }
    });

    test('a shared supply runs out sooner with the doses of both', () async {
      Date runsOut() => household.supplyNotices().single.runsOutOn!;
      final withBoth = runsOut();
      await household.archive(alex);
      expect(runsOut().isAfter(withBoth), isTrue);
    });

    test('what an archived person took stays taken', () async {
      await take(diaryOf(alex), 2, 1, supply: 11, dose: 4);
      await household.archive(alex);
      await take(household.yours, 1, 1, supply: 11, dose: 3);
      await household.reload();
      expect(left(11), Decimal.fromInt(93));
      expect(await household.usersOf(11), {yourself, alex});

      await household.restore(alex);
      expect(left(11, person: alex), Decimal.fromInt(93));
    });

    test('a backup of one person replaces everybody here', () async {
      final backups = BackupService(household.yours.preferences);
      await household.archive(alex);
      await household.delete(alex);
      final file = await (await backups.writeBackup('backup')).readAsBytes();
      final sam = await household.add('Sam');
      await diaryOf(sam).schedules.add(_injection(3));
      await household.keep(part(11), person: sam);
      household.show(sam);

      await backups.restore(BackupService.restorable(file));
      await household.reload();

      expect(household.people.single.isYourself, isTrue);
      expect(household.hasOthers, isFalse);
      expect(household.shown, household.yours);
      expect(household.yours.schedules.schedules.single.id, 1);
      expect(part(11).owner, isNull);
      expect(await db.query('nikki_owners'), isEmpty);
    });

    test('a powder keeps its person when it is mixed', () async {
      await household.yours.supplies.changeVials((store) => store.addVials(
            Vial(
              id: 0,
              stage: VialStage.powder,
              name: 'Powder',
              molecule: aMolecule(),
              administrationRoute: AdministrationRoute.injection,
              amount: Decimal.ten,
            ),
          ));
      await household.settled();
      final powder = household.yours.supplies.powders.single;
      await household.keep(part(powder.id), person: alex);
      expect(household.yours.supplies.powders, isEmpty);

      await diaryOf(alex).supplies.changeVials((store) => store.mix(
            powder,
            [
              VialLiquid(
                id: 5,
                vialId: powder.id,
                volume: Rational.fromInt(2),
                time: _at(1),
              )
            ],
            mixedOn: _at(1),
          ));
      await household.settled();

      expect(household.yours.supplies.items.map((it) => it.id), [11]);
      expect(part(powder.id, person: alex).owner, alex);
    });

    test('run-out counts everybody for shared, one person for kept supplies',
        () async {
      await withClock(Clock.fixed(DateTime(2026, 6, 1, 7)), () async {
        await household.yours.supplies.updateItem(_vial(11, total: '10'));
        await household.settled();
        Date? runsOut() => household
            .supplyNotices()
            .where((it) => it.part.id == 11)
            .firstOrNull
            ?.runsOutOn;
        final together = runsOut()!;
        await household.keep(part(11), person: alex);
        expect(runsOut()!.value.difference(together.value).inDays, 5);
      });
    });

    test('the supply that runs out is one the person can use', () async {
      await withClock(Clock.fixed(DateTime(2026, 6, 1, 7)), () async {
        await household.yours.supplies.updateItem(_vial(11, total: '30'));
        await household.yours.supplies.add(_vial(12, total: '4'));
        await household.settled();
        await household.keep(part(11), person: yourself);
        await household.keep(part(12), person: alex);

        final runsOut = {
          for (final it in household.supplyNotices())
            if (it.runsOutOn case final date?) it.part.id: date,
        };

        expect(runsOut,
            {11: _june(1).add(const Duration(days: 30)), 12: _june(5)});
      });
    });

    test('archived people disappear with their reminders and come back',
        () async {
      await take(diaryOf(alex), 2, 1, supply: 11);
      household.show(alex);
      final before = await db.dump();

      await household.archive(alex);
      expect(household.hasOthers, isFalse);
      expect(household.shown, household.yours);
      expect(household.diaryOf(alex), isNull);
      expect(household.archived.single.id, alex);
      expect(left(11), Decimal.fromInt(99));

      await household.restore(alex);
      expect(await db.dump(), before);
      expect(dosesOf(alex), hasLength(1));
      expect(household.hasOthers, isTrue);
    });

    test('nobody can archive or delete yourself', () async {
      await expectLater(household.archive(yourself), throwsArgumentError);
      await expectLater(household.delete(yourself), throwsArgumentError);
    });

    test('deleting takes all of one person and nothing of the other', () async {
      final yours = household.yours;
      await take(yours, 1, 1, supply: 11, dose: 2);
      final before = await db.dump();

      final robin = await household.add('Robin');
      final robins = diaryOf(robin);
      await robins.schedules.add(_injection(3));
      await robins.supplies.add(_vial(21));
      await robins.supplies.add(Needle(id: 22, name: 'Needles', amount: 9));
      await household.settled();
      await household.keep(part(21, person: robin), person: robin);
      await take(robins, 3, 1, supply: 21, consumables: [22]);
      await take(robins, 3, 2, supply: 11, dose: 5);
      await robins.states
          .saveSiteGroup(SiteGroup(name: 'Legs', sites: const [_hip]));
      await robins.states.skip(SkippedDose(
          scheduleId: 3, date: _june(4), time: _morning, reason: null));
      await robins.symptoms
          .add(Symptom(id: 31, name: 'nausea', days: [_june(3)]));
      await robins.bloodTests
          .add(aBloodTest(id: 41, dateTime: DateTime.utc(2026, 6, 4)));
      await robins.symptoms.answerFeltFine(SymptomCheck(
        person: robin,
        firstDay: _june(1),
        lastDay: _june(8),
        feltFine: true,
      ));
      final files = await FileStore.open(db);
      final picked = aPickedPhoto().path;
      await files.add(FileHolder.supplyItem, 21, path: picked, name: 'Box');
      await files.add(FileHolder.bloodTest, 41, path: picked, name: 'Report');
      await robins.photos.add(aPhoto(91, 3), path: picked);
      expect(files.folder.listSync(), hasLength(3));
      await robins.preferences.setPlacementsList([_hip]);
      await robins.preferences.setCalibrationEnabled(false);

      expect(await household.belongingsOf(robin), (
        schedules: 1,
        doses: 2,
        supplies: 1,
        siteGroups: 1,
        bloodTests: 1,
        symptoms: 1,
      ));
      await household.delete(robin);
      expect(files.folder.listSync(), isEmpty);

      expect(household.people.map((it) => it.id), [yourself, alex]);
      expect(left(11), Decimal.fromInt(93));
      expect(yours.supplies.consumableItems.single.amount, 8);
      final after = await db.dump();
      for (final table in after.keys) {
        if (!{
          'supply_items',
          'nikki_supply_adjustments',
          'nikki_intake_supplies',
          'nikki_vials',
        }.contains(table)) {
          expect(after[table], before[table], reason: table);
        }
      }
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });

    test('deleting keeps the strength of a vial both diluted and used',
        () async {
      final yours = household.yours;
      final alexs = diaryOf(alex);
      await take(yours, 1, 1, supply: 11, dose: 20);
      await take(alexs, 2, 2, supply: 11, dose: 40);
      await yours.supplies.changeVials((store) => store.addLiquid(VialLiquid(
            id: 71,
            vialId: 11,
            volume: Rational.fromInt(4),
            time: _at(3),
          )));
      await household.settled();
      final later = await take(yours, 1, 4, supply: 11, dose: 10);
      final before = yours.supplies.historyOf(11)!;
      final volume = before.now.volume;
      final drawn = before.stepOf(later.id)!.volumeOfDose;

      await household.delete(alex);

      final after = yours.supplies.historyOf(11)!;
      expect(after.now.volume, volume);
      expect(after.now.amount, before.now.amount);
      expect(after.stepOf(later.id)!.volumeOfDose, drawn);
      expect(yours.supplies.dosesToAnswer, isEmpty);
    });

    test('a shared bottle does not fill up when a mixed vial goes', () async {
      final alexs = diaryOf(alex);
      await alexs.supplies.changeVials((store) async {
        await store.saveBottle(MixingLiquid(
          id: 51,
          volume: Decimal.fromInt(30),
          stage: VialStage.inUse,
        ));
        return store.addVials(Vial(
          id: 0,
          stage: VialStage.powder,
          name: 'Powder',
          molecule: aMolecule(),
          administrationRoute: AdministrationRoute.injection,
          amount: Decimal.ten,
        ));
      });
      await household.settled();
      final powder = alexs.supplies.powders.single;
      await household.keep(part(powder.id, person: alex), person: alex);
      await alexs.supplies.changeVials((store) => store.mix(
            powder,
            [
              VialLiquid(
                id: 52,
                vialId: powder.id,
                bottleId: 51,
                volume: Rational.fromInt(2),
                time: _at(1),
              )
            ],
            mixedOn: _at(1),
          ));
      await household.settled();
      Rational leftInBottle() => household.yours.supplies.bottles.single.$2;
      expect(leftInBottle(), Rational.fromInt(28));

      await household.delete(alex);

      expect(leftInBottle(), Rational.fromInt(28));
    });

    test('a backup brings everybody back', () async {
      await take(diaryOf(alex), 2, 1, supply: 11);
      await diaryOf(alex).preferences.setPlacementsList([_hip]);
      await household.keep(part(11), person: alex);
      final archived = await household.add('Robin');
      await household.archive(archived);
      final backups = BackupService(household.yours.preferences);
      final file = await (await backups.writeBackup('backup')).readAsBytes();
      final before = await db.dump();

      await household.delete(alex);
      await household.delete(archived);
      household.show(yourself);
      await backups.restore(BackupService.restorable(file));
      await household.reload();

      expect(await db.dump(), before);
      expect(household.present.map((it) => it.name), ['', 'Alex']);
      expect(household.archived.single.name, 'Robin');
      expect(dosesOf(alex), hasLength(1));
      expect(diaryOf(alex).preferences.placementsList, [_hip]);
      expect(household.yours.supplies.items, isEmpty);
    });
  });

  for (final seed in [1, 2, 3]) {
    test('two people do everything in any order, $seed', () async {
      final random = Random(seed);
      final yours = household.yours;
      for (final id in [1, 2, 3, 4]) {
        await yours.schedules.add(_injection(id, name: 'Schedule $id'));
      }
      for (final id in [11, 12]) {
        await yours.supplies.add(_vial(id, total: '1000'));
      }
      final sam = await household.add('Sam');
      final people = [yourself, sam];
      final ownerOf = {
        for (final id in [1, 2, 3, 4]) id: yourself
      };
      final scheduleOf = <int, int>{};
      final drawn = <int, Map<int, int>>{};
      final doseOf = <int, MedicationIntake>{};
      var day = 1;

      for (var step = 0; step < 60; step++) {
        final schedule = 1 + random.nextInt(4);
        final person = ownerOf[schedule]!;
        final diary = diaryOf(person);
        switch (random.nextInt(8)) {
          case 0 || 1 || 2:
            final supply = 11 + random.nextInt(2);
            final dose = 2 + random.nextInt(4);
            final isSplit = random.nextBool();
            final other = supply == 11 ? 12 : 11;
            final intake = await take(
              diary,
              schedule,
              1 + day++ % 28,
              supply: supply,
              dose: dose,
              others: isSplit ? {other: Decimal.one} : const {},
            );
            scheduleOf[intake.id] = schedule;
            doseOf[intake.id] = intake;
            drawn[intake.id] = {
              supply: isSplit ? dose - 1 : dose,
              if (isSplit) other: 1,
            };
          case 3 when doseOf.isNotEmpty:
            final id = doseOf.keys.elementAt(random.nextInt(doseOf.length));
            await diaryOf(ownerOf[scheduleOf[id]]!)
                .manager
                .deleteIntake(doseOf.remove(id)!);
            scheduleOf.remove(id);
            drawn.remove(id);
          case 4:
            final to = people[random.nextInt(2)];
            await household.handOver({schedule}, const {}, to: to);
            ownerOf[schedule] = to;
          case 5:
            household.show(people[random.nextInt(2)]);
          case 6:
            await household.archive(sam);
            await household.restore(sam);
          default:
            await household.reload();
        }
        await household.settled();
        for (final person in people) {
          final diary = diaryOf(person);
          expect(
            {for (final it in diary.schedules.schedules) it.id},
            {
              for (final MapEntry(key: id, value: owner) in ownerOf.entries)
                if (owner == person) id,
            },
            reason: 'step $step',
          );
          expect(
            dosesOf(person),
            {
              for (final MapEntry(key: id, value: schedule)
                  in scheduleOf.entries)
                if (ownerOf[schedule] == person) id,
            },
            reason: 'step $step',
          );
          for (final supply in [11, 12]) {
            expect(
              left(supply, person: person),
              Decimal.fromInt(1000 -
                  drawn.values
                      .fold(0, (sum, parts) => sum + (parts[supply] ?? 0))),
              reason: 'step $step, supply $supply',
            );
          }
        }
      }

      final gone = {
        for (final supply in [11, 12]) supply: left(supply),
      };
      final kept = dosesOf(yourself);
      await household.delete(sam);
      expect(dosesOf(yourself), kept);
      expect({
        for (final id in [11, 12]) id: left(id)
      }, gone);
    });
  }
}
