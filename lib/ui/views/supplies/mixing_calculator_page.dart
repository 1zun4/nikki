import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/supplies/blend_parts.dart';
import 'package:mona/ui/views/supplies/vial_contents_card.dart';
import 'package:mona/ui/views/supplies/vial_liquid_page.dart';
import 'package:mona/ui/widgets/compound_picker_field.dart';
import 'package:mona/ui/widgets/dose_unit_picker.dart';
import 'package:mona/ui/widgets/draw_card.dart';
import 'package:mona/ui/widgets/forms/dismiss_keyboard_single_child_scroll_view.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:provider/provider.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
class MixingCalculatorPage extends StatefulWidget {
  const MixingCalculatorPage({super.key});

  @override
  State<MixingCalculatorPage> createState() => _MixingCalculatorPageState();
}

/// @agent claude-opus-5-6
class _MixingCalculatorPageState extends State<MixingCalculatorPage> {
  static const _anyCompound = Molecule(name: 'peptide', massUnit: 'mg');

  final _amount = TextEditingController();
  final _strength = TextEditingController();
  final _volume = TextEditingController();
  final _dose = TextEditingController();
  Molecule _molecule = _anyCompound;
  DoseUnit _vialUnit = DoseUnit.mg;
  DoseUnit _doseUnit = DoseUnit.mg;
  bool _isInUse = false;
  bool _isByStrength = false;
  bool _isBlend = false;
  List<CompoundPart> _parts = [];
  SyringeSize? _syringe;
  int? _vialId;
  Calculated? _added;

  @override
  void dispose() {
    for (final controller in [_amount, _strength, _volume, _dose]) {
      controller.dispose();
    }
    super.dispose();
  }

  Decimal? _stored(TextEditingController controller, DoseUnit unit) =>
      switch (controller.text.toDecimalOrNull) {
        final entered? =>
          _molecule.toStoredAmount(entered, DosingBasis.mass, unit: unit),
        null => null,
      };

  VialContents? get _newVial {
    final volume = _volume.text.toDecimalOrNull;
    if (volume == null) return null;
    if (_isByStrength && !_isBlend) {
      final strength = _stored(_strength, _vialUnit);
      return strength == null
          ? null
          : VialContents.filled(volume, strength: strength);
    }
    final amount =
        _isBlend ? blendTotal(_parts).value : _stored(_amount, _vialUnit);
    return amount == null
        ? null
        : VialContents.powder(amount).withLiquid(volume.toRational());
  }

  void _setUnit(
    DoseUnit unit, {
    required DoseUnit before,
    required List<TextEditingController> controllers,
    required VoidCallback apply,
  }) {
    if (unit == before) return;
    setState(() {
      for (final controller in controllers) {
        if (_stored(controller, before) case final amount?) {
          controller.text = _molecule
              .toDisplayAmount(amount, DosingBasis.mass, unit: unit)
              .localizedInput;
        }
      }
      apply();
    });
  }

  void _refresh() => setState(() {});

  Molecule? get _blendTotal => _isBlend && _parts.isNotEmpty
      ? Molecule(name: _anyCompound.name, massUnit: _parts.first.rawUnit)
      : null;

  @override
  Widget build(BuildContext context) {
    final supplies = context.watch<SupplyItemProvider>();
    final vials = [
      for (final item in supplies.medicationItems)
        if (item.administrationRoute == AdministrationRoute.injection &&
            supplies.historyOf(item.id)?.pen == null &&
            !supplies.isUsedUp(item))
          item,
    ];
    final item =
        _isInUse ? vials.where((item) => item.id == _vialId).firstOrNull : null;
    final contents = _isInUse
        ? switch ((item, _added)) {
            (final item?, null) => supplies.contentsOf(item),
            (final item?, (value: final added?, problem: _)) =>
              supplies.contentsOf(item).withLiquid(added),
            _ => null,
          }
        : _newVial;
    final dose = _stored(_dose, _doseUnit);
    final draw = dose == null ? null : contents?.draw(dose, syringe: _syringe);
    final parts = dose == null || contents == null
        ? const <(CompoundPart, Rational)>[]
        : _isInUse
            ? partsOfDose([
                if (item != null)
                  if (supplies.historyOf(item.id) case final history?)
                    (history, dose),
              ])
            : _isBlend
                ? Vial(id: 0, stage: VialStage.inUse, parts: _parts)
                    .partsIn(dose.toRational())
                : const <(CompoundPart, Rational)>[];
    return Scaffold(
      appBar: AppBar(title: Text(t.mixingCalculator)),
      body: SafeArea(
        child: DismissKeyboardSingleChildScrollView(
          padding: pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TwoChoices(
                labels: [t.calculatorNewVial, t.calculatorInUse],
                keys: ['calculatorNewVial', 'calculatorInUse'],
                selected: _isInUse ? 1 : 0,
                onSelected: (index) => setState(() {
                  _isInUse = index == 1;
                  _use(_isInUse ? item?.molecule : _blendTotal);
                }),
              ),
              if (_isInUse)
                ..._vialInUse(supplies, vials, item)
              else
                ..._newVialFields(),
              if (contents != null)
                VialContentsCard(
                  molecule: _molecule,
                  unit: _vialUnit,
                  contents: contents,
                )
              else if (_added?.problem case final problem? when _isInUse)
                Padding(
                  padding: const EdgeInsets.all(contentInset),
                  child: ProblemText(problem.localizedText),
                ),
              TitledCard(
                title: t.calculatorDose,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DoseUnitPicker(
                          key: const ValueKey('calculatorDoseUnit'),
                          molecule: _molecule,
                          dosingBasis: DosingBasis.mass,
                          selectedUnit: _doseUnit,
                          onUnitChanged: (unit) => _setUnit(
                            unit,
                            before: _doseUnit,
                            controllers: [_dose],
                            apply: () => _doseUnit = unit,
                          ),
                        ),
                        FormTextField(
                          controller: _dose,
                          label: _isBlend ||
                                  (item != null && _partsOf(supplies, item))
                              ? '${t.calculatorDose} (${t.blendTotalAmount})'
                              : t.calculatorDose,
                          fieldKey: const ValueKey('calculatorDose'),
                          suffixText: _molecule.localizedDisplayUnit(
                              DosingBasis.mass,
                              unit: _doseUnit),
                          inputType: const TextInputType.numberWithOptions(
                              decimal: true),
                          regexFormatter: RegexPatterns.floatNumber,
                          onChanged: _refresh,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              DrawCard(
                molecule: _molecule,
                unit: _doseUnit,
                draw: draw,
                syringe: _syringe,
                onSyringeChanged: (size) => setState(() => _syringe = size),
                parts: parts,
              ),
              Padding(
                padding: const EdgeInsets.all(contentInset),
                child: Text(t.calculatorArithmetic),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _partsOf(SupplyItemProvider supplies, MedicationSupplyItem item) =>
      supplies.historyOf(item.id)?.vial?.parts.isNotEmpty ?? false;

  void _use(Molecule? compound) {
    final molecule = compound ?? _anyCompound;
    if (molecule.massUnit != _molecule.massUnit ||
        _doseUnit == DoseUnit.iu ||
        _vialUnit == DoseUnit.iu) {
      for (final controller in [_amount, _strength, _dose]) {
        controller.clear();
      }
      _doseUnit = molecule.displayDoseUnit() ?? DoseUnit.mg;
      _vialUnit = _doseUnit;
    }
    _molecule = molecule;
  }

  List<Widget> _vialInUse(
    SupplyItemProvider supplies,
    List<MedicationSupplyItem> vials,
    MedicationSupplyItem? item,
  ) =>
      [
        if (vials.isEmpty)
          Padding(
            padding: const EdgeInsets.all(contentInset),
            child: Text(t.calculatorNoVials),
          )
        else
          FormDropdownField<int>(
            key: const ValueKey('calculatorVial'),
            value: item?.id,
            label: t.calculatorChooseVial,
            items: [
              for (final vial in vials)
                DropdownMenuItem(
                  value: vial.id,
                  child: Text(
                    '${vial.name} • ${supplies.contentsOf(vial).volume.localizedBy((it) => t.leftOf(left: it.localizedVolume))}',
                  ),
                ),
            ],
            onChanged: (id) => setState(() {
              if (id == _vialId) return;
              _vialId = id;
              _added = null;
              final vial = vials.firstWhere((it) => it.id == id);
              _syringe ??= supplies.historyOf(vial.id)?.vial?.syringe;
              _use(vial.molecule);
            }),
          ),
        if (item != null)
          LiquidFields(
            key: ValueKey(item.id),
            molecule: item.molecule,
            contents: supplies.contentsOf(item),
            added: _added,
            onChanged: (added) => setState(() => _added = added),
          ),
      ];

  List<Widget> _newVialFields() => [
        if (!_isBlend)
          CompoundPickerField(
            value: _molecule == _anyCompound ? null : _molecule,
            onChanged: (molecule) => setState(() => _use(molecule)),
            label: t.compoundOptional,
          ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            SwitchTile(
              key: const ValueKey('calculatorBlend'),
              title: t.blend,
              subtitle: t.blendHint,
              value: _isBlend,
              onChanged: (isBlend) => setState(() {
                _isBlend = isBlend;
                _use(_blendTotal);
              }),
            ),
          ],
        ),
        if (_isBlend)
          BlendParts(
            parts: _parts,
            onChanged: (parts) => setState(() {
              _parts = parts;
              _use(_blendTotal);
            }),
            problem: _parts.isEmpty ? null : blendTotal(_parts).problem,
          )
        else ...[
          TwoChoices(
            labels: [t.vialByTotal, t.vialByStrength],
            keys: ['calculatorByTotal', 'calculatorByStrength'],
            selected: _isByStrength ? 1 : 0,
            onSelected: (index) => setState(() => _isByStrength = index == 1),
          ),
          DoseUnitPicker(
            key: const ValueKey('calculatorVialUnit'),
            molecule: _molecule,
            dosingBasis: DosingBasis.mass,
            selectedUnit: _vialUnit,
            onUnitChanged: (unit) => _setUnit(
              unit,
              before: _vialUnit,
              controllers: [_amount, _strength],
              apply: () => _vialUnit = unit,
            ),
          ),
          FormTextField(
            controller: _isByStrength ? _strength : _amount,
            label: _isByStrength ? t.vialStrength : t.vialAmount,
            fieldKey: ValueKey(
                _isByStrength ? 'calculatorStrength' : 'calculatorAmount'),
            suffixText: _isByStrength
                ? _molecule.strengthUnit(unit: _vialUnit)
                : _molecule.localizedDisplayUnit(DosingBasis.mass,
                    unit: _vialUnit),
            inputType: const TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
            onChanged: _refresh,
          ),
        ],
        FormTextField(
          controller: _volume,
          label: t.vialVolume,
          fieldKey: const ValueKey('calculatorVolume'),
          suffixText: t.milliliters,
          inputType: const TextInputType.numberWithOptions(decimal: true),
          regexFormatter: RegexPatterns.floatNumber,
          onChanged: _refresh,
        ),
      ];
}
