import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension ScheduleColorL10n on ScheduleColor {
  String get localizedName => switch (this) {
        ScheduleColor.red => t.colorRed,
        ScheduleColor.orange => t.colorOrange,
        ScheduleColor.yellow => t.colorYellow,
        ScheduleColor.green => t.colorGreen,
        ScheduleColor.teal => t.colorTeal,
        ScheduleColor.blue => t.colorBlue,
        ScheduleColor.purple => t.colorPurple,
        ScheduleColor.pink => t.colorPink,
      };
}
