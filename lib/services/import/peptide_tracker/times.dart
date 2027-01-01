import 'package:flutter/material.dart' show TimeOfDay;
import 'package:mona/data/model/date.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:timezone/timezone.dart' as tz;

const _day = Duration(days: 1);
const _months = [
  'jan',
  'feb',
  'mar',
  'apr',
  'may',
  'jun',
  'jul',
  'aug',
  'sep',
  'oct',
  'nov',
  'dec',
];

final _dateTime = RegExp(r'^([A-Za-z]{3,9})\.? (\d{1,2}), (\d{4})'
    r'(?:,? (?:at )?(\d{1,2}):(\d{2})(?::\d{2})? ?([AaPp][Mm])?(?: (\S.*))?)?$');
final _time = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})? ?([AaPp][Mm])?$');
final _offset = RegExp(r'^(?:GMT|UTC)(?:([+\-−])(\d{1,2})(?::?(\d{2}))?)?$');

/// @agent claude-opus-5-6
typedef ExportMoment = ({DateTime utc, Date day, TimeOfDay time});

/// @agent claude-opus-5-6
class ExportTimes {
  final tz.Location location;
  final int dayStart;
  final Set<String> otherZones = {};

  factory ExportTimes(String? zone, {required int dayStart}) {
    try {
      return ExportTimes._(tz.getLocation(zone ?? ''), dayStart);
    } on tz.LocationNotFoundException {
      throw FormatException(t.importUnknownZone(zone: zone ?? t.none));
    }
  }

  ExportTimes._(this.location, this.dayStart);

  ExportMoment? moment(String? raw) {
    final match = _dateTime.firstMatch(_spaced(raw));
    if (match == null || match[4] == null) return null;
    final date = _dateIn(match);
    final time = _timeIn(match[4]!, match[5]!, match[6]);
    if (date == null || time == null) return null;
    final wall =
        DateTime.utc(date.year, date.month, date.day, time.hour, time.minute);
    return at(_instant(wall, match[7]));
  }

  ExportMoment at(DateTime utc) {
    final local = tz.TZDateTime.from(utc, location);
    final time = TimeOfDay(hour: local.hour, minute: local.minute);
    final date = Date(year: local.year, month: local.month, day: local.day);
    return (
      utc: utc,
      day: isEarly(time) ? date.subtract(_day) : date,
      time: time,
    );
  }

  Date calendarDayOf(ExportMoment moment) =>
      isEarly(moment.time) ? moment.day.add(_day) : moment.day;

  bool isEarly(TimeOfDay time) => time.hour * 60 + time.minute < dayStart;

  Date? date(String? raw) => switch (_dateTime.firstMatch(_spaced(raw))) {
        final match? => _dateIn(match),
        null => null,
      };

  TimeOfDay? time(String? raw) => switch (_time.firstMatch(_spaced(raw))) {
        final match? => _timeIn(match[1]!, match[2]!, match[3]),
        null => null,
      };

  DateTime startOf(Date day) => _instant(
        DateTime.utc(day.year, day.month, day.day)
            .add(Duration(minutes: dayStart)),
        null,
      );

  DateTime noonOf(Date day) =>
      _instant(DateTime.utc(day.year, day.month, day.day, 12), null);

  DateTime _instant(DateTime wall, String? zone) {
    if (zone != null) {
      if (_offset.firstMatch(zone) case final match?) {
        final minutes =
            int.parse(match[2] ?? '0') * 60 + int.parse(match[3] ?? '0');
        final offset = Duration(
            minutes: match[1] == null || match[1] == '+' ? minutes : -minutes);
        return wall.subtract(offset);
      }
    }
    final zones = {
      for (final day in [-_day, _day])
        location.timeZone(wall.add(day).millisecondsSinceEpoch),
    };
    final possible = [
      for (final it in zones)
        if (wall.subtract(it.offset) case final instant
            when location.timeZone(instant.millisecondsSinceEpoch).offset ==
                it.offset)
          (instant, it.abbreviation),
    ];
    for (final (instant, abbreviation) in possible) {
      if (abbreviation == zone) return instant;
    }
    if (zone != null) otherZones.add(zone);
    return possible.isEmpty
        ? wall.subtract(zones.first.offset)
        : possible.first.$1;
  }

  Date? _dateIn(RegExpMatch match) {
    final month = _months.indexOf(match[1]!.substring(0, 3).toLowerCase()) + 1;
    final day = int.parse(match[2]!);
    final year = int.parse(match[3]!);
    if (month == 0 || year < 1900 || year > 2200) return null;
    final date = Date(year: year, month: month, day: day);
    return date.month == month && date.day == day ? date : null;
  }

  TimeOfDay? _timeIn(String rawHour, String rawMinute, String? half) {
    final hour = int.parse(rawHour);
    final minute = int.parse(rawMinute);
    if (minute > 59) return null;
    if (half == null) {
      return hour > 23 ? null : TimeOfDay(hour: hour, minute: minute);
    }
    if (hour < 1 || hour > 12) return null;
    final isAfternoon = half.toLowerCase() == 'pm';
    return TimeOfDay(hour: hour % 12 + (isAfternoon ? 12 : 0), minute: minute);
  }
}

/// @agent claude-opus-5-6
String _spaced(String? raw) =>
    (raw ?? '').trim().replaceAll(RegExp(r'[\s\u00A0\u202F\u2009]+'), ' ');
