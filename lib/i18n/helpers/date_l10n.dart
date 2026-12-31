import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
String localizedDaysAgo(int count) => switch (count) {
      0 => t.today,
      1 => t.yesterday,
      _ => t.daysAgoCount(count: count),
    };
