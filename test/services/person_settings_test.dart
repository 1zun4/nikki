import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/units.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/util/ids.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';

/// @agent claude-opus-5-6
void main() {
  tearDown(() => logicalDayStartMinutes = 240);

  const before = <String, Object>{
    'hrt_start_date': '2024-02-01T00:00:00.000Z',
    'logical_day_start_minutes': 360,
    'placements_list': '[{"kind":"custom","label":"belly"}]',
    'placement_suggestion_per_schedule': true,
    'schedule_order': '[3,1,2]',
    'custom_molecules': '[{"name":"nulcac2","massUnit":"mg"}]',
    'estradiol_unit': 1,
    'testosterone_unit': 2,
    'calibration_enabled': false,
    'notifications_enabled': true,
    'language_tag': 'de',
    'auto_check_updates': true,
    'custom_theme_enabled': true,
  };

  void expectValues(PreferencesService service) {
    expect(service.hrtStartDate, Date(year: 2024, month: 2));
    expect(service.logicalDayStart, const TimeOfDay(hour: 6, minute: 0));
    expect(service.placementsList, [aCustomPlacement()]);
    expect(service.placementSuggestionPerSchedule, isTrue);
    expect(service.scheduleOrder, [3, 1, 2]);
    expect(service.customMolecules, [aMolecule(name: 'nulcac2')]);
    expect(service.estradiolUnit, EstradiolUnit.pmol_L);
    expect(service.testosteroneUnit, TestosteroneUnit.nmol_L);
    expect(service.calibrationEnabled, isFalse);
    expect(service.notificationsEnabled, isTrue);
    expect(service.savedLanguageTag, 'de');
    expect(service.autoCheckUpdatesEnabled, isTrue);
    expect(service.customThemeEnabled, isTrue);
  }

  test('existing settings move into the diary once', () async {
    SharedPreferences.setMockInitialValues(before);

    expectValues(await PreferencesService.init());

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {
      'notifications_enabled',
      'language_tag',
      'auto_check_updates',
      'custom_theme_enabled',
    });
    final db = await AppDatabase.getInstance().database;
    expect(await db.query('nikki_settings'), hasLength(8));
    expect(await db.query('nikki_compounds'), hasLength(1));
    expectValues(await PreferencesService.init());
  });

  test('a setting of the diary wins over what is left in the preferences',
      () async {
    SharedPreferences.setMockInitialValues({});
    await (await PreferencesService.init())
        .setEstradiolUnit(EstradiolUnit.ng_L);
    SharedPreferences.setMockInitialValues({'estradiol_unit': 1});

    final service = await PreferencesService.init();

    expect(service.estradiolUnit, EstradiolUnit.ng_L);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  test('the units of the first Mona versions move, too', () async {
    SharedPreferences.setMockInitialValues({'units': 2});

    final service = await PreferencesService.init();

    expect(service.estradiolUnit, EstradiolUnit.pmol_L);
    expect(service.testosteroneUnit, TestosteroneUnit.nmol_L);
  });

  test('a removed setting stays removed', () async {
    SharedPreferences.setMockInitialValues(before);
    await (await PreferencesService.init()).setHrtStartDate(null);

    expect((await PreferencesService.init()).hrtStartDate, isNull);
  });

  test('every person has settings of their own', () async {
    SharedPreferences.setMockInitialValues({});
    final db = await AppDatabase.getInstance().database;
    await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
    final service = await PreferencesService.init();
    await service.setPlacementsList([aPlacement()]);
    await service.setLogicalDayStart(const TimeOfDay(hour: 5, minute: 0));
    var notified = 0;
    service.addListener(() => notified++);

    service.selectPerson(7);
    expect(notified, 1);
    expect(service.placementsList, PreferencesService.defaultPlacementsList);
    expect(logicalDayStartMinutes, 240);
    await service
        .setPlacementsList([aPlacement(preset: PlacementPreset.rightThigh)]);

    service.selectPerson(yourself);
    expect(service.placementsList, [aPlacement()]);
    expect(logicalDayStartMinutes, 300);

    await db.delete('nikki_people', where: 'id = ?', whereArgs: [7]);
    expect(await db.query('nikki_settings'), hasLength(2));
  });

  test('a setting has the same id on every device', () async {
    SharedPreferences.setMockInitialValues({});
    final service = await PreferencesService.init();

    await service.setCalibrationEnabled(false);
    await service.setCalibrationEnabled(true);

    final db = await AppDatabase.getInstance().database;
    expect(await db.query('nikki_settings'), [
      {
        'id': idFor('nikki_settings', '0/calibration_enabled'),
        'person': 0,
        'key': 'calibration_enabled',
        'value': 'true',
      },
    ]);
  });
}
