import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/intake_time_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

/// @agent claude-opus-5-6
class PersonalDiary {
  final int person;
  final PreferencesService preferences;
  final MedicationScheduleProvider schedules;
  final ScheduleStateProvider states;
  final MedicationIntakeProvider intakes;
  final SupplyItemProvider supplies;
  final BloodTestProvider bloodTests;
  final SymptomProvider symptoms;
  final MeasurementProvider measurements;
  final MealProvider meals;
  final PhotoProvider photos;

  PersonalDiary(
    this.preferences, {
    MedicationScheduleProvider? schedules,
    ScheduleStateProvider? states,
    MedicationIntakeProvider? intakes,
    SupplyItemProvider? supplies,
    BloodTestProvider? bloodTests,
    SymptomProvider? symptoms,
    MeasurementProvider? measurements,
    MealProvider? meals,
    PhotoProvider? photos,
  })  : person = preferences.person,
        schedules =
            schedules ?? MedicationScheduleProvider(preferences: preferences),
        states = states ?? ScheduleStateProvider(person: preferences.person),
        intakes =
            intakes ?? MedicationIntakeProvider(person: preferences.person),
        supplies = supplies ?? SupplyItemProvider(person: preferences.person),
        bloodTests =
            bloodTests ?? BloodTestProvider(person: preferences.person),
        symptoms = symptoms ?? SymptomProvider(person: preferences.person),
        measurements =
            measurements ?? MeasurementProvider(person: preferences.person),
        meals = meals ?? MealProvider(person: preferences.person),
        photos = photos ?? PhotoProvider(person: preferences.person);

  List<SingleChildWidget> get providers => [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider.value(value: schedules),
        ChangeNotifierProvider.value(value: states),
        ChangeNotifierProvider.value(value: intakes),
        ChangeNotifierProvider.value(value: supplies),
        ChangeNotifierProvider.value(value: bloodTests),
        ChangeNotifierProvider.value(value: symptoms),
        ChangeNotifierProvider.value(value: measurements),
        ChangeNotifierProvider.value(value: meals),
        ChangeNotifierProvider.value(value: photos),
        ChangeNotifierProvider(create: (_) => IntakeTimeProvider(schedules)),
        ChangeNotifierProvider(
            create: (_) => TodayProvider(
                  dayStart: preferences,
                  inOwnDay: preferences.inOwnDay,
                )),
      ];

  late final Listenable changes =
      Listenable.merge([schedules, states, intakes, supplies]);

  bool get isLoading =>
      schedules.isLoading ||
      states.isLoading ||
      intakes.isLoading ||
      supplies.isLoading;

  Future<void> whenLoaded() async {
    if (!isLoading) return;
    final loaded = Completer<void>();
    void check() {
      if (!isLoading && !loaded.isCompleted) loaded.complete();
    }

    changes.addListener(check);
    await loaded.future;
    changes.removeListener(check);
  }

  MedicationIntakeManager get manager =>
      MedicationIntakeManager(intakes, supplies, preferences, states.regimenOf);

  List<DoseHistory> get histories => [
        for (final schedule in schedules.schedules)
          DoseHistory(
            states.regimenOf(schedule),
            intakes.getTakenIntakesDescForSchedule(schedule.id),
          ),
      ];

  Future<void> reload() => Future.wait([
        schedules.fetchSchedules(),
        states.fetchStates(),
        intakes.fetchIntakes(),
        supplies.fetchItems(),
        bloodTests.fetchBloodTests(),
        symptoms.fetchSymptoms(),
        measurements.fetchMeasurements(),
        meals.fetchMeals(),
        photos.fetchPhotos(),
      ]);
}
