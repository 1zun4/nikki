import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/schedule_manager.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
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
class RegimenActions extends StatelessWidget {
  final Regimen regimen;
  final ValueChanged<Date> onRealigned;

  const RegimenActions({
    super.key,
    required this.regimen,
    required this.onRealigned,
  });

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

  Future<void> _run(BuildContext context, _Action action) async {
    final manager = ScheduleManager(
      context.read<MedicationScheduleProvider>(),
      context.readOrNull<ScheduleStateProvider>(),
    );
    final answer = await showDialog<_Answer>(
      context: context,
      builder: (_) => _ActionDialog(action: action, regimen: regimen),
    );
    if (answer == null) return;
    await manager.change(
      regimen,
      schedule: regimen.schedule.copyWith(startDate: answer.startDate),
      status: action.status,
      reason: answer.reason,
      symptoms: answer.symptoms,
    );
    if (action == _Action.realign) onRealigned(answer.startDate);
  }

  @override
  Widget build(BuildContext context) {
    final format = DateFormat.yMMMd(context.intlLanguageTag);
    final status = regimen.localizedStatus(format);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            if (status != null)
              TappableListTile(
                key: const ValueKey('regimenStatus'),
                leading: const Icon(Symbols.info_rounded),
                title: status,
              ),
            for (final action in _actions)
              TappableListTile(
                key: ValueKey('regimen_${action.name}'),
                leading: Icon(action.icon),
                title: action.label,
                subtitle: action.description,
                onTap: () => _run(context, action),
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
                  title:
                      '${change.date.format(format)}: ${_whatHappened(index)}',
                  subtitle: switch ([change.reason, change.symptoms].nonNulls) {
                    final notes when notes.isNotEmpty => notes.join('\n'),
                    _ => null,
                  },
                ),
            ],
          ),
      ],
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
typedef _Answer = ({Date startDate, String? reason, String? symptoms});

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
  final _reasonController = TextEditingController();
  final _symptomsController = TextEditingController();
  late Date _startDate =
      _isRealigning ? Date.today() : widget.regimen.schedule.startDate;

  bool get _isRealigning => widget.action == _Action.realign;

  String? _entered(TextEditingController controller) =>
      switch (controller.text.trim()) { '' => null, final text => text };

  String? _nextDose() {
    final resumed = Regimen(
      widget.regimen.schedule.copyWith(startDate: _startDate),
      state: widget.regimen.state,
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
    _reasonController.dispose();
    _symptomsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showsNext = _isRealigning || widget.action == _Action.resume;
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
          if (showsNext)
            if (_nextDose() case final next?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(next),
              ),
          FormTextField(
            controller: _reasonController,
            label: t.reason,
            fieldKey: const ValueKey('changeReason'),
            onChanged: () {},
            inputType: TextInputType.text,
          ),
          FormTextField(
            controller: _symptomsController,
            label: t.symptoms,
            fieldKey: const ValueKey('changeSymptoms'),
            onChanged: () {},
            inputType: TextInputType.text,
          ),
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
            reason: _entered(_reasonController),
            symptoms: _entered(_symptomsController),
          )),
          child: Text(widget.action.label),
        ),
      ],
    );
  }
}
