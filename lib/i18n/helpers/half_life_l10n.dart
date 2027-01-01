import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/half_life.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/i18n/helpers/compound_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

const _noBreak = '\u00A0';

NumberFormat _format({bool isPercent = false}) {
  final locale = Intl.verifiedLocale(
    LocaleSettings.currentLocale.languageTag,
    NumberFormat.localeExists,
    onFailure: (_) => 'en',
  );
  return isPercent
      ? NumberFormat.percentPattern(locale)
      : NumberFormat.decimalPattern(locale);
}

/// @agent claude-opus-5-6
String get decimalSeparator => _format().symbols.DECIMAL_SEP;

/// @agent claude-opus-5-6
String localizedNumber(num value, {int digits = 3}) {
  final magnitude =
      value == 0 ? 0 : (math.log(value.abs()) / math.ln10).floor();
  return (_format()
        ..maximumFractionDigits = (digits - 1 - magnitude).clamp(0, 12))
      .format(value);
}

/// @agent claude-opus-5-6
String localizedPercent(double share, {int? digits}) =>
    (_format(isPercent: true)
          ..maximumFractionDigits = digits ?? (share < 0.1 ? 1 : 0))
        .format(share);

/// @agent claude-opus-5-6
String _between(
  double low,
  double high, {
  required double smallest,
  required String Function(double value) format,
}) {
  if (high <= 0) return format(0);
  if (high < smallest) return t.lessThan(value: format(smallest));
  final from = low < smallest ? format(0) : format(low);
  final to = format(high);
  return from == to ? to : t.numberRange(from: from, to: to);
}

/// @agent claude-opus-5-6
String localizedShare(double low, double high) =>
    _between(low, high, smallest: 0.001, format: localizedPercent);

/// @agent claude-opus-5-6
extension TimeUnitL10n on TimeUnit {
  String nameFor(num count) {
    final plural = count == 1 ? 1 : 2;
    return switch (this) {
      TimeUnit.hours => t.hoursName(count: plural),
      TimeUnit.days => t.daysName(count: plural),
      TimeUnit.weeks => t.weeksName(count: plural),
    };
  }
}

/// @agent claude-opus-5-6
String localizedHours(double hours) {
  final unit =
      hours >= 2 * TimeUnit.days.inHours ? TimeUnit.days : TimeUnit.hours;
  final value = hours / unit.inHours;
  return '${localizedNumber(value)}$_noBreak${unit.nameFor(value)}';
}

/// @agent claude-opus-5-6
extension TimespanL10n on Timespan {
  String get localizedText {
    if (unit == TimeUnit.hours && !isRange) return localizedHours(longestHours);
    final value = isRange
        ? t.numberRange(from: localizedNumber(from), to: localizedNumber(to))
        : localizedNumber(to);
    return '$value$_noBreak${unit.nameFor(to)}';
  }
}

/// @agent claude-opus-5-6
extension AmountLeftL10n on Molecule {
  double get shownPerStored =>
      toDisplayAmount(Decimal.one, DosingBasis.mass).toDouble();

  String get localizedUnitOfLeft => localizedDisplayUnit(DosingBasis.mass);

  String localizedLeft(double low, double high) => _withUnit(_between(
        low * shownPerStored,
        high * shownPerStored,
        smallest: 0.001,
        format: localizedNumber,
      ));

  String localizedDose(double amount) =>
      _withUnit(localizedNumber(amount * shownPerStored, digits: 5));

  String _withUnit(String amount) {
    final unit = localizedDisplayUnit(
      DosingBasis.mass,
      count: amount == localizedNumber(1) ? Decimal.one : null,
    );
    return '$amount$_noBreak$unit';
  }
}
