import 'package:flutter_test/flutter_test.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/controllers/placement_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/site_group.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/mona_backup.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../fixtures.dart';
import '../services/import/mona_backups.dart';

/// @agent claude-opus-5-6
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();

  const sam = 7;
  const thigh = PresetPlacement(PlacementPreset.leftThigh);
  const belly = CustomPlacement('Belly');
  const arm = CustomPlacement('Arm');
  const hip = CustomPlacement('Hip');

  late Database db;
  late PreferencesService preferences;
  late MedicationIntakeProvider intakes;
  late SupplyItemProvider supplies;
  late ScheduleStateProvider states;
  late PlacementManager placements;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
    (:intakes, :supplies, schedules: _, bloodTests: _, measurements: _) =
        await db.providers(preferences);
    states = ScheduleStateProvider(db: db);
    await states.fetchStates();
    placements = PlacementManager(intakes, preferences, states);
    for (final id in [1, 2]) {
      await db.scheduleRepository.insert(aMedicationSchedule(
        id: id,
        administrationRoute: AdministrationRoute.injection,
      ));
    }
  });

  Future<void> inject(int day, List<Placement> at, {int schedule = 1}) =>
      intakes.add(anInjection(
        id: day,
        scheduleId: schedule,
        takenDateTime: DateTime.utc(2026, 1, day),
        placements: at,
      ));

  Future<SiteGroup> save(String name, List<Placement> sites) async {
    final group = SiteGroup(name: name, sites: sites);
    await states.saveSiteGroup(group);
    return group;
  }

  Placement? next({int schedule = 1, SiteGroup? group}) =>
      MedicationIntakeManager(intakes, supplies, preferences)
          .suggestNextPlacement(scheduleId: schedule, group: group);

  group('the next site', () {
    late SiteGroup legs;
    late SiteGroup soft;

    setUp(() async {
      await preferences.setPlacementsList([arm, thigh, belly, hip]);
      legs = await save('Legs', [hip, thigh]);
      soft = await save('Soft', [thigh, belly]);
    });

    test('comes from the group, whichever schedule used it', () async {
      await inject(1, [thigh]);
      await inject(2, [belly], schedule: 2);

      expect(next(group: soft), thigh);
      await inject(3, [thigh], schedule: 2);
      expect(next(group: soft), belly);
      expect(next(), arm);
    });

    test('a site in two groups counts for both', () async {
      await inject(1, [hip]);
      await inject(2, [belly]);

      expect([next(group: legs), next(group: soft)], [thigh, thigh]);
      await inject(3, [thigh], schedule: 2);
      expect([next(group: legs), next(group: soft)], [hip, belly]);
    });

    test('every dose counts for a group, also with one schedule per history',
        () async {
      await preferences.setPlacementSuggestionPerSchedule(true);
      await inject(1, [belly]);
      await inject(2, [thigh], schedule: 2);

      expect(next(group: soft), belly);
    });

    test('leaves out a deleted site and falls back to all', () async {
      await placements.remove(thigh);
      expect(next(group: soft), belly);

      await placements.remove(belly);
      expect(next(group: soft), arm);
    });
  });

  group('renaming', () {
    setUp(() async {
      await preferences.setPlacementsList([thigh, belly]);
      await inject(1, [thigh, belly]);
      await inject(2, [belly]);
    });

    test('reaches past doses, the list and the groups', () async {
      final soft = await save('Soft', [thigh, belly]);

      await placements.rename(thigh, hip);

      expect(preferences.placementsList, [hip, belly]);
      expect({
        for (final it in intakes.intakes) it.id: it.placements,
      }, {
        1: [hip, belly],
        2: [belly],
      });
      expect(states.siteGroupById(soft.id)?.sites, [hip, belly]);
      expect(next(), hip);
    });

    test('changes nothing else of a dose', () async {
      final before = (await db.query('medication_intakes', orderBy: 'id'));

      await placements.rename(thigh, hip);

      final after = (await db.query('medication_intakes', orderBy: 'id'));
      expect(after[1], before[1]);
      expect(
        {...after[0]}..remove('placements'),
        {...before[0]}..remove('placements'),
      );
    });

    test('leaves the rows of another person alone', () async {
      final mine = await save('Mine', [thigh]);
      await db.insert('nikki_people', {'id': sam, 'name': 'Sam'});
      preferences.selectPerson(sam);
      addTearDown(() => preferences.selectPerson(yourself));
      await preferences.setPlacementsList([thigh]);
      await inject(11, [thigh]);
      await save('Sams', [thigh]);

      await placements.rename(thigh, hip);

      expect(intakes.intakes.single.placements, [hip]);
      expect(states.siteGroups.single.sites, [hip]);
      preferences.selectPerson(yourself);
      await intakes.fetchIntakes();
      await states.fetchStates();
      expect(preferences.placementsList, [thigh, belly]);
      expect(intakes.intakes.first.placements, [thigh, belly]);
      expect(states.siteGroups, [mine]);
    });

    test('works for a site that is no longer in the list', () async {
      await placements.remove(thigh);

      await placements.rename(thigh, hip);

      expect(preferences.placementsList, [belly]);
      expect(placements.earlierPlacements, {hip});
    });

    test('the same file imported again changes nothing', () async {
      Future<Merge> prepare() async => Merge.prepare(
            db,
            'mona',
            (await const MonaBackup()
                    .read(asFile(monaBackup(27)), dayStart: 240))!
                .rows,
          );
      await (await prepare()).apply({}, preferences);
      await intakes.fetchIntakes();
      final site = preferences.placementsList.last;
      expect(intakes.intakes.where((it) => it.placements.contains(site)),
          isNotEmpty);

      await placements.rename(site, hip);
      final merge = await prepare();
      await merge.apply({}, preferences);

      expect(merge.rows.map((it) => it.state).toSet(), {MergeState.present});
      expect(preferences.placementsList, isNot(contains(site)));
    });
  });

  test('deleting a site keeps past doses and the group', () async {
    await preferences.setPlacementsList([thigh, belly]);
    final soft = await save('Soft', [thigh, belly]);
    await inject(1, [thigh]);

    await placements.remove(thigh);

    expect(preferences.placementsList, [belly]);
    expect(intakes.intakes.single.placements, [thigh]);
    expect(placements.earlierPlacements, {thigh});
    expect(states.siteGroupById(soft.id), soft);
  });

  test('the first own sites replace the default ones that were never used',
      () async {
    await inject(1, [const PresetPlacement(PlacementPreset.right)]);

    await placements.addAll([thigh, belly]);
    await placements.addAll([hip]);

    expect(preferences.placementsList,
        [const PresetPlacement(PlacementPreset.right), thigh, belly, hip]);
  });

  group('a group', () {
    test('that is saved again keeps its schedules', () async {
      final soft = await save('Soft', [thigh]);
      await states.setState(ScheduleState(scheduleId: 1, siteGroup: soft.id));

      await states.saveSiteGroup(
          SiteGroup(id: soft.id, name: 'Legs', sites: const [thigh, belly]));

      expect(states.siteGroups, hasLength(1));
      expect(
          states.regimenOf(aMedicationSchedule(id: 1)).siteGroup?.name, 'Legs');
    });

    test('that is deleted sends its schedules back to all sites', () async {
      final soft = await save('Soft', [thigh]);
      await states.setState(ScheduleState(
        scheduleId: 1,
        mealTiming: MealTiming.withMeal,
        siteGroup: soft.id,
      ));

      await states.deleteSiteGroup(soft);

      expect(states.stateOf(1),
          const ScheduleState(scheduleId: 1, mealTiming: MealTiming.withMeal));
      expect(states.regimenOf(aMedicationSchedule(id: 1)).siteGroup, isNull);
    });

    test('belongs to one person and takes its owner along', () async {
      await db.insert('nikki_people', {'id': sam, 'name': 'Sam'});
      preferences.selectPerson(sam);
      addTearDown(() => preferences.selectPerson(yourself));
      final sams = await save('Sams', [thigh]);
      await states.saveSiteGroup(sams);
      expect(states.siteGroups, [sams]);

      preferences.selectPerson(yourself);
      await states.fetchStates();
      expect(states.siteGroups, isEmpty);

      await states.deleteSiteGroup(sams);
      expect(await db.query('nikki_owners'), isEmpty);
    });
  });
}
