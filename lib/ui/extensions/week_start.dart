import 'package:flutter/material.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
extension WeekStart on BuildContext {
  Date startOfWeek(Date date) {
    final sundayFirst = MaterialLocalizations.of(this).firstDayOfWeekIndex;
    final first = read<PreferencesService>().weekStart ??
        (sundayFirst == 0 ? DateTime.sunday : sundayFirst);
    return date.subtract(Duration(days: (date.weekday - first) % 7));
  }
}
