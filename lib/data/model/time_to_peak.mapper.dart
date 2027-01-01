// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'time_to_peak.dart';

class TimeToPeakMapper extends ClassMapperBase<TimeToPeak> {
  TimeToPeakMapper._();

  static TimeToPeakMapper? _instance;
  static TimeToPeakMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = TimeToPeakMapper._());
      TimeUnitMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'TimeToPeak';

  static num _$from(TimeToPeak v) => v.from;
  static const Field<TimeToPeak, num> _f$from = Field('from', _$from);
  static num _$to(TimeToPeak v) => v.to;
  static const Field<TimeToPeak, num> _f$to = Field('to', _$to, opt: true);
  static TimeUnit _$unit(TimeToPeak v) => v.unit;
  static const Field<TimeToPeak, TimeUnit> _f$unit = Field(
    'unit',
    _$unit,
    opt: true,
    def: TimeUnit.hours,
  );

  @override
  final MappableFields<TimeToPeak> fields = const {
    #from: _f$from,
    #to: _f$to,
    #unit: _f$unit,
  };

  static TimeToPeak _instantiate(DecodingData data) {
    return TimeToPeak(
      from: data.dec(_f$from),
      to: data.dec(_f$to),
      unit: data.dec(_f$unit),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static TimeToPeak fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<TimeToPeak>(map);
  }

  static TimeToPeak fromJson(String json) {
    return ensureInitialized().decodeJson<TimeToPeak>(json);
  }
}

mixin TimeToPeakMappable {}
