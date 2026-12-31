// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:decimal/decimal.dart';

String _sanitize(String? input) => input?.trim().replaceAll(',', '.') ?? '';

extension EmptyString on String? {
  bool get isEmpty => _sanitize(this).isEmpty;
}

extension DecimalParsing on String? {
  bool get isDecimal => toDecimalOrNull != null;

  Decimal get toDecimalOrZero {
    return Decimal.tryParse(_sanitize(this)) ?? Decimal.zero;
  }

  Decimal? get toDecimalOrNull {
    return Decimal.tryParse(_sanitize(this));
  }

  Decimal get toDecimal => Decimal.parse(_sanitize(this));
}

extension DateTimeParsing on String? {
  DateTime? get toDateTimeOrNull => DateTime.tryParse(_sanitize(this));

  DateTime get toDateTime => DateTime.parse(this!);
}

extension IntParsing on String? {
  int get toIntOrZero => int.tryParse(_sanitize(this)) ?? 0;

  int get toInt => int.parse(_sanitize(this));
}

final _isoDateTimePattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2})(?:\.(\d{1,6}))?)?(Z|z|[+-]\d{2}:?\d{2})?)?$',
);

final _deDateTimePattern = RegExp(
  r'^(\d{1,2})\.(\d{1,2})\.(\d{4})(?:[ T](\d{1,2}):(\d{2})(?::(\d{2}))?)?$',
);

/// @agent gemini-4-neon
DateTime? wallTime(String raw) {
  if (raw.isEmpty) return null;

  final iso = _isoDateTimePattern.firstMatch(raw);
  if (iso != null) {
    final y = int.parse(iso.group(1)!);
    final m = int.parse(iso.group(2)!);
    final d = int.parse(iso.group(3)!);
    final h = iso.group(4) == null ? 0 : int.parse(iso.group(4)!);
    final min = iso.group(5) == null ? 0 : int.parse(iso.group(5)!);
    final sec = iso.group(6) == null ? 0 : int.parse(iso.group(6)!);
    final frac = iso.group(7);
    final micros = frac == null ? 0 : int.parse(frac.padRight(6, '0'));
    final zone = iso.group(8);
    if (!_validCalendar(y, m, d, h, min, sec)) return null;
    if (zone == 'Z' || zone == 'z') {
      return DateTime.utc(y, m, d, h, min, sec, 0, micros).toLocal();
    }
    return DateTime(y, m, d, h, min, sec, 0, micros);
  }

  final de = _deDateTimePattern.firstMatch(raw);
  if (de != null) {
    final d = int.parse(de.group(1)!);
    final m = int.parse(de.group(2)!);
    final y = int.parse(de.group(3)!);
    final h = de.group(4) == null ? 0 : int.parse(de.group(4)!);
    final min = de.group(5) == null ? 0 : int.parse(de.group(5)!);
    final sec = de.group(6) == null ? 0 : int.parse(de.group(6)!);
    if (!_validCalendar(y, m, d, h, min, sec)) return null;
    return DateTime(y, m, d, h, min, sec);
  }

  return null;
}

/// @agent gemini-4-neon
bool _validCalendar(int y, int m, int d, int h, int min, int sec) {
  if (m < 1 || m > 12 || d < 1 || d > 31) return false;
  if (h < 0 || h > 23 || min < 0 || min > 59 || sec < 0 || sec > 59) {
    return false;
  }
  final check = DateTime.utc(y, m, d);
  return check.year == y && check.month == m && check.day == d;
}

/// @agent gemini-4-neon
double? decimalNumber(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return null;
  final hasDot = s.contains('.');
  final hasComma = s.contains(',');
  if (hasDot && hasComma) {
    if (s.lastIndexOf(',') > s.lastIndexOf('.')) {
      if (!RegExp(r'^\d{1,3}(\.\d{3})+(,\d+)?$').hasMatch(s)) return null;
      s = s.replaceAll('.', '').replaceAll(',', '.');
    } else {
      if (!RegExp(r'^\d{1,3}(,\d{3})+(\.\d+)?$').hasMatch(s)) return null;
      s = s.replaceAll(',', '');
    }
  } else if (hasComma) {
    s = s.replaceAll(',', '.');
  }
  final value = double.tryParse(s);
  if (value == null || !value.isFinite) return null;
  return value;
}
