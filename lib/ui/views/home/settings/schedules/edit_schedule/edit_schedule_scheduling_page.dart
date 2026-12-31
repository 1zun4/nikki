// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:flutter/material.dart';
import 'package:mona/controllers/schedule_manager.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/home/settings/schedules/scheduling_fields.dart';
import 'package:mona/ui/widgets/coming_doses_card.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/meal_timing_picker.dart';
import 'package:mona/ui/widgets/schedule_facts_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class EditScheduleSchedulingPage extends StatefulWidget {
  final MedicationSchedule schedule;

  const EditScheduleSchedulingPage({super.key, required this.schedule});

  @override
  State<EditScheduleSchedulingPage> createState() =>
      _EditScheduleSchedulingPageState();
}

/// @agent claude-opus-5-6
class _EditScheduleSchedulingPageState
    extends State<EditScheduleSchedulingPage> {
  late final Regimen _regimen = context.regimenOf(widget.schedule);
  late SchedulingStrategy? _scheduling = widget.schedule.scheduling;
  late MealTiming? _mealTiming = _regimen.state.mealTiming;
  bool _isSaving = false;

  Future<void> _save() async {
    final scheduling = _scheduling;
    if (scheduling == null || _isSaving) return;

    _isSaving = true;
    try {
      await _store(scheduling);
    } catch (_) {
      _isSaving = false;
      rethrow;
    }
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _store(SchedulingStrategy scheduling) => ScheduleManager(
        context.read<MedicationScheduleProvider>(),
        context.readOrNull<ScheduleStateProvider>(),
      ).change(
        _regimen,
        schedule: widget.schedule.copyWith(scheduling: scheduling),
        state: _regimen.state.copyWith(mealTiming: () => _mealTiming),
      );

  @override
  Widget build(BuildContext context) {
    return ModelForm(
      title: widget.schedule.name,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('editSchedulingSave'),
      isFormValid: _scheduling != null,
      saveChanges: _save,
      fields: <Widget>[
        SchedulingFields(
          initial: widget.schedule.scheduling,
          schedule: widget.schedule,
          unit: null,
          hasAmounts: !_regimen.state.reminderOnly,
          draw: _regimen.state.draw,
          onChanged: (scheduling) => setState(() => _scheduling = scheduling),
        ),
        if (_scheduling case final scheduling?)
          ComingDosesCard(
            regimen: Regimen(
              widget.schedule.copyWith(scheduling: scheduling),
              state: _regimen.state,
              changes: _regimen.changes,
            ),
          ),
        FormSpacer(),
        MealTimingPicker(
          value: _mealTiming,
          onChanged: (timing) => setState(() => _mealTiming = timing),
        ),
        ScheduleFactsCard(
          molecule: widget.schedule.molecule,
          route: widget.schedule.administrationRoute,
          excludeScheduleId: widget.schedule.id,
        ),
      ],
    );
  }
}
