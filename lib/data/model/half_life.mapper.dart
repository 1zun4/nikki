// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'half_life.dart';

class TimeUnitMapper extends EnumMapper<TimeUnit> {
  TimeUnitMapper._();

  static TimeUnitMapper? _instance;
  static TimeUnitMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = TimeUnitMapper._());
    }
    return _instance!;
  }

  static TimeUnit fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  TimeUnit decode(dynamic value) {
    switch (value) {
      case r'hours':
        return TimeUnit.hours;
      case r'days':
        return TimeUnit.days;
      case r'weeks':
        return TimeUnit.weeks;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(TimeUnit self) {
    switch (self) {
      case TimeUnit.hours:
        return r'hours';
      case TimeUnit.days:
        return r'days';
      case TimeUnit.weeks:
        return r'weeks';
    }
  }
}

extension TimeUnitMapperExtension on TimeUnit {
  String toValue() {
    TimeUnitMapper.ensureInitialized();
    return MapperContainer.globals.toValue<TimeUnit>(this) as String;
  }
}

class HalfLifeMapper extends ClassMapperBase<HalfLife> {
  HalfLifeMapper._();

  static HalfLifeMapper? _instance;
  static HalfLifeMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = HalfLifeMapper._());
      TimeUnitMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'HalfLife';

  static num _$from(HalfLife v) => v.from;
  static const Field<HalfLife, num> _f$from = Field('from', _$from);
  static num _$to(HalfLife v) => v.to;
  static const Field<HalfLife, num> _f$to = Field('to', _$to, opt: true);
  static TimeUnit _$unit(HalfLife v) => v.unit;
  static const Field<HalfLife, TimeUnit> _f$unit = Field(
    'unit',
    _$unit,
    opt: true,
    def: TimeUnit.hours,
  );

  @override
  final MappableFields<HalfLife> fields = const {
    #from: _f$from,
    #to: _f$to,
    #unit: _f$unit,
  };

  static HalfLife _instantiate(DecodingData data) {
    return HalfLife(
      from: data.dec(_f$from),
      to: data.dec(_f$to),
      unit: data.dec(_f$unit),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static HalfLife fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<HalfLife>(map);
  }

  static HalfLife fromJson(String json) {
    return ensureInitialized().decodeJson<HalfLife>(json);
  }
}

mixin HalfLifeMappable {}
