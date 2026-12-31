import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent gemini-4-neon
extension MealTimingL10n on MealTiming {
  String get localizedName => switch (this) {
        MealTiming.beforeMeal => t.mealBefore,
        MealTiming.withMeal => t.mealWith,
        MealTiming.afterMeal => t.mealAfter,
        MealTiming.independent => t.mealIndependent,
      };
}
