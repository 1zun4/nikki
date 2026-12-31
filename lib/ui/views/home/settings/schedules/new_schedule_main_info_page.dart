// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/settings/schedules/new_schedule_scheduling_page.dart';
import 'package:mona/ui/widgets/compound_picker_field.dart';
import 'package:mona/ui/widgets/dose_unit_picker.dart';
import 'package:mona/ui/widgets/dosing_basis_field.dart';
import 'package:mona/ui/widgets/dropdowns/administration_route_dropdown.dart';
import 'package:mona/ui/widgets/dropdowns/ester_dropdown.dart';
import 'package:mona/ui/widgets/forms/form_date_field.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:provider/provider.dart';

class NewScheduleMainInfoPage extends StatefulWidget {
  const NewScheduleMainInfoPage({super.key});

  @override
  State<NewScheduleMainInfoPage> createState() =>
      _NewScheduleMainInfoPageState();
}

class _NewScheduleMainInfoPageState extends State<NewScheduleMainInfoPage> {
  late TextEditingController _nameController;
  late TextEditingController _doseController;
  Molecule? _molecule;
  DoseUnit _displayUnit = DoseUnit.mg;
  IuForm? _iuForm;
  AdministrationRoute? _administrationRoute;
  Ester? _ester;
  DosingBasis _dosingBasis = DosingBasis.mass;
  late Date _startDate;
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

  bool get _needsIuForm =>
      _molecule != null &&
      _dosingBasis == DosingBasis.mass &&
      _displayUnit == DoseUnit.iu &&
      _molecule!.storedDoseUnit() == DoseUnit.mg &&
      _iuForm == null;

  bool get _isFormValid =>
      _nameError == null &&
      _doseError == null &&
      _moleculeError == null &&
      _administrationRouteError == null &&
      _esterError == null &&
      _startDateError == null &&
      !_needsIuForm;

  bool get _useEsterField =>
      _molecule == KnownMolecules.estradiol &&
      _administrationRoute == AdministrationRoute.injection;

  bool get _supportsReleaseRate {
    final molecule = _molecule;
    final route = _administrationRoute;
    return molecule != null &&
        route != null &&
        supportsReleaseRate(molecule, route);
  }

  void _onMoleculeChanged(Molecule? molecule) {
    if (molecule != null) {
      setState(() {
        _molecule = molecule;
        _displayUnit = molecule.displayDoseUnit();
        _iuForm = molecule.displayIuForm();
        if (!_useEsterField) {
          _ester = null;
        }
        if (!_supportsReleaseRate) {
          _dosingBasis = DosingBasis.mass;
        }
      });
    }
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
      setState(() {
        _dosingBasis = dosingBasis;
      });
    }
  }

  void _refresh() {
    setState(() {});
  }

  Future<void> _next() async {
    final name = _nameController.text;
    final molecule = _molecule!;
    if (_dosingBasis == DosingBasis.mass) {
      await _preferencesService.setCompoundDisplayUnit(
        molecule,
        _displayUnit,
        iuForm: _iuForm,
      );
    }
    if (!mounted) return;
    final Decimal dose = molecule.toStoredAmount(
      _doseController.text.toDecimal,
      _dosingBasis,
      unit: _displayUnit,
      iuForm: _iuForm,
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
          dosingBasis: _dosingBasis,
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
        if (_useEsterField)
          FormDropdownField<Ester>(
            value: _ester,
            items: esterDropdownMenuItems(),
            onChanged: _onEsterChanged,
            label: t.ester,
          ),
        FormTextField(
          controller: _doseController,
          label: t.amount,
          fieldKey: const ValueKey('newScheduleAmount'),
          suffixText: _molecule == null
              ? null
              : _dosingBasis == DosingBasis.releaseRate
                  ? _molecule!.localizedUnit(_dosingBasis)
                  : _displayUnit.localizedName,
          onChanged: _refresh,
          inputType: TextInputType.numberWithOptions(decimal: true),
          regexFormatter: RegexPatterns.floatNumber,
        ),
        if (_molecule != null)
          DoseUnitPicker(
            molecule: _molecule!,
            dosingBasis: _dosingBasis,
            selectedUnit: _displayUnit,
            selectedIuForm: _iuForm,
            onUnitChanged: (unit) => setState(() => _displayUnit = unit),
            onIuFormChanged: (form) => setState(() => _iuForm = form),
          ),
        if (_molecule != null && _administrationRoute != null)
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
      ],
    );
  }
}
