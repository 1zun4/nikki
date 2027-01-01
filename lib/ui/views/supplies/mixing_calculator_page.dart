import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/settings/compounds/blend_page.dart';
import 'package:mona/ui/views/supplies/blend_parts.dart';
import 'package:mona/ui/views/supplies/new_vial_page.dart';
import 'package:mona/ui/views/supplies/vial_contents_card.dart';
import 'package:mona/ui/views/supplies/vial_liquid_page.dart';
import 'package:mona/ui/widgets/compound_picker_field.dart';
import 'package:mona/ui/widgets/dose_unit_picker.dart';
import 'package:mona/ui/widgets/draw_card.dart';
import 'package:mona/ui/widgets/forms/dismiss_keyboard_single_child_scroll_view.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:mona/util/fractions.dart';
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
  final Map<TextEditingController, (String, Rational)> _calculated = {};
  Molecule? _compound;
  Ester? _ester;
  Molecule _molecule = _anyCompound;
  DoseUnit _vialUnit = DoseUnit.mg;
  DoseUnit _doseUnit = DoseUnit.mg;
  bool _isInUse = false;
  bool _isByStrength = false;
  bool _isBlend = false;
  List<CompoundPart> _parts = [];
  String? _dosedPart;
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

  Rational? _stored(
    TextEditingController controller,
    DoseUnit unit, [
    Molecule? molecule,
  ]) =>
      switch ((_calculated[controller], controller.text.toDecimalOrNull)) {
        ((final text, final amount)?, _) when text == controller.text => amount,
        (_, final entered?) => (molecule ?? _molecule)
            .toStoredAmount(entered, DosingBasis.mass, unit: unit)
            .toRational(),
        _ => null,
      };

  void _write(
    TextEditingController controller,
    Rational amount,
    DoseUnit unit, [
    Molecule? molecule,
  ]) {
    controller.text = (molecule ?? _molecule)
        .toDisplayAmount(amount.stored, DosingBasis.mass, unit: unit)
        .toRational()
        .localizedInput;
    _calculated[controller] = (controller.text, amount);
  }

  void _clear(Iterable<TextEditingController> controllers) {
    for (final controller in controllers) {
      controller.clear();
      _calculated.remove(controller);
    }
  }

  Rational? get _typedVolume => _volume.text.toDecimalOrNull?.toRational();

  VialContents? get _newVial {
    final volume = _typedVolume;
    if (volume == null) return null;
    if (_isByStrength && !_isBlend) {
      final strength = _stored(_strength, _vialUnit);
      return strength == null
          ? null
          : VialContents.ofStrength((volume * strength).stored, strength);
    }
    final amount = _isBlend
        ? blendTotal(_parts).value
        : _stored(_amount, _vialUnit)?.stored;
    return amount == null
        ? null
        : VialContents.powder(amount).withLiquid(volume);
  }

  void _setUnit(
    DoseUnit unit, {
    required DoseUnit before,
    required List<TextEditingController> controllers,
    required VoidCallback apply,
    Molecule? molecule,
  }) {
    if (unit == before) return;
    setState(() {
      for (final controller in controllers) {
        if (_stored(controller, before, molecule) case final amount?) {
          _write(controller, amount, unit, molecule);
        }
      }
      apply();
    });
  }

  void _enterBy({required bool strength}) {
    if (strength == _isByStrength) return;
    final (from, to) = strength ? (_amount, _strength) : (_strength, _amount);
    final entered = _stored(from, _vialUnit);
    final volume = _typedVolume;
    setState(() {
      _isByStrength = strength;
      if (entered == null) return;
      if (volume == null || volume <= Rational.zero) {
        _clear([to]);
      } else {
        _write(to, strength ? entered / volume : entered * volume, _vialUnit);
      }
    });
  }

  void _refresh() => setState(() {});

  Molecule? get _newMolecule => _isBlend && _parts.isNotEmpty
      ? Molecule(
          name: (_compound ?? _anyCompound).name,
          massUnit: _parts.first.rawUnit,
        )
      : _compound;

  Rational? _totalOf(Rational typed, List<CompoundPart> parts) {
    final dosed = _partOf(parts);
    if (dosed == null) return typed;
    final total = blendTotal(parts).value;
    return total == null
        ? null
        : typed * total.toRational() / dosed.amount.toRational();
  }

  CompoundPart? _partOf(List<CompoundPart> parts) =>
      parts.firstWhereOrNull((it) => it.normalizedCompound == _dosedPart);

  void _doseOf(String? part, List<CompoundPart> parts) {
    if (part == _dosedPart) return;
    setState(() {
      final typed =
          _stored(_dose, _doseUnit, _partOf(parts)?.molecule ?? _molecule);
      final total = typed == null ? null : _totalOf(typed, parts);
      _dosedPart = part;
      final dosed = _partOf(parts);
      final molecule = dosed?.molecule ?? _molecule;
      if (!convertibleUnitsFor(molecule.normalizedName, molecule.massUnit)
          .contains(_doseUnit)) {
        _doseUnit = molecule.displayDoseUnit() ?? DoseUnit.mg;
      }
      final all = blendTotal(parts).value;
      if (total == null || all == null) {
        _clear([_dose]);
      } else {
        _write(
          _dose,
          dosed == null
              ? total
              : total * dosed.amount.toRational() / all.toRational(),
          _doseUnit,
          molecule,
        );
      }
    });
  }

  void _startOver() => setState(() {
        _clear([_amount, _strength, _volume, _dose]);
        _compound = null;
        _ester = null;
        _molecule = _anyCompound;
        _vialUnit = DoseUnit.mg;
        _doseUnit = DoseUnit.mg;
        _isByStrength = false;
        _isBlend = false;
        _parts = [];
        _dosedPart = null;
        _syringe = null;
        _vialId = null;
        _added = null;
      });

  void _doseInTotal() {
    if (_dosedPart == null) return;
    _dosedPart = null;
    _clear([_dose]);
  }

  Future<void> _saveAsSupply() async {
    final preferences = context.read<PreferencesService>();
    var compound = _compound;
    if (compound == null) {
      final picked = await Navigator.of(context).push<Object>(
        MaterialPageRoute<Object>(
          fullscreenDialog: true,
          builder: (_) => _isBlend
              ? BlendPage(initialParts: _parts)
              : const CompoundPickerPage(),
        ),
      );
      compound = switch (picked) {
        final Molecule molecule => molecule,
        final Compound blend => blend.toMolecule(),
        _ => null,
      };
      if (compound == null || !mounted) return;
      final isOther = compound.massUnit != _molecule.massUnit ||
          !_isBlend && (preferences.compoundFor(compound)?.isBlend ?? false);
      setState(() {
        _choose(compound!);
        if (picked is Compound && _isBlend) {
          _parts = [...picked.parts];
          _use(_newMolecule);
        }
      });
      if (isOther) return;
    }
    final contents = _newVial;
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => NewVialPage(
          name: compound!.localizedName,
          like: Vial(
            id: 0,
            stage: VialStage.inUse,
            molecule: compound,
            ester: _ester,
            amount: contents?.amount,
            parts: _isBlend ? _parts : const [],
            startStrength:
                contents?.strength.value ?? _stored(_strength, _vialUnit),
            syringe: _syringe,
          ),
        ),
      ),
    );
  }

  Future<void> _takeFrom(
    List<MedicationSchedule> schedules,
    List<MedicationSupplyItem> vials,
  ) async {
    final regimenOf = context.regimenOf;
    final schedule = await showDialog<MedicationSchedule>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(t.schedules),
        children: [
          for (final schedule in schedules)
            ListTile(
              key: ValueKey('calculatorSchedule_${schedule.id}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(schedule.name),
              subtitle: Text(regimenOf(schedule).localizedSummary),
              onTap: () => Navigator.of(context).pop(schedule),
            ),
        ],
      ),
    );
    if (schedule == null || !mounted) return;
    final dose = regimenOf(schedule).currentDose.dose;
    setState(() {
      _dosedPart = null;
      if (_isInUse) {
        final matching =
            vials.where((it) => it.molecule == schedule.molecule).toList();
        if (!matching.any((it) => it.id == _vialId)) {
          _added = null;
          _vialId = matching.length == 1 ? matching.single.id : null;
        }
        _use(schedule.molecule);
      } else {
        _choose(schedule.molecule);
        _ester = schedule.ester;
      }
      _clear([_dose]);
      _doseUnit = _molecule.displayDoseUnit() ?? DoseUnit.mg;
      if (dose > Decimal.zero) _write(_dose, dose.toRational(), _doseUnit);
    });
  }

  @override
  Widget build(BuildContext context) {
    final supplies = context.watch<SupplyItemProvider>();
    final schedules = [
      for (final schedule
          in context.watchOrNull<MedicationScheduleProvider>()?.schedules ??
              const <MedicationSchedule>[])
        if (schedule.administrationRoute == AdministrationRoute.injection &&
            schedule.dosingBasis == DosingBasis.mass &&
            !context.regimenOf(schedule).isFinished)
          schedule,
    ];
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
    final parts = _isInUse
        ? item == null
            ? const <CompoundPart>[]
            : supplies.historyOf(item.id)?.vial?.parts ?? const []
        : _isBlend
            ? _parts
            : const <CompoundPart>[];
    final dosed = _partOf(parts);
    final doseMolecule = dosed?.molecule ?? _molecule;
    final typed = _stored(_dose, _doseUnit, doseMolecule);
    final dose = typed == null ? null : _totalOf(typed, parts)?.stored;
    final strength = !_isInUse && !_isBlend && _isByStrength
        ? _stored(_strength, _vialUnit)
        : null;
    final draw = dose == null
        ? null
        : (contents ??
                (strength == null
                    ? null
                    : VialContents.ofStrength(dose, strength)))
            ?.draw(dose, syringe: _syringe);
    final missing = [
      if (_isInUse) ...[
        if (item == null) t.vial else if (contents == null) t.vialStrength,
      ] else ...[
        if (_isBlend) ...[
          if (_parts.length < 2) t.blendParts,
          for (final part in _parts)
            if (!part.hasAmount)
              t.calculatorAmountOf(name: part.molecule.localizedName),
        ] else if (_isByStrength && strength == null)
          t.vialStrength
        else if (!_isByStrength && _stored(_amount, _vialUnit) == null)
          t.vialAmount,
        if (_typedVolume == null && (_isBlend || !_isByStrength)) t.vialVolume,
      ],
      if (typed == null) t.calculatorDose,
    ];
    final doses = dose == null ? null : contents?.fullDoses(dose);
    final canSave = !_isInUse &&
        (strength != null || contents?.strength.value != null) &&
        (!_isBlend || _parts.length >= 2);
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
                  _doseInTotal();
                  _use(_isInUse ? item?.molecule : _newMolecule);
                }),
              ),
              if (schedules.isNotEmpty)
                TitledCard(
                  children: [
                    TappableListTile(
                      key: const ValueKey('calculatorFromSchedule'),
                      leading: const Icon(Symbols.event_repeat_rounded),
                      title: t.calculatorFromSchedule,
                      trailing: const Icon(Symbols.chevron_right_rounded),
                      onTap: () => _takeFrom(schedules, vials),
                    ),
                  ],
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
              if (parts.length >= 2)
                FormDropdownField<String?>(
                  key: ValueKey('calculatorDoseOf_$_dosedPart'),
                  value: dosed?.normalizedCompound,
                  label: t.calculatorDoseOf,
                  items: [
                    DropdownMenuItem(child: Text(t.blendTotalAmount)),
                    for (final part in parts)
                      DropdownMenuItem(
                        value: part.normalizedCompound,
                        child: Text(part.molecule.localizedName),
                      ),
                  ],
                  onChanged: (part) => _doseOf(part, parts),
                ),
              DoseUnitPicker(
                key: const ValueKey('calculatorDoseUnit'),
                molecule: doseMolecule,
                dosingBasis: DosingBasis.mass,
                selectedUnit: _doseUnit,
                onUnitChanged: (unit) => _setUnit(
                  unit,
                  before: _doseUnit,
                  controllers: [_dose],
                  apply: () => _doseUnit = unit,
                  molecule: doseMolecule,
                ),
              ),
              FormTextField(
                controller: _dose,
                label: parts.isEmpty
                    ? t.calculatorDose
                    : '${t.calculatorDose} (${dosed?.molecule.localizedName ?? t.blendTotalAmount})',
                fieldKey: const ValueKey('calculatorDose'),
                suffixText: doseMolecule.localizedDisplayUnit(DosingBasis.mass,
                    unit: _doseUnit),
                inputType: const TextInputType.numberWithOptions(decimal: true),
                regexFormatter: RegexPatterns.floatNumber,
                onChanged: _refresh,
              ),
              DrawCard(
                molecule: _molecule,
                unit: _doseUnit,
                draw: draw,
                syringe: _syringe,
                onSyringeChanged: (size) => setState(() => _syringe = size),
                parts: dose == null || contents?.strength.value == null
                    ? const []
                    : Vial(id: 0, stage: VialStage.inUse, parts: parts)
                        .partsIn(dose.toRational()),
                actions: [
                  if (draw == null)
                    Padding(
                      key: const ValueKey('calculatorMissing'),
                      padding: const EdgeInsets.all(16),
                      child: Text(missing.isEmpty
                          ? t.calculatorMissing(what: t.vialStrength)
                          : t.calculatorMissing(what: missing.join(', '))),
                    ),
                  if (doses != null)
                    Padding(
                      key: const ValueKey('calculatorFullDoses'),
                      padding: const EdgeInsets.all(16),
                      child: LargeValue(
                        label: _isInUse
                            ? t.calculatorDosesLeft
                            : t.calculatorFullDoses,
                        value: '$doses',
                      ),
                    ),
                ],
              ),
              TitledCard(
                children: [
                  if (canSave)
                    TappableListTile(
                      key: const ValueKey('calculatorSave'),
                      leading: const Icon(Symbols.vaccines_rounded),
                      title: t.calculatorSave,
                      trailing: const Icon(Symbols.chevron_right_rounded),
                      onTap: _saveAsSupply,
                    ),
                  TappableListTile(
                    key: const ValueKey('calculatorStartOver'),
                    leading: const Icon(Symbols.restart_alt_rounded),
                    title: t.calculatorStartOver,
                    onTap: _startOver,
                  ),
                ],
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

  void _choose(Molecule molecule) {
    final compound = context.read<PreferencesService>().compoundFor(molecule);
    final isBlend = compound?.isBlend ?? false;
    final keepsParts = _isBlend &&
        isBlend &&
        setEquals(
          {for (final part in _parts) part.normalizedCompound},
          {for (final part in compound!.parts) part.normalizedCompound},
        );
    _compound = molecule;
    _ester = null;
    if (!keepsParts) {
      _doseInTotal();
      _parts = isBlend ? [...compound!.parts] : [];
    }
    _isBlend = isBlend;
    _use(_newMolecule);
  }

  void _use(Molecule? compound) {
    final molecule = compound ?? _anyCompound;
    if (molecule.massUnit != _molecule.massUnit ||
        molecule.isConvertibleMass &&
            molecule.normalizedName != _molecule.normalizedName &&
            (_doseUnit == DoseUnit.iu || _vialUnit == DoseUnit.iu)) {
      _clear([_amount, _strength, _dose]);
    }
    final unit = molecule.displayDoseUnit() ?? DoseUnit.mg;
    if (_dose.text.isEmpty) _doseUnit = unit;
    if (_amount.text.isEmpty && _strength.text.isEmpty) _vialUnit = unit;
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
            key: ValueKey('calculatorVial_${item?.id}'),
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
              _doseInTotal();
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
        CompoundPickerField(
          value: _compound,
          onChanged: (molecule) => setState(() => _choose(molecule)),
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
                _compound = null;
                _ester = null;
                _doseInTotal();
                _use(_newMolecule);
              }),
            ),
          ],
        ),
        if (_isBlend)
          BlendParts(
            parts: _parts,
            onChanged: (parts) => setState(() {
              _parts = parts;
              if (_partOf(parts) == null) _doseInTotal();
              _use(_newMolecule);
            }),
            problem: _parts.isEmpty ? null : blendTotal(_parts).problem,
          )
        else ...[
          TwoChoices(
            labels: [t.vialByTotal, t.vialByStrength],
            keys: ['calculatorByTotal', 'calculatorByStrength'],
            selected: _isByStrength ? 1 : 0,
            onSelected: (index) => _enterBy(strength: index == 1),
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
