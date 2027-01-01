import 'package:flutter/foundation.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/schedule_color.dart';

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
/// @agent claude-opus-5-6
class ScheduleState {
  final int scheduleId;
  final MealTiming? mealTiming;
  final Date? endDate;
  final bool reminderOnly;
  final String? draw;
  final int? siteGroup;
  final String? note;
  final InjectionType? injectionType;
  final ScheduleColor? color;

  const ScheduleState({
    required this.scheduleId,
    this.mealTiming,
    this.endDate,
    this.reminderOnly = false,
    this.draw,
    this.siteGroup,
    this.note,
    this.injectionType,
    this.color,
  });

  bool get isEmpty =>
      mealTiming == null &&
      endDate == null &&
      !reminderOnly &&
      draw == null &&
      siteGroup == null &&
      note == null &&
      injectionType == null &&
      color == null;

  ScheduleState copyWith({
    ValueGetter<MealTiming?>? mealTiming,
    ValueGetter<Date?>? endDate,
    bool? reminderOnly,
    ValueGetter<String?>? draw,
    ValueGetter<int?>? siteGroup,
    ValueGetter<String?>? note,
    ValueGetter<InjectionType?>? injectionType,
    ValueGetter<ScheduleColor?>? color,
  }) =>
      ScheduleState(
        scheduleId: scheduleId,
        mealTiming: mealTiming == null ? this.mealTiming : mealTiming(),
        endDate: endDate == null ? this.endDate : endDate(),
        reminderOnly: reminderOnly ?? this.reminderOnly,
        draw: draw == null ? this.draw : draw(),
        siteGroup: siteGroup == null ? this.siteGroup : siteGroup(),
        note: note == null ? this.note : note(),
        injectionType:
            injectionType == null ? this.injectionType : injectionType(),
        color: color == null ? this.color : color(),
      );

  Map<String, Object?> toMap() => {
        'id': scheduleId,
        'mealTiming': mealTiming?.name,
        'endDate': endDate?.toString(),
        'reminderOnly': reminderOnly ? 1 : 0,
        'draw': draw,
        'siteGroup': siteGroup,
        'note': note,
        'injectionType': injectionType?.name,
        'color': color?.name,
      };

  factory ScheduleState.fromMap(Map<String, Object?> map) => ScheduleState(
        scheduleId: map['id'] as int,
        mealTiming: MealTiming.fromName(map['mealTiming'] as String?),
        endDate: (map['endDate'] as String?)?.toDate,
        reminderOnly: map['reminderOnly'] == 1,
        draw: map['draw'] as String?,
        siteGroup: map['siteGroup'] as int?,
        note: map['note'] as String?,
        injectionType: InjectionType.values.asNameMap()[map['injectionType']],
        color: ScheduleColor.values.asNameMap()[map['color']],
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScheduleState &&
          other.scheduleId == scheduleId &&
          other.mealTiming == mealTiming &&
          other.endDate == endDate &&
          other.reminderOnly == reminderOnly &&
          other.draw == draw &&
          other.siteGroup == siteGroup &&
          other.note == note &&
          other.injectionType == injectionType &&
          other.color == color;

  @override
  int get hashCode => Object.hash(scheduleId, mealTiming, endDate, reminderOnly,
      draw, siteGroup, note, injectionType, color);
}
