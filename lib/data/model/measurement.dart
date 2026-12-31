import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/util/ids.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
enum MeasurementKind {
  weight('weight'),
  fatPct('fat_pct'),
  muscle('muscle'),
  waterPct('water_pct'),
  visceralFat('visceral_fat'),
  bone('bone'),
  bust('bust'),
  underBust('under_bust'),
  waistNavel('waist_navel'),
  waistNarrowest('waist_narrowest'),
  waistWho('waist_who'),
  hip('hip'),
  thigh('thigh'),
  arm('arm'),
  neck('neck'),
  energy('energy'),
  energyGoal('energy_goal'),
  carbs('carbs'),
  protein('protein'),
  fat('fat'),
  water('water'),
  steps('steps'),
  activeEnergy('active_energy'),
  sleep('sleep'),
  heartRate('heart_rate'),
  restingHeartRate('resting_heart_rate'),
  hrv('hrv'),
  systolic('systolic'),
  diastolic('diastolic');

  final String dbName;

  const MeasurementKind(this.dbName);

  bool get isTape => switch (this) {
        MeasurementKind.bust ||
        MeasurementKind.underBust ||
        MeasurementKind.waistNavel ||
        MeasurementKind.waistNarrowest ||
        MeasurementKind.waistWho ||
        MeasurementKind.hip ||
        MeasurementKind.thigh ||
        MeasurementKind.arm ||
        MeasurementKind.neck =>
          true,
        _ => false,
      };

  bool get isBody => index <= neck.index;

  bool get isVital => index >= sleep.index;

  String get dayTotalUnit => switch (this) {
        energy || energyGoal || activeEnergy => 'kcal',
        carbs || protein || fat => 'g',
        water => 'ml',
        sleep => 'min',
        heartRate || restingHeartRate => 'bpm',
        hrv => 'ms',
        systolic || diastolic => 'mmHg',
        _ => '',
      };

  double get highest => switch (this) {
        sleep => 1440,
        heartRate || restingHeartRate || systolic || diastolic => 500,
        weight => 1000,
        hrv => 2000,
        energy || energyGoal || activeEnergy || water => 1e5,
        steps => 1e6,
        _ => 1e7,
      };

  bool get isMass =>
      this == MeasurementKind.weight || this == MeasurementKind.bone;

  bool get isPercentage =>
      this == MeasurementKind.fatPct || this == MeasurementKind.waterPct;

  static MeasurementKind? fromDbName(String raw) {
    for (final kind in values) {
      if (kind.dbName == raw) return kind;
    }
    return null;
  }

  static const tapeKinds = [
    MeasurementKind.bust,
    MeasurementKind.underBust,
    MeasurementKind.waistNavel,
    MeasurementKind.waistNarrowest,
    MeasurementKind.waistWho,
    MeasurementKind.hip,
    MeasurementKind.thigh,
    MeasurementKind.arm,
    MeasurementKind.neck,
  ];
}

/// @agent claude-opus-5-6
int rankOfSource(String source) => switch (source) {
      'manual' => 0,
      'scale' => 1,
      'yazio' => 3,
      'health_connect' => 4,
      _ => 2,
    };

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class Measurement {
  final int id;
  final DateTime time;
  final MeasurementKind kind;
  final double value;
  final String unit;
  final String source;
  final String? key;

  Measurement({
    int? id,
    required DateTime time,
    required this.kind,
    required this.value,
    required this.unit,
    this.source = 'manual',
    this.key,
  })  : id = id ?? randomId(),
        time = time.isUtc ? time.toLocal() : time;

  String? get linkedApp => switch (source) {
        'scale' => 'Mi Fit',
        'yazio' => 'YAZIO',
        'health_connect' => 'Health Connect',
        _ => null,
      };

  int get sourceRank => rankOfSource(source);

  Date get calendarDay =>
      Date(year: time.year, month: time.month, day: time.day);

  double get valueInKg {
    final parsed = WeightUnit.parse(unit);
    if (parsed != null) return parsed.toKg(value);
    return value;
  }

  double get valueInCm {
    final parsed = LengthUnit.parse(unit);
    if (parsed != null) return parsed.toCm(value);
    return value;
  }

  double weightIn(WeightUnit target) => target.fromKg(valueInKg);

  double lengthIn(LengthUnit target) => target.fromCm(valueInCm);

  Measurement copyWith({
    int? id,
    DateTime? time,
    MeasurementKind? kind,
    double? value,
    String? unit,
    String? source,
    String? key,
  }) =>
      Measurement(
        id: id ?? this.id,
        time: time ?? this.time,
        kind: kind ?? this.kind,
        value: value ?? this.value,
        unit: unit ?? this.unit,
        source: source ?? this.source,
        key: key ?? this.key,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'time': time.toIso8601String(),
        'kind': kind.dbName,
        'value': value,
        'unit': unit,
        'source': source,
        'key': key,
      };

  static final _kindName = RegExp(r'^[a-z][a-z0-9_]*$');

  static Measurement? known(Map<String, Object?> map) =>
      MeasurementKind.fromDbName(map['kind'] as String) == null
          ? null
          : Measurement.fromMap(map);

  static Map<String, Object?> checked(Map<String, Object?> map) {
    final kind = map['kind'] as String;
    if (MeasurementKind.fromDbName(kind) != null || !_kindName.hasMatch(kind)) {
      return Measurement.fromMap(map).toMap();
    }
    Measurement.fromMap({...map, 'kind': MeasurementKind.weight.dbName});
    return map;
  }

  factory Measurement.fromMap(Map<String, Object?> map) {
    final kindRaw = map['kind'] as String;
    final kind = MeasurementKind.fromDbName(kindRaw);
    if (kind == null) {
      throw FormatException('unknown measurement kind: $kindRaw');
    }
    final parsedTime = DateTime.parse(map['time'] as String);
    return Measurement(
      id: map['id'] as int,
      time: parsedTime.isUtc ? parsedTime.toLocal() : parsedTime,
      kind: kind,
      value: (map['value'] as num).toDouble(),
      unit: map['unit'] as String,
      source: map['source'] as String,
      key: map['key'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Measurement &&
          id == other.id &&
          time == other.time &&
          kind == other.kind &&
          value == other.value &&
          unit == other.unit &&
          source == other.source &&
          key == other.key;

  @override
  int get hashCode => Object.hash(id, time, kind, value, unit, source, key);
}
