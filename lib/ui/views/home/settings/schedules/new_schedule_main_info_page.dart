// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/settings/schedules/end_date_tile.dart';
import 'package:mona/ui/views/home/settings/schedules/new_schedule_scheduling_page.dart';
import 'package:mona/ui/widgets/compound_picker_field.dart';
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
import 'package:mona/ui/widgets/site_rotation_card.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class NewScheduleMainInfoPage extends StatefulWidget {
  const NewScheduleMainInfoPage({super.key});

  @override
  State<NewScheduleMainInfoPage> createState() =>
      _NewScheduleMainInfoPageState();
}

/// @agent claude-opus-5-6
class _NewScheduleMainInfoPageState extends State<NewScheduleMainInfoPage> {
  late TextEditingController _nameController;
  late TextEditingController _doseController;
  Molecule? _molecule;
  DoseUnit _displayUnit = DoseUnit.mg;
  Decimal? _storedDose;
  String? _autoFilledName;
  AdministrationRoute? _administrationRoute;
  Ester? _ester;
  DosingBasis _dosingBasis = DosingBasis.mass;
  late Date _startDate;
  Date? _endDate;
  bool _reminderOnly = false;
  int? _siteGroup;
  InjectionType? _injectionType;
  ScheduleColor? _color;
  final _drawController = TextEditingController();
  final _noteController = TextEditingController();
  late PreferencesService _preferencesService;

  String? get _nameError =>
      MedicationSchedule.validateName(_nameController.text);
  String? get _doseError =>
      MedicationSchedule.validateDose(_doseController.text);
  String? get _moleculeError => MedicationSchedule.validateMolecule(_molecule);
  String? get _administrationRouteError =>
      MedicationSchedule.validateAdministrationRoute(_administrationRoute);
  String? get _esterError {
    final validator =
        MedicationSchedule.esterValidator(_molecule, _administrationRoute);
    return validator(_ester);
  }

  String? get _startDateError =>
      MedicationSchedule.validateStartDate(_startDate);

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

  bool get _supportsReleaseRate {
    final molecule = _molecule;
    final route = _administrationRoute;
    return molecule != null &&
        route != null &&
        supportsReleaseRate(molecule, route);
  }

  void _onMoleculeChanged(Molecule? molecule) {
    if (molecule != null && molecule != _molecule) {
      final unitBefore =
          _molecule?.localizedDisplayUnit(_dosingBasis, unit: _displayUnit);
      setState(() {
        _displayUnit = molecule.unitFor(
          typed: _doseController.text.isEmpty || _molecule == null
              ? null
              : _displayUnit,
        );
        _molecule = molecule;
        final compound = _preferencesService.compoundFor(molecule);
        final currentName = _nameController.text.trim();
        if (currentName.isEmpty || currentName == _autoFilledName) {
          final filled = molecule.localizedName;
          _nameController.text = filled;
          _autoFilledName = filled;
        }
        if (_administrationRoute == null &&
            (compound?.category == CompoundCategory.vitamin ||
                (compound?.isTablet ?? false))) {
          _administrationRoute = AdministrationRoute.oral;
        }
        if (!_useEsterField) {
          _ester = null;
        }
        if (!_supportsReleaseRate) {
          _dosingBasis = DosingBasis.mass;
        }
        if (unitBefore != null &&
            unitBefore !=
                molecule.localizedDisplayUnit(
                  _dosingBasis,
                  unit: _displayUnit,
                )) {
          _doseController.clear();
        }
        final entered = _doseController.text.toDecimalOrNull;
        _storedDose = entered == null
            ? null
            : molecule.toStoredAmount(
                entered,
                _dosingBasis,
                unit: _displayUnit,
              );
      });
    }
  }

  void _onUnitChanged(DoseUnit next) {
    final molecule = _molecule;
    if (molecule == null || next == _displayUnit) return;
    setState(() {
      _displayUnit = next;
      if (_storedDose != null) {
        _doseController.text = molecule.localizedAmountNumber(
          _storedDose!,
          _dosingBasis,
          unit: next,
        );
      }
    });
  }

  void _onDoseChanged() {
    final molecule = _molecule;
    final entered = _doseController.text.toDecimalOrNull;
    setState(() {
      _storedDose = molecule == null || entered == null
          ? null
          : molecule.toStoredAmount(
              entered,
              _dosingBasis,
              unit: _displayUnit,
            );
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

  void _refresh() {
    setState(() {});
  }

  void _next() {
    final name = _nameController.text;
    final molecule = _molecule!;
    final draw = _drawController.text.trim();
    final note = _noteController.text.trim();
    final Decimal dose = _reminderOnly
        ? Decimal.zero
        : _storedDose ??
            molecule.toStoredAmount(
              _doseController.text.toDecimal,
              _dosingBasis,
              unit: _displayUnit,
            );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => NewScheduleSchedulingPage(
          name: name,
          dose: dose,
          molecule: molecule,
          administrationRoute: _administrationRoute!,
          ester: _ester,
          startDate: _startDate,
          endDate: _endDate,
          reminderOnly: _reminderOnly,
          siteGroup: _administrationRoute!.usesPlacements ? _siteGroup : null,
          note: note.isEmpty ? null : note,
          color: _color,
          injectionType: _administrationRoute == AdministrationRoute.injection
              ? _injectionType
              : null,
          draw: _usesDraw && draw.isNotEmpty ? draw : null,
          dosingBasis: _dosingBasis,
          displayUnit:
              _dosingBasis == DosingBasis.mass && molecule.isConvertibleMass
                  ? _displayUnit
                  : null,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _preferencesService =
        Provider.of<PreferencesService>(context, listen: false);
    _nameController = TextEditingController();
    _doseController = TextEditingController();
    _startDate = Date.today();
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
    return ModelForm(
      title: t.newSchedule,
      submitButtonLabel: t.next,
      submitButtonKey: const ValueKey('newScheduleNext'),
      isFormValid: _isFormValid,
      saveChanges: _next,
      closeAll: () => Navigator.of(context, rootNavigator: true).pop(),
      avatar: Symbols.prescriptions_rounded,
      fields: <Widget>[
        FormTextField(
          controller: _nameController,
          label: t.name,
          fieldKey: const ValueKey('newScheduleName'),
          onChanged: _refresh,
          inputType: TextInputType.text,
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
        if (_administrationRoute case final route?
            when route.usesPlacements &&
                context.readOrNull<ScheduleStateProvider>() != null)
          SiteRotationCard(
            route: route,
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
        if (_molecule != null && !_reminderOnly)
          DoseUnitPicker(
            molecule: _molecule!,
            dosingBasis: _dosingBasis,
            selectedUnit: _displayUnit,
            onUnitChanged: _onUnitChanged,
          ),
        if (!_reminderOnly)
          FormTextField(
            controller: _doseController,
            label: t.amount,
            fieldKey: const ValueKey('newScheduleAmount'),
            suffixText: _molecule?.localizedDisplayUnit(
              _dosingBasis,
              unit: _displayUnit,
            ),
            onChanged: _onDoseChanged,
            inputType: TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
          ),
        if (_usesDraw) ...[
          FormTextField(
            controller: _drawController,
            label: t.draw,
            fieldKey: const ValueKey('newScheduleDraw'),
            onChanged: _refresh,
            inputType: TextInputType.text,
          ),
          FormInfoText(infoText: t.drawHint),
        ],
        if (_molecule != null && _administrationRoute != null && !_reminderOnly)
          DosingBasisField(
            molecule: _molecule!,
            route: _administrationRoute!,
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
        ScheduleColorPicker(
          value: _color,
          onChanged: (color) => setState(() => _color = color),
        ),
        FormTextField(
          controller: _noteController,
          label: t.notes,
          fieldKey: const ValueKey('newScheduleNote'),
          onChanged: _refresh,
          inputType: TextInputType.multiline,
          multiline: true,
        ),
      ],
    );
  }
}
