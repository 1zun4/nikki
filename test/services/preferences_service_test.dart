// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: minipps
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PreferencesService', () {
    group('notificationsEnabled', () {
      test('should return default notifications enabled state when not set',
          () async {
        // Arrange
        final service = await PreferencesService.init();

        // Act
        final enabled = service.notificationsEnabled;

        // Assert
        expect(enabled, PreferencesService.defaultNotificationsEnabled);
      });

      test('should return saved notifications enabled state', () async {
        // Arrange
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('notifications_enabled', false);
        final service = await PreferencesService.init();

        // Act
        final enabled = service.notificationsEnabled;

        // Assert
        expect(enabled, isFalse);
      });
    });

    group('setNotificationsEnabled', () {
      test('should set notifications enabled and notify listeners', () async {
        // Arrange
        final service = await PreferencesService.init();
        var listenerNotified = false;
        service.addListener(() {
          listenerNotified = true;
        });

        // Act
        await service.setNotificationsEnabled(false);

        // Assert
        expect(service.notificationsEnabled, isFalse);
        expect(listenerNotified, isTrue);
      });
    });

    group('molecules', () {
      test('should return empty list when nothing saved', () async {
        // Arrange
        final service = await PreferencesService.init();

        // Act
        final molecules = service.customMolecules;

        // Assert
        expect(molecules, isEmpty);
      });

      test('should return saved custom molecules', () async {
        // Arrange
        final prefs = await SharedPreferences.getInstance();

        final jsonString = jsonEncode([
          {
            'name': 'nulcac2',
            'massUnit': 'mg',
          }
        ]);
        await prefs.setString('custom_molecules', jsonString);

        final service = await PreferencesService.init();

        // Act
        final molecules = service.customMolecules;

        // Assert
        expect(molecules, contains(aMolecule(name: 'nulcac2')));
      });

      test('should add new custom molecule', () async {
        // Arrange
        final service = await PreferencesService.init();

        // Act
        await service.addCustomMolecule(aMolecule(name: 'nulcac2'));

        expect(service.customMolecules, contains(aMolecule(name: 'nulcac2')));
      });

      test('should not add duplicate molecule', () async {
        // Arrange
        final service = await PreferencesService.init();
        await service.addCustomMolecule(aMolecule(name: 'nulcac2'));

        // Act
        await service.addCustomMolecule(aMolecule(name: 'Nulcac2'));

        // Assert
        expect(
            service.customMolecules
                .map((m) => m.name)
                .toList()
                .where((n) => n == 'nulcac2')
                .length,
            1);
      });

      test('a typed half-life and a display unit keep each other', () async {
        const d3 = Molecule(name: 'vitamin d3', massUnit: 'mg');
        final service = await PreferencesService.init();
        await service.setHalfLife(d3, Decimal.fromInt(360));
        await service.saveCompound(
            service.compoundFor(d3)!.copyWith(displayUnit: DoseUnit.iu));
        await service.setHalfLife(d3, Decimal.fromInt(480));

        final typed = (await PreferencesService.init()).compoundFor(d3)!;
        expect(typed.halfLifeHours, Decimal.fromInt(480));
        expect(typed.displayUnit, DoseUnit.iu);

        await service.setHalfLife(d3, null);
        final deleted = (await PreferencesService.init()).compoundFor(d3)!;
        expect(deleted.halfLifeHours, isNull);
        expect(deleted.displayUnit, DoseUnit.iu);
      });

      test('a half-life typed for an ester leaves the others alone', () async {
        const testosterone = KnownMolecules.testosterone;
        final service = await PreferencesService.init();
        await service.setHalfLife(testosterone, Decimal.fromInt(100));
        await service.setHalfLife(testosterone, Decimal.fromInt(108),
            ester: Ester.enanthate);
        await service.setHalfLife(testosterone, Decimal.fromInt(192),
            ester: Ester.cypionate);

        final typed =
            (await PreferencesService.init()).compoundFor(testosterone)!;
        expect(typed.halfLifeHours, Decimal.fromInt(100));
        expect(typed.halfLivesOfEsters, {
          Ester.enanthate: Decimal.fromInt(108),
          Ester.cypionate: Decimal.fromInt(192),
        });

        await service.setHalfLife(testosterone, null, ester: Ester.enanthate);
        await service.setHalfLife(testosterone, null);
        final deleted =
            (await PreferencesService.init()).compoundFor(testosterone)!;
        expect(deleted.halfLifeHours, isNull);
        expect(
            deleted.halfLivesOfEsters, {Ester.cypionate: Decimal.fromInt(192)});
      });

      test('an ingredient of a vial is in use', () async {
        final service = await PreferencesService.init();
        final db = await AppDatabase.getInstance().database;
        await db.insert(
          'nikki_vials',
          Vial(
            id: 1,
            stage: VialStage.powder,
            molecule: const Molecule(name: 'repair mix', massUnit: 'mg'),
            amount: Decimal.fromInt(15),
            parts: [
              CompoundPart(compound: 'own part', amount: Decimal.fromInt(10)),
              CompoundPart(compound: 'kpv', amount: Decimal.fromInt(5)),
            ],
          ).toMap(),
        );
        expect(await service.isCompoundInUse('Own part'), isTrue);
        expect(await service.isCompoundInUse('repair mix'), isTrue);
        expect(await service.isCompoundInUse('another part'), isFalse);
      });

      test('should remove molecule by normalized name', () async {
        // Arrange
        final service = await PreferencesService.init();
        final molecule = aMolecule(name: 'DeleteMe');
        await service.addCustomMolecule(molecule);

        // Act
        await service.removeCustomMolecule('deleteme');

        // Assert
        expect(service.customMolecules, isEmpty);
      });

      test('should merge built-in and custom without duplicates', () async {
        // Arrange
        final service = await PreferencesService.init();

        final custom = aMolecule(name: 'bicanul');
        final customDuplicate = aMolecule(name: 'Estradiol');
        // built-in is named 'estradiol'

        await service.addCustomMolecule(custom);
        await service.addCustomMolecule(customDuplicate);

        // Act
        final all = service.allMolecules;

        // Assert
        expect(
            all,
            unorderedEquals([
              ...CompoundCatalogue.all.map((c) => c.toMolecule()),
              custom,
            ]));
      });
    });

    group('savedLanguageTag', () {
      test('returns null when unset or empty', () async {
        // Arrange
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('language_tag', '');

        // Act
        final service = await PreferencesService.init();

        // Assert
        expect(service.savedLanguageTag, isNull);
      });

      test('returns stored tag', () async {
        // Arrange
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('language_tag', 'fr');

        // Act
        final service = await PreferencesService.init();

        // Assert
        expect(service.savedLanguageTag, 'fr');
      });

      test('setSavedLanguageTag clears when null', () async {
        // Arrange
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('language_tag', 'de');
        final service = await PreferencesService.init();

        // Act
        await service.setSavedLanguageTag(null);

        // Assert
        expect(service.savedLanguageTag, isNull);
      });
    });

    group('placementsList', () {
      test('defaults to left and right when nothing saved', () async {
        // Arrange
        final service = await PreferencesService.init();

        // Act
        final placements = service.placementsList;

        // Assert
        expect(placements, const [
          PresetPlacement(PlacementPreset.left),
          PresetPlacement(PlacementPreset.right),
        ]);
      });

      test('returns saved sites (preset + custom)', () async {
        // Arrange
        final placements = [
          const PresetPlacement(PlacementPreset.leftThigh),
          const CustomPlacement('belly'),
        ];
        final service = await PreferencesService.init();
        await service.setPlacementsList(placements);

        // Act
        final reloaded = (await PreferencesService.init()).placementsList;

        // Assert
        expect(reloaded, placements);
      });

      test('notifies listeners synchronously, before the write completes',
          () async {
        // Arrange
        final service = await PreferencesService.init();
        var notified = false;
        service.addListener(() => notified = true);

        // Act
        final write =
            service.setPlacementsList(const [CustomPlacement('belly')]);

        // Assert
        expect(notified, isTrue);
        await write;
      });
    });

    group('scheduleOrder', () {
      test('defaults to empty when nothing saved', () async {
        // Arrange
        final service = await PreferencesService.init();

        // Act
        final order = service.scheduleOrder;

        // Assert
        expect(order, isEmpty);
      });

      test('round-trips the saved order', () async {
        // Arrange
        final service = await PreferencesService.init();
        await service.setScheduleOrder([3, 1, 2]);

        // Act
        final reloaded = (await PreferencesService.init()).scheduleOrder;

        // Assert
        expect(reloaded, [3, 1, 2]);
      });

      test('notifies listeners synchronously, before the write completes',
          () async {
        // Arrange
        final service = await PreferencesService.init();
        var notified = false;
        service.addListener(() => notified = true);

        // Act
        final write = service.setScheduleOrder([2, 1]);

        // Assert
        expect(notified, isTrue);
        await write;
      });
    });

    group('placementSuggestionPerSchedule', () {
      test('defaults to false', () async {
        // Arrange
        final service = await PreferencesService.init();

        // Act
        final perMedicine = service.placementSuggestionPerSchedule;

        // Assert
        expect(perMedicine, isFalse);
      });

      test('returns the saved value', () async {
        // Arrange
        final service = await PreferencesService.init();
        await service.setPlacementSuggestionPerSchedule(true);

        // Act
        final reloaded =
            (await PreferencesService.init()).placementSuggestionPerSchedule;

        // Assert
        expect(reloaded, isTrue);
      });
    });

    group('hrtCounterEnabled', () {
      test('defaults to true when not set', () async {
        // Arrange
        final service = await PreferencesService.init();

        // Act
        final enabled = service.hrtCounterEnabled;

        // Assert
        expect(enabled, PreferencesService.defaultHrtCounterEnabled);
      });

      test('round-trips the saved value and notifies listeners', () async {
        // Arrange
        final service = await PreferencesService.init();
        var listenerNotified = false;
        service.addListener(() => listenerNotified = true);

        // Act
        await service.setHrtCounterEnabled(false);

        // Assert
        expect([service.hrtCounterEnabled, listenerNotified], [false, true]);
      });
    });

    group('hrtStartDate', () {
      test('round-trips the saved date, then clears it', () async {
        // Arrange
        final service = await PreferencesService.init();
        final date = Date(year: 2024, month: 3, day: 15);

        // Act
        await service.setHrtStartDate(date);
        final saved = service.hrtStartDate;
        await service.setHrtStartDate(null);

        // Assert
        expect([saved, service.hrtStartDate], [date, null]);
      });
    });

    group('hormone units', () {
      test('default when nothing saved', () async {
        // Arrange
        final service = await PreferencesService.init();

        // Act
        final units = [service.estradiolUnit, service.testosteroneUnit];

        // Assert
        expect(units, [
          PreferencesService.defaultEstradiolUnit,
          PreferencesService.defaultTestosteroneUnit,
        ]);
      });
    });

    group('logicalDayStart', () {
      tearDown(() => logicalDayStartMinutes = 240);

      test('defaults to 4:00am when not set', () async {
        // Arrange
        final service = await PreferencesService.init();

        // Act
        final start = service.logicalDayStart;

        // Assert
        expect(start, const TimeOfDay(hour: 4, minute: 0));
      });

      test('round-trips the saved value and notifies listeners', () async {
        // Arrange
        final service = await PreferencesService.init();
        var listenerNotified = false;
        service.addListener(() => listenerNotified = true);

        // Act
        await service.setLogicalDayStart(const TimeOfDay(hour: 6, minute: 30));

        // Assert
        expect(
          [service.logicalDayStart, listenerNotified],
          [const TimeOfDay(hour: 6, minute: 30), true],
        );
      });

      test('setLogicalDayStart syncs the Date global', () async {
        // Arrange
        final service = await PreferencesService.init();

        // Act
        await service.setLogicalDayStart(const TimeOfDay(hour: 6, minute: 30));

        // Assert
        expect(logicalDayStartMinutes, 390);
      });
    });
  });
}
