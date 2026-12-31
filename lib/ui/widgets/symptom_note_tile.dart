import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/symptom_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/home/settings/schedules/schedule_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
class SymptomNoteTile extends StatelessWidget {
  final Regimen regimen;
  final ScheduleChange change;

  const SymptomNoteTile(this.regimen, this.change, {super.key});

  @override
  Widget build(BuildContext context) {
    final schedule = regimen.schedule;
    return TappableListTile(
      key: ValueKey('symptomNote_${change.id}'),
      leading: const Icon(Symbols.edit_note_rounded),
      title: change.symptoms!.trim(),
      subtitle: [
        change.date.localizedShort(context.intlLanguageTag),
        t.enteredWithChange(schedule: schedule.name),
      ].join(' • '),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SchedulePage(scheduleId: schedule.id),
        ),
      ),
    );
  }
}
