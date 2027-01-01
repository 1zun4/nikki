part of 'scheduling_strategy.dart';

const int maxCycleDays = 365;
const int maxWeeks = 520;

/// @agent claude-opus-5-6
typedef DueDose = ({TimeOfDay? time, Decimal dose, String? draw});

/// @agent claude-opus-5-6
enum PhaseKind { daysOn, daysOff, step, weeksOn, weeksOff }

/// @agent claude-opus-5-6
typedef Phase = ({
  PhaseKind kind,
  int length,
  Decimal? dose,
  SchedulingStrategy? scheduling,
});

/// @agent claude-opus-5-6
@MappableClass(
  ignoreNull: true,
  includeCustomMappers: [TimeOfDayMapper(), DecimalStringMapper()],
)
class TimedDose with TimedDoseMappable {
  final TimeOfDay time;
  final Decimal? dose;
  final String? draw;

  const TimedDose({required this.time, this.dose, this.draw});

  DueDose due(Decimal dose, String? draw) => this.dose == null
      ? (time: time, dose: dose, draw: draw)
      : (time: time, dose: this.dose!, draw: this.draw);
}

/// @agent claude-opus-5-6
@MappableClass(includeSubClasses: [
  CycleSchedule,
  BlocksSchedule,
  TitrationSchedule,
  WashoutSchedule,
])
sealed class DatedSchedule extends SchedulingStrategy
    with DatedScheduleMappable {
  const DatedSchedule();

  List<TimeOfDay> get intakeTimes;

  List<DueDose> _dosesOn(Date date, Date startDate, Decimal dose, String? draw);

  List<Phase> _phasesOn(Date date, Date startDate) => const [];
}

/// @agent claude-opus-5-6
@MappableClass(discriminatorValue: 'cycle')
class CycleSchedule extends DatedSchedule with CycleScheduleMappable {
  final int daysOn;
  final int daysOff;
  final List<TimedDose> doses;
  final bool notify;

  const CycleSchedule({
    required this.daysOn,
    required this.daysOff,
    required this.doses,
    this.notify = true,
  }) : assert(daysOn > 0 && daysOff >= 0, 'a cycle needs a day on');

  bool _isOn(Date date, Date startDate) =>
      date.differenceInDays(startDate) % (daysOn + daysOff) < daysOn;

  @override
  List<TimeOfDay> get intakeTimes => [for (final dose in doses) dose.time];

  @override
  List<DueDose> _dosesOn(
          Date date, Date startDate, Decimal dose, String? draw) =>
      _isOn(date, startDate)
          ? [for (final timed in doses) timed.due(dose, draw)]
          : const [];

  @override
  List<Phase> _phasesOn(Date date, Date startDate) => [
        if (daysOn > 1 && daysOff > 0)
          _isOn(date, startDate)
              ? (
                  kind: PhaseKind.daysOn,
                  length: daysOn,
                  dose: null,
                  scheduling: null
                )
              : (
                  kind: PhaseKind.daysOff,
                  length: daysOff,
                  dose: null,
                  scheduling: null
                ),
      ];

  @override
  bool get isNotifiable => notify && doses.isNotEmpty;

  @override
  SchedulingType get type => SchedulingType.cycle;
}

/// @agent claude-opus-5-6
@MappableClass()
class WeekdayBlock with WeekdayBlockMappable {
  final List<int> daysOfWeek;
  final List<TimedDose> doses;

  const WeekdayBlock({required this.daysOfWeek, required this.doses});
}

/// @agent claude-opus-5-6
@MappableClass(discriminatorValue: 'blocks')
class BlocksSchedule extends DatedSchedule with BlocksScheduleMappable {
  final List<WeekdayBlock> blocks;
  final bool notify;

  const BlocksSchedule({required this.blocks, this.notify = true});

  @override
  List<TimeOfDay> get intakeTimes => [
        for (final block in blocks)
          for (final dose in block.doses) dose.time,
      ];

  @override
  List<DueDose> _dosesOn(
          Date date, Date startDate, Decimal dose, String? draw) =>
      [
        for (final block in blocks)
          if (block.daysOfWeek.contains(date.weekday))
            for (final timed in block.doses) timed.due(dose, draw),
      ];

  bool get hasClash {
    final seen = <(int, TimeOfDay)>{};
    return blocks.any((block) => block.daysOfWeek
        .any((day) => block.doses.any((dose) => !seen.add((day, dose.time)))));
  }

  @override
  bool get isNotifiable => notify && intakeTimes.isNotEmpty;

  @override
  SchedulingType get type => SchedulingType.blocks;
}

/// @agent claude-opus-5-6
@MappableClass(
  ignoreNull: true,
  includeCustomMappers: [DecimalStringMapper()],
)
class TitrationStep with TitrationStepMappable {
  final int startWeek;
  final Decimal dose;
  final String? draw;
  final SchedulingStrategy scheduling;

  const TitrationStep({
    required this.startWeek,
    required this.dose,
    this.draw,
    required this.scheduling,
  });
}

/// @agent claude-opus-5-6
@MappableClass(discriminatorValue: 'titration')
class TitrationSchedule extends DatedSchedule with TitrationScheduleMappable {
  final List<TitrationStep> steps;

  const TitrationSchedule({required this.steps});

  TitrationStep? stepOn(Date date, Date startDate) {
    if (date.isBefore(startDate)) return null;
    final week = date.differenceInDays(startDate) ~/ 7 + 1;
    return maxBy(
      steps.where((step) => step.startWeek <= week),
      (step) => step.startWeek,
    );
  }

  @override
  List<TimeOfDay> get intakeTimes => [
        for (final step in steps) ...step.scheduling.slotTimes,
      ];

  @override
  List<DueDose> _dosesOn(
          Date date, Date startDate, Decimal dose, String? draw) =>
      switch (stepOn(date, startDate)) {
        final step? => step.scheduling.dosesOn(
            date,
            startDate: startDate,
            dose: step.dose,
            draw: step.draw,
          ),
        null => const [],
      };

  @override
  List<Phase> _phasesOn(Date date, Date startDate) =>
      switch (stepOn(date, startDate)) {
        final step? => [
            (
              kind: PhaseKind.step,
              length: step.startWeek,
              dose: step.dose,
              scheduling: step.scheduling,
            ),
            ...step.scheduling.phasesOn(date, startDate: startDate),
          ],
        null => const [],
      };

  @override
  bool get isNotifiable => steps.any((step) => step.scheduling.isNotifiable);

  @override
  SchedulingType get type => SchedulingType.titration;
}

/// @agent claude-opus-5-6
@MappableClass(discriminatorValue: 'washout')
class WashoutSchedule extends DatedSchedule with WashoutScheduleMappable {
  final int weeksOn;
  final int weeksOff;
  final SchedulingStrategy scheduling;

  const WashoutSchedule({
    required this.weeksOn,
    required this.weeksOff,
    required this.scheduling,
  }) : assert(weeksOn > 0 && weeksOff >= 0, 'a washout needs a week on');

  bool _isOn(Date date, Date startDate) =>
      date.differenceInDays(startDate) ~/ 7 % (weeksOn + weeksOff) < weeksOn;

  @override
  List<TimeOfDay> get intakeTimes => scheduling.slotTimes;

  @override
  List<DueDose> _dosesOn(
          Date date, Date startDate, Decimal dose, String? draw) =>
      _isOn(date, startDate)
          ? scheduling.dosesOn(date,
              startDate: startDate, dose: dose, draw: draw)
          : const [];

  @override
  List<Phase> _phasesOn(Date date, Date startDate) => _isOn(date, startDate)
      ? [
          (
            kind: PhaseKind.weeksOn,
            length: weeksOn,
            dose: null,
            scheduling: null
          ),
          ...scheduling.phasesOn(date, startDate: startDate),
        ]
      : [
          (
            kind: PhaseKind.weeksOff,
            length: weeksOff,
            dose: null,
            scheduling: null
          ),
        ];

  @override
  bool get isNotifiable => scheduling.isNotifiable;

  @override
  SchedulingType get type => scheduling.type;
}

/// @agent claude-opus-5-6
extension DueDoses on SchedulingStrategy {
  bool get hasSlots => this is DailySchedule || this is DatedSchedule;

  SchedulingStrategy get withoutAmounts => switch (this) {
        final CycleSchedule cycle => cycle.copyWith(doses: [
            for (final dose in cycle.doses) TimedDose(time: dose.time),
          ]),
        final BlocksSchedule blocks => blocks.copyWith(blocks: [
            for (final block in blocks.blocks)
              block.copyWith(doses: [
                for (final dose in block.doses) TimedDose(time: dose.time),
              ]),
          ]),
        _ => this,
      };

  List<TimedDose> get timedDoses => switch (this) {
        DailySchedule(:final intakeTimes) => [
            for (final time in intakeTimes) TimedDose(time: time),
          ],
        CycleSchedule(:final doses) => doses,
        BlocksSchedule(:final blocks) => [
            for (final block in blocks) ...block.doses,
          ],
        _ => const [],
      };

  bool get hasOwnAmounts => switch (this) {
        TitrationSchedule() => true,
        WashoutSchedule(:final scheduling) => scheduling.hasOwnAmounts,
        _ => timedDoses.any((it) => it.dose != null),
      };

  bool get isTitration => type == SchedulingType.titration;

  List<TimeOfDay> get slotTimes => switch (this) {
        DailySchedule(:final intakeTimes) => intakeTimes,
        DatedSchedule(:final intakeTimes) => intakeTimes,
        _ => const [],
      };

  List<TimeOfDay> get reminderTimes => switch (this) {
        WeeklySchedule(:final notificationTimes) ||
        IntervalDaysSchedule(:final notificationTimes) ||
        MonthlySchedule(:final notificationTimes) ||
        DynamicIntervalSchedule(:final notificationTimes) =>
          notificationTimes,
        _ => slotTimes,
      };

  List<DueDose> dosesOn(
    Date date, {
    required Date startDate,
    required Decimal dose,
    String? draw,
  }) {
    if (date.isBefore(startDate)) return const [];
    final once = [(time: null, dose: dose, draw: draw)];
    return switch (this) {
      final DatedSchedule dated => dated
          ._dosesOn(date, startDate, dose, draw)
          .sortedBy((due) => date.toDateTimeAt(due.time!)),
      DailySchedule(:final intakeTimes) => [
          for (final time in intakeTimes) (time: time, dose: dose, draw: draw),
        ],
      IntervalDaysSchedule(:final intervalDays)
          when date.differenceInDays(startDate) % intervalDays == 0 =>
        once,
      WeeklySchedule(:final daysOfWeek)
          when daysOfWeek.contains(date.weekday) =>
        once,
      final MonthlySchedule monthly
          when monthly._isScheduledFor(date, startDate) =>
        once,
      _ => const [],
    };
  }

  List<Phase> phasesOn(Date date, {required Date startDate}) => switch (this) {
        final DatedSchedule dated when !date.isBefore(startDate) =>
          dated._phasesOn(date, startDate),
        _ => const [],
      };
}

/// @agent claude-opus-5-6
extension on MonthlySchedule {
  bool _isScheduledFor(Date date, Date startDate) {
    final first = _firstOccurrence(startDate);
    return date.day == dayOfMonth &&
        !date.isBefore(first) &&
        date.differenceInMonths(first) % intervalMonths == 0;
  }
}

/// @agent claude-opus-5-6
extension TimedDoses on Iterable<TimedDose> {
  List<TimedDose> get byTime =>
      sortedBy<num>((it) => it.time.hour * 60 + it.time.minute);
}
