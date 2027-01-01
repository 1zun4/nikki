import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/schedule_manager.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/medication_schedule_l10n.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/household/hand_over_page.dart';
import 'package:mona/ui/widgets/forms/form_date_field.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
enum _Action {
  pause(Symbols.pause_circle_rounded, RegimenStatus.paused),
  resume(Symbols.play_circle_rounded, RegimenStatus.active),
  end(Symbols.stop_circle_rounded, RegimenStatus.ended),
  bringBack(Symbols.restore_rounded, RegimenStatus.paused),
  realign(Symbols.event_repeat_rounded, null);

  final IconData icon;
  final RegimenStatus? status;

  const _Action(this.icon, this.status);

  bool get goesOn => this == resume || this == realign;

  String get label => switch (this) {
        pause => t.pauseSchedule,
        resume => t.resumeSchedule,
        end => t.endSchedule,
        bringBack => t.bringBackSchedule,
        realign => t.realignSchedule,
      };

  String get description => switch (this) {
        pause => t.pauseScheduleDescription,
        resume => t.resumeScheduleDescription,
        end => t.endScheduleDescription,
        bringBack => t.bringBackScheduleDescription,
        realign => t.realignScheduleDescription,
      };
}

/// @agent claude-opus-5-6
extension on Regimen {
  ScheduleState stateFrom(Date startDate) =>
      isOver || (state.endDate?.isBefore(startDate) ?? false)
          ? state.copyWith(endDate: () => null)
          : state;
}

/// @agent claude-opus-5-6
class RegimenActions extends StatelessWidget {
  final Regimen regimen;

  const RegimenActions({super.key, required this.regimen});

  bool get _countsFromStart => switch (regimen.schedule.scheduling) {
        CycleSchedule() ||
        TitrationSchedule() ||
        WashoutSchedule() ||
        IntervalDaysSchedule() =>
          true,
        _ => false,
      };

  List<_Action> get _actions => switch (regimen.status) {
        RegimenStatus.active => [
            if (_countsFromStart) _Action.realign,
            _Action.pause,
            _Action.end,
          ],
        RegimenStatus.paused => [_Action.resume, _Action.end],
        RegimenStatus.ended => [_Action.bringBack],
      };

  Future<void> _handOver(BuildContext context) async {
    final schedules = context.read<MedicationScheduleProvider>();
    final navigator = Navigator.of(context);
    await navigator.push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => HandOverPage(
          schedule: regimen.schedule,
          from: schedules.repository.person,
        ),
      ),
    );
    if (navigator.mounted &&
        schedules.getScheduleById(regimen.schedule.id) == null) {
      navigator.pop();
    }
  }

  Future<void> _run(BuildContext context, _Action action) async {
    final manager = ScheduleManager(
      context.read<MedicationScheduleProvider>(),
      context.readOrNull<ScheduleStateProvider>(),
    );
    final answer = await showDialog<_Answer>(
      context: context,
      builder: (_) => _ActionDialog(action: action, regimen: regimen),
    );
    if (answer == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final date =
        answer.startDate.format(DateFormat.yMMMd(context.intlLanguageTag));
    await manager.change(
      regimen,
      schedule: regimen.schedule.copyWith(startDate: answer.startDate),
      state: action.goesOn ? regimen.stateFrom(answer.startDate) : null,
      status: action.status,
      reason: answer.reason,
      symptoms: answer.symptoms,
    );
    if (action != _Action.realign ||
        answer.startDate == regimen.schedule.startDate ||
        !messenger.mounted) {
      return;
    }
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 8),
        persist: false,
        content: Text(t.countsFromDate(date: date)),
        action: SnackBarAction(
          label: t.undo,
          onPressed: () => manager.undoRealigning(regimen, answer.startDate),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final format = DateFormat.yMMMd(context.intlLanguageTag);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            for (final action in _actions)
              TappableListTile(
                key: ValueKey('regimen_${action.name}'),
                leading: Icon(action.icon),
                title: action.label,
                subtitle: action.description,
                onTap: () => _run(context, action),
              ),
            if (context.watchOrNull<Household>()?.hasOthers ?? false)
              TappableListTile(
                key: const ValueKey('handOver'),
                leading: const Icon(Symbols.person_add_rounded),
                title: t.handOver,
                subtitle: t.handOverDescription,
                onTap: () => _handOver(context),
              ),
          ],
        ),
        if (regimen.changes.isNotEmpty)
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(vertical: 8),
            children: [
              TappableListTile(
                leading: const Icon(Symbols.history_rounded),
                title: t.scheduleChanges,
              ),
              for (final (index, change)
                  in regimen.changes.indexed.toList().reversed)
                TappableListTile(
                  key: ValueKey('change_$index'),
                  title:
                      '${change.date.format(format)}: ${_whatHappened(index)}',
                  subtitle: switch ([
                    _before(index, format),
                    change.reason,
                    change.symptoms,
                  ].nonNulls) {
                    final notes when notes.isNotEmpty => notes.join('\n'),
                    _ => null,
                  },
                  trailing: const Icon(Symbols.edit_rounded),
                  onTap: () => _editNotes(context, change),
                ),
            ],
          ),
      ],
    );
  }

  Future<void> _editNotes(BuildContext context, ScheduleChange change) async {
    final states = context.read<ScheduleStateProvider>();
    final notes = await showDialog<_Notes>(
      context: context,
      builder: (_) => _NotesDialog(change),
    );
    if (notes == null) return;
    await states.setNotes(
      change,
      reason: notes.reason,
      symptoms: notes.symptoms,
    );
  }

  String? _before(int index, DateFormat format) {
    final rule = regimen.changes[index].oldRule;
    final next = index + 1 < regimen.changes.length
        ? regimen.changes[index + 1].oldRule
        : regimen.currentRule;
    if (rule == next) return null;
    final schedule = regimen.schedule;
    final amount = schedule.localizedDose(
      (time: null, dose: rule.dose, draw: rule.draw),
    );
    return t.ruleBefore(
      rule: [
        if (amount != null &&
            !rule.reminderOnly &&
            !rule.scheduling.hasOwnAmounts)
          amount,
        if (rule.draw != next.draw)
          if (rule.draw case final draw?) t.drawAmount(draw: draw),
        if (rule.reminderOnly) t.reminderOnly,
        schedule.copyWith(scheduling: rule.scheduling).localizedFrequency,
        if (rule.startDate != next.startDate)
          t.fromDate(date: rule.startDate.format(format)),
        if (rule.endDate != next.endDate)
          if (rule.endDate case final end?) t.endsOn(date: end.format(format)),
      ].join(' • '),
    );
  }

  String _whatHappened(int index) {
    final before =
        index == 0 ? RegimenStatus.active : regimen.changes[index - 1].status;
    final after = regimen.changes[index].status;
    if (before == after) return t.scheduleChanged;
    return switch (after) {
      RegimenStatus.paused => t.schedulePaused,
      RegimenStatus.ended => t.scheduleEnded,
      RegimenStatus.active => t.scheduleResumed,
    };
  }
}

/// @agent claude-opus-5-6
typedef _Notes = ({String? reason, String? symptoms});

/// @agent claude-opus-5-6
typedef _Answer = ({Date startDate, String? reason, String? symptoms});

/// @agent claude-opus-5-6
class _NoteControllers {
  final reason = TextEditingController();
  final symptoms = TextEditingController();

  _Notes get entered => (reason: _text(reason), symptoms: _text(symptoms));

  String? _text(TextEditingController controller) =>
      switch (controller.text.trim()) { '' => null, final text => text };

  List<Widget> get fields => [
        FormTextField(
          controller: reason,
          label: t.reason,
          fieldKey: const ValueKey('changeReason'),
          onChanged: () {},
          inputType: TextInputType.text,
        ),
        FormTextField(
          controller: symptoms,
          label: t.symptoms,
          fieldKey: const ValueKey('changeSymptoms'),
          onChanged: () {},
          inputType: TextInputType.text,
        ),
      ];

  void dispose() {
    reason.dispose();
    symptoms.dispose();
  }
}

/// @agent claude-opus-5-6
class _NotesDialog extends StatefulWidget {
  final ScheduleChange change;

  const _NotesDialog(this.change);

  @override
  State<_NotesDialog> createState() => _NotesDialogState();
}

/// @agent claude-opus-5-6
class _NotesDialogState extends State<_NotesDialog> {
  late final _notes = _NoteControllers()
    ..reason.text = widget.change.reason ?? ''
    ..symptoms.text = widget.change.symptoms ?? '';

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: Text(widget.change.date
            .format(DateFormat.yMMMd(context.intlLanguageTag))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _notes.fields,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.cancel),
          ),
          TextButton(
            key: const ValueKey('saveNotes'),
            onPressed: () => Navigator.of(context).pop(_notes.entered),
            child: Text(t.save),
          ),
        ],
      );
}

/// @agent claude-opus-5-6
class _ActionDialog extends StatefulWidget {
  final _Action action;
  final Regimen regimen;

  const _ActionDialog({required this.action, required this.regimen});

  @override
  State<_ActionDialog> createState() => _ActionDialogState();
}

/// @agent claude-opus-5-6
class _ActionDialogState extends State<_ActionDialog> {
  final _notes = _NoteControllers();
  late Date _startDate =
      _isRealigning ? Date.today() : widget.regimen.schedule.startDate;

  bool get _isRealigning => widget.action == _Action.realign;

  String? _nextDose() {
    final resumed = Regimen(
      widget.regimen.schedule.copyWith(startDate: _startDate),
      state: widget.regimen.stateFrom(_startDate),
    );
    final date = resumed.nextDateFrom(Date.today());
    if (date == null) return null;
    final due = resumed.dosesOn(date).first;
    return t.nextDose(
      dose: [
        date.format(DateFormat.MMMEd(context.intlLanguageTag)),
        if (due.time case final time?) time.format(context),
        if (resumed.schedule.localizedDose(due) case final dose?) dose,
      ].join(', '),
    );
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goesOn = widget.action.goesOn;
    final endDate = widget.regimen.state.endDate;
    return AlertDialog(
      scrollable: true,
      title: Text(widget.action.label),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.action.description),
          if (_isRealigning)
            FormDateField(
              date: _startDate,
              label: t.startDate,
              onChanged: (date) => setState(() => _startDate = date),
            ),
          if (goesOn &&
              endDate != null &&
              widget.regimen.stateFrom(_startDate).endDate == null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                t.endDateDropped(
                  date:
                      endDate.format(DateFormat.yMMMd(context.intlLanguageTag)),
                ),
              ),
            ),
          if (goesOn)
            if (_nextDose() case final next?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(next),
              ),
          ..._notes.fields,
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        TextButton(
          key: const ValueKey('confirmChange'),
          onPressed: () => Navigator.of(context).pop((
            startDate: _startDate,
            reason: _notes.entered.reason,
            symptoms: _notes.entered.symptoms,
          )),
          child: Text(widget.action.label),
        ),
      ],
    );
  }
}
