import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/i18n/helpers/medication_schedule_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/settings/schedules/titration_step_page.dart';
import 'package:mona/ui/views/home/settings/schedules/weekday_block_page.dart';
import 'package:mona/ui/widgets/dose_list_card.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/scheduling_type_picker.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/time_list_card.dart';
import 'package:mona/ui/widgets/weekday_picker.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';

const _stepTypes = [
  SchedulingType.daily,
  SchedulingType.blocks,
  SchedulingType.cycle,
];

/// @agent claude-opus-5-6
class SchedulingFields extends StatefulWidget {
  final SchedulingStrategy? initial;
  final MedicationSchedule schedule;
  final DoseUnit? unit;
  final bool hasAmounts;
  final bool isStep;
  final String? draw;
  final ValueChanged<SchedulingStrategy?> onChanged;

  const SchedulingFields({
    super.key,
    required this.initial,
    required this.schedule,
    required this.unit,
    required this.hasAmounts,
    this.isStep = false,
    this.draw,
    required this.onChanged,
  });

  @override
  State<SchedulingFields> createState() => _SchedulingFieldsState();
}

/// @agent claude-opus-5-6
class _SchedulingFieldsState extends State<SchedulingFields> {
  SchedulingType _type = SchedulingType.daily;

  final _intervalDaysController = TextEditingController();
  final _monthlyDayController = TextEditingController();
  final _monthlyIntervalController = TextEditingController(text: '1');
  final _daysOnController = TextEditingController();
  final _daysOffController = TextEditingController();
  final _weeksOnController = TextEditingController();
  final _weeksOffController = TextEditingController();
  List<TimedDose> _doses = [];
  List<WeekdayBlock> _blocks = [];
  List<TitrationStep> _steps = [];
  final List<int> _weeklyDays = [];
  bool _notify = true;
  bool _anchorToLastIntake = false;
  bool _hasBreaks = false;

  List<TimeOfDay> get _times =>
      List.unmodifiable([for (final dose in _doses) dose.time]);

  String? get _intervalDaysError =>
      IntervalDaysSchedule.validateIntervalDays(_intervalDaysController.text);
  String? get _weeklyDaysError =>
      WeeklySchedule.validateDaysOfWeek(_weeklyDays);
  String? get _monthlyDayError =>
      MonthlySchedule.validateDayOfMonth(_monthlyDayController.text);
  String? get _monthlyIntervalError =>
      MonthlySchedule.validateIntervalMonths(_monthlyIntervalController.text);

  String? _countError(TextEditingController controller, int max) =>
      requiredIntUpTo(controller.text, max);

  String? get _daysOnError => _countError(_daysOnController, maxCycleDays);
  String? get _daysOffError => _countError(_daysOffController, maxCycleDays);
  String? get _weeksOnError => _countError(_weeksOnController, maxWeeks);
  String? get _weeksOffError => _countError(_weeksOffController, maxWeeks);
  String? get _blocksError =>
      requiredList(_blocks) ??
      (BlocksSchedule(blocks: _blocks).hasClash ? t.blocksClash : null);
  String? get _stepsError =>
      requiredList(_steps) ??
      (_steps.first.startWeek == 1 ? null : t.firstStepInWeekOne);

  bool get _canHaveBreaks =>
      !widget.isStep &&
      const {
        SchedulingType.daily,
        SchedulingType.blocks,
        SchedulingType.cycle,
        SchedulingType.titration,
      }.contains(_type);

  SchedulingStrategy? get _scheduling {
    final plan = _plan;
    if (plan == null || !_canHaveBreaks || !_hasBreaks) return plan;
    if (_weeksOnError != null || _weeksOffError != null) return null;
    return WashoutSchedule(
      weeksOn: _weeksOnController.text.toInt,
      weeksOff: _weeksOffController.text.toInt,
      scheduling: plan,
    );
  }

  SchedulingStrategy? get _plan => switch (_type) {
        SchedulingType.intervalDays when _intervalDaysError == null =>
          _anchorToLastIntake
              ? DynamicIntervalSchedule(
                  intervalDays: _intervalDaysController.text.toInt,
                  notificationTimes: _times,
                )
              : IntervalDaysSchedule(
                  intervalDays: _intervalDaysController.text.toInt,
                  notificationTimes: _times,
                ),
        SchedulingType.daily
            when DailySchedule.validateIntakeTimes(_times) == null =>
          DailySchedule(intakeTimes: _times, notify: _notify),
        SchedulingType.weekly when _weeklyDaysError == null => WeeklySchedule(
            daysOfWeek: List.unmodifiable(_weeklyDays),
            notificationTimes: _times,
          ),
        SchedulingType.monthly
            when _monthlyDayError == null && _monthlyIntervalError == null =>
          MonthlySchedule(
            dayOfMonth: _monthlyDayController.text.toInt,
            intervalMonths: _monthlyIntervalController.text.toInt,
            notificationTimes: _times,
          ),
        SchedulingType.cycle
            when _daysOnError == null &&
                _daysOffError == null &&
                _doses.isNotEmpty =>
          CycleSchedule(
            daysOn: _daysOnController.text.toInt,
            daysOff: _daysOffController.text.toInt,
            doses: _doses,
            notify: _notify,
          ),
        SchedulingType.blocks when _blocksError == null =>
          BlocksSchedule(blocks: _blocks, notify: _notify),
        SchedulingType.titration when _stepsError == null =>
          TitrationSchedule(steps: [
            for (final step in _steps)
              step.copyWith(scheduling: _withNotify(step.scheduling)),
          ]),
        SchedulingType.asNeeded => const AsNeededSchedule(),
        _ => null,
      };

  SchedulingStrategy _withNotify(SchedulingStrategy scheduling) =>
      switch (scheduling) {
        final DailySchedule daily => daily.copyWith(notify: _notify),
        final CycleSchedule cycle => cycle.copyWith(notify: _notify),
        final BlocksSchedule blocks => blocks.copyWith(notify: _notify),
        _ => scheduling,
      };

  void _update(VoidCallback change) {
    setState(change);
    widget.onChanged(_scheduling);
  }

  void _refresh() => _update(() {});

  void _load(SchedulingStrategy scheduling) {
    _type = scheduling.type;
    List<TimedDose> timed(List<TimeOfDay> times) =>
        [for (final time in times) TimedDose(time: time)];
    switch (scheduling) {
      case IntervalDaysSchedule(:final intervalDays, :final notificationTimes):
        _intervalDaysController.text = '$intervalDays';
        _doses = timed(notificationTimes);
      case DynamicIntervalSchedule(
          :final intervalDays,
          :final notificationTimes
        ):
        _anchorToLastIntake = true;
        _intervalDaysController.text = '$intervalDays';
        _doses = timed(notificationTimes);
      case DailySchedule(:final intakeTimes, :final notify):
        _doses = timed(intakeTimes);
        _notify = notify;
      case WeeklySchedule(:final daysOfWeek, :final notificationTimes):
        _weeklyDays.addAll(daysOfWeek);
        _doses = timed(notificationTimes);
      case MonthlySchedule(
          :final dayOfMonth,
          :final intervalMonths,
          :final notificationTimes
        ):
        _monthlyDayController.text = '$dayOfMonth';
        _monthlyIntervalController.text = '$intervalMonths';
        _doses = timed(notificationTimes);
      case CycleSchedule(
          :final daysOn,
          :final daysOff,
          :final doses,
          :final notify
        ):
        _daysOnController.text = '$daysOn';
        _daysOffController.text = '$daysOff';
        _doses = doses;
        _notify = notify;
      case BlocksSchedule(:final blocks, :final notify):
        _blocks = blocks;
        _notify = notify;
      case TitrationSchedule(:final steps):
        _steps = steps;
        _notify = scheduling.isNotifiable;
      case WashoutSchedule(
          :final weeksOn,
          :final weeksOff,
          scheduling: final inner
        ):
        _hasBreaks = true;
        _weeksOnController.text = '$weeksOn';
        _weeksOffController.text = '$weeksOff';
        _load(inner);
      case AsNeededSchedule():
        break;
    }
    _sortDoses();
  }

  void _sortDoses() => _doses = _doses.byTime;

  Future<void> _pickTime([int? index]) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: index == null ? TimeOfDay.now() : _times[index],
    );
    if (picked == null || (index != null && _times[index] == picked)) return;
    if (_times.contains(picked)) {
      if (mounted) showTimeTaken(context);
      return;
    }
    _update(() {
      _doses = [..._doses];
      if (index != null) _doses.removeAt(index);
      _doses.add(TimedDose(time: picked));
      _sortDoses();
    });
  }

  Future<void> _editBlock([int? index]) async {
    final block = await Navigator.of(context).push(
      MaterialPageRoute<WeekdayBlock>(
        builder: (_) => WeekdayBlockPage(
          block: index == null ? null : _blocks[index],
          number: (index ?? _blocks.length) + 1,
          schedule: widget.schedule,
          unit: widget.unit,
          hasAmounts: widget.hasAmounts,
        ),
      ),
    );
    if (block == null || !mounted) return;
    _update(() => _blocks = [
          ..._blocks.take(index ?? _blocks.length),
          block,
          if (index != null) ..._blocks.skip(index + 1),
        ]);
  }

  Future<void> _editStep([TitrationStep? step]) async {
    final edited = await Navigator.of(context).push(
      MaterialPageRoute<TitrationStep>(
        builder: (_) => TitrationStepPage(
          step: step,
          startWeek: _steps.isEmpty ? 1 : null,
          dose: _steps.isEmpty ? widget.schedule.dose : null,
          draw: _steps.isEmpty ? widget.draw : null,
          scheduling: _steps.lastOrNull?.scheduling.withoutAmounts,
          takenWeeks: {
            for (final other in _steps)
              if (other != step) other.startWeek,
          },
          schedule: widget.schedule,
          unit: widget.unit,
        ),
      ),
    );
    if (edited == null || !mounted) return;
    _update(() => _steps = [
          for (final other in _steps)
            if (other != step) other,
          edited,
        ].sortedBy<num>((step) => step.startWeek));
  }

  @override
  void initState() {
    super.initState();
    if (widget.initial case final initial?) _load(initial);
  }

  @override
  void dispose() {
    _intervalDaysController.dispose();
    _monthlyDayController.dispose();
    _monthlyIntervalController.dispose();
    _daysOnController.dispose();
    _daysOffController.dispose();
    _weeksOnController.dispose();
    _weeksOffController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SchedulingTypePicker(
          value: _type,
          types: widget.isStep
              ? _stepTypes
              : [
                  for (final type in SchedulingType.values)
                    if (type != SchedulingType.titration ||
                        type == _type ||
                        widget.hasAmounts)
                      type,
                ],
          onChanged: (type) => _update(() => _type = type),
        ),
        FormSpacer(),
        ...switch (_type) {
          SchedulingType.intervalDays => _intervalDaysSpecifics(),
          SchedulingType.daily => [
              _timeList(
                icon: widget.schedule.administrationRoute.icon,
                label: t.addIntakeTime,
                trailing: [if (!widget.isStep) _notifySwitch()],
              ),
            ],
          SchedulingType.weekly => _weeklySpecifics(),
          SchedulingType.monthly => _monthlySpecifics(),
          SchedulingType.cycle => _cycleSpecifics(),
          SchedulingType.blocks => _blocksSpecifics(),
          SchedulingType.titration => _titrationSpecifics(),
          SchedulingType.asNeeded => const [],
        },
        if (_canHaveBreaks) ..._breaksSpecifics(),
      ],
    );
  }

  Widget _numberField(
    TextEditingController controller,
    String label,
    String? error, {
    String? suffix,
    required String fieldKey,
  }) =>
      FormTextField(
        controller: controller,
        label: label,
        fieldKey: ValueKey(fieldKey),
        suffixText: suffix,
        errorText: error,
        onChanged: _refresh,
        inputType: TextInputType.number,
        regexFormatter: RegexPatterns.intNumber,
      );

  Widget _timeList({
    IconData icon = Symbols.notifications_rounded,
    String? label,
    List<Widget> trailing = const [],
  }) =>
      TimeListCard(
        times: _times,
        rowIcon: icon,
        addLabel: label ?? t.addNotification,
        addTileKey: const ValueKey('addNotificationTile'),
        onAdd: _pickTime,
        onEdit: _pickTime,
        onDelete: (index) =>
            _update(() => _doses = [..._doses]..removeAt(index)),
        trailingChildren: trailing,
      );

  Widget _notifySwitch() => SwitchTile(
        title: t.enableNotifications,
        subtitle: t.enableNotificationsDescription,
        value: _notify,
        tintEnabled: false,
        onChanged: (value) => _update(() => _notify = value),
      );

  Widget _errorText(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: contentInset),
        child: Text(
          text,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.error),
        ),
      );

  List<Widget> _intervalDaysSpecifics() => [
        _numberField(
          _intervalDaysController,
          t.every,
          _intervalDaysError,
          suffix: t.days,
          fieldKey: 'newScheduleEvery',
        ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            SwitchTile(
              title: t.anchorToLastIntake,
              subtitle: t.anchorToLastIntakeDescription,
              value: _anchorToLastIntake,
              onChanged: (value) => _update(() => _anchorToLastIntake = value),
            ),
          ],
        ),
        _timeList(),
      ];

  List<Widget> _weeklySpecifics() => [
        WeekdayPicker(
          selectedDays: _weeklyDays,
          errorText: widget.initial == null ? null : _weeklyDaysError,
          onDayToggled: (day, selected) => _update(() {
            selected ? _weeklyDays.add(day) : _weeklyDays.remove(day);
          }),
        ),
        FormSpacer(),
        _timeList(),
      ];

  List<Widget> _monthlySpecifics() => [
        _numberField(
          _monthlyDayController,
          t.dayOfMonth,
          _monthlyDayError,
          fieldKey: 'newScheduleDayOfMonth',
        ),
        FormSpacer(),
        _numberField(
          _monthlyIntervalController,
          t.every,
          _monthlyIntervalError,
          suffix: t.months,
          fieldKey: 'newScheduleEveryMonths',
        ),
        FormSpacer(),
        _timeList(),
      ];

  List<Widget> _cycleSpecifics() => [
        _numberField(
          _daysOnController,
          t.daysOn,
          _daysOnError,
          suffix: t.days,
          fieldKey: 'cycleDaysOn',
        ),
        _numberField(
          _daysOffController,
          t.daysOff,
          _daysOffError,
          suffix: t.days,
          fieldKey: 'cycleDaysOff',
        ),
        DoseListCard(
          doses: _doses,
          schedule: widget.schedule,
          unit: widget.unit,
          hasAmounts: widget.hasAmounts,
          onChanged: (doses) => _update(() => _doses = doses),
          trailingChildren: [if (!widget.isStep) _notifySwitch()],
        ),
      ];

  List<Widget> _blocksSpecifics() => [
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            for (final (index, block) in _blocks.indexed)
              TappableListTile(
                leading: const Icon(Symbols.date_range_rounded),
                title: localizedWeekdays(block.daysOfWeek),
                subtitle: block.doses.map(_blockDose).join('\n'),
                onTap: () => _editBlock(index),
                trailing: IconButton(
                  tooltip: t.delete,
                  icon: const Icon(Symbols.delete_outline_rounded),
                  onPressed: () =>
                      _update(() => _blocks = [..._blocks]..removeAt(index)),
                ),
              ),
            TappableListTile(
              key: const ValueKey('addBlock'),
              leading: const Icon(Symbols.add_rounded),
              title: t.addBlock,
              onTap: _editBlock,
            ),
            if (!widget.isStep) _notifySwitch(),
          ],
        ),
        if (_blocks.isNotEmpty)
          if (_blocksError case final error?) _errorText(error),
      ];

  String _blockDose(TimedDose dose) => [
        dose.time.format(context),
        if (widget.hasAmounts) _amount(dose.dose ?? widget.schedule.dose),
      ].join(' • ');

  String _ownDose(TimedDose dose) => [
        dose.time.format(context),
        if (widget.hasAmounts)
          if (dose.dose case final own?) _amount(own),
      ].join(' ');

  String _amount(Decimal dose) => widget.schedule.molecule.localizedAmount(
        dose,
        widget.schedule.dosingBasis,
        unit: widget.unit,
      );

  List<Widget> _titrationSpecifics() => [
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            for (final step in _steps)
              TappableListTile(
                leading: const Icon(Symbols.stairs_rounded),
                title: [
                  t.fromWeek(week: step.startWeek),
                  if (widget.hasAmounts) _amount(step.dose),
                ].join(' • '),
                subtitle: [
                  step.scheduling.localizedFrequency,
                  step.scheduling.timedDoses.map(_ownDose).toSet().join(', '),
                ].join(' • '),
                onTap: () => _editStep(step),
                trailing: IconButton(
                  tooltip: t.delete,
                  icon: const Icon(Symbols.delete_outline_rounded),
                  onPressed: () => _update(() => _steps = [
                        for (final other in _steps)
                          if (other != step) other,
                      ]),
                ),
              ),
            TappableListTile(
              key: const ValueKey('addStep'),
              leading: const Icon(Symbols.add_rounded),
              title: t.addStep,
              onTap: _editStep,
            ),
            _notifySwitch(),
          ],
        ),
        if (_steps.isNotEmpty)
          if (_stepsError case final error?) _errorText(error),
      ];

  List<Widget> _breaksSpecifics() => [
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            SwitchTile(
              key: const ValueKey('breaksSwitch'),
              title: t.breaks,
              subtitle: t.breaksDescription,
              value: _hasBreaks,
              onChanged: (value) => _update(() => _hasBreaks = value),
            ),
          ],
        ),
        if (_hasBreaks) ...[
          _numberField(
            _weeksOnController,
            t.weeksOn,
            _weeksOnError,
            suffix: t.unitWeeks,
            fieldKey: 'weeksOn',
          ),
          _numberField(
            _weeksOffController,
            t.weeksOff,
            _weeksOffError,
            suffix: t.unitWeeks,
            fieldKey: 'weeksOff',
          ),
        ],
      ];
}
