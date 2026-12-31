import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/data/model/medication_intake.dart';

/// @agent claude-opus-5-6
typedef DiaryDay = ({
  Date date,
  BodyDay? body,
  FoodDay? food,
  List<MedicationIntake> doses,
});

({
  BodyReport body,
  FoodReport food,
  List<MedicationIntake> takenDesc,
  List<DiaryDay> days,
})? _cache;

/// @agent claude-opus-5-6
List<DiaryDay> cachedDiaryDays(
    BodyReport body, FoodReport food, List<MedicationIntake> takenDesc) {
  final cached = _cache;
  if (cached != null &&
      identical(cached.body, body) &&
      identical(cached.food, food) &&
      identical(cached.takenDesc, takenDesc)) {
    return cached.days;
  }
  final days = diaryDays(body, food, takenDesc);
  _cache = (body: body, food: food, takenDesc: takenDesc, days: days);
  return days;
}

/// @agent claude-opus-5-6
List<DiaryDay> diaryDays(
    BodyReport body, FoodReport food, List<MedicationIntake> takenDesc) {
  final bodyByDate = {for (final day in body.days) day.date: day};
  final doses = <Date, List<MedicationIntake>>{};
  for (final intake in takenDesc.reversed) {
    if (intake.takenLocalDate case final date?) {
      (doses[date] ??= []).add(intake);
    }
  }
  final dates = {...bodyByDate.keys, ...food.byDate.keys, ...doses.keys};
  return [
    for (final date in dates)
      (
        date: date,
        body: bodyByDate[date],
        food: food.byDate[date],
        doses: doses[date] ?? const [],
      ),
  ]..sort((a, b) => b.date.value.compareTo(a.date.value));
}
