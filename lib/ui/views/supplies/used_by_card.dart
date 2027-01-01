import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/home/settings/schedules/schedule_page.dart';
import 'package:mona/ui/views/household/people_stack.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';

/// @agent claude-opus-5-6
class UsedByCard extends StatelessWidget {
  final Stocked part;

  const UsedByCard(this.part, {super.key});

  @override
  Widget build(BuildContext context) {
    final household = context.watchOrNull<Household>();
    final schedules = context.watchOrNull<MedicationScheduleProvider>();
    final states = context.watchOrNull<ScheduleStateProvider>();
    final diaries = household?.diaries.toList();
    return ListenableBuilder(
      listenable: Listenable.merge([
        for (final diary in diaries ?? const []) ...[
          diary.schedules,
          diary.states,
        ],
      ]),
      builder: (context, _) {
        final users = [
          if (diaries == null)
            for (final schedule
                in schedules?.schedules ?? const <MedicationSchedule>[])
              (null, states?.regimenOf(schedule) ?? Regimen(schedule))
          else
            for (final diary in diaries)
              if (part.isFor(diary.person))
                for (final schedule in diary.schedules.schedules)
                  (diary.person, diary.states.regimenOf(schedule)),
        ].where((it) => it.$2.uses(part));
        if (users.isEmpty) return const SizedBox.shrink();
        return TitledCard(
          title: t.schedulesUsingIt,
          children: [
            for (final (person, regimen) in users)
              TappableListTile(
                key: ValueKey('usedBy_${regimen.schedule.id}'),
                leading: Icon(regimen.schedule.administrationRoute.icon),
                title: regimen.schedule.name,
                fitsTitle: true,
                colors: [if (regimen.state.color case final color?) color],
                subtitle: [
                  if (household != null && household.hasOthers)
                    household.personOf(person!)!.localizedName,
                  regimen.localizedSummary,
                ].join(' • '),
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () => context.openFor(
                  person,
                  (_) => SchedulePage(scheduleId: regimen.schedule.id),
                ),
              ),
          ],
        );
      },
    );
  }
}
