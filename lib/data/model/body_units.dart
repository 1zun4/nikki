const double kgPerLb = 0.45359237;
const double cmPerInch = 2.54;

/// @agent gemini-4-neon
enum WeightUnit {
  kg('kg'),
  lb('lb');

  final String symbol;

  const WeightUnit(this.symbol);

  double toKg(double value) => switch (this) {
        WeightUnit.kg => value,
        WeightUnit.lb => value * kgPerLb,
      };

  double fromKg(double kg) => switch (this) {
        WeightUnit.kg => kg,
        WeightUnit.lb => kg / kgPerLb,
      };

  static WeightUnit? parse(String raw) => switch (raw.trim().toLowerCase()) {
        'kg' => WeightUnit.kg,
        'lb' || 'lbs' => WeightUnit.lb,
        _ => null,
      };
}

/// @agent gemini-4-neon
enum LengthUnit {
  cm('cm'),
  inch('in');

  final String symbol;

  const LengthUnit(this.symbol);

  double toCm(double value) => switch (this) {
        LengthUnit.cm => value,
        LengthUnit.inch => value * cmPerInch,
      };

  double fromCm(double cm) => switch (this) {
        LengthUnit.cm => cm,
        LengthUnit.inch => cm / cmPerInch,
      };

  static LengthUnit? parse(String raw) => switch (raw.trim().toLowerCase()) {
        'cm' => LengthUnit.cm,
        'in' || 'inch' || 'inches' => LengthUnit.inch,
        _ => null,
      };
}

/// @agent gemini-4-neon
enum NavyFormulaChoice {
  both,
  women,
  men,
}
