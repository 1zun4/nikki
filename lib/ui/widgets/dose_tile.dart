import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/i18n/helpers/dose_history_l10n.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/extensions/dose_state_look.dart';
import 'package:mona/ui/views/home/dose_answers.dart';
import 'package:mona/ui/widgets/schedule_dot.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
class DoseTile extends StatelessWidget {
  final DoseRecord dose;
  final bool showsDate;

  const DoseTile(this.dose, {super.key, this.showsDate = false});

  @override
  Widget build(BuildContext context) {
    final schedule = dose.schedule;
    final intake = dose.intake;
    final amount = schedule.localizedDose((
      time: dose.due.time,
      dose: intake?.takenDose ?? dose.due.dose,
      draw: null,
    ));
    final takenOn = intake?.takenLocalDate;
    return TappableListTile(
      leading: DoseStateAvatar(dose.state),
      colors: showsDate ? const [] : context.colorsOf(schedule.id),
      title: showsDate
          ? context.doseDate(dose.date, dose.due.time)
          : [
              if (dose.due.time case final time?) time.format(context),
              schedule.name,
            ].join(' • '),
      subtitle: [
        if (takenOn != null && takenOn != dose.date)
          t.enteredFor(date: context.doseDate(takenOn))
        else
          dose.skipped?.localizedSummary ?? dose.state.localizedName,
        if (dose.isExtra) t.extraDose,
        if (amount != null) amount,
      ].join(' • '),
      onTap: () => context.openDose(
        schedule,
        date: dose.date,
        time: dose.due.time,
        intake: intake,
        takenAt: dose.dateTime.isBefore(clock.now()) ? dose.dateTime : null,
      ),
    );
  }
}
