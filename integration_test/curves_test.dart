import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/ui/views/levels/amount_chart.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';

import 'support/helpers.dart';

const _semaglutide = Molecule(name: 'semaglutide', massUnit: 'mg');
const _bpc = Molecule(name: 'bpc-157', massUnit: 'mg');

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> tapKey(String key) => this(ValueKey(key)).scrollTo().tap();

  T provider<T>() =>
      tester.element(find.byIcon(Symbols.settings_rounded)).read<T>();

  MedicationIntake injection(
          int id, Molecule molecule, String dose, int daysAgo) =>
      MedicationIntake(
        id: id,
        takenDateTime: DateTime.now().toUtc().subtract(Duration(days: daysAgo)),
        takenTimeZone: 'Etc/UTC',
        takenDose: Decimal.parse(dose),
        molecule: molecule,
        administrationRoute: AdministrationRoute.injection,
        dosingBasis: DosingBasis.mass,
      );
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('curve with its source, planned doses and a deleted dose',
      ($) async {
    await $.launchApp();
    await $.provider<MedicationScheduleProvider>().add(MedicationSchedule(
          id: 1,
          name: 'Daily',
          dose: Decimal.one,
          scheduling:
              const DailySchedule(intakeTimes: [TimeOfDay(hour: 8, minute: 0)]),
          startDate: Date.today().add(const Duration(days: 2)),
          molecule: _semaglutide,
          administrationRoute: AdministrationRoute.injection,
          dosingBasis: DosingBasis.mass,
        ));
    final intakes = $.provider<MedicationIntakeProvider>();
    await intakes.addAll([
      $.injection(1, _semaglutide, '1', 14),
      $.injection(2, _semaglutide, '1', 7),
    ]);

    await $(const ValueKey('navTabLevels')).tap();
    await $('0.805\u00A0mg').waitUntilVisible();
    await $.tapKey('curve_semaglutide');
    await $('81% of the last dose (1\u00A0mg)').scrollTo();
    await $(find.textContaining('With planned doses', findRichText: true))
        .scrollTo(scrollDirection: AxisDirection.up);
    final lines =
        $.tester.widget<LineChart>(find.byType(LineChart)).data.lineBarsData;
    expect(lines.first.dashArray, isNull);
    expect(lines.last.dashArray, isNotNull);

    await $.tapKey('curveSource');
    await $(find.textContaining('half-life', findRichText: true))
        .waitUntilVisible();
    await $.tester.tapAt(const Offset(20, 60));
    await $.pumpAndSettle();

    await intakes.deleteIntakeFromId(1);
    await $('54% of the last dose (1\u00A0mg)').scrollTo();
  });

  patrolTest('type a half-life, delete it and use the calculator', ($) async {
    await $.launchApp();
    await $.provider<MedicationIntakeProvider>().addAll([
      $.injection(1, _bpc, '1', 1),
    ]);

    await $(const ValueKey('navTabLevels')).tap();
    await $.tapKey('missingHalfLives');
    await $.tapKey('missing_bpc-157');
    await $(const ValueKey('halfLife')).enterText('0.5');
    await $(const ValueKey('saveHalfLife')).tap();
    await $('Every compound has a half-life').waitUntilVisible();
    await $.goBack();
    await $('Estimate. Half-life 12\u00A0hours, typed by you')
        .waitUntilVisible();
    await $('0.25\u00A0mg').waitUntilVisible();

    final db = await AppDatabase.getInstance().database;
    final rows = await db.query('nikki_compounds',
        where: 'normalizedName = ?', whereArgs: ['bpc-157']);
    expect(rows.single['halfLifeHours'], '12');

    await $.tapKey('curve_bpc-157');
    await $.tapKey('typeHalfLife');
    await $(const ValueKey('deleteHalfLife')).tap();
    await $.goBack();
    await $('1 compound without a half-life').waitUntilVisible();

    await $(const ValueKey('halfLifeCalculator')).tap();
    await $(const ValueKey('calculatorHalfLife')).enterText('7');
    await $(const ValueKey('calculatorInterval')).enterText('7');
    await $(AmountChart).waitUntilVisible();
    await $('50%').scrollTo();
    await $('35\u00A0days').scrollTo();
    await $('2 × one dose').scrollTo();
    await $('1 × one dose').scrollTo();
  });
}
