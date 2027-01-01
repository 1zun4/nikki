import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/slots_builder.dart';
import 'package:mona/data/model/intake_slot.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/personal_diary.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/intake_tile.dart';
import 'package:mona/ui/views/home/split_by_day.dart';
import 'package:mona/ui/views/home/take_together.dart';
import 'package:mona/ui/views/household/diaries_builder.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
typedef DoseOf = ({PersonalDiary diary, IntakeSlot slot});

/// @agent claude-opus-5-6
extension DosesOfDiary on PersonalDiary {
  List<DoseOf> _dosesOf(
    List<IntakeSlot> Function(
      ({
        List<IntakeSlot> overdue,
        List<IntakeSlot> today,
        List<IntakeSlot> asNeeded,
        List<IntakeSlot> upcoming,
      }) days,
    ) choose,
  ) =>
      preferences.inOwnDay(
        () => [
          for (final slot in choose(splitByDay(
            SlotsBuilder(intakes, schedules, states.regimenOf).intakeSlots(),
            scheduleOrder: [for (final it in schedules.schedules) it.id],
          )))
            (diary: this, slot: slot),
        ],
      );

  List<DoseOf> get overdueDoses => _dosesOf((days) => days.overdue);

  List<DoseOf> get todaysDoses => _dosesOf((days) => days.today);

  Map<IntakeSlot, List<IntakeSlot>> dueTogether(List<DoseOf> doses) =>
      preferences.inOwnDay(
        () => [for (final dose in doses) dose.slot].dueTogether(manager),
      );

  bool get hasDoseDue =>
      overdueDoses.isNotEmpty ||
      preferences.inOwnDay(
        () => todaysDoses.any(
          (it) => switch (it.slot.status) {
            ScheduleStatus.taken ||
            ScheduleStatus.skipped ||
            ScheduleStatus.todayEarly =>
              false,
            _ => switch (it.slot.time) {
                final time? =>
                  !it.slot.date.toDateTimeAt(time).isAfter(clock.now()),
                null => true,
              },
          },
        ),
      );
}

/// @agent claude-opus-5-6
class DoseOfPerson extends StatelessWidget {
  final DoseOf dose;

  DoseOfPerson(this.dose)
      : super(
          key: ValueKey((
            dose.diary.person,
            dose.slot.schedule.id,
            dose.slot.date,
            dose.slot.time,
          )),
        );

  @override
  Widget build(BuildContext context) => _InDiary(
        dose.diary,
        builder: (person) => IntakeTile(dose.slot, person: person),
      );
}

/// @agent claude-opus-5-6
class DosesOfPersonTogether extends StatelessWidget {
  final PersonalDiary diary;
  final List<IntakeSlot> slots;

  DosesOfPersonTogether(this.diary, this.slots)
      : super(key: ValueKey((diary.person, slots.last.date, slots.last.time)));

  @override
  Widget build(BuildContext context) => _InDiary(
        diary,
        builder: (person) => TakeTogetherTile(slots, person: person),
      );
}

/// @agent claude-opus-5-6
class _InDiary extends StatelessWidget {
  final PersonalDiary diary;
  final Widget Function(String? person) builder;

  const _InDiary(this.diary, {required this.builder});

  @override
  Widget build(BuildContext context) => MultiProvider(
        key: ObjectKey(diary),
        providers: diary.providers,
        child: builder(
          context.watch<Household>().personOf(diary.person)?.localizedName,
        ),
      );
}

/// @agent claude-opus-5-6
class DueForOthers extends StatelessWidget {
  const DueForOthers({super.key});

  @override
  Widget build(BuildContext context) {
    final household = context.watch<Household>();
    final person = context.watch<PreferencesService>().person;
    final others = [
      for (final diary in household.diaries)
        if (diary.person != person) diary,
    ];
    return DiariesBuilder(
      diaries: others,
      builder: (context) {
        final names = [
          for (final diary in others)
            if (!diary.isLoading && diary.hasDoseDue)
              household.personOf(diary.person)?.localizedName,
        ].nonNulls;
        if (names.isEmpty) return const SizedBox.shrink();
        return M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 4),
          color: Theme.of(context).colorScheme.surface,
          children: [
            TappableListTile(
              key: const ValueKey('dueForOthers'),
              leading: const Icon(Symbols.group_rounded),
              title: t.dueForOthers(names: names.join(', ')),
              subtitle: t.showEverybody,
              onTap: () => household.show(person, withEverybody: true),
            ),
          ],
        );
      },
    );
  }
}
