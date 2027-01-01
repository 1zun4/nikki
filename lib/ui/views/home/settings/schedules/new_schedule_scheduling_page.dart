// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/controllers/schedule_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/settings/schedules/scheduling_fields.dart';
import 'package:mona/ui/widgets/coming_doses_card.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/meal_timing_picker.dart';
import 'package:mona/ui/widgets/schedule_facts_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class NewScheduleSchedulingPage extends StatefulWidget {
  final String name;
  final Decimal dose;
  final Molecule molecule;
  final AdministrationRoute administrationRoute;
  final Ester? ester;
  final Date startDate;
  final DosingBasis dosingBasis;
  final DoseUnit? displayUnit;
  final Date? endDate;
  final bool reminderOnly;
  final String? draw;
  final int? siteGroup;
  final String? note;
  final InjectionType? injectionType;
  final ScheduleColor? color;

  const NewScheduleSchedulingPage({
    super.key,
    required this.name,
    required this.dose,
    required this.molecule,
    required this.administrationRoute,
    required this.startDate,
    required this.dosingBasis,
    this.ester,
    this.displayUnit,
    this.endDate,
    this.reminderOnly = false,
    this.draw,
    this.siteGroup,
    this.note,
    this.injectionType,
    this.color,
  });

  @override
  State<NewScheduleSchedulingPage> createState() =>
      _NewScheduleSchedulingPageState();
}

/// @agent claude-opus-5-6
class _NewScheduleSchedulingPageState extends State<NewScheduleSchedulingPage> {
  SchedulingStrategy? _scheduling;
  MealTiming? _mealTiming;
  bool _isSaving = false;

  late final MedicationSchedule _draft = MedicationSchedule(
    name: widget.name,
    dose: widget.dose,
    scheduling: const AsNeededSchedule(),
    startDate: widget.startDate,
    molecule: widget.molecule,
    administrationRoute: widget.administrationRoute,
    ester: widget.ester,
    dosingBasis: widget.dosingBasis,
  );

  Regimen _regimenFor(MedicationSchedule schedule) => Regimen(
        schedule,
        state: ScheduleState(
          scheduleId: schedule.id,
          mealTiming: _mealTiming,
          endDate: widget.endDate,
          reminderOnly: widget.reminderOnly,
          draw: widget.draw,
          siteGroup: widget.siteGroup,
          note: widget.note,
          injectionType: widget.injectionType,
          color: widget.color,
        ),
      );

  void _closeAll() {
    Navigator.of(context, rootNavigator: true).pop();
  }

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
  }

  Future<void> _store(SchedulingStrategy scheduling) async {
    final regimen = _regimenFor(_draft.copyWith(
      id: clock.now().millisecondsSinceEpoch,
      scheduling: scheduling,
    ));
    final manager = ScheduleManager(
      context.read<MedicationScheduleProvider>(),
      context.readOrNull<ScheduleStateProvider>(),
    );
    final intakes = context.readOrNull<MedicationIntakeProvider>();
    final supplies = context.readOrNull<SupplyItemProvider>();
    final preferences = context.readOrNull<PreferencesService>();
    if (widget.displayUnit != null && preferences != null) {
      await preferences.setCompoundDisplayUnit(
        widget.molecule,
        widget.displayUnit!,
      );
    }
    await manager.add(regimen.schedule, regimen.state);

    final past = regimen.dosesBetween(widget.startDate, Date.today()).length;
    if (past > 0 &&
        mounted &&
        intakes != null &&
        supplies != null &&
        preferences != null &&
        await _wantsPastDoses(past)) {
      await MedicationIntakeManager(intakes, supplies, preferences)
          .addPastDoses(regimen, before: Date.today());
    }

    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
  }

  Future<bool> _wantsPastDoses(int count) async =>
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(t.pastDosesQuestion),
          content: Text(t.pastDosesExplanation(
            count: count,
            date: widget.startDate
                .format(DateFormat.yMMMd(context.intlLanguageTag)),
          )),
          actions: [
            TextButton(
              key: const ValueKey('noPastDoses'),
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(t.noPastDoses),
            ),
            TextButton(
              key: const ValueKey('addPastDoses'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(t.addPastDoses),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    return ModelForm(
      title: widget.name,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('newScheduleSave'),
      isFormValid: _scheduling != null,
      saveChanges: _save,
      closeAll: _closeAll,
      fields: <Widget>[
        SchedulingFields(
          initial: null,
          schedule: _draft,
          unit: widget.displayUnit,
          hasAmounts: !widget.reminderOnly,
          draw: widget.draw,
          onChanged: (scheduling) => setState(() => _scheduling = scheduling),
        ),
        if (_scheduling case final scheduling?)
          ComingDosesCard(
            regimen: _regimenFor(_draft.copyWith(scheduling: scheduling)),
            unit: widget.displayUnit,
          ),
        FormSpacer(),
        MealTimingPicker(
          value: _mealTiming,
          onChanged: (timing) => setState(() => _mealTiming = timing),
        ),
        ScheduleFactsCard(
          molecule: widget.molecule,
          route: widget.administrationRoute,
          injectionType: widget.injectionType,
        ),
      ],
    );
  }
}
