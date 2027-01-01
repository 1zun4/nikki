import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/time_window.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/ui/views/body/day_page.dart';
import 'package:mona/ui/views/body/weight_chart_page.dart';
import 'package:mona/ui/views/levels/chart_time_axis.dart';
import 'package:mona/ui/views/levels/overview_page/time_plot.dart';
import 'package:mona/ui/views/levels/overview_page/track_tile.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';

import 'support/helpers.dart';

const _semaglutide = Molecule(name: 'Semaglutide', massUnit: 'mg');

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> tapKey(String key) => this(ValueKey(key)).scrollTo().tap();

  T provider<T>() =>
      tester.element(find.byIcon(Symbols.settings_rounded)).read<T>();

  DateTime noon(Date date) =>
      date.toDateTimeAt(const TimeOfDay(hour: 12, minute: 0));

  Future<void> addWeights(Date today) =>
      provider<MeasurementProvider>().addAll([
        for (final (days, kg) in const [(20, 71.4), (13, 70.9), (6, 70.2)])
          Measurement(
            time: noon(today.subtract(Duration(days: days))),
            kind: MeasurementKind.weight,
            value: kg,
            unit: 'kg',
            source: 'scale',
          ),
      ]);

  Future<void> openOverview() async {
    await this(const ValueKey('navTabLevels')).tap();
    await this('Everything on one chart').scrollTo().tap();
    await this(const ValueKey('overviewList')).waitUntilExists();
  }

  TimeWindow get window =>
      tester.widget<TimeAxis>(find.byType(TimeAxis)).window.value;

  Future<void> tapDay(String row, Date day) async {
    await this(ValueKey('plot_$row')).scrollTo();
    final plot = tester.getRect(find.byKey(ValueKey('plot_$row')));
    final share = (dayX(day) + 0.5 - window.from) / window.days;
    await tester.tapAt(Offset(plot.left + share * plot.width, plot.center.dy));
    await this(DayPage).waitUntilVisible();
  }

  Set<String> get rows => {
        for (final tile in tester
            .widgetList<TrackTile>(find.byType(TrackTile, skipOffstage: false)))
          tile.track.key,
      };
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('rows, shading and a day with everything', ($) async {
    await $.launchApp();
    final today = Date.today();
    Date ago(int days) => today.subtract(Duration(days: days));
    final schedule = MedicationSchedule(
      id: 1,
      name: 'Semaglutide',
      dose: Decimal.one,
      scheduling: const IntervalDaysSchedule(
        intervalDays: 7,
        notificationTimes: [],
      ),
      startDate: ago(20),
      molecule: _semaglutide,
      administrationRoute: AdministrationRoute.injection,
      dosingBasis: DosingBasis.mass,
    );
    await $.provider<MedicationScheduleProvider>().add(schedule);
    await $.provider<MedicationIntakeProvider>().addAll([
      for (final (id, days) in const [(1, 20), (2, 6)])
        MedicationIntake(
          id: id,
          takenDose: Decimal.one,
          takenDateTime: $.noon(ago(days)).toUtc(),
          takenTimeZone: 'Etc/UTC',
          scheduledDate: ago(days),
          scheduleId: schedule.id,
          molecule: schedule.molecule,
          administrationRoute: schedule.administrationRoute,
          dosingBasis: schedule.dosingBasis,
        ),
    ]);
    await $.addWeights(today);
    await $.provider<SymptomProvider>().add(Symptom(
          name: 'nausea',
          impact: SymptomImpact.noticed,
          days: [ago(6)],
          enteredAt: DateTime.now(),
        ));

    await $.openOverview();
    await $(find.textContaining('It says nothing about a cause',
            findRichText: true))
        .waitUntilVisible();
    expect(
      $.rows,
      containsAll(<String>['doses:semaglutide', 'weight', 'symptoms']),
    );

    await $('Shade days').scrollTo().tap();
    await $(const ValueKey('shade_semaglutide')).$('Semaglutide').tap();
    await $('Shaded: Semaglutide').waitUntilVisible();

    await $.tapDay('weight', ago(6));
    expect($.tester.widget<DayPage>(find.byType(DayPage)).date, ago(6));
    await $(find.textContaining('Semaglutide')).waitUntilVisible();
    await $('Nausea').scrollTo();
    await $('Weight').scrollTo().tap();
    await $(WeightChartPage).waitUntilVisible();
    await $.goBack();
    await $(DayPage).waitUntilVisible();
    await $.goBack();
    await $.waitUntilGone($(DayPage));

    final db = await AppDatabase.getInstance().database;
    final settings = await db.query('nikki_settings',
        where: 'key = ?', whereArgs: ['shaded_compound']);
    expect(settings.single['value'], contains('semaglutide'));
  });

  patrolTest('choose rows, move the time and find both again', ($) async {
    await $.launchApp();
    final today = Date.today();
    await $.addWeights(today);
    await $.provider<MeasurementProvider>().add(Measurement(
          time: $.noon(today.subtract(const Duration(days: 100))),
          kind: MeasurementKind.steps,
          value: 8000,
          unit: '',
          source: 'scale',
        ));

    await $.openOverview();
    expect($.rows, {'weight'});

    await $(const ValueKey('overviewRows')).tap();
    await $.tapKey('row_steps');
    await $(const ValueKey('shown_steps')).waitUntilExists();
    await $.tapKey('row_weight');
    await $.waitUntilGone($(const ValueKey('shown_weight')));
    await $.goBack();
    await $(const ValueKey('plot_steps')).waitUntilExists();
    expect($.rows, {'steps'});

    final before = $.window;
    final plot = $.tester.getRect(find.byKey(const ValueKey('plot_steps')));
    await $.tester.timedDragFrom(
      plot.center,
      Offset(plot.width / 3, 0),
      const Duration(milliseconds: 400),
    );
    await $.pumpAndSettle();
    expect($.window.from, lessThan(before.from));
    expect($.window.days, closeTo(before.days, 0.001));
    expect($(DayPage), findsNothing);

    await $.goBack();
    await $('Everything on one chart').scrollTo().tap();
    await $(const ValueKey('plot_steps')).waitUntilExists();
    expect($.rows, {'steps'});

    await $(const ValueKey('overviewRows')).tap();
    await $('Back to the suggestion').scrollTo().tap();
    await $(const ValueKey('shown_weight')).waitUntilExists();
  });
}
