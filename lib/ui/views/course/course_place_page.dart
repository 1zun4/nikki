import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/course.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/ui/views/body/measurements_page.dart';
import 'package:mona/ui/views/home/dose_calendar_page.dart';
import 'package:mona/ui/views/home/settings/application_sites_page.dart';
import 'package:mona/ui/views/home/settings/facts_page.dart';
import 'package:mona/ui/views/home/settings/schedules/new_schedule_main_info_page.dart';
import 'package:mona/ui/views/home/settings/units_page.dart';
import 'package:mona/ui/views/levels/blood_tests_page/new_blood_test_page.dart';
import 'package:mona/ui/views/levels/half_life_calculator_page.dart';
import 'package:mona/ui/views/levels/overview_page/overview_page.dart';
import 'package:mona/ui/views/supplies/mixing_calculator_page.dart';
import 'package:mona/ui/views/supplies/new_vial_page.dart';
import 'package:mona/ui/views/symptoms/symptoms_page.dart';

/// @agent claude-opus-5-6
extension CoursePlacePage on CoursePlace {
  bool isFor(int person) =>
      this != CoursePlace.measurements || person == yourself;

  Widget get page => switch (this) {
        CoursePlace.mixingCalculator => const MixingCalculatorPage(),
        CoursePlace.halfLifeCalculator => const HalfLifeCalculatorPage(),
        CoursePlace.newVial => const NewVialPage(),
        CoursePlace.newSchedule => const NewScheduleMainInfoPage(),
        CoursePlace.doseCalendar => const DoseCalendarPage(),
        CoursePlace.sites => const ApplicationSitesPage(),
        CoursePlace.symptoms => const SymptomsPage(),
        CoursePlace.newBloodTest => NewBloodTestPage(),
        CoursePlace.units => const UnitsPage(),
        CoursePlace.measurements => const MeasurementsPage(),
        CoursePlace.overview => const OverviewPage(),
        CoursePlace.facts => const FactsPage(),
      };

  IconData get icon => switch (this) {
        CoursePlace.mixingCalculator ||
        CoursePlace.halfLifeCalculator =>
          Symbols.calculate_rounded,
        CoursePlace.newVial => Symbols.inventory_2_rounded,
        CoursePlace.newSchedule => Symbols.event_repeat_rounded,
        CoursePlace.doseCalendar => Symbols.calendar_month_rounded,
        CoursePlace.sites => Symbols.accessibility_new_rounded,
        CoursePlace.symptoms => Symbols.edit_note_rounded,
        CoursePlace.newBloodTest => Symbols.science_rounded,
        CoursePlace.units => Symbols.straighten_rounded,
        CoursePlace.measurements => Symbols.monitor_weight_rounded,
        CoursePlace.overview => Symbols.stacked_line_chart_rounded,
        CoursePlace.facts => Symbols.fact_check_rounded,
      };
}
