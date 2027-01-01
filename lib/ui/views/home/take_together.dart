import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/intake_slot.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/i18n/helpers/compound_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/home/dose_answers.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
extension SameTime on List<IntakeSlot> {
  Map<IntakeSlot, List<IntakeSlot>> dueTogether(
    MedicationIntakeManager manager,
  ) {
    final open = where((it) =>
        switch (it.status) {
          ScheduleStatus.today ||
          ScheduleStatus.todayOverdue ||
          ScheduleStatus.todayEarly =>
            it.remindedAt != null,
          _ => false,
        } &&
        manager.canQuickTake(it.schedule, dose: it.dose));
    return {
      for (final slots in groupBy(open, (it) => it.remindedAt).values)
        if (slots.length > 1) slots.last: slots,
    };
  }
}

/// @agent claude-opus-5-6
extension on IntakeSlot {
  TimeOfDay? get remindedAt =>
      time ?? schedule.scheduling.reminderTimes.firstOrNull;
}

/// @agent claude-opus-5-6
class TakeTogetherTile extends StatelessWidget {
  const TakeTogetherTile(this.slots, {super.key, this.person});

  final List<IntakeSlot> slots;
  final String? person;

  @override
  Widget build(BuildContext context) {
    final time = slots.first.remindedAt!;
    return TappableListTile(
      key: ValueKey('takeTogether_${time.hour}_${time.minute}'),
      leading: Icon(
        Symbols.done_all_rounded,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: t.enterAllAsTaken(time: time.format(context)),
      subtitle: [
        if (person case final person?) person,
        for (final slot in slots) slot.schedule.name,
      ].join(', '),
      onTap: () => context.takeDoses(slots, person: person),
    );
  }
}

/// @agent claude-opus-5-6
class TakeTogetherDialog extends StatelessWidget {
  const TakeTogetherDialog(this.slots, {super.key, this.person});

  final List<IntakeSlot> slots;
  final String? person;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(t.everythingFor(
        time: (slots.first.remindedAt ?? TimeOfDay.fromDateTime(clock.now()))
            .format(context),
      )),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (person case final person?) Text(person),
          for (final IntakeSlot(:schedule, :dose) in slots)
            Text([
              schedule.name,
              if (dose > Decimal.zero)
                schedule.molecule.localizedAmount(dose, schedule.dosingBasis),
            ].join(' • ')),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        TextButton(
          key: const ValueKey('allTaken'),
          onPressed: () {
            final navigator = Navigator.of(context)..pop();
            navigator.context.takeDoses(slots, person: person);
          },
          child: Text(t.allTaken),
        ),
      ],
    );
  }
}
