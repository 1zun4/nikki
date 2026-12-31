// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'scheduling_strategy.dart';

class SchedulingStrategyMapper extends ClassMapperBase<SchedulingStrategy> {
  SchedulingStrategyMapper._();

  static SchedulingStrategyMapper? _instance;
  static SchedulingStrategyMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = SchedulingStrategyMapper._());
      IntervalDaysScheduleMapper.ensureInitialized();
      DynamicIntervalScheduleMapper.ensureInitialized();
      DailyScheduleMapper.ensureInitialized();
      WeeklyScheduleMapper.ensureInitialized();
      MonthlyScheduleMapper.ensureInitialized();
      AsNeededScheduleMapper.ensureInitialized();
      DatedScheduleMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'SchedulingStrategy';

  @override
  final MappableFields<SchedulingStrategy> fields = const {};

  static SchedulingStrategy _instantiate(DecodingData data) {
    throw MapperException.missingSubclass(
      'SchedulingStrategy',
      'type',
      '${data.value['type']}',
    );
  }

  @override
  final Function instantiate = _instantiate;

  static SchedulingStrategy fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<SchedulingStrategy>(map);
  }

  static SchedulingStrategy fromJson(String json) {
    return ensureInitialized().decodeJson<SchedulingStrategy>(json);
  }
}

mixin SchedulingStrategyMappable {
  String toJson();
  Map<String, dynamic> toMap();
  SchedulingStrategyCopyWith<SchedulingStrategy, SchedulingStrategy,
      SchedulingStrategy> get copyWith;
}

abstract class SchedulingStrategyCopyWith<$R, $In extends SchedulingStrategy,
    $Out> implements ClassCopyWith<$R, $In, $Out> {
  $R call();
  SchedulingStrategyCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class IntervalDaysScheduleMapper
    extends SubClassMapperBase<IntervalDaysSchedule> {
  IntervalDaysScheduleMapper._();

  static IntervalDaysScheduleMapper? _instance;
  static IntervalDaysScheduleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = IntervalDaysScheduleMapper._());
      SchedulingStrategyMapper.ensureInitialized().addSubMapper(_instance!);
      MapperContainer.globals.useAll([TimeOfDayMapper()]);
    }
    return _instance!;
  }

  @override
  final String id = 'IntervalDaysSchedule';

  static int _$intervalDays(IntervalDaysSchedule v) => v.intervalDays;
  static const Field<IntervalDaysSchedule, int> _f$intervalDays = Field(
    'intervalDays',
    _$intervalDays,
  );
  static List<TimeOfDay> _$notificationTimes(IntervalDaysSchedule v) =>
      v.notificationTimes;
  static const Field<IntervalDaysSchedule, List<TimeOfDay>>
      _f$notificationTimes = Field(
    'notificationTimes',
    _$notificationTimes,
    opt: true,
    def: const [],
  );

  @override
  final MappableFields<IntervalDaysSchedule> fields = const {
    #intervalDays: _f$intervalDays,
    #notificationTimes: _f$notificationTimes,
  };

  @override
  final String discriminatorKey = 'type';
  @override
  final dynamic discriminatorValue = 'intervalDays';
  @override
  late final ClassMapperBase superMapper =
      SchedulingStrategyMapper.ensureInitialized();

  static IntervalDaysSchedule _instantiate(DecodingData data) {
    return IntervalDaysSchedule(
      intervalDays: data.dec(_f$intervalDays),
      notificationTimes: data.dec(_f$notificationTimes),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static IntervalDaysSchedule fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<IntervalDaysSchedule>(map);
  }

  static IntervalDaysSchedule fromJson(String json) {
    return ensureInitialized().decodeJson<IntervalDaysSchedule>(json);
  }
}

mixin IntervalDaysScheduleMappable {
  String toJson() {
    return IntervalDaysScheduleMapper.ensureInitialized()
        .encodeJson<IntervalDaysSchedule>(this as IntervalDaysSchedule);
  }

  Map<String, dynamic> toMap() {
    return IntervalDaysScheduleMapper.ensureInitialized()
        .encodeMap<IntervalDaysSchedule>(this as IntervalDaysSchedule);
  }

  IntervalDaysScheduleCopyWith<IntervalDaysSchedule, IntervalDaysSchedule,
      IntervalDaysSchedule> get copyWith => _IntervalDaysScheduleCopyWithImpl<
          IntervalDaysSchedule, IntervalDaysSchedule>(
      this as IntervalDaysSchedule, $identity, $identity);
  @override
  String toString() {
    return IntervalDaysScheduleMapper.ensureInitialized().stringifyValue(
      this as IntervalDaysSchedule,
    );
  }

  @override
  bool operator ==(Object other) {
    return IntervalDaysScheduleMapper.ensureInitialized().equalsValue(
      this as IntervalDaysSchedule,
      other,
    );
  }

  @override
  int get hashCode {
    return IntervalDaysScheduleMapper.ensureInitialized().hashValue(
      this as IntervalDaysSchedule,
    );
  }
}

extension IntervalDaysScheduleValueCopy<$R, $Out>
    on ObjectCopyWith<$R, IntervalDaysSchedule, $Out> {
  IntervalDaysScheduleCopyWith<$R, IntervalDaysSchedule, $Out>
      get $asIntervalDaysSchedule => $base.as(
            (v, t, t2) => _IntervalDaysScheduleCopyWithImpl<$R, $Out>(v, t, t2),
          );
}

abstract class IntervalDaysScheduleCopyWith<
    $R,
    $In extends IntervalDaysSchedule,
    $Out> implements SchedulingStrategyCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, TimeOfDay, ObjectCopyWith<$R, TimeOfDay, TimeOfDay>>
      get notificationTimes;
  @override
  $R call({int? intervalDays, List<TimeOfDay>? notificationTimes});
  IntervalDaysScheduleCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _IntervalDaysScheduleCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, IntervalDaysSchedule, $Out>
    implements IntervalDaysScheduleCopyWith<$R, IntervalDaysSchedule, $Out> {
  _IntervalDaysScheduleCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<IntervalDaysSchedule> $mapper =
      IntervalDaysScheduleMapper.ensureInitialized();
  @override
  ListCopyWith<$R, TimeOfDay, ObjectCopyWith<$R, TimeOfDay, TimeOfDay>>
      get notificationTimes => ListCopyWith(
            $value.notificationTimes,
            (v, t) => ObjectCopyWith(v, $identity, t),
            (v) => call(notificationTimes: v),
          );
  @override
  $R call({int? intervalDays, List<TimeOfDay>? notificationTimes}) => $apply(
        FieldCopyWithData({
          if (intervalDays != null) #intervalDays: intervalDays,
          if (notificationTimes != null) #notificationTimes: notificationTimes,
        }),
      );
  @override
  IntervalDaysSchedule $make(CopyWithData data) => IntervalDaysSchedule(
        intervalDays: data.get(#intervalDays, or: $value.intervalDays),
        notificationTimes: data.get(
          #notificationTimes,
          or: $value.notificationTimes,
        ),
      );

  @override
  IntervalDaysScheduleCopyWith<$R2, IntervalDaysSchedule, $Out2>
      $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
          _IntervalDaysScheduleCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class DynamicIntervalScheduleMapper
    extends SubClassMapperBase<DynamicIntervalSchedule> {
  DynamicIntervalScheduleMapper._();

  static DynamicIntervalScheduleMapper? _instance;
  static DynamicIntervalScheduleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = DynamicIntervalScheduleMapper._(),
      );
      SchedulingStrategyMapper.ensureInitialized().addSubMapper(_instance!);
      MapperContainer.globals.useAll([TimeOfDayMapper()]);
    }
    return _instance!;
  }

  @override
  final String id = 'DynamicIntervalSchedule';

  static int _$intervalDays(DynamicIntervalSchedule v) => v.intervalDays;
  static const Field<DynamicIntervalSchedule, int> _f$intervalDays = Field(
    'intervalDays',
    _$intervalDays,
  );
  static List<TimeOfDay> _$notificationTimes(DynamicIntervalSchedule v) =>
      v.notificationTimes;
  static const Field<DynamicIntervalSchedule, List<TimeOfDay>>
      _f$notificationTimes = Field(
    'notificationTimes',
    _$notificationTimes,
    opt: true,
    def: const [],
  );

  @override
  final MappableFields<DynamicIntervalSchedule> fields = const {
    #intervalDays: _f$intervalDays,
    #notificationTimes: _f$notificationTimes,
  };

  @override
  final String discriminatorKey = 'type';
  @override
  final dynamic discriminatorValue = 'dynamicInterval';
  @override
  late final ClassMapperBase superMapper =
      SchedulingStrategyMapper.ensureInitialized();

  static DynamicIntervalSchedule _instantiate(DecodingData data) {
    return DynamicIntervalSchedule(
      intervalDays: data.dec(_f$intervalDays),
      notificationTimes: data.dec(_f$notificationTimes),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static DynamicIntervalSchedule fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<DynamicIntervalSchedule>(map);
  }

  static DynamicIntervalSchedule fromJson(String json) {
    return ensureInitialized().decodeJson<DynamicIntervalSchedule>(json);
  }
}

mixin DynamicIntervalScheduleMappable {
  String toJson() {
    return DynamicIntervalScheduleMapper.ensureInitialized()
        .encodeJson<DynamicIntervalSchedule>(this as DynamicIntervalSchedule);
  }

  Map<String, dynamic> toMap() {
    return DynamicIntervalScheduleMapper.ensureInitialized()
        .encodeMap<DynamicIntervalSchedule>(this as DynamicIntervalSchedule);
  }

  DynamicIntervalScheduleCopyWith<DynamicIntervalSchedule,
          DynamicIntervalSchedule, DynamicIntervalSchedule>
      get copyWith => _DynamicIntervalScheduleCopyWithImpl<
              DynamicIntervalSchedule, DynamicIntervalSchedule>(
          this as DynamicIntervalSchedule, $identity, $identity);
  @override
  String toString() {
    return DynamicIntervalScheduleMapper.ensureInitialized().stringifyValue(
      this as DynamicIntervalSchedule,
    );
  }

  @override
  bool operator ==(Object other) {
    return DynamicIntervalScheduleMapper.ensureInitialized().equalsValue(
      this as DynamicIntervalSchedule,
      other,
    );
  }

  @override
  int get hashCode {
    return DynamicIntervalScheduleMapper.ensureInitialized().hashValue(
      this as DynamicIntervalSchedule,
    );
  }
}

extension DynamicIntervalScheduleValueCopy<$R, $Out>
    on ObjectCopyWith<$R, DynamicIntervalSchedule, $Out> {
  DynamicIntervalScheduleCopyWith<$R, DynamicIntervalSchedule, $Out>
      get $asDynamicIntervalSchedule => $base.as(
            (v, t, t2) =>
                _DynamicIntervalScheduleCopyWithImpl<$R, $Out>(v, t, t2),
          );
}

abstract class DynamicIntervalScheduleCopyWith<
    $R,
    $In extends DynamicIntervalSchedule,
    $Out> implements SchedulingStrategyCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, TimeOfDay, ObjectCopyWith<$R, TimeOfDay, TimeOfDay>>
      get notificationTimes;
  @override
  $R call({int? intervalDays, List<TimeOfDay>? notificationTimes});
  DynamicIntervalScheduleCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _DynamicIntervalScheduleCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, DynamicIntervalSchedule, $Out>
    implements
        DynamicIntervalScheduleCopyWith<$R, DynamicIntervalSchedule, $Out> {
  _DynamicIntervalScheduleCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<DynamicIntervalSchedule> $mapper =
      DynamicIntervalScheduleMapper.ensureInitialized();
  @override
  ListCopyWith<$R, TimeOfDay, ObjectCopyWith<$R, TimeOfDay, TimeOfDay>>
      get notificationTimes => ListCopyWith(
            $value.notificationTimes,
            (v, t) => ObjectCopyWith(v, $identity, t),
            (v) => call(notificationTimes: v),
          );
  @override
  $R call({int? intervalDays, List<TimeOfDay>? notificationTimes}) => $apply(
        FieldCopyWithData({
          if (intervalDays != null) #intervalDays: intervalDays,
          if (notificationTimes != null) #notificationTimes: notificationTimes,
        }),
      );
  @override
  DynamicIntervalSchedule $make(CopyWithData data) => DynamicIntervalSchedule(
        intervalDays: data.get(#intervalDays, or: $value.intervalDays),
        notificationTimes: data.get(
          #notificationTimes,
          or: $value.notificationTimes,
        ),
      );

  @override
  DynamicIntervalScheduleCopyWith<$R2, DynamicIntervalSchedule, $Out2>
      $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
          _DynamicIntervalScheduleCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class DailyScheduleMapper extends SubClassMapperBase<DailySchedule> {
  DailyScheduleMapper._();

  static DailyScheduleMapper? _instance;
  static DailyScheduleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DailyScheduleMapper._());
      SchedulingStrategyMapper.ensureInitialized().addSubMapper(_instance!);
      MapperContainer.globals.useAll([TimeOfDayMapper()]);
    }
    return _instance!;
  }

  @override
  final String id = 'DailySchedule';

  static List<TimeOfDay> _$intakeTimes(DailySchedule v) => v.intakeTimes;
  static const Field<DailySchedule, List<TimeOfDay>> _f$intakeTimes = Field(
    'intakeTimes',
    _$intakeTimes,
  );
  static bool _$notify(DailySchedule v) => v.notify;
  static const Field<DailySchedule, bool> _f$notify = Field(
    'notify',
    _$notify,
    opt: true,
    def: true,
  );

  @override
  final MappableFields<DailySchedule> fields = const {
    #intakeTimes: _f$intakeTimes,
    #notify: _f$notify,
  };

  @override
  final String discriminatorKey = 'type';
  @override
  final dynamic discriminatorValue = 'daily';
  @override
  late final ClassMapperBase superMapper =
      SchedulingStrategyMapper.ensureInitialized();

  static DailySchedule _instantiate(DecodingData data) {
    return DailySchedule(
      intakeTimes: data.dec(_f$intakeTimes),
      notify: data.dec(_f$notify),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static DailySchedule fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<DailySchedule>(map);
  }

  static DailySchedule fromJson(String json) {
    return ensureInitialized().decodeJson<DailySchedule>(json);
  }
}

mixin DailyScheduleMappable {
  String toJson() {
    return DailyScheduleMapper.ensureInitialized().encodeJson<DailySchedule>(
      this as DailySchedule,
    );
  }

  Map<String, dynamic> toMap() {
    return DailyScheduleMapper.ensureInitialized().encodeMap<DailySchedule>(
      this as DailySchedule,
    );
  }

  DailyScheduleCopyWith<DailySchedule, DailySchedule, DailySchedule>
      get copyWith => _DailyScheduleCopyWithImpl<DailySchedule, DailySchedule>(
            this as DailySchedule,
            $identity,
            $identity,
          );
  @override
  String toString() {
    return DailyScheduleMapper.ensureInitialized().stringifyValue(
      this as DailySchedule,
    );
  }

  @override
  bool operator ==(Object other) {
    return DailyScheduleMapper.ensureInitialized().equalsValue(
      this as DailySchedule,
      other,
    );
  }

  @override
  int get hashCode {
    return DailyScheduleMapper.ensureInitialized().hashValue(
      this as DailySchedule,
    );
  }
}

extension DailyScheduleValueCopy<$R, $Out>
    on ObjectCopyWith<$R, DailySchedule, $Out> {
  DailyScheduleCopyWith<$R, DailySchedule, $Out> get $asDailySchedule =>
      $base.as((v, t, t2) => _DailyScheduleCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class DailyScheduleCopyWith<$R, $In extends DailySchedule, $Out>
    implements SchedulingStrategyCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, TimeOfDay, ObjectCopyWith<$R, TimeOfDay, TimeOfDay>>
      get intakeTimes;
  @override
  $R call({List<TimeOfDay>? intakeTimes, bool? notify});
  DailyScheduleCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _DailyScheduleCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, DailySchedule, $Out>
    implements DailyScheduleCopyWith<$R, DailySchedule, $Out> {
  _DailyScheduleCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<DailySchedule> $mapper =
      DailyScheduleMapper.ensureInitialized();
  @override
  ListCopyWith<$R, TimeOfDay, ObjectCopyWith<$R, TimeOfDay, TimeOfDay>>
      get intakeTimes => ListCopyWith(
            $value.intakeTimes,
            (v, t) => ObjectCopyWith(v, $identity, t),
            (v) => call(intakeTimes: v),
          );
  @override
  $R call({List<TimeOfDay>? intakeTimes, bool? notify}) => $apply(
        FieldCopyWithData({
          if (intakeTimes != null) #intakeTimes: intakeTimes,
          if (notify != null) #notify: notify,
        }),
      );
  @override
  DailySchedule $make(CopyWithData data) => DailySchedule(
        intakeTimes: data.get(#intakeTimes, or: $value.intakeTimes),
        notify: data.get(#notify, or: $value.notify),
      );

  @override
  DailyScheduleCopyWith<$R2, DailySchedule, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) =>
      _DailyScheduleCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class WeeklyScheduleMapper extends SubClassMapperBase<WeeklySchedule> {
  WeeklyScheduleMapper._();

  static WeeklyScheduleMapper? _instance;
  static WeeklyScheduleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = WeeklyScheduleMapper._());
      SchedulingStrategyMapper.ensureInitialized().addSubMapper(_instance!);
      MapperContainer.globals.useAll([TimeOfDayMapper()]);
    }
    return _instance!;
  }

  @override
  final String id = 'WeeklySchedule';

  static List<int> _$daysOfWeek(WeeklySchedule v) => v.daysOfWeek;
  static const Field<WeeklySchedule, List<int>> _f$daysOfWeek = Field(
    'daysOfWeek',
    _$daysOfWeek,
  );
  static List<TimeOfDay> _$notificationTimes(WeeklySchedule v) =>
      v.notificationTimes;
  static const Field<WeeklySchedule, List<TimeOfDay>> _f$notificationTimes =
      Field('notificationTimes', _$notificationTimes, opt: true, def: const []);

  @override
  final MappableFields<WeeklySchedule> fields = const {
    #daysOfWeek: _f$daysOfWeek,
    #notificationTimes: _f$notificationTimes,
  };

  @override
  final String discriminatorKey = 'type';
  @override
  final dynamic discriminatorValue = 'weekly';
  @override
  late final ClassMapperBase superMapper =
      SchedulingStrategyMapper.ensureInitialized();

  static WeeklySchedule _instantiate(DecodingData data) {
    return WeeklySchedule(
      daysOfWeek: data.dec(_f$daysOfWeek),
      notificationTimes: data.dec(_f$notificationTimes),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static WeeklySchedule fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<WeeklySchedule>(map);
  }

  static WeeklySchedule fromJson(String json) {
    return ensureInitialized().decodeJson<WeeklySchedule>(json);
  }
}

mixin WeeklyScheduleMappable {
  String toJson() {
    return WeeklyScheduleMapper.ensureInitialized().encodeJson<WeeklySchedule>(
      this as WeeklySchedule,
    );
  }

  Map<String, dynamic> toMap() {
    return WeeklyScheduleMapper.ensureInitialized().encodeMap<WeeklySchedule>(
      this as WeeklySchedule,
    );
  }

  WeeklyScheduleCopyWith<WeeklySchedule, WeeklySchedule, WeeklySchedule>
      get copyWith =>
          _WeeklyScheduleCopyWithImpl<WeeklySchedule, WeeklySchedule>(
            this as WeeklySchedule,
            $identity,
            $identity,
          );
  @override
  String toString() {
    return WeeklyScheduleMapper.ensureInitialized().stringifyValue(
      this as WeeklySchedule,
    );
  }

  @override
  bool operator ==(Object other) {
    return WeeklyScheduleMapper.ensureInitialized().equalsValue(
      this as WeeklySchedule,
      other,
    );
  }

  @override
  int get hashCode {
    return WeeklyScheduleMapper.ensureInitialized().hashValue(
      this as WeeklySchedule,
    );
  }
}

extension WeeklyScheduleValueCopy<$R, $Out>
    on ObjectCopyWith<$R, WeeklySchedule, $Out> {
  WeeklyScheduleCopyWith<$R, WeeklySchedule, $Out> get $asWeeklySchedule =>
      $base.as((v, t, t2) => _WeeklyScheduleCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class WeeklyScheduleCopyWith<$R, $In extends WeeklySchedule, $Out>
    implements SchedulingStrategyCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get daysOfWeek;
  ListCopyWith<$R, TimeOfDay, ObjectCopyWith<$R, TimeOfDay, TimeOfDay>>
      get notificationTimes;
  @override
  $R call({List<int>? daysOfWeek, List<TimeOfDay>? notificationTimes});
  WeeklyScheduleCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _WeeklyScheduleCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, WeeklySchedule, $Out>
    implements WeeklyScheduleCopyWith<$R, WeeklySchedule, $Out> {
  _WeeklyScheduleCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<WeeklySchedule> $mapper =
      WeeklyScheduleMapper.ensureInitialized();
  @override
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get daysOfWeek =>
      ListCopyWith(
        $value.daysOfWeek,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(daysOfWeek: v),
      );
  @override
  ListCopyWith<$R, TimeOfDay, ObjectCopyWith<$R, TimeOfDay, TimeOfDay>>
      get notificationTimes => ListCopyWith(
            $value.notificationTimes,
            (v, t) => ObjectCopyWith(v, $identity, t),
            (v) => call(notificationTimes: v),
          );
  @override
  $R call({List<int>? daysOfWeek, List<TimeOfDay>? notificationTimes}) =>
      $apply(
        FieldCopyWithData({
          if (daysOfWeek != null) #daysOfWeek: daysOfWeek,
          if (notificationTimes != null) #notificationTimes: notificationTimes,
        }),
      );
  @override
  WeeklySchedule $make(CopyWithData data) => WeeklySchedule(
        daysOfWeek: data.get(#daysOfWeek, or: $value.daysOfWeek),
        notificationTimes: data.get(
          #notificationTimes,
          or: $value.notificationTimes,
        ),
      );

  @override
  WeeklyScheduleCopyWith<$R2, WeeklySchedule, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) =>
      _WeeklyScheduleCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class MonthlyScheduleMapper extends SubClassMapperBase<MonthlySchedule> {
  MonthlyScheduleMapper._();

  static MonthlyScheduleMapper? _instance;
  static MonthlyScheduleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = MonthlyScheduleMapper._());
      SchedulingStrategyMapper.ensureInitialized().addSubMapper(_instance!);
      MapperContainer.globals.useAll([TimeOfDayMapper()]);
    }
    return _instance!;
  }

  @override
  final String id = 'MonthlySchedule';

  static int _$dayOfMonth(MonthlySchedule v) => v.dayOfMonth;
  static const Field<MonthlySchedule, int> _f$dayOfMonth = Field(
    'dayOfMonth',
    _$dayOfMonth,
  );
  static int _$intervalMonths(MonthlySchedule v) => v.intervalMonths;
  static const Field<MonthlySchedule, int> _f$intervalMonths = Field(
    'intervalMonths',
    _$intervalMonths,
    opt: true,
    def: 1,
  );
  static List<TimeOfDay> _$notificationTimes(MonthlySchedule v) =>
      v.notificationTimes;
  static const Field<MonthlySchedule, List<TimeOfDay>> _f$notificationTimes =
      Field('notificationTimes', _$notificationTimes, opt: true, def: const []);

  @override
  final MappableFields<MonthlySchedule> fields = const {
    #dayOfMonth: _f$dayOfMonth,
    #intervalMonths: _f$intervalMonths,
    #notificationTimes: _f$notificationTimes,
  };

  @override
  final String discriminatorKey = 'type';
  @override
  final dynamic discriminatorValue = 'monthly';
  @override
  late final ClassMapperBase superMapper =
      SchedulingStrategyMapper.ensureInitialized();

  static MonthlySchedule _instantiate(DecodingData data) {
    return MonthlySchedule(
      dayOfMonth: data.dec(_f$dayOfMonth),
      intervalMonths: data.dec(_f$intervalMonths),
      notificationTimes: data.dec(_f$notificationTimes),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static MonthlySchedule fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<MonthlySchedule>(map);
  }

  static MonthlySchedule fromJson(String json) {
    return ensureInitialized().decodeJson<MonthlySchedule>(json);
  }
}

mixin MonthlyScheduleMappable {
  String toJson() {
    return MonthlyScheduleMapper.ensureInitialized()
        .encodeJson<MonthlySchedule>(this as MonthlySchedule);
  }

  Map<String, dynamic> toMap() {
    return MonthlyScheduleMapper.ensureInitialized().encodeMap<MonthlySchedule>(
      this as MonthlySchedule,
    );
  }

  MonthlyScheduleCopyWith<MonthlySchedule, MonthlySchedule, MonthlySchedule>
      get copyWith =>
          _MonthlyScheduleCopyWithImpl<MonthlySchedule, MonthlySchedule>(
            this as MonthlySchedule,
            $identity,
            $identity,
          );
  @override
  String toString() {
    return MonthlyScheduleMapper.ensureInitialized().stringifyValue(
      this as MonthlySchedule,
    );
  }

  @override
  bool operator ==(Object other) {
    return MonthlyScheduleMapper.ensureInitialized().equalsValue(
      this as MonthlySchedule,
      other,
    );
  }

  @override
  int get hashCode {
    return MonthlyScheduleMapper.ensureInitialized().hashValue(
      this as MonthlySchedule,
    );
  }
}

extension MonthlyScheduleValueCopy<$R, $Out>
    on ObjectCopyWith<$R, MonthlySchedule, $Out> {
  MonthlyScheduleCopyWith<$R, MonthlySchedule, $Out> get $asMonthlySchedule =>
      $base.as((v, t, t2) => _MonthlyScheduleCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class MonthlyScheduleCopyWith<$R, $In extends MonthlySchedule, $Out>
    implements SchedulingStrategyCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, TimeOfDay, ObjectCopyWith<$R, TimeOfDay, TimeOfDay>>
      get notificationTimes;
  @override
  $R call({
    int? dayOfMonth,
    int? intervalMonths,
    List<TimeOfDay>? notificationTimes,
  });
  MonthlyScheduleCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _MonthlyScheduleCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, MonthlySchedule, $Out>
    implements MonthlyScheduleCopyWith<$R, MonthlySchedule, $Out> {
  _MonthlyScheduleCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<MonthlySchedule> $mapper =
      MonthlyScheduleMapper.ensureInitialized();
  @override
  ListCopyWith<$R, TimeOfDay, ObjectCopyWith<$R, TimeOfDay, TimeOfDay>>
      get notificationTimes => ListCopyWith(
            $value.notificationTimes,
            (v, t) => ObjectCopyWith(v, $identity, t),
            (v) => call(notificationTimes: v),
          );
  @override
  $R call({
    int? dayOfMonth,
    int? intervalMonths,
    List<TimeOfDay>? notificationTimes,
  }) =>
      $apply(
        FieldCopyWithData({
          if (dayOfMonth != null) #dayOfMonth: dayOfMonth,
          if (intervalMonths != null) #intervalMonths: intervalMonths,
          if (notificationTimes != null) #notificationTimes: notificationTimes,
        }),
      );
  @override
  MonthlySchedule $make(CopyWithData data) => MonthlySchedule(
        dayOfMonth: data.get(#dayOfMonth, or: $value.dayOfMonth),
        intervalMonths: data.get(#intervalMonths, or: $value.intervalMonths),
        notificationTimes: data.get(
          #notificationTimes,
          or: $value.notificationTimes,
        ),
      );

  @override
  MonthlyScheduleCopyWith<$R2, MonthlySchedule, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) =>
      _MonthlyScheduleCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class AsNeededScheduleMapper extends SubClassMapperBase<AsNeededSchedule> {
  AsNeededScheduleMapper._();

  static AsNeededScheduleMapper? _instance;
  static AsNeededScheduleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = AsNeededScheduleMapper._());
      SchedulingStrategyMapper.ensureInitialized().addSubMapper(_instance!);
    }
    return _instance!;
  }

  @override
  final String id = 'AsNeededSchedule';

  @override
  final MappableFields<AsNeededSchedule> fields = const {};

  @override
  final String discriminatorKey = 'type';
  @override
  final dynamic discriminatorValue = 'asNeeded';
  @override
  late final ClassMapperBase superMapper =
      SchedulingStrategyMapper.ensureInitialized();

  static AsNeededSchedule _instantiate(DecodingData data) {
    return AsNeededSchedule();
  }

  @override
  final Function instantiate = _instantiate;

  static AsNeededSchedule fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<AsNeededSchedule>(map);
  }

  static AsNeededSchedule fromJson(String json) {
    return ensureInitialized().decodeJson<AsNeededSchedule>(json);
  }
}

mixin AsNeededScheduleMappable {
  String toJson() {
    return AsNeededScheduleMapper.ensureInitialized()
        .encodeJson<AsNeededSchedule>(this as AsNeededSchedule);
  }

  Map<String, dynamic> toMap() {
    return AsNeededScheduleMapper.ensureInitialized()
        .encodeMap<AsNeededSchedule>(this as AsNeededSchedule);
  }

  AsNeededScheduleCopyWith<AsNeededSchedule, AsNeededSchedule, AsNeededSchedule>
      get copyWith =>
          _AsNeededScheduleCopyWithImpl<AsNeededSchedule, AsNeededSchedule>(
            this as AsNeededSchedule,
            $identity,
            $identity,
          );
  @override
  String toString() {
    return AsNeededScheduleMapper.ensureInitialized().stringifyValue(
      this as AsNeededSchedule,
    );
  }

  @override
  bool operator ==(Object other) {
    return AsNeededScheduleMapper.ensureInitialized().equalsValue(
      this as AsNeededSchedule,
      other,
    );
  }

  @override
  int get hashCode {
    return AsNeededScheduleMapper.ensureInitialized().hashValue(
      this as AsNeededSchedule,
    );
  }
}

extension AsNeededScheduleValueCopy<$R, $Out>
    on ObjectCopyWith<$R, AsNeededSchedule, $Out> {
  AsNeededScheduleCopyWith<$R, AsNeededSchedule, $Out>
      get $asAsNeededSchedule => $base
          .as((v, t, t2) => _AsNeededScheduleCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class AsNeededScheduleCopyWith<$R, $In extends AsNeededSchedule, $Out>
    implements SchedulingStrategyCopyWith<$R, $In, $Out> {
  @override
  $R call();
  AsNeededScheduleCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _AsNeededScheduleCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, AsNeededSchedule, $Out>
    implements AsNeededScheduleCopyWith<$R, AsNeededSchedule, $Out> {
  _AsNeededScheduleCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<AsNeededSchedule> $mapper =
      AsNeededScheduleMapper.ensureInitialized();
  @override
  $R call() => $apply(FieldCopyWithData({}));
  @override
  AsNeededSchedule $make(CopyWithData data) => AsNeededSchedule();

  @override
  AsNeededScheduleCopyWith<$R2, AsNeededSchedule, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) =>
      _AsNeededScheduleCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class TimedDoseMapper extends ClassMapperBase<TimedDose> {
  TimedDoseMapper._();

  static TimedDoseMapper? _instance;
  static TimedDoseMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = TimedDoseMapper._());
      MapperContainer.globals.useAll([
        TimeOfDayMapper(),
        DecimalStringMapper(),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'TimedDose';

  static TimeOfDay _$time(TimedDose v) => v.time;
  static const Field<TimedDose, TimeOfDay> _f$time = Field('time', _$time);
  static Decimal? _$dose(TimedDose v) => v.dose;
  static const Field<TimedDose, Decimal> _f$dose = Field(
    'dose',
    _$dose,
    opt: true,
  );
  static String? _$draw(TimedDose v) => v.draw;
  static const Field<TimedDose, String> _f$draw = Field(
    'draw',
    _$draw,
    opt: true,
  );

  @override
  final MappableFields<TimedDose> fields = const {
    #time: _f$time,
    #dose: _f$dose,
    #draw: _f$draw,
  };
  @override
  final bool ignoreNull = true;

  static TimedDose _instantiate(DecodingData data) {
    return TimedDose(
      time: data.dec(_f$time),
      dose: data.dec(_f$dose),
      draw: data.dec(_f$draw),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static TimedDose fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<TimedDose>(map);
  }

  static TimedDose fromJson(String json) {
    return ensureInitialized().decodeJson<TimedDose>(json);
  }
}

mixin TimedDoseMappable {
  String toJson() {
    return TimedDoseMapper.ensureInitialized().encodeJson<TimedDose>(
      this as TimedDose,
    );
  }

  Map<String, dynamic> toMap() {
    return TimedDoseMapper.ensureInitialized().encodeMap<TimedDose>(
      this as TimedDose,
    );
  }

  TimedDoseCopyWith<TimedDose, TimedDose, TimedDose> get copyWith =>
      _TimedDoseCopyWithImpl<TimedDose, TimedDose>(
        this as TimedDose,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return TimedDoseMapper.ensureInitialized().stringifyValue(
      this as TimedDose,
    );
  }

  @override
  bool operator ==(Object other) {
    return TimedDoseMapper.ensureInitialized().equalsValue(
      this as TimedDose,
      other,
    );
  }

  @override
  int get hashCode {
    return TimedDoseMapper.ensureInitialized().hashValue(this as TimedDose);
  }
}

extension TimedDoseValueCopy<$R, $Out> on ObjectCopyWith<$R, TimedDose, $Out> {
  TimedDoseCopyWith<$R, TimedDose, $Out> get $asTimedDose =>
      $base.as((v, t, t2) => _TimedDoseCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class TimedDoseCopyWith<$R, $In extends TimedDose, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({TimeOfDay? time, Decimal? dose, String? draw});
  TimedDoseCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _TimedDoseCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, TimedDose, $Out>
    implements TimedDoseCopyWith<$R, TimedDose, $Out> {
  _TimedDoseCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<TimedDose> $mapper =
      TimedDoseMapper.ensureInitialized();
  @override
  $R call({TimeOfDay? time, Object? dose = $none, Object? draw = $none}) =>
      $apply(
        FieldCopyWithData({
          if (time != null) #time: time,
          if (dose != $none) #dose: dose,
          if (draw != $none) #draw: draw,
        }),
      );
  @override
  TimedDose $make(CopyWithData data) => TimedDose(
        time: data.get(#time, or: $value.time),
        dose: data.get(#dose, or: $value.dose),
        draw: data.get(#draw, or: $value.draw),
      );

  @override
  TimedDoseCopyWith<$R2, TimedDose, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) =>
      _TimedDoseCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class DatedScheduleMapper extends SubClassMapperBase<DatedSchedule> {
  DatedScheduleMapper._();

  static DatedScheduleMapper? _instance;
  static DatedScheduleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = DatedScheduleMapper._());
      SchedulingStrategyMapper.ensureInitialized().addSubMapper(_instance!);
      CycleScheduleMapper.ensureInitialized();
      BlocksScheduleMapper.ensureInitialized();
      TitrationScheduleMapper.ensureInitialized();
      WashoutScheduleMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'DatedSchedule';

  @override
  final MappableFields<DatedSchedule> fields = const {};

  @override
  final String discriminatorKey = 'type';
  @override
  final dynamic discriminatorValue = 'DatedSchedule';
  @override
  late final ClassMapperBase superMapper =
      SchedulingStrategyMapper.ensureInitialized();

  static DatedSchedule _instantiate(DecodingData data) {
    throw MapperException.missingSubclass(
      'DatedSchedule',
      'type',
      '${data.value['type']}',
    );
  }

  @override
  final Function instantiate = _instantiate;

  static DatedSchedule fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<DatedSchedule>(map);
  }

  static DatedSchedule fromJson(String json) {
    return ensureInitialized().decodeJson<DatedSchedule>(json);
  }
}

mixin DatedScheduleMappable {
  String toJson();
  Map<String, dynamic> toMap();
  DatedScheduleCopyWith<DatedSchedule, DatedSchedule, DatedSchedule>
      get copyWith;
}

abstract class DatedScheduleCopyWith<$R, $In extends DatedSchedule, $Out>
    implements SchedulingStrategyCopyWith<$R, $In, $Out> {
  @override
  $R call();
  DatedScheduleCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class CycleScheduleMapper extends SubClassMapperBase<CycleSchedule> {
  CycleScheduleMapper._();

  static CycleScheduleMapper? _instance;
  static CycleScheduleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CycleScheduleMapper._());
      DatedScheduleMapper.ensureInitialized().addSubMapper(_instance!);
      TimedDoseMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CycleSchedule';

  static int _$daysOn(CycleSchedule v) => v.daysOn;
  static const Field<CycleSchedule, int> _f$daysOn = Field('daysOn', _$daysOn);
  static int _$daysOff(CycleSchedule v) => v.daysOff;
  static const Field<CycleSchedule, int> _f$daysOff = Field(
    'daysOff',
    _$daysOff,
  );
  static List<TimedDose> _$doses(CycleSchedule v) => v.doses;
  static const Field<CycleSchedule, List<TimedDose>> _f$doses = Field(
    'doses',
    _$doses,
  );
  static bool _$notify(CycleSchedule v) => v.notify;
  static const Field<CycleSchedule, bool> _f$notify = Field(
    'notify',
    _$notify,
    opt: true,
    def: true,
  );

  @override
  final MappableFields<CycleSchedule> fields = const {
    #daysOn: _f$daysOn,
    #daysOff: _f$daysOff,
    #doses: _f$doses,
    #notify: _f$notify,
  };

  @override
  final String discriminatorKey = 'type';
  @override
  final dynamic discriminatorValue = 'cycle';
  @override
  late final ClassMapperBase superMapper =
      DatedScheduleMapper.ensureInitialized();

  static CycleSchedule _instantiate(DecodingData data) {
    return CycleSchedule(
      daysOn: data.dec(_f$daysOn),
      daysOff: data.dec(_f$daysOff),
      doses: data.dec(_f$doses),
      notify: data.dec(_f$notify),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static CycleSchedule fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<CycleSchedule>(map);
  }

  static CycleSchedule fromJson(String json) {
    return ensureInitialized().decodeJson<CycleSchedule>(json);
  }
}

mixin CycleScheduleMappable {
  String toJson() {
    return CycleScheduleMapper.ensureInitialized().encodeJson<CycleSchedule>(
      this as CycleSchedule,
    );
  }

  Map<String, dynamic> toMap() {
    return CycleScheduleMapper.ensureInitialized().encodeMap<CycleSchedule>(
      this as CycleSchedule,
    );
  }

  CycleScheduleCopyWith<CycleSchedule, CycleSchedule, CycleSchedule>
      get copyWith => _CycleScheduleCopyWithImpl<CycleSchedule, CycleSchedule>(
            this as CycleSchedule,
            $identity,
            $identity,
          );
  @override
  String toString() {
    return CycleScheduleMapper.ensureInitialized().stringifyValue(
      this as CycleSchedule,
    );
  }

  @override
  bool operator ==(Object other) {
    return CycleScheduleMapper.ensureInitialized().equalsValue(
      this as CycleSchedule,
      other,
    );
  }

  @override
  int get hashCode {
    return CycleScheduleMapper.ensureInitialized().hashValue(
      this as CycleSchedule,
    );
  }
}

extension CycleScheduleValueCopy<$R, $Out>
    on ObjectCopyWith<$R, CycleSchedule, $Out> {
  CycleScheduleCopyWith<$R, CycleSchedule, $Out> get $asCycleSchedule =>
      $base.as((v, t, t2) => _CycleScheduleCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class CycleScheduleCopyWith<$R, $In extends CycleSchedule, $Out>
    implements DatedScheduleCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, TimedDose, TimedDoseCopyWith<$R, TimedDose, TimedDose>>
      get doses;
  @override
  $R call({int? daysOn, int? daysOff, List<TimedDose>? doses, bool? notify});
  CycleScheduleCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _CycleScheduleCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, CycleSchedule, $Out>
    implements CycleScheduleCopyWith<$R, CycleSchedule, $Out> {
  _CycleScheduleCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<CycleSchedule> $mapper =
      CycleScheduleMapper.ensureInitialized();
  @override
  ListCopyWith<$R, TimedDose, TimedDoseCopyWith<$R, TimedDose, TimedDose>>
      get doses => ListCopyWith(
            $value.doses,
            (v, t) => v.copyWith.$chain(t),
            (v) => call(doses: v),
          );
  @override
  $R call({int? daysOn, int? daysOff, List<TimedDose>? doses, bool? notify}) =>
      $apply(
        FieldCopyWithData({
          if (daysOn != null) #daysOn: daysOn,
          if (daysOff != null) #daysOff: daysOff,
          if (doses != null) #doses: doses,
          if (notify != null) #notify: notify,
        }),
      );
  @override
  CycleSchedule $make(CopyWithData data) => CycleSchedule(
        daysOn: data.get(#daysOn, or: $value.daysOn),
        daysOff: data.get(#daysOff, or: $value.daysOff),
        doses: data.get(#doses, or: $value.doses),
        notify: data.get(#notify, or: $value.notify),
      );

  @override
  CycleScheduleCopyWith<$R2, CycleSchedule, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) =>
      _CycleScheduleCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class BlocksScheduleMapper extends SubClassMapperBase<BlocksSchedule> {
  BlocksScheduleMapper._();

  static BlocksScheduleMapper? _instance;
  static BlocksScheduleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = BlocksScheduleMapper._());
      DatedScheduleMapper.ensureInitialized().addSubMapper(_instance!);
      WeekdayBlockMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'BlocksSchedule';

  static List<WeekdayBlock> _$blocks(BlocksSchedule v) => v.blocks;
  static const Field<BlocksSchedule, List<WeekdayBlock>> _f$blocks = Field(
    'blocks',
    _$blocks,
  );
  static bool _$notify(BlocksSchedule v) => v.notify;
  static const Field<BlocksSchedule, bool> _f$notify = Field(
    'notify',
    _$notify,
    opt: true,
    def: true,
  );

  @override
  final MappableFields<BlocksSchedule> fields = const {
    #blocks: _f$blocks,
    #notify: _f$notify,
  };

  @override
  final String discriminatorKey = 'type';
  @override
  final dynamic discriminatorValue = 'blocks';
  @override
  late final ClassMapperBase superMapper =
      DatedScheduleMapper.ensureInitialized();

  static BlocksSchedule _instantiate(DecodingData data) {
    return BlocksSchedule(
      blocks: data.dec(_f$blocks),
      notify: data.dec(_f$notify),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static BlocksSchedule fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<BlocksSchedule>(map);
  }

  static BlocksSchedule fromJson(String json) {
    return ensureInitialized().decodeJson<BlocksSchedule>(json);
  }
}

mixin BlocksScheduleMappable {
  String toJson() {
    return BlocksScheduleMapper.ensureInitialized().encodeJson<BlocksSchedule>(
      this as BlocksSchedule,
    );
  }

  Map<String, dynamic> toMap() {
    return BlocksScheduleMapper.ensureInitialized().encodeMap<BlocksSchedule>(
      this as BlocksSchedule,
    );
  }

  BlocksScheduleCopyWith<BlocksSchedule, BlocksSchedule, BlocksSchedule>
      get copyWith =>
          _BlocksScheduleCopyWithImpl<BlocksSchedule, BlocksSchedule>(
            this as BlocksSchedule,
            $identity,
            $identity,
          );
  @override
  String toString() {
    return BlocksScheduleMapper.ensureInitialized().stringifyValue(
      this as BlocksSchedule,
    );
  }

  @override
  bool operator ==(Object other) {
    return BlocksScheduleMapper.ensureInitialized().equalsValue(
      this as BlocksSchedule,
      other,
    );
  }

  @override
  int get hashCode {
    return BlocksScheduleMapper.ensureInitialized().hashValue(
      this as BlocksSchedule,
    );
  }
}

extension BlocksScheduleValueCopy<$R, $Out>
    on ObjectCopyWith<$R, BlocksSchedule, $Out> {
  BlocksScheduleCopyWith<$R, BlocksSchedule, $Out> get $asBlocksSchedule =>
      $base.as((v, t, t2) => _BlocksScheduleCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class BlocksScheduleCopyWith<$R, $In extends BlocksSchedule, $Out>
    implements DatedScheduleCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, WeekdayBlock,
      WeekdayBlockCopyWith<$R, WeekdayBlock, WeekdayBlock>> get blocks;
  @override
  $R call({List<WeekdayBlock>? blocks, bool? notify});
  BlocksScheduleCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _BlocksScheduleCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, BlocksSchedule, $Out>
    implements BlocksScheduleCopyWith<$R, BlocksSchedule, $Out> {
  _BlocksScheduleCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<BlocksSchedule> $mapper =
      BlocksScheduleMapper.ensureInitialized();
  @override
  ListCopyWith<$R, WeekdayBlock,
          WeekdayBlockCopyWith<$R, WeekdayBlock, WeekdayBlock>>
      get blocks => ListCopyWith(
            $value.blocks,
            (v, t) => v.copyWith.$chain(t),
            (v) => call(blocks: v),
          );
  @override
  $R call({List<WeekdayBlock>? blocks, bool? notify}) => $apply(
        FieldCopyWithData({
          if (blocks != null) #blocks: blocks,
          if (notify != null) #notify: notify,
        }),
      );
  @override
  BlocksSchedule $make(CopyWithData data) => BlocksSchedule(
        blocks: data.get(#blocks, or: $value.blocks),
        notify: data.get(#notify, or: $value.notify),
      );

  @override
  BlocksScheduleCopyWith<$R2, BlocksSchedule, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) =>
      _BlocksScheduleCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class WeekdayBlockMapper extends ClassMapperBase<WeekdayBlock> {
  WeekdayBlockMapper._();

  static WeekdayBlockMapper? _instance;
  static WeekdayBlockMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = WeekdayBlockMapper._());
      TimedDoseMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'WeekdayBlock';

  static List<int> _$daysOfWeek(WeekdayBlock v) => v.daysOfWeek;
  static const Field<WeekdayBlock, List<int>> _f$daysOfWeek = Field(
    'daysOfWeek',
    _$daysOfWeek,
  );
  static List<TimedDose> _$doses(WeekdayBlock v) => v.doses;
  static const Field<WeekdayBlock, List<TimedDose>> _f$doses = Field(
    'doses',
    _$doses,
  );

  @override
  final MappableFields<WeekdayBlock> fields = const {
    #daysOfWeek: _f$daysOfWeek,
    #doses: _f$doses,
  };

  static WeekdayBlock _instantiate(DecodingData data) {
    return WeekdayBlock(
      daysOfWeek: data.dec(_f$daysOfWeek),
      doses: data.dec(_f$doses),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static WeekdayBlock fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<WeekdayBlock>(map);
  }

  static WeekdayBlock fromJson(String json) {
    return ensureInitialized().decodeJson<WeekdayBlock>(json);
  }
}

mixin WeekdayBlockMappable {
  String toJson() {
    return WeekdayBlockMapper.ensureInitialized().encodeJson<WeekdayBlock>(
      this as WeekdayBlock,
    );
  }

  Map<String, dynamic> toMap() {
    return WeekdayBlockMapper.ensureInitialized().encodeMap<WeekdayBlock>(
      this as WeekdayBlock,
    );
  }

  WeekdayBlockCopyWith<WeekdayBlock, WeekdayBlock, WeekdayBlock> get copyWith =>
      _WeekdayBlockCopyWithImpl<WeekdayBlock, WeekdayBlock>(
        this as WeekdayBlock,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return WeekdayBlockMapper.ensureInitialized().stringifyValue(
      this as WeekdayBlock,
    );
  }

  @override
  bool operator ==(Object other) {
    return WeekdayBlockMapper.ensureInitialized().equalsValue(
      this as WeekdayBlock,
      other,
    );
  }

  @override
  int get hashCode {
    return WeekdayBlockMapper.ensureInitialized().hashValue(
      this as WeekdayBlock,
    );
  }
}

extension WeekdayBlockValueCopy<$R, $Out>
    on ObjectCopyWith<$R, WeekdayBlock, $Out> {
  WeekdayBlockCopyWith<$R, WeekdayBlock, $Out> get $asWeekdayBlock =>
      $base.as((v, t, t2) => _WeekdayBlockCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class WeekdayBlockCopyWith<$R, $In extends WeekdayBlock, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get daysOfWeek;
  ListCopyWith<$R, TimedDose, TimedDoseCopyWith<$R, TimedDose, TimedDose>>
      get doses;
  $R call({List<int>? daysOfWeek, List<TimedDose>? doses});
  WeekdayBlockCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _WeekdayBlockCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, WeekdayBlock, $Out>
    implements WeekdayBlockCopyWith<$R, WeekdayBlock, $Out> {
  _WeekdayBlockCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<WeekdayBlock> $mapper =
      WeekdayBlockMapper.ensureInitialized();
  @override
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get daysOfWeek =>
      ListCopyWith(
        $value.daysOfWeek,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(daysOfWeek: v),
      );
  @override
  ListCopyWith<$R, TimedDose, TimedDoseCopyWith<$R, TimedDose, TimedDose>>
      get doses => ListCopyWith(
            $value.doses,
            (v, t) => v.copyWith.$chain(t),
            (v) => call(doses: v),
          );
  @override
  $R call({List<int>? daysOfWeek, List<TimedDose>? doses}) => $apply(
        FieldCopyWithData({
          if (daysOfWeek != null) #daysOfWeek: daysOfWeek,
          if (doses != null) #doses: doses,
        }),
      );
  @override
  WeekdayBlock $make(CopyWithData data) => WeekdayBlock(
        daysOfWeek: data.get(#daysOfWeek, or: $value.daysOfWeek),
        doses: data.get(#doses, or: $value.doses),
      );

  @override
  WeekdayBlockCopyWith<$R2, WeekdayBlock, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) =>
      _WeekdayBlockCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class TitrationScheduleMapper extends SubClassMapperBase<TitrationSchedule> {
  TitrationScheduleMapper._();

  static TitrationScheduleMapper? _instance;
  static TitrationScheduleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = TitrationScheduleMapper._());
      DatedScheduleMapper.ensureInitialized().addSubMapper(_instance!);
      TitrationStepMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'TitrationSchedule';

  static List<TitrationStep> _$steps(TitrationSchedule v) => v.steps;
  static const Field<TitrationSchedule, List<TitrationStep>> _f$steps = Field(
    'steps',
    _$steps,
  );

  @override
  final MappableFields<TitrationSchedule> fields = const {#steps: _f$steps};

  @override
  final String discriminatorKey = 'type';
  @override
  final dynamic discriminatorValue = 'titration';
  @override
  late final ClassMapperBase superMapper =
      DatedScheduleMapper.ensureInitialized();

  static TitrationSchedule _instantiate(DecodingData data) {
    return TitrationSchedule(steps: data.dec(_f$steps));
  }

  @override
  final Function instantiate = _instantiate;

  static TitrationSchedule fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<TitrationSchedule>(map);
  }

  static TitrationSchedule fromJson(String json) {
    return ensureInitialized().decodeJson<TitrationSchedule>(json);
  }
}

mixin TitrationScheduleMappable {
  String toJson() {
    return TitrationScheduleMapper.ensureInitialized()
        .encodeJson<TitrationSchedule>(this as TitrationSchedule);
  }

  Map<String, dynamic> toMap() {
    return TitrationScheduleMapper.ensureInitialized()
        .encodeMap<TitrationSchedule>(this as TitrationSchedule);
  }

  TitrationScheduleCopyWith<TitrationSchedule, TitrationSchedule,
          TitrationSchedule>
      get copyWith =>
          _TitrationScheduleCopyWithImpl<TitrationSchedule, TitrationSchedule>(
            this as TitrationSchedule,
            $identity,
            $identity,
          );
  @override
  String toString() {
    return TitrationScheduleMapper.ensureInitialized().stringifyValue(
      this as TitrationSchedule,
    );
  }

  @override
  bool operator ==(Object other) {
    return TitrationScheduleMapper.ensureInitialized().equalsValue(
      this as TitrationSchedule,
      other,
    );
  }

  @override
  int get hashCode {
    return TitrationScheduleMapper.ensureInitialized().hashValue(
      this as TitrationSchedule,
    );
  }
}

extension TitrationScheduleValueCopy<$R, $Out>
    on ObjectCopyWith<$R, TitrationSchedule, $Out> {
  TitrationScheduleCopyWith<$R, TitrationSchedule, $Out>
      get $asTitrationSchedule => $base.as(
            (v, t, t2) => _TitrationScheduleCopyWithImpl<$R, $Out>(v, t, t2),
          );
}

abstract class TitrationScheduleCopyWith<$R, $In extends TitrationSchedule,
    $Out> implements DatedScheduleCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, TitrationStep,
      TitrationStepCopyWith<$R, TitrationStep, TitrationStep>> get steps;
  @override
  $R call({List<TitrationStep>? steps});
  TitrationScheduleCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _TitrationScheduleCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, TitrationSchedule, $Out>
    implements TitrationScheduleCopyWith<$R, TitrationSchedule, $Out> {
  _TitrationScheduleCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<TitrationSchedule> $mapper =
      TitrationScheduleMapper.ensureInitialized();
  @override
  ListCopyWith<$R, TitrationStep,
          TitrationStepCopyWith<$R, TitrationStep, TitrationStep>>
      get steps => ListCopyWith(
            $value.steps,
            (v, t) => v.copyWith.$chain(t),
            (v) => call(steps: v),
          );
  @override
  $R call({List<TitrationStep>? steps}) =>
      $apply(FieldCopyWithData({if (steps != null) #steps: steps}));
  @override
  TitrationSchedule $make(CopyWithData data) =>
      TitrationSchedule(steps: data.get(#steps, or: $value.steps));

  @override
  TitrationScheduleCopyWith<$R2, TitrationSchedule, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) =>
      _TitrationScheduleCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class TitrationStepMapper extends ClassMapperBase<TitrationStep> {
  TitrationStepMapper._();

  static TitrationStepMapper? _instance;
  static TitrationStepMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = TitrationStepMapper._());
      MapperContainer.globals.useAll([DecimalStringMapper()]);
      SchedulingStrategyMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'TitrationStep';

  static int _$startWeek(TitrationStep v) => v.startWeek;
  static const Field<TitrationStep, int> _f$startWeek = Field(
    'startWeek',
    _$startWeek,
  );
  static Decimal _$dose(TitrationStep v) => v.dose;
  static const Field<TitrationStep, Decimal> _f$dose = Field('dose', _$dose);
  static String? _$draw(TitrationStep v) => v.draw;
  static const Field<TitrationStep, String> _f$draw = Field(
    'draw',
    _$draw,
    opt: true,
  );
  static SchedulingStrategy _$scheduling(TitrationStep v) => v.scheduling;
  static const Field<TitrationStep, SchedulingStrategy> _f$scheduling = Field(
    'scheduling',
    _$scheduling,
  );

  @override
  final MappableFields<TitrationStep> fields = const {
    #startWeek: _f$startWeek,
    #dose: _f$dose,
    #draw: _f$draw,
    #scheduling: _f$scheduling,
  };
  @override
  final bool ignoreNull = true;

  static TitrationStep _instantiate(DecodingData data) {
    return TitrationStep(
      startWeek: data.dec(_f$startWeek),
      dose: data.dec(_f$dose),
      draw: data.dec(_f$draw),
      scheduling: data.dec(_f$scheduling),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static TitrationStep fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<TitrationStep>(map);
  }

  static TitrationStep fromJson(String json) {
    return ensureInitialized().decodeJson<TitrationStep>(json);
  }
}

mixin TitrationStepMappable {
  String toJson() {
    return TitrationStepMapper.ensureInitialized().encodeJson<TitrationStep>(
      this as TitrationStep,
    );
  }

  Map<String, dynamic> toMap() {
    return TitrationStepMapper.ensureInitialized().encodeMap<TitrationStep>(
      this as TitrationStep,
    );
  }

  TitrationStepCopyWith<TitrationStep, TitrationStep, TitrationStep>
      get copyWith => _TitrationStepCopyWithImpl<TitrationStep, TitrationStep>(
            this as TitrationStep,
            $identity,
            $identity,
          );
  @override
  String toString() {
    return TitrationStepMapper.ensureInitialized().stringifyValue(
      this as TitrationStep,
    );
  }

  @override
  bool operator ==(Object other) {
    return TitrationStepMapper.ensureInitialized().equalsValue(
      this as TitrationStep,
      other,
    );
  }

  @override
  int get hashCode {
    return TitrationStepMapper.ensureInitialized().hashValue(
      this as TitrationStep,
    );
  }
}

extension TitrationStepValueCopy<$R, $Out>
    on ObjectCopyWith<$R, TitrationStep, $Out> {
  TitrationStepCopyWith<$R, TitrationStep, $Out> get $asTitrationStep =>
      $base.as((v, t, t2) => _TitrationStepCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class TitrationStepCopyWith<$R, $In extends TitrationStep, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  SchedulingStrategyCopyWith<$R, SchedulingStrategy, SchedulingStrategy>
      get scheduling;
  $R call({
    int? startWeek,
    Decimal? dose,
    String? draw,
    SchedulingStrategy? scheduling,
  });
  TitrationStepCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _TitrationStepCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, TitrationStep, $Out>
    implements TitrationStepCopyWith<$R, TitrationStep, $Out> {
  _TitrationStepCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<TitrationStep> $mapper =
      TitrationStepMapper.ensureInitialized();
  @override
  SchedulingStrategyCopyWith<$R, SchedulingStrategy, SchedulingStrategy>
      get scheduling =>
          $value.scheduling.copyWith.$chain((v) => call(scheduling: v));
  @override
  $R call({
    int? startWeek,
    Decimal? dose,
    Object? draw = $none,
    SchedulingStrategy? scheduling,
  }) =>
      $apply(
        FieldCopyWithData({
          if (startWeek != null) #startWeek: startWeek,
          if (dose != null) #dose: dose,
          if (draw != $none) #draw: draw,
          if (scheduling != null) #scheduling: scheduling,
        }),
      );
  @override
  TitrationStep $make(CopyWithData data) => TitrationStep(
        startWeek: data.get(#startWeek, or: $value.startWeek),
        dose: data.get(#dose, or: $value.dose),
        draw: data.get(#draw, or: $value.draw),
        scheduling: data.get(#scheduling, or: $value.scheduling),
      );

  @override
  TitrationStepCopyWith<$R2, TitrationStep, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) =>
      _TitrationStepCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class WashoutScheduleMapper extends SubClassMapperBase<WashoutSchedule> {
  WashoutScheduleMapper._();

  static WashoutScheduleMapper? _instance;
  static WashoutScheduleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = WashoutScheduleMapper._());
      DatedScheduleMapper.ensureInitialized().addSubMapper(_instance!);
      SchedulingStrategyMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'WashoutSchedule';

  static int _$weeksOn(WashoutSchedule v) => v.weeksOn;
  static const Field<WashoutSchedule, int> _f$weeksOn = Field(
    'weeksOn',
    _$weeksOn,
  );
  static int _$weeksOff(WashoutSchedule v) => v.weeksOff;
  static const Field<WashoutSchedule, int> _f$weeksOff = Field(
    'weeksOff',
    _$weeksOff,
  );
  static SchedulingStrategy _$scheduling(WashoutSchedule v) => v.scheduling;
  static const Field<WashoutSchedule, SchedulingStrategy> _f$scheduling = Field(
    'scheduling',
    _$scheduling,
  );

  @override
  final MappableFields<WashoutSchedule> fields = const {
    #weeksOn: _f$weeksOn,
    #weeksOff: _f$weeksOff,
    #scheduling: _f$scheduling,
  };

  @override
  final String discriminatorKey = 'type';
  @override
  final dynamic discriminatorValue = 'washout';
  @override
  late final ClassMapperBase superMapper =
      DatedScheduleMapper.ensureInitialized();

  static WashoutSchedule _instantiate(DecodingData data) {
    return WashoutSchedule(
      weeksOn: data.dec(_f$weeksOn),
      weeksOff: data.dec(_f$weeksOff),
      scheduling: data.dec(_f$scheduling),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static WashoutSchedule fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<WashoutSchedule>(map);
  }

  static WashoutSchedule fromJson(String json) {
    return ensureInitialized().decodeJson<WashoutSchedule>(json);
  }
}

mixin WashoutScheduleMappable {
  String toJson() {
    return WashoutScheduleMapper.ensureInitialized()
        .encodeJson<WashoutSchedule>(this as WashoutSchedule);
  }

  Map<String, dynamic> toMap() {
    return WashoutScheduleMapper.ensureInitialized().encodeMap<WashoutSchedule>(
      this as WashoutSchedule,
    );
  }

  WashoutScheduleCopyWith<WashoutSchedule, WashoutSchedule, WashoutSchedule>
      get copyWith =>
          _WashoutScheduleCopyWithImpl<WashoutSchedule, WashoutSchedule>(
            this as WashoutSchedule,
            $identity,
            $identity,
          );
  @override
  String toString() {
    return WashoutScheduleMapper.ensureInitialized().stringifyValue(
      this as WashoutSchedule,
    );
  }

  @override
  bool operator ==(Object other) {
    return WashoutScheduleMapper.ensureInitialized().equalsValue(
      this as WashoutSchedule,
      other,
    );
  }

  @override
  int get hashCode {
    return WashoutScheduleMapper.ensureInitialized().hashValue(
      this as WashoutSchedule,
    );
  }
}

extension WashoutScheduleValueCopy<$R, $Out>
    on ObjectCopyWith<$R, WashoutSchedule, $Out> {
  WashoutScheduleCopyWith<$R, WashoutSchedule, $Out> get $asWashoutSchedule =>
      $base.as((v, t, t2) => _WashoutScheduleCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class WashoutScheduleCopyWith<$R, $In extends WashoutSchedule, $Out>
    implements DatedScheduleCopyWith<$R, $In, $Out> {
  SchedulingStrategyCopyWith<$R, SchedulingStrategy, SchedulingStrategy>
      get scheduling;
  @override
  $R call({int? weeksOn, int? weeksOff, SchedulingStrategy? scheduling});
  WashoutScheduleCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _WashoutScheduleCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, WashoutSchedule, $Out>
    implements WashoutScheduleCopyWith<$R, WashoutSchedule, $Out> {
  _WashoutScheduleCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<WashoutSchedule> $mapper =
      WashoutScheduleMapper.ensureInitialized();
  @override
  SchedulingStrategyCopyWith<$R, SchedulingStrategy, SchedulingStrategy>
      get scheduling =>
          $value.scheduling.copyWith.$chain((v) => call(scheduling: v));
  @override
  $R call({int? weeksOn, int? weeksOff, SchedulingStrategy? scheduling}) =>
      $apply(
        FieldCopyWithData({
          if (weeksOn != null) #weeksOn: weeksOn,
          if (weeksOff != null) #weeksOff: weeksOff,
          if (scheduling != null) #scheduling: scheduling,
        }),
      );
  @override
  WashoutSchedule $make(CopyWithData data) => WashoutSchedule(
        weeksOn: data.get(#weeksOn, or: $value.weeksOn),
        weeksOff: data.get(#weeksOff, or: $value.weeksOff),
        scheduling: data.get(#scheduling, or: $value.scheduling),
      );

  @override
  WashoutScheduleCopyWith<$R2, WashoutSchedule, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) =>
      _WashoutScheduleCopyWithImpl<$R2, $Out2>($value, $cast, t);
}
