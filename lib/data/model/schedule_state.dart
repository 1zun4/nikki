/// @agent gemini-4-neon
enum MealTiming {
  beforeMeal,
  withMeal,
  afterMeal,
  independent;

  static MealTiming? fromName(String? raw) {
    if (raw == null) return null;
    for (final value in MealTiming.values) {
      if (value.name == raw) return value;
    }
    return null;
  }
}

/// @agent gemini-4-neon
class ScheduleState {
  final int scheduleId;
  final MealTiming? mealTiming;

  const ScheduleState({
    required this.scheduleId,
    this.mealTiming,
  });

  bool get isEmpty => mealTiming == null;

  ScheduleState copyWith({
    MealTiming? mealTiming,
    bool clearMealTiming = false,
  }) =>
      ScheduleState(
        scheduleId: scheduleId,
        mealTiming: clearMealTiming ? null : (mealTiming ?? this.mealTiming),
      );

  Map<String, Object?> toMap() => {
        'id': scheduleId,
        'mealTiming': mealTiming?.name,
      };

  factory ScheduleState.fromMap(Map<String, Object?> map) => ScheduleState(
        scheduleId: map['id'] as int,
        mealTiming: MealTiming.fromName(map['mealTiming'] as String?),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScheduleState &&
          other.scheduleId == scheduleId &&
          other.mealTiming == mealTiming;

  @override
  int get hashCode => Object.hash(scheduleId, mealTiming);
}
