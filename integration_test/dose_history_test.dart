import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/ui/widgets/dose_tile.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';

import 'support/helpers.dart';

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> tapKey(String key) => this(ValueKey(key)).scrollTo().tap();
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('skip, go through overdue doses, calendar and adherence',
      ($) async {
    final today = Date.today();
    final yesterday = today.subtract(const Duration(days: 1));
    await $.launchApp();
    await $.tester
        .element(find.byIcon(Symbols.settings_rounded))
        .read<MedicationScheduleProvider>()
        .add(
          MedicationSchedule(
            id: 1,
            name: 'Morning C',
            dose: Decimal.fromInt(100),
            scheduling: const DailySchedule(
              intakeTimes: [TimeOfDay(hour: 8, minute: 0)],
            ),
            startDate: today.subtract(const Duration(days: 2)),
            molecule: const Molecule(name: 'vitamin c', massUnit: 'mg'),
            administrationRoute: AdministrationRoute.oral,
            dosingBasis: DosingBasis.mass,
          ),
        );

    Future<void> skip(String reason) async {
      await $.tapKey('skip_1_8_0');
      await $(const ValueKey('skipReason')).enterText(reason);
      await $(const ValueKey('confirmSkip')).tap();
      await $('Skipped • $reason').waitUntilVisible();
    }

    await skip('Travelling');
    await $('Skipped • Travelling').tap();
    await $.tapKey('undoSkip');
    await $(CloseButton).tap();
    await skip('Upset stomach');

    await $.tapKey('overdueReview');
    await $('2 doses left').waitUntilVisible();
    await $.tapKey('overdueTaken');
    await $('1 dose left').waitUntilVisible();
    await $.tapKey('overdueMissed');
    await $('Nothing is overdue.').waitUntilVisible();
    await $.tester.pageBack();
    await $.pumpAndSettle();
    expect($('Overdue'), findsNothing);

    await $.tapKey('openCalendar');
    if (yesterday.month != today.month) await $.tapKey('previousMonth');
    await $.tapKey('day_${yesterday.month}_${yesterday.day}');
    await $(DoseTile)
        .containing(find.textContaining('Missed'))
        .scrollTo()
        .tap();
    await $(const ValueKey('takeIntakeSubmit')).tap();
    await $(DoseTile)
        .containing(find.textContaining('Taken'))
        .waitUntilExists();
    await $.tester.pageBack();
    await $.pumpAndSettle();

    await $.openSchedules();
    await $(ListTile).containing('Morning C').tap();
    await $('66 %').waitUntilVisible();
    expect($('Taken: 2 • Skipped: 1 • Missed: 0'), findsNWidgets(2));

    await $.tapKey('logExtraDose');
    await $.tapKey('extraDoseCounts');
    await $(const ValueKey('takeIntakeSubmit')).tap();
    await $('75 %').waitUntilExists();

    final db = await AppDatabase.getInstance().database;
    expect(await db.query('medication_intakes'), hasLength(3));
    expect(
      (await db.query('nikki_intake_details')).single['extraDoseCounts'],
      1,
    );
    expect(
      (await db.query('nikki_skipped_doses')).map((it) => it['reason']),
      unorderedEquals(['Upset stomach', null]),
    );
  });
}
