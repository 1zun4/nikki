// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Thomas "Seremptos"
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/delivery_form.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/supply_item_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/household/kept_for_tile.dart';
import 'package:mona/ui/views/supplies/files_card.dart';
import 'package:mona/ui/views/supplies/stock_notice_lines.dart';
import 'package:mona/ui/views/supplies/stocked_page.dart';
import 'package:mona/ui/views/supplies/used_by_card.dart';
import 'package:mona/ui/views/supplies/vial_liquid_page.dart';
import 'package:mona/ui/views/supplies/vial_page.dart';
import 'package:mona/ui/widgets/about_compound_tile.dart';
import 'package:mona/ui/widgets/compound_picker_field.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/dose_unit_picker.dart';
import 'package:mona/ui/widgets/dosing_basis_field.dart';
import 'package:mona/ui/widgets/dropdowns/administration_route_dropdown.dart';
import 'package:mona/ui/widgets/dropdowns/delivery_form_dropdown.dart';
import 'package:mona/ui/widgets/dropdowns/ester_dropdown.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:provider/provider.dart';

class EditItemPage extends StatefulWidget {
  final MedicationSupplyItem item;

  EditItemPage({required this.item});

  @override
  State<EditItemPage> createState() => _EditItemPageState();
}

/// @agent claude-opus-5-6
class _EditItemPageState extends State<EditItemPage> {
  late TextEditingController _totalAmountController;
  late TextEditingController _usedAmountController;
  late TextEditingController _dosePerUnitController;
  late TextEditingController _nameController;
  late Molecule _molecule;
  late DoseUnit _displayUnit;
  late Decimal _storedDosePerUnit;
  bool _dosePerUnitEdited = false;
  bool _isSaving = false;
  late final List<Object?> _enteredBefore;
  late AdministrationRoute _administrationRoute;
  late Ester? _ester;
  late DeliveryForm? _deliveryForm;
  late DosingBasis _dosingBasis;
  late PreferencesService _preferencesService;
  late SupplyItemProvider _supplyItemProvider;

  String? get _nameError => SupplyItem.validateName(_nameController.text);

  String? get _totalAmountError =>
      MedicationSupplyItem.validateTotalAmount(_totalAmountController.text);

  String? get _usedAmountError {
    final validator =
        MedicationSupplyItem.usedAmountValidator(_totalAmountController.text);
    return validator(_usedAmountController.text);
  }

  String? get _dosePerUnitError =>
      MedicationSupplyItem.validateDosePerUnit(_dosePerUnitController.text);

  String? get _moleculeError =>
      MedicationSupplyItem.validateMolecule(_molecule);
  String? get _administrationRouteError =>
      MedicationSupplyItem.validateAdministrationRoute(_administrationRoute);
  String? get _esterError {
    final validator =
        MedicationSupplyItem.esterValidator(_molecule, _administrationRoute);
    return validator(_ester);
  }

  String get _unitLabel =>
      countUnitLabel(_administrationRoute, _deliveryForm, 1);

  String get _dosePerUnitLabel =>
      dosePerUnitFieldLabel(_administrationRoute, _deliveryForm);

  bool get _isFormValid =>
      _nameError == null &&
      _totalAmountError == null &&
      _usedAmountError == null &&
      _dosePerUnitError == null &&
      _moleculeError == null &&
      _administrationRouteError == null &&
      _esterError == null &&
      !_changesUnit;

  bool get _useEsterField =>
      _molecule == KnownMolecules.estradiol &&
      _administrationRoute == AdministrationRoute.injection;

  bool get _supportsReleaseRate =>
      supportsReleaseRate(_molecule, _administrationRoute);

  void _onMoleculeChanged(Molecule? molecule) {
    if (molecule != null && molecule != _molecule) {
      final unitBefore =
          _molecule.localizedDisplayUnit(_dosingBasis, unit: _displayUnit);
      final massUnitBefore = _molecule.massUnit;
      final basisBefore = _dosingBasis;
      setState(() {
        _displayUnit = molecule.unitFor(
          typed: _dosePerUnitController.text.isEmpty ? null : _displayUnit,
        );
        _molecule = molecule;
        if (!_useEsterField) {
          _ester = null;
        }

        if (!_supportsReleaseRate) {
          _dosingBasis = DosingBasis.mass;
        }

        if (!_keepsContents &&
            unitBefore !=
                molecule.localizedDisplayUnit(
                  _dosingBasis,
                  unit: _displayUnit,
                )) {
          _dosePerUnitController.clear();
          _dosePerUnitEdited = true;
        }
      });
      if (!_keepsContents &&
          (molecule.massUnit != massUnitBefore ||
              _dosingBasis != basisBefore)) {
        _onDosePerUnitChanged();
      }
    }
  }

  void _onUnitChanged(DoseUnit next) {
    if (next == _displayUnit) return;
    setState(() {
      _displayUnit = next;
      if (_dosePerUnitController.text.isEmpty) return;
      _dosePerUnitController.text = _molecule.localizedAmountNumber(
        _storedDosePerUnit,
        _dosingBasis,
        unit: next,
      );
    });
  }

  void _onDosePerUnitChanged() {
    final entered = _dosePerUnitController.text.toDecimalOrNull;
    setState(() {
      if (entered != null) {
        _dosePerUnitEdited = true;
        _storedDosePerUnit = _molecule.toStoredAmount(
          entered,
          _dosingBasis,
          unit: _displayUnit,
        );
      }
    });
  }

  void _onAdministrationRouteChanged(AdministrationRoute? administrationRoute) {
    if (administrationRoute != null) {
      final basisBefore = _dosingBasis;
      setState(() {
        _administrationRoute = administrationRoute;

        if (administrationRoute == AdministrationRoute.gel) {
          _deliveryForm ??= DeliveryForm.pump;
        } else {
          _deliveryForm = null;
        }

        if (!_useEsterField) {
          _ester = null;
        }

        if (!_supportsReleaseRate) {
          _dosingBasis = DosingBasis.mass;
        }
      });
      if (_dosingBasis != basisBefore) _onDosePerUnitChanged();
    }
  }

  void _onDosingBasisChanged(DosingBasis? dosingBasis) {
    if (dosingBasis != null && dosingBasis != _dosingBasis) {
      _dosingBasis = dosingBasis;
      _onDosePerUnitChanged();
    }
  }

  void _onEsterChanged(Ester? ester) {
    if (ester != null) {
      setState(() {
        _ester = ester;
      });
    }
  }

  void _onDeliveryFormChanged(DeliveryForm? deliveryForm) {
    if (deliveryForm != null) {
      setState(() {
        _deliveryForm = deliveryForm;
      });
    }
  }

  void _refresh() => setState(() {});

  VialHistory? get _history => _supplyItemProvider.historyOf(widget.item.id);

  bool get _isCounted => _history?.isCounted ?? false;

  bool get _isVial =>
      _history != null &&
      _administrationRoute == widget.item.administrationRoute;

  bool get _hasAddedLiquid => _isVial && _history!.hasAddedLiquid;

  bool get _keepsContents => _isCounted || _hasAddedLiquid;

  bool get _changesUnit =>
      (_isCounted || (_history?.steps.isNotEmpty ?? false)) &&
      _molecule.massUnit != widget.item.molecule.massUnit;

  List<Object?> get _entered => [
        _nameController.text,
        _totalAmountController.text,
        _usedAmountController.text,
        _dosePerUnitController.text,
        _molecule,
        _administrationRoute,
        _ester,
        _deliveryForm,
        _dosingBasis,
      ];

  bool get _canBeTracked =>
      _history == null &&
      widget.item.dosingBasis == DosingBasis.mass &&
      switch (widget.item.administrationRoute) {
        AdministrationRoute.gel || AdministrationRoute.patch => false,
        _ => true,
      } &&
      const ListEquality<Object?>().equals(_entered, _enteredBefore);

  Future<void> _trackDetails() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    await _supplyItemProvider.changeVials((store) async {
      await store.track(widget.item);
      return null;
    });
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => VialPage(id: widget.item.id)),
    );
  }

  Future<bool> _askAboutStrength() async {
    final wasWrong = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(t.strengthWrongTitle),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TappableListTile(
              key: const ValueKey('strengthWrongFromStart'),
              leading: const Icon(Symbols.edit_rounded),
              title: t.strengthWrongFromStart,
              subtitle: t.strengthWrongFromStartHint,
              onTap: () => Navigator.of(dialogContext).pop(true),
            ),
            TappableListTile(
              key: const ValueKey('strengthLiquidAdded'),
              leading: const Icon(Symbols.water_drop_rounded),
              title: t.strengthLiquidAdded,
              subtitle: t.strengthLiquidAddedHint,
              onTap: () => Navigator.of(dialogContext).pop(false),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(t.cancel),
          ),
        ],
      ),
    );
    if (wasWrong == false && mounted) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => VialLiquidPage(vialId: widget.item.id),
        ),
      );
    }
    return wasWrong ?? false;
  }

  Future<VialProblem?> _saveVial(MedicationSupplyItem edited) =>
      _supplyItemProvider.changeVials((store) async {
        if (edited.totalDose != widget.item.totalDose ||
            edited.dosePerUnit != widget.item.dosePerUnit) {
          final problem = await store.correctStart(
            widget.item.id,
            totalDose: edited.totalDose,
            strength: edited.dosePerUnit.toRational(),
          );
          if (problem != null) return problem;
        }
        if (_usedAmountController.text !=
            widget.item.getAmount(widget.item.usedDose).toString()) {
          final problem = await store.adjust(
            widget.item.id,
            left: edited.remainingDose,
            reason: AdjustmentReason.counted,
          );
          if (problem != null) return problem;
        }
        final settled = (await store.history(widget.item.id))!.item;
        await _supplyItemProvider.repository.update(
          settled.copyWith(
            name: edited.name,
            molecule: edited.molecule,
            administrationRoute: edited.administrationRoute,
            ester: edited.ester,
          ),
          settled.id,
        );
        return null;
      });

  Future<void> _saveChanges() async {
    if (!_isFormValid || _isSaving) return;
    if (_isVial &&
        _dosePerUnitEdited &&
        _storedDosePerUnit != widget.item.dosePerUnit &&
        !await _askAboutStrength()) {
      return;
    }
    if (!mounted) return;
    setState(() => _isSaving = true);

    final ester = _useEsterField ? _ester : null;
    final dosingBasis = _supportsReleaseRate ? _dosingBasis : DosingBasis.mass;
    if (dosingBasis == DosingBasis.mass && _molecule.isConvertibleMass) {
      await _preferencesService.setCompoundDisplayUnit(
        _molecule,
        _displayUnit,
      );
    }
    if (!mounted) return;
    final dosePerUnit = _dosePerUnitEdited
        ? _molecule.toStoredAmount(
            _dosePerUnitController.text.toDecimal,
            dosingBasis,
            unit: _displayUnit,
          )
        : _storedDosePerUnit;
    final totalDose =
        _doseIn(_totalAmountController, widget.item.totalDose, dosePerUnit);
    final usedDose =
        _doseIn(_usedAmountController, widget.item.usedDose, dosePerUnit);

    final updatedItem = widget.item.copyWith(
      name: _nameController.text,
      totalDose: totalDose,
      dosePerUnit: dosePerUnit,
      usedDose: usedDose,
      molecule: _molecule,
      administrationRoute: _administrationRoute,
      ester: ester,
      deliveryForm: _deliveryForm,
      dosingBasis: dosingBasis,
    );
    if (_isVial) {
      final problem = await _saveVial(updatedItem);
      if (!mounted) return;
      if (problem != null) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(problem.localizedText)),
        );
        return;
      }
    } else {
      _supplyItemProvider.updateItem(updatedItem);
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Decimal _doseIn(
    TextEditingController amount,
    Decimal stored,
    Decimal dosePerUnit,
  ) =>
      !_dosePerUnitEdited && amount.text == '${widget.item.getAmount(stored)}'
          ? stored
          : dosePerUnit * amount.text.toDecimal;

  Future<void> _confirmDelete() async {
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deleteItem(name: widget.item.name),
      content: _history?.liquids.any((it) => it.bottleId != null) ?? false
          ? t.deleteMixedVialHint
          : null,
    );

    if (confirmed == true) {
      if (!mounted) return;
      await _supplyItemProvider.deleteItem(widget.item);
      if (!mounted) return;
      Navigator.of(context).pop();
    }
  }

  @override
  void initState() {
    super.initState();
    _molecule = widget.item.molecule;
    _displayUnit = _molecule.displayDoseUnit() ?? DoseUnit.mg;
    _storedDosePerUnit = widget.item.dosePerUnit;
    _administrationRoute = widget.item.administrationRoute;
    _ester = widget.item.ester;
    _deliveryForm = widget.item.deliveryForm;
    _dosingBasis = widget.item.dosingBasis;
    final totalAmountText =
        widget.item.getAmount(widget.item.totalDose).toString();
    final usedAmountText =
        widget.item.getAmount(widget.item.usedDose).toString();
    _totalAmountController = TextEditingController(text: totalAmountText);
    _usedAmountController = TextEditingController(text: usedAmountText);
    _dosePerUnitController = TextEditingController(
      text: _molecule.localizedAmountNumber(
        _storedDosePerUnit,
        _dosingBasis,
        unit: _displayUnit,
      ),
    );
    _nameController = TextEditingController(text: widget.item.name);
    _enteredBefore = _entered;
    _supplyItemProvider =
        Provider.of<SupplyItemProvider>(context, listen: false);
    _preferencesService =
        Provider.of<PreferencesService>(context, listen: false);
  }

  @override
  void dispose() {
    _totalAmountController.dispose();
    _usedAmountController.dispose();
    _dosePerUnitController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ModelForm(
      title: t.editItem,
      avatar: _administrationRoute.icon,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('editItemSave'),
      deleteButtonKey: const ValueKey('editItemDelete'),
      isFormValid: _isFormValid,
      saveChanges: _saveChanges,
      onDelete: _confirmDelete,
      fields: [
        FormTextField(
          controller: _nameController,
          label: t.name,
          fieldKey: const ValueKey('editItemName'),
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
        if (_changesUnit)
          Padding(
            padding: const EdgeInsets.all(contentInset),
            child: ProblemText(t.unitWouldChange),
          ),
        if (!_keepsContents)
          FormDropdownField<AdministrationRoute>(
            value: _administrationRoute,
            items: administrationRouteDropdownMenuItems(),
            onChanged: _onAdministrationRouteChanged,
            label: t.adminRoute,
          ),
        if (_administrationRoute == AdministrationRoute.gel)
          FormDropdownField<DeliveryForm>(
            value: _deliveryForm,
            items: deliveryFormDropdownMenuItems(),
            onChanged: _onDeliveryFormChanged,
            label: t.deliveryForm,
          ),
        if (_useEsterField)
          FormDropdownField<Ester>(
            value: _ester,
            items: esterDropdownMenuItems(),
            onChanged: _onEsterChanged,
            label: t.ester,
          ),
        FormSpacer(),
        if (_keepsContents)
          FormInfoText(
            infoText: _isCounted
                ? ' ${t.contentsInStart(start: t.correctStart)}'
                : ' ${t.strengthInEntries}',
          )
        else ...[
          FormTextField(
              controller: _totalAmountController,
              label: t.totalAmount,
              onChanged: _refresh,
              inputType: TextInputType.numberWithOptions(decimal: true),
              suffixText: _unitLabel,
              errorText: _totalAmountError,
              regexFormatter: RegexPatterns.floatNumber),
          FormTextField(
              controller: _usedAmountController,
              label: t.usedAmount,
              onChanged: _refresh,
              inputType: TextInputType.numberWithOptions(decimal: true),
              suffixText: _unitLabel,
              errorText: _usedAmountError,
              regexFormatter: RegexPatterns.floatNumber),
          DoseUnitPicker(
            molecule: _molecule,
            dosingBasis: _dosingBasis,
            selectedUnit: _displayUnit,
            onUnitChanged: _onUnitChanged,
          ),
          FormTextField(
            controller: _dosePerUnitController,
            label: _dosePerUnitLabel,
            onChanged: _onDosePerUnitChanged,
            inputType: TextInputType.numberWithOptions(decimal: true),
            suffixText: doseUnitLabel(
              _molecule,
              _dosingBasis,
              _administrationRoute,
              _deliveryForm,
              unit: _displayUnit,
            ),
            errorText: _dosePerUnitError,
            regexFormatter: RegexPatterns.floatNumber,
          ),
        ],
        DosingBasisField(
          molecule: _molecule,
          route: _administrationRoute,
          value: _dosingBasis,
          onChanged: _onDosingBasisChanged,
        ),
        if (_canBeTracked)
          TitledCard(
            children: [
              TappableListTile(
                key: const ValueKey('trackDetails'),
                leading: const Icon(Symbols.event_note_rounded),
                title: t.trackDetails,
                subtitle: t.trackDetailsHint,
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: _trackDetails,
              ),
            ],
          ),
        if (!_isVial) ...[
          if (context.watchOrNull<SupplyItemProvider>()?.partOf(
                    FileHolder.supplyItem,
                    widget.item.id,
                  )
              case final part?) ...[
            StockNoticeCard(part),
            UsedByCard(part),
            TitledCard(children: [AnotherTile(part)]),
            KeptForTile(part),
          ],
          FilesCard(holder: FileHolder.supplyItem, id: widget.item.id),
          TitledCard(children: [AboutCompoundTile(widget.item.molecule)]),
        ],
      ],
    );
  }
}
