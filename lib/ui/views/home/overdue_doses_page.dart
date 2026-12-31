import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/slots_builder.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/intake_slot.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/helpers/dose_history_l10n.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/dose_answers.dart';
import 'package:mona/ui/views/home/split_by_day.dart';
import 'package:mona/ui/widgets/forms/form_datetime_field.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class OverdueDosesPage extends StatefulWidget {
  const OverdueDosesPage({super.key});

  @override
  State<OverdueDosesPage> createState() => _OverdueDosesPageState();
}

class _OverdueDosesPageState extends State<OverdueDosesPage> {
  final _later = <(int, Date, TimeOfDay?)>{};
  bool _isAnswering = false;

  Future<void> _answer(Future<void> Function() answer) async {
    if (_isAnswering) return;
    _isAnswering = true;
    try {
      await answer();
      await Future<void>.delayed(const Duration(milliseconds: 400));
    } finally {
      _isAnswering = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<TodayProvider>();
    context.watchOrNull<ScheduleStateProvider>();
    final overdue = splitByDay(
      SlotsBuilder(
        context.watch<MedicationIntakeProvider>(),
        context.watch<MedicationScheduleProvider>(),
        context.regimens,
      ).intakeSlots(),
    ).overdue;
    final left = overdue.where((it) => !_later.contains(it.key)).toList();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(t.overdueDoses)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (left.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(contentInset),
                  child: Text(
                    overdue.isEmpty ? t.overdueNone : t.overdueLaterLeft,
                    style: theme.textTheme.bodyLarge,
                  ),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: contentInset, vertical: 8),
                  child: Text(
                    t.overdueLeft(count: left.length),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                _OverdueDose(
                  left.first,
                  key: ValueKey(left.first.key),
                  onAnswer: _answer,
                  onLater: () => setState(() => _later.add(left.first.key)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OverdueDose extends StatefulWidget {
  final IntakeSlot slot;
  final VoidCallback onLater;
  final Future<void> Function(Future<void> Function() answer) onAnswer;

  const _OverdueDose(this.slot,
      {super.key, required this.onLater, required this.onAnswer});

  @override
  State<_OverdueDose> createState() => _OverdueDoseState();
}

class _OverdueDoseState extends State<_OverdueDose> {
  late DateTime _takenAt = slot.time == null
      ? slot.date.toDateTime()
      : slot.date.toDateTimeAt(slot.time!);

  IntakeSlot get slot => widget.slot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final schedule = slot.schedule;
    final amount = schedule.localizedDose(
      (time: slot.time, dose: slot.dose, draw: slot.draw),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card.filled(
          margin: const EdgeInsets.symmetric(vertical: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(contentInset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(child: Icon(schedule.administrationRoute.icon)),
                const SizedBox(height: 12),
                Text(schedule.name, style: theme.textTheme.headlineSmall),
                if (amount != null)
                  Text(amount, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                    t.plannedFor(date: context.doseDate(slot.date, slot.time))),
              ],
            ),
          ),
        ),
        FormDateTimeField(
          label: t.takenOn,
          datetime: _takenAt,
          onChanged: (dateTime) => setState(() => _takenAt = dateTime),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const ValueKey('overdueTaken'),
          icon: const Icon(Symbols.check_rounded),
          label: Text(t.taken),
          onPressed: () =>
              widget.onAnswer(() => context.takeDose(slot, takenAt: _takenAt)),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          key: const ValueKey('overdueSkipped'),
          icon: const Icon(Symbols.skip_next_rounded),
          label: Text(t.doseSkipped),
          onPressed: () => widget.onAnswer(() => context.skipDose(
                schedule,
                date: slot.date,
                time: slot.time,
              )),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          key: const ValueKey('overdueMissed'),
          icon: const Icon(Symbols.close_rounded),
          label: Text(t.doseMissed),
          onPressed: () => widget.onAnswer(() => context.enterAsMissed(slot)),
        ),
        const SizedBox(height: 8),
        TextButton(
          key: const ValueKey('overdueLater'),
          onPressed: widget.onLater,
          child: Text(t.decideLater),
        ),
      ],
    );
  }
}

extension on IntakeSlot {
  (int, Date, TimeOfDay?) get key => (schedule.id, date, time);
}
