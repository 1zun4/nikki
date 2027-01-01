// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/schedule_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/settings/schedules/edit_schedule/edit_schedule_scheduling_page.dart';
import 'package:mona/ui/views/home/settings/schedules/end_date_tile.dart';
import 'package:mona/ui/widgets/compound_picker_field.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/dose_unit_picker.dart';
import 'package:mona/ui/widgets/dosing_basis_field.dart';
import 'package:mona/ui/widgets/dropdowns/administration_route_dropdown.dart';
import 'package:mona/ui/widgets/dropdowns/ester_dropdown.dart';
import 'package:mona/ui/widgets/forms/form_date_field.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/injection_type_picker.dart';
import 'package:mona/ui/widgets/schedule_color_picker.dart';
import 'package:mona/ui/widgets/schedule_facts_card.dart';
import 'package:mona/ui/widgets/site_rotation_card.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class EditScheduleMainInfoPage extends StatefulWidget {
  final MedicationSchedule schedule;

  EditScheduleMainInfoPage({required this.schedule});

  @override
  State<EditScheduleMainInfoPage> createState() =>
      _EditScheduleMainInfoPageState();
}

/// @agent claude-opus-5-6
class _EditScheduleMainInfoPageState extends State<EditScheduleMainInfoPage> {
  late TextEditingController _nameController;
  late TextEditingController _doseController;
  late Molecule _molecule;
  late DoseUnit _displayUnit;
  late Decimal _storedDose;
  bool _doseEdited = false;
  late AdministrationRoute _administrationRoute;
  late Ester? _ester;
  late DosingBasis _dosingBasis;
  late Date _startDate;
  late Date? _endDate;
  late bool _reminderOnly;
  late int? _siteGroup;
  late InjectionType? _injectionType;
  late ScheduleColor? _color;
  late final TextEditingController _drawController;
  late final TextEditingController _noteController;
  late PreferencesService _preferencesService;
  late MedicationScheduleProvider _medicationScheduleProvider;

  String? get _nameError =>
      MedicationSchedule.validateName(_nameController.text);
  String? get _doseError =>
      MedicationSchedule.validateDose(_doseController.text);
  String? get _moleculeError => MedicationSchedule.validateMolecule(_molecule);
  String? get _administrationRouteError =>
      MedicationSchedule.validateAdministrationRoute(_administrationRoute);
  String? get _startDateError =>
      MedicationSchedule.validateStartDate(_startDate);
  String? get _esterError {
    final validator =
        MedicationSchedule.esterValidator(_molecule, _administrationRoute);
    return validator(_ester);
  }

  bool get _isFormValid =>
      _nameError == null &&
      (_reminderOnly || _doseError == null) &&
      _moleculeError == null &&
      _administrationRouteError == null &&
      _esterError == null &&
      _startDateError == null &&
      !(_endDate?.isBefore(_startDate) ?? false);

  bool get _useEsterField =>
      _molecule == KnownMolecules.estradiol &&
      _administrationRoute == AdministrationRoute.injection;

  bool get _usesDraw =>
      !_reminderOnly && _administrationRoute == AdministrationRoute.injection;

  bool get _supportsReleaseRate =>
      supportsReleaseRate(_molecule, _administrationRoute);

  void _onMoleculeChanged(Molecule? molecule) {
    if (molecule != null && molecule != _molecule) {
      final unitBefore =
          _molecule.localizedDisplayUnit(_dosingBasis, unit: _displayUnit);
      setState(() {
        _displayUnit = molecule.unitFor(
          typed: _doseController.text.isEmpty ? null : _displayUnit,
        );
        _molecule = molecule;
        if (!_useEsterField) {
          _ester = null;
        }

        if (!_supportsReleaseRate) {
          _dosingBasis = DosingBasis.mass;
        }

        if (unitBefore !=
            molecule.localizedDisplayUnit(
              _dosingBasis,
              unit: _displayUnit,
            )) {
          _doseController.clear();
        }
        _doseEdited = true;
        final entered = _doseController.text.toDecimalOrNull;
        if (entered != null) {
          _storedDose = molecule.toStoredAmount(
            entered,
            _dosingBasis,
            unit: _displayUnit,
          );
        }
      });
    }
  }

  void _onUnitChanged(DoseUnit next) {
    if (next == _displayUnit) return;
    setState(() {
      _displayUnit = next;
      if (_doseController.text.isEmpty) return;
      _doseController.text = _molecule.localizedAmountNumber(
        _storedDose,
        _dosingBasis,
        unit: next,
      );
    });
  }

  void _onDoseChanged() {
    final entered = _doseController.text.toDecimalOrNull;
    setState(() {
      if (entered != null) {
        _doseEdited = true;
        _storedDose = _molecule.toStoredAmount(
          entered,
          _dosingBasis,
          unit: _displayUnit,
        );
      }
    });
  }

  void _onAdministrationRouteChanged(AdministrationRoute? administrationRoute) {
    if (administrationRoute != null) {
      setState(() {
        _administrationRoute = administrationRoute;

        if (!_useEsterField) {
          _ester = null;
        }

        if (!_supportsReleaseRate) {
          _dosingBasis = DosingBasis.mass;
        }
      });
      _onDoseChanged();
    }
  }

  void _onEsterChanged(Ester? ester) {
    if (ester != null) {
      setState(() {
        _ester = ester;
      });
    }
  }

  void _onDosingBasisChanged(DosingBasis? dosingBasis) {
    if (dosingBasis != null) {
      _dosingBasis = dosingBasis;
      _onDoseChanged();
    }
  }

  bool _keepsOldUnit(MedicationSchedule before) {
    String? unitOf(Molecule molecule, DosingBasis basis) =>
        basis == DosingBasis.mass ? molecule.massUnit : molecule.rateUnit;
    return before.scheduling.hasOwnAmounts &&
        unitOf(before.molecule, before.dosingBasis) !=
            unitOf(_molecule,
                _supportsReleaseRate ? _dosingBasis : DosingBasis.mass);
  }

  void _refresh() => setState(() {});

  Future<void> _saveSchedule() async {
    if (!_isFormValid) return;
    if (!mounted) return;

    final originalSchedule =
        _medicationScheduleProvider.getScheduleById(widget.schedule.id) ??
            widget.schedule;
    final dosingBasis = _supportsReleaseRate ? _dosingBasis : DosingBasis.mass;
    if (dosingBasis == DosingBasis.mass && _molecule.isConvertibleMass) {
      await _preferencesService.setCompoundDisplayUnit(
        _molecule,
        _displayUnit,
      );
    }
    if (!mounted) return;
    final storedDose = _doseEdited && !_reminderOnly
        ? _molecule.toStoredAmount(
            _doseController.text.toDecimal,
            dosingBasis,
            unit: _displayUnit,
          )
        : _storedDose;
    final updatedSchedule = originalSchedule.copyWith(
      name: _nameController.text,
      dose: storedDose,
      molecule: _molecule,
      administrationRoute: _administrationRoute,
      ester: _useEsterField ? _ester : null,
      startDate: _startDate,
      dosingBasis: dosingBasis,
    );
    final regimen = context.regimenOf(originalSchedule);
    final draw = _drawController.text.trim();
    final note = _noteController.text.trim();
    ScheduleManager(
      _medicationScheduleProvider,
      context.readOrNull<ScheduleStateProvider>(),
    ).change(
      regimen,
      schedule: updatedSchedule,
      state: regimen.state.copyWith(
        endDate: () => _endDate,
        reminderOnly: _reminderOnly,
        draw: () => _usesDraw && draw.isNotEmpty ? draw : null,
        siteGroup: () =>
            _administrationRoute.usesPlacements ? _siteGroup : null,
        note: () => note.isEmpty ? null : note,
        color: () => _color,
        injectionType: () =>
            _administrationRoute == AdministrationRoute.injection
                ? _injectionType
                : null,
      ),
    );

    Navigator.pop(context, updatedSchedule);
  }

  Future<void> _confirmDelete() async {
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deleteSchedule(name: widget.schedule.name),
      content: t.deleteScheduleHint,
    );

    if (confirmed != true) return;
    await _medicationScheduleProvider.deleteSchedule(widget.schedule);
    if (mounted) Navigator.pop(context);
  }

  @override
  void initState() {
    super.initState();
    _medicationScheduleProvider =
        Provider.of<MedicationScheduleProvider>(context, listen: false);
    _preferencesService =
        Provider.of<PreferencesService>(context, listen: false);
    _molecule = widget.schedule.molecule;
    _displayUnit = _molecule.displayDoseUnit() ?? DoseUnit.mg;
    _storedDose = widget.schedule.dose;
    _administrationRoute = widget.schedule.administrationRoute;
    _ester = widget.schedule.ester;
    _dosingBasis = widget.schedule.dosingBasis;
    _startDate = widget.schedule.startDate;
    final state = context.regimenOf(widget.schedule).state;
    _endDate = state.endDate;
    _reminderOnly = state.reminderOnly;
    _siteGroup = state.siteGroup;
    _injectionType = state.injectionType;
    _color = state.color;
    _drawController = TextEditingController(text: state.draw ?? '');
    _noteController = TextEditingController(text: state.note);
    _nameController = TextEditingController(text: widget.schedule.name);
    _doseController = TextEditingController(
      text: _molecule.localizedAmountNumber(
        _storedDose,
        _dosingBasis,
        unit: _displayUnit,
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _doseController.dispose();
    _drawController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheduleProvider = context.watch<MedicationScheduleProvider>();
    final currentSchedule =
        scheduleProvider.getScheduleById(widget.schedule.id) ?? widget.schedule;
    context.watchOrNull<ScheduleStateProvider>();
    final regimen = context.regimenOf(currentSchedule);
    final keepsOldUnit = _keepsOldUnit(currentSchedule);
    final amountIsInSteps = currentSchedule.scheduling.isTitration;

    return ModelForm(
      title: t.editSchedule,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('editScheduleSave'),
      deleteButtonKey: const ValueKey('editScheduleDelete'),
      isFormValid: _isFormValid && !keepsOldUnit,
      saveChanges: _saveSchedule,
      onDelete: _confirmDelete,
      fields: [
        FormTextField(
          controller: _nameController,
          label: t.name,
          fieldKey: const ValueKey('editScheduleName'),
          onChanged: _refresh,
          inputType: TextInputType.text,
          errorText: _nameError,
        ),
        FormSpacer(),
        CompoundPickerField(
          value: _molecule,
          onChanged: _onMoleculeChanged,
          label: t.molecule,
        ),
        FormDropdownField<AdministrationRoute>(
          value: _administrationRoute,
          items: administrationRouteDropdownMenuItems(),
          onChanged: _onAdministrationRouteChanged,
          label: t.adminRoute,
        ),
        if (_administrationRoute == AdministrationRoute.injection)
          InjectionTypePicker(
            value: _injectionType,
            onChanged: (type) => setState(() => _injectionType = type),
          ),
        if (_useEsterField)
          FormDropdownField<Ester>(
            value: _ester,
            items: esterDropdownMenuItems(),
            onChanged: _onEsterChanged,
            label: t.ester,
          ),
        if (_administrationRoute.usesPlacements &&
            context.readOrNull<ScheduleStateProvider>() != null)
          SiteRotationCard(
            route: _administrationRoute,
            siteGroup: _siteGroup,
            onChanged: (group) => setState(() => _siteGroup = group),
          ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            SwitchTile(
              key: const ValueKey('reminderOnlySwitch'),
              title: t.reminderOnly,
              subtitle: t.reminderOnlyDescription,
              value: _reminderOnly,
              onChanged: (value) => setState(() => _reminderOnly = value),
            ),
          ],
        ),
        if (!_reminderOnly)
          DoseUnitPicker(
            molecule: _molecule,
            dosingBasis: _dosingBasis,
            selectedUnit: _displayUnit,
            onUnitChanged: _onUnitChanged,
          ),
        if (keepsOldUnit)
          FormInfoText(
            key: const ValueKey('ownAmountsKeepUnit'),
            infoText: t.ownAmountsKeepUnit,
          ),
        if (amountIsInSteps && !_reminderOnly)
          FormInfoText(infoText: t.amountIsInSteps),
        if (!amountIsInSteps && !_reminderOnly)
          FormTextField(
            controller: _doseController,
            label: t.amount,
            onChanged: _onDoseChanged,
            inputType: TextInputType.numberWithOptions(decimal: true),
            suffixText: _molecule.localizedDisplayUnit(
              _dosingBasis,
              unit: _displayUnit,
            ),
            errorText: _doseError,
            regexFormatter: RegexPatterns.floatNumber,
          ),
        if (_usesDraw && !amountIsInSteps) ...[
          FormTextField(
            controller: _drawController,
            label: t.draw,
            onChanged: _refresh,
            inputType: TextInputType.text,
          ),
          FormInfoText(infoText: t.drawHint),
        ],
        if (!_reminderOnly)
          DosingBasisField(
            molecule: _molecule,
            route: _administrationRoute,
            value: _dosingBasis,
            onChanged: _onDosingBasisChanged,
          ),
        FormSpacer(),
        FormDateField(
          date: _startDate,
          label: t.startDate,
          errorText: _startDateError,
          onChanged: (date) => setState(() => _startDate = date),
        ),
        EndDateTile(
          endDate: _endDate,
          startDate: _startDate,
          onChanged: (date) => setState(() => _endDate = date),
        ),
        FormTextField(
          controller: _noteController,
          label: t.notes,
          fieldKey: const ValueKey('editScheduleNote'),
          onChanged: _refresh,
          inputType: TextInputType.multiline,
          multiline: true,
        ),
        FormSpacer(),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: EdgeInsets.symmetric(vertical: 8),
          children: [
            TappableListTile(
              key: const ValueKey('editScheduleSchedulingTile'),
              title: t.scheduling,
              fitsTitle: true,
              subtitle: regimen.localizedFrequency,
              leading: Icon(Symbols.event_repeat_rounded),
              trailing: Icon(Symbols.chevron_right_rounded),
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (context) => EditScheduleSchedulingPage(
                    schedule: currentSchedule,
                  ),
                ));
              },
            ),
          ],
        ),
        ScheduleColorPicker(
          value: _color,
          onChanged: (color) => setState(() => _color = color),
        ),
        ScheduleFactsCard(
          molecule: _molecule,
          route: _administrationRoute,
          excludeScheduleId: currentSchedule.id,
          injectionType: _injectionType,
        ),
      ],
    );
  }
}
