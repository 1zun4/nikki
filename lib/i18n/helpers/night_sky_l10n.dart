import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/model/night_sky.dart';
import 'package:mona/data/model/season.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension StarL10n on Star {
  String get localizedRun => t.runOfDays(count: run);
}

/// @agent claude-opus-5-6
extension SeasonL10n on BuildContext {
  String seasonName(Season season) {
    final Season(:firstDay, :lastDay) = season;
    final first = firstDay.year == lastDay.year
        ? DateFormat.MMM(intlLanguageTag)
        : DateFormat.yMMM(intlLanguageTag);
    return '${firstDay.format(first)} – '
        '${lastDay.format(DateFormat.yMMM(intlLanguageTag))}';
  }
}
