import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/ui/views/intakes/month_sky.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';

import 'support/helpers.dart';

const _eight = TimeOfDay(hour: 8, minute: 0);
const _vitamin = Molecule(name: 'vitamin c', massUnit: 'mg');
const _openNightSky = ValueKey('openNightSky');
const _openRecap = ValueKey('openRecap');

final _today = Date.today();

Date _daysAgo(int days) => _today.subtract(Duration(days: days));

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> launchWithDoses() async {
    await launchApp();
    final context = tester.element(find.byIcon(Symbols.settings_rounded));
    final schedules = context.read<MedicationScheduleProvider>();
    final intakes = context.read<MedicationIntakeProvider>();
    await schedules.add(MedicationSchedule(
      id: 1,
      name: 'Morning C',
      dose: Decimal.fromInt(100),
      scheduling: const DailySchedule(intakeTimes: [_eight], notify: false),
      startDate: _daysAgo(100),
      molecule: _vitamin,
      administrationRoute: AdministrationRoute.oral,
      dosingBasis: DosingBasis.mass,
    ));
    await intakes.addAll([
      for (var days = 100; days > 0; days--)
        if (days != 40)
          MedicationIntake(
            id: days,
            scheduleId: 1,
            scheduledDate: _daysAgo(days),
            scheduledTime: _eight,
            takenDateTime: _daysAgo(days).toDateTimeAt(_eight).toUtc(),
            takenTimeZone: 'Etc/UTC',
            takenDose: Decimal.fromInt(100),
            molecule: _vitamin,
            administrationRoute: AdministrationRoute.oral,
            dosingBasis: DosingBasis.mass,
            placements: const [PresetPlacement(PlacementPreset.leftThigh)],
          ),
    ]);
    await pumpAndSettle();
    await openIntakes();
  }

  Future<void> tapStar(Date date) async {
    final sky = this(ValueKey('sky_${date.year}_${date.month}'));
    await sky.scrollTo();
    await tester.ensureVisible(sky);
    await pumpAndSettle();
    final place = placeOf(date);
    final area = tester.getRect(sky);
    await tester.tapAt(area.topLeft +
        Offset(place.dx * area.width, place.dy * MonthSky.height));
    await pumpAndSettle();
  }
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('look at the sky and tap two stars', ($) async {
    await $.launchWithDoses();
    await $(_openNightSky).tap();
    await $('Tap a star to see its day').waitUntilVisible();

    await $.tapStar(_daysAgo(1));
    await $('39 dose days in a row').waitUntilVisible();
    await $.tapStar(_daysAgo(41));
    await $('60 dose days in a row').waitUntilVisible();
  });

  patrolTest('look back at a season and hide both', ($) async {
    await $.launchWithDoses();
    await $(_openRecap).tap();
    await $(const ValueKey('previousSeason')).tap();
    await $(const ValueKey('recapDoses')).waitUntilVisible();
    await $(find.textContaining('Vitamin C: ')).waitUntilVisible();
    await $(find.textContaining('Left thigh: ')).scrollTo();
    await $.goBack();

    await $(const ValueKey('navTabHome')).tap();
    await $(Symbols.settings_rounded).tap();
    await $(const ValueKey('settingsNightSkySwitch')).scrollTo().tap();
    await $.goBack();
    await $.openIntakes();
    await $(const ValueKey('intakesList')).waitUntilVisible();
    await $.waitUntilGone($(_openNightSky));
    expect($(_openRecap), findsNothing);

    final db = await AppDatabase.getInstance().database;
    final rows = await db.query(
      'nikki_settings',
      where: 'key = ?',
      whereArgs: ['night_sky'],
    );
    expect(rows.single['value'], 'false');
  });
}
