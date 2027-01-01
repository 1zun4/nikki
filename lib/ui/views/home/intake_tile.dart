// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Lesley Caramella "vani11agirl"
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/intake_slot.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/date_l10n.dart';
import 'package:mona/i18n/helpers/dose_history_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/schedule_state_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/extensions/dose_state_look.dart';
import 'package:mona/ui/extensions/narrow_screen.dart';
import 'package:mona/ui/views/home/dose_answers.dart';
import 'package:mona/ui/widgets/schedule_dot.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class IntakeTile extends StatelessWidget {
  const IntakeTile(this.slot, {super.key, this.person});

  final IntakeSlot slot;
  final String? person;

  MedicationSchedule get schedule => slot.schedule;
  ScheduleStatus get status => slot.status;

  void _openPage(BuildContext context) => context.openDose(
        schedule,
        date: slot.date,
        time: slot.time,
        intake: slot.intake,
      );

  @override
  Widget build(BuildContext context) => context
      .watch<PreferencesService>()
      .inOwnDay(() => _buildInOwnDay(context));

  Widget _buildInOwnDay(BuildContext context) {
    final theme = Theme.of(context);
    final medicationIntakeProvider = context.watch<MedicationIntakeProvider>();
    final supplyItemProvider = context.watch<SupplyItemProvider>();
    final preferencesService = context.watch<PreferencesService>();
    final mealTiming =
        context.watchOrNull<ScheduleStateProvider>()?.mealTimingOf(schedule.id);
    final now = clock.now();
    final isOpen = switch (status) {
      ScheduleStatus.taken ||
      ScheduleStatus.skipped ||
      ScheduleStatus.upcoming =>
        false,
      _ => true,
    };
    final canQuickTake = isOpen &&
        MedicationIntakeManager(
          medicationIntakeProvider,
          supplyItemProvider,
          preferencesService,
        ).canQuickTake(schedule, dose: slot.dose);

    final viewModel = IntakeTileViewModel(
      schedule: schedule,
      status: status,
      slotTime: slot.time,
      date: slot.date,
      dose: slot.dose,
      draw: slot.draw,
      intakeProvider: medicationIntakeProvider,
      supplyProvider: supplyItemProvider,
      now: now,
      languageTag: context.intlLanguageTag,
      context: context,
      mealTiming: mealTiming,
      skipped: slot.skipped,
    );

    final takeButton = canQuickTake
        ? IconButton(
            key: slot.time == null
                ? ValueKey('quickTake_${schedule.id}')
                : ValueKey(
                    'quickTake_${schedule.id}_${slot.time!.hour}_${slot.time!.minute}',
                  ),
            tooltip: t.enterAsTaken(name: schedule.nameFor(person)),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(
              Symbols.check_circle_rounded,
              color: theme.colorScheme.primary,
            ),
            onPressed: () => context.takeDose(slot, person: person),
          )
        : null;
    final skipButton = isOpen && status != ScheduleStatus.asNeeded
        ? IconButton(
            key: ValueKey([
              'skip',
              schedule.id,
              if (slot.time case final time?) ...[time.hour, time.minute],
              if (status == ScheduleStatus.overdue) slot.date.day,
            ].join('_')),
            tooltip: t.skipDoseOf(name: schedule.nameFor(person)),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(
              Symbols.skip_next_rounded,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            onPressed: () => context.skipDose(
              schedule,
              date: slot.date,
              time: slot.time,
              person: person,
            ),
          )
        : null;
    final buttons = [skipButton, takeButton].nonNulls.toList();
    final isNarrow = context.isNarrow;
    final buttonRow = buttons.isEmpty
        ? null
        : Row(mainAxisSize: MainAxisSize.min, children: buttons);

    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        onTap: () => _openPage(context),
        leading: viewModel.tileIcon,
        trailing: isNarrow ? null : buttonRow,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (person case final person?)
              Row(
                children: [
                  const Icon(Symbols.person_rounded, size: 16),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(person, style: theme.textTheme.labelLarge),
                  ),
                ],
              ),
            if (viewModel.scheduledText != null)
              Text(
                viewModel.scheduledText!,
                style: theme.textTheme.labelMedium,
              ),
            DottedText(
              colors: context.colorsOf(schedule.id),
              child: Text(
                schedule.name,
                style: theme.textTheme.titleMedium,
              ),
            ),
          ],
        ),
        subtitle: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (status != ScheduleStatus.upcoming) Text(viewModel.intakeInfo),
            if (viewModel.warningText != null)
              Text.rich(
                TextSpan(
                  children: [
                    WidgetSpan(
                      child: Icon(
                        Symbols.error_outline_rounded,
                        size: 16,
                      ),
                    ),
                    const TextSpan(text: " "),
                    TextSpan(text: viewModel.warningText!),
                  ],
                ),
              ),
            if (isNarrow && buttonRow != null)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: buttonRow,
              ),
          ],
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class IntakeTileViewModel {
  IntakeTileViewModel({
    required this.schedule,
    required this.status,
    required this.slotTime,
    required this.date,
    required this.dose,
    this.draw,
    required this.intakeProvider,
    required this.supplyProvider,
    required this.now,
    required this.languageTag,
    required this.context,
    this.mealTiming,
    this.skipped,
  });

  final MedicationSchedule schedule;
  final ScheduleStatus status;
  final TimeOfDay? slotTime;
  final Date date;
  final Decimal dose;
  final String? draw;
  final MedicationIntakeProvider intakeProvider;
  final SupplyItemProvider supplyProvider;
  final DateTime now;
  final String languageTag;
  final BuildContext context;
  final MealTiming? mealTiming;
  final SkippedDose? skipped;

  bool get _isDailySlot => slotTime != null;

  Date? get lastTaken =>
      intakeProvider.getLastIntakeLocalDateForSchedule(schedule.id);

  int get dateDifference => date.daysAwayFromToday;

  int? get daysSinceLastTaken => lastTaken?.daysAwayFromToday;

  String get intakeInfo {
    if (status == ScheduleStatus.taken) {
      return t.taken;
    }
    if (skipped case final skipped?) return skipped.localizedSummary;

    final parts = [
      if (dose > Decimal.zero)
        schedule.molecule.localizedAmount(dose, schedule.dosingBasis),
      schedule.molecule.localizedNameWithEster(schedule.ester),
      if (_drawFromVial case final draw?)
        draw.localizedHint
      else if (draw != null && !_hasLinkedSupply)
        t.drawAmount(draw: draw!),
      if (mealTiming != null) mealTiming!.localizedName,
    ];
    return parts.join(' • ');
  }

  MedicationIntakeManager get _manager => MedicationIntakeManager(
        intakeProvider,
        supplyProvider,
        context.read<PreferencesService>(),
      );

  Draw? get _drawFromVial => _manager.drawOf(schedule, dose);

  bool get _hasLinkedSupply =>
      _manager.suggestMedicationItem(schedule: schedule) != null;

  String _inDays(int count) =>
      count == 1 ? t.tomorrow : t.inDaysCount(count: count);

  String? get scheduledText {
    if (status == ScheduleStatus.upcoming) {
      final formatted = date.format(DateFormat.MMMMd(languageTag));
      return "$formatted - ${_inDays(dateDifference)}";
    }

    if (_isDailySlot) {
      final time = slotTime!.format(context);
      return status == ScheduleStatus.overdue
          ? "$time - ${localizedDaysAgo(dateDifference)}"
          : time;
    }

    switch (status) {
      case ScheduleStatus.today:
      case ScheduleStatus.todayOverdue:
      case ScheduleStatus.todayEarly:
      case ScheduleStatus.taken:
      case ScheduleStatus.skipped:
        return null;

      case ScheduleStatus.overdue:
        final formatted = date.format(DateFormat.MMMMd(languageTag));
        return "$formatted - ${localizedDaysAgo(dateDifference)}";

      case _:
        return null;
    }
  }

  String? get warningText {
    switch (status) {
      case ScheduleStatus.today:
      case ScheduleStatus.upcoming:
      case ScheduleStatus.taken:
      case ScheduleStatus.skipped:
      case ScheduleStatus.overdue:
      case ScheduleStatus.asNeeded:
        return null;

      case ScheduleStatus.todayEarly:
      case ScheduleStatus.todayOverdue:
        if (lastTaken == null) {
          return t.neverTakenYet;
        }

        final formatted = lastTaken!.format(DateFormat.MMMd(languageTag));
        return "${t.lastTaken} ${localizedDaysAgo(daysSinceLastTaken!)} ($formatted)";
    }
  }

  Widget get tileIcon {
    final theme = Theme.of(context);

    if (status == ScheduleStatus.taken) {
      return const DoseStateAvatar(DoseState.taken);
    }

    if (skipped case final skipped?) return DoseStateAvatar(skipped.state);

    if (status == ScheduleStatus.upcoming) {
      return CircleAvatar(
        backgroundColor: theme.colorScheme.secondaryContainer,
        child: Text(
          dateDifference.toString(),
          style: TextStyle(
            color: theme.colorScheme.onSecondaryContainer,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    if (status == ScheduleStatus.asNeeded) {
      return CircleAvatar(
        backgroundColor: theme.colorScheme.secondaryContainer,
        child: Icon(
          schedule.administrationRoute.icon,
          color: theme.colorScheme.onSecondaryContainer,
        ),
      );
    }

    final icon = status == ScheduleStatus.today ||
            status == ScheduleStatus.todayOverdue ||
            status == ScheduleStatus.todayEarly
        ? schedule.administrationRoute.icon
        : Symbols.schedule_rounded;

    final isFuture = _isDailySlot && date.toDateTimeAt(slotTime!).isAfter(now);

    final backgroundColor = isFuture
        ? theme.colorScheme.secondaryContainer
        : theme.colorScheme.primaryContainer;

    final iconColor = isFuture
        ? theme.colorScheme.onSecondaryContainer
        : theme.colorScheme.onPrimaryContainer;

    return CircleAvatar(
      backgroundColor: backgroundColor,
      child: Icon(
        icon,
        color: iconColor,
      ),
    );
  }
}
