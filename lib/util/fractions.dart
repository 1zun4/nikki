import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
extension FractionParsing on String {
  Rational get toFraction => switch (split('/')) {
        [final numerator, final denominator] =>
          Rational(BigInt.parse(numerator), BigInt.parse(denominator)),
        _ => Rational.parse(this),
      };
}

/// @agent claude-opus-5-6
extension StoredFraction on Rational {
  Decimal get stored => toDecimal(
        scaleOnInfinitePrecision:
            18 + max(0, '$denominator'.length - '$numerator'.length),
      );
}
