import 'package:flutter/widgets.dart';
import 'package:mona/controllers/body_calculator.dart';
import 'package:mona/controllers/diary_days.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/controllers/forecast_calculator.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/forecast.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
extension Reports on BuildContext {
  BodyReport watchBodyReport() {
    final measurements = select((MeasurementProvider p) => p.measurements);
    final (heightCm, goalWeightKg, goalStartKg, weightUnit) = select(
      (PreferencesService p) =>
          (p.heightCm, p.goalWeightKg, p.goalStartKg, p.weightUnit),
    );
    return cachedBodyReport(
      measurements,
      heightCm: heightCm,
      goalWeightKg: goalWeightKg,
      goalStartKg: goalStartKg,
      weightUnit: weightUnit,
    );
  }

  FoodReport watchFoodReport() {
    select((TodayProvider p) => p.today);
    return cachedFoodReport(
      select((MeasurementProvider p) => p.dayTotals),
      select((MealProvider p) => p.meals),
      watchBodyReport(),
    );
  }

  Forecast watchForecast() {
    final (heightCm, plan, hrtStart) = select(
        (PreferencesService p) => (p.heightCm, p.forecastPlan, p.hrtStartDate));
    final firstTaken =
        select((MedicationIntakeProvider p) => p.firstHrtTakenLocalDate);
    return buildForecast(
      watchBodyReport(),
      watchFoodReport(),
      heightCm: heightCm,
      plan: plan,
      hormonesSince: hrtStart ?? firstTaken,
    );
  }

  List<DiaryDay> watchDiaryDays() => cachedDiaryDays(
        watchBodyReport(),
        watchFoodReport(),
        select((MedicationIntakeProvider p) => p.takenIntakesSortedDesc),
      );
}
