import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/intake_slot.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/dose_history_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:mona/ui/views/household/people_stack.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
extension NamedSchedule on MedicationSchedule {
  String nameFor(String? person) => person == null ? name : '$person, $name';
}

/// @agent claude-opus-5-6
extension DoseAnswers on BuildContext {
  Future<void> openDose(
    MedicationSchedule schedule, {
    required Date date,
    TimeOfDay? time,
    MedicationIntake? intake,
    DateTime? takenAt,
    String? existingIntakeNotice,
  }) async {
    Widget page(BuildContext context) => intake != null
        ? EditIntakePage(intake)
        : TakeMedicationPage(
            schedule,
            scheduledTime: time,
            scheduledDate: date,
            takenDateTime: takenAt,
            existingIntakeNotice: existingIntakeNotice,
          );
    final person = read<PreferencesService>().person;
    final people = findAncestorStateOfType<PeopleStackState>();
    final own = Navigator.of(this, rootNavigator: true);
    if (people != null && !people.isPageOf(person, own)) {
      await people.openFor(person, page);
      return;
    }
    await Navigator.of(this)
        .push(MaterialPageRoute<void>(fullscreenDialog: true, builder: page));
  }

  Future<void> takeDose(
    IntakeSlot slot, {
    DateTime? takenAt,
    String? person,
  }) async {
    final manager = MedicationIntakeManager(
      read<MedicationIntakeProvider>(),
      read<SupplyItemProvider>(),
      read<PreferencesService>(),
      regimens,
    );
    final messenger = ScaffoldMessenger.of(this);
    final result = await manager.quickTake(
      schedule: slot.schedule,
      dose: slot.dose,
      scheduledDate: slot.date,
      scheduledTime: slot.time,
      takenDateTime: (takenAt ?? clock.now()).toUtc(),
    );
    switch (result) {
      case QuickTakeNeedsForm():
        if (!mounted) return;
        await openDose(
          slot.schedule,
          date: slot.date,
          time: slot.time,
          takenAt: takenAt,
        );
      case QuickTakeAmbiguous(:final existingIntake):
        if (!mounted) return;
        final existingTime = TimeOfDay.fromDateTime(
          existingIntake.takenLocalDateTime ?? clock.now(),
        ).format(this);
        await openDose(
          slot.schedule,
          date: slot.date,
          time: slot.time,
          takenAt: takenAt,
          existingIntakeNotice: t.existingIntakeNotice(time: existingTime),
        );
      case QuickTakeAlreadyLogged():
        return;
      case QuickTakeLogged(:final intake):
        if (!messenger.mounted) return;
        HapticFeedback.lightImpact();
        final time =
            TimeOfDay.fromDateTime(intake.takenLocalDateTime ?? clock.now())
                .format(messenger.context);
        var undone = false;
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 8),
            persist: false,
            content: Text(t.takenAt(
              name: slot.schedule.nameFor(person),
              time: time,
            )),
            action: SnackBarAction(
              label: t.undo,
              onPressed: () {
                if (undone) return;
                undone = true;
                manager.undoQuickTake(intake);
              },
            ),
          ),
        );
    }
  }

  Future<bool> skipDose(
    MedicationSchedule schedule, {
    required Date date,
    TimeOfDay? time,
    String? reason,
    String? person,
  }) async {
    final answer = await showDialog<({String? reason})>(
      context: this,
      builder: (_) =>
          _SkipDialog(name: schedule.nameFor(person), reason: reason),
    );
    if (answer == null || !mounted) return false;
    await _answerWith(
      schedule,
      SkippedDose(
        scheduleId: schedule.id,
        date: date,
        time: time,
        reason: answer.reason,
      ),
      person: person,
    );
    return true;
  }

  Future<void> enterAsMissed(IntakeSlot slot) => _answerWith(
        slot.schedule,
        SkippedDose(
          scheduleId: slot.schedule.id,
          date: slot.date,
          time: slot.time,
          state: DoseState.missed,
        ),
      );

  Future<void> _answerWith(
    MedicationSchedule schedule,
    SkippedDose dose, {
    String? person,
  }) async {
    final states = read<ScheduleStateProvider>();
    final messenger = ScaffoldMessenger.of(this);
    final before = states
        .regimenOf(schedule)
        .skippedDoses
        .firstWhereOrNull((it) => it.id == dose.id);
    await states.skip(dose);
    if (!messenger.mounted) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 8),
        persist: false,
        content: Text('${schedule.nameFor(person)}: ${dose.localizedSummary}'),
        action: SnackBarAction(
          label: t.undo,
          onPressed: () =>
              before == null ? states.undoSkip(dose) : states.skip(before),
        ),
      ),
    );
  }
}

class _SkipDialog extends StatefulWidget {
  final String name;
  final String? reason;

  const _SkipDialog({required this.name, this.reason});

  @override
  State<_SkipDialog> createState() => _SkipDialogState();
}

class _SkipDialogState extends State<_SkipDialog> {
  late final _reasonController = TextEditingController(text: widget.reason);

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(t.skipDoseQuestion(name: widget.name)),
      content: FormTextField(
        controller: _reasonController,
        label: t.reasonOptional,
        fieldKey: const ValueKey('skipReason'),
        onChanged: () {},
        inputType: TextInputType.text,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        TextButton(
          key: const ValueKey('confirmSkip'),
          onPressed: () {
            final reason = _reasonController.text.trim();
            Navigator.of(context).pop((reason: reason.isEmpty ? null : reason));
          },
          child: Text(t.skipDose),
        ),
      ],
    );
  }
}
