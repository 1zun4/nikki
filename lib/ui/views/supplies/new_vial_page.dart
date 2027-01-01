import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/household/kept_for_field.dart';
import 'package:mona/ui/views/supplies/blend_parts.dart';
import 'package:mona/ui/views/supplies/bought_together.dart';
import 'package:mona/ui/views/supplies/saving.dart';
import 'package:mona/ui/views/supplies/vial_contents_card.dart';
import 'package:mona/ui/views/supplies/vial_details_page.dart';
import 'package:mona/ui/widgets/compound_picker_field.dart';
import 'package:mona/ui/widgets/dose_unit_picker.dart';
import 'package:mona/ui/widgets/dropdowns/ester_dropdown.dart';
import 'package:mona/ui/widgets/forms/form_datetime_field.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:mona/util/fractions.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
class NewVialPage extends StatefulWidget {
  final String name;
  final MedicationSchedule? schedule;
  final Vial? like;
  final int? keptFor;

  const NewVialPage({
    super.key,
    this.name = '',
    this.schedule,
    this.like,
    this.keptFor,
  });

  @override
  State<NewVialPage> createState() => _NewVialPageState();
}

/// @agent claude-opus-5-6
class _NewVialPageState extends State<NewVialPage> with Saving<NewVialPage> {
  late final _name = TextEditingController(text: widget.name);
  final _amount = TextEditingController();
  final _strength = TextEditingController();
  final _volume = TextEditingController();
  final _together = BoughtTogether();
  late final _details = VialDetails(widget.like);
  late int? _keptFor = widget.keptFor;
  Molecule? _molecule;
  Ester? _ester;
  DoseUnit? _unit;
  bool _isPowder = false;
  bool _isByStrength = false;
  bool _isBlend = false;
  List<CompoundPart> _parts = [];
  DateTime? _mixedOn;

  @override
  void initState() {
    super.initState();
    final like = widget.like;
    final molecule = like?.molecule ?? widget.schedule?.molecule;
    if (molecule == null) return;
    _onMoleculeChanged(molecule);
    _ester = like == null ? widget.schedule?.ester : like.ester;
    if (like == null) return;
    _isPowder = like.stage == VialStage.powder;
    _isBlend = like.parts.isNotEmpty;
    _parts = [...like.parts];
    final amount = like.amount;
    final strength = like.startStrength;
    _isByStrength = amount == null && strength != null;
    if (amount != null) _amount.text = _inputOf(amount);
    if (strength == null || strength <= Rational.zero) return;
    if (amount == null) {
      _strength.text = _inputOf(strength.stored);
    } else {
      _volume.text = (amount.toRational() / strength)
          .stored
          .round(scale: 6)
          .localizedInput;
    }
  }

  @override
  void dispose() {
    for (final controller in [_name, _amount, _strength, _volume]) {
      controller.dispose();
    }
    _together.dispose();
    _details.dispose();
    super.dispose();
  }

  bool get _knowsStrength => _isByStrength && !_isPowder && !_isBlend;

  bool get _needsEster => _molecule == KnownMolecules.estradiol;

  Decimal? _stored(TextEditingController controller) =>
      switch ((controller.text.toDecimalOrNull, _molecule)) {
        (final entered?, final molecule?) =>
          molecule.toStoredAmount(entered, DosingBasis.mass, unit: _unit),
        _ => null,
      };

  VialContents? get _contents {
    final volume = _volume.text.toDecimalOrNull;
    if (_isBlend) {
      final total = blendTotal(_parts).value;
      if (total == null) return null;
      final powder = VialContents.powder(total);
      return _isPowder || volume == null
          ? powder
          : powder.withLiquid(volume.toRational());
    }
    if (_knowsStrength) {
      final strength = _stored(_strength);
      return strength == null || volume == null
          ? null
          : VialContents.filled(volume, strength: strength);
    }
    final amount = _stored(_amount);
    if (amount == null) return null;
    final powder = VialContents.powder(amount);
    return _isPowder || volume == null
        ? powder
        : powder.withLiquid(volume.toRational());
  }

  VialProblem? get _blendProblem => !_isBlend
      ? null
      : blendTotal(_parts).problem ??
          (_molecule != null && _parts.first.rawUnit != _molecule!.massUnit
              ? VialProblem.differentUnits
              : null);

  bool get _isFormValid {
    final contents = _contents;
    return !isSaving &&
        _name.text.trim().isNotEmpty &&
        _molecule != null &&
        (!_needsEster || _ester != null) &&
        _together.number != null &&
        contents != null &&
        contents.amount > Decimal.zero &&
        (!_isBlend || _parts.length >= 2 && _blendProblem == null) &&
        (_isPowder || contents.strength.value != null);
  }

  void _onMoleculeChanged(Molecule molecule) {
    if (molecule == _molecule) return;
    final before = _molecule;
    final unitBefore = _unit;
    final amounts = {
      for (final controller in [_amount, _strength])
        controller: _stored(controller),
    };
    final preferences = context.read<PreferencesService>();
    final compound = preferences.compoundFor(molecule);
    final wasBlend =
        before != null && (preferences.compoundFor(before)?.isBlend ?? false);
    setState(() {
      _molecule = molecule;
      _unit = molecule.displayDoseUnit();
      if (!_needsEster) _ester = null;
      if (_name.text.trim().isEmpty) _name.text = molecule.localizedName;
      if (before != null) {
        final staysSame = before.massUnit == molecule.massUnit;
        if (staysSame && unitBefore != DoseUnit.iu) _unit = unitBefore;
        for (final MapEntry(key: controller, value: amount)
            in amounts.entries) {
          controller.text = staysSame && amount != null ? _inputOf(amount) : '';
        }
      }
      if (compound != null && compound.isBlend) {
        _isBlend = true;
        _parts = [...compound.parts];
      } else if (wasBlend) {
        _isBlend = false;
        _parts = [];
      }
    });
  }

  String _inputOf(Decimal stored) => _molecule!
      .toDisplayAmount(stored, DosingBasis.mass, unit: _unit)
      .toRational()
      .localizedInput;

  void _onUnitChanged(DoseUnit unit) {
    if (unit == _unit) return;
    final amounts = {
      for (final controller in [_amount, _strength])
        controller: _stored(controller),
    };
    setState(() {
      _unit = unit;
      for (final MapEntry(key: controller, value: amount) in amounts.entries) {
        if (amount != null) controller.text = _inputOf(amount);
      }
    });
  }

  void _refresh() => setState(() {});

  Future<void> _save() async {
    final molecule = _molecule!;
    final contents = _contents!;
    final preferences = context.read<PreferencesService>();
    final unit = _unit;
    await save((store) async {
      if (molecule.isConvertibleMass && unit != null && !_isBlend) {
        await preferences.setCompoundDisplayUnit(molecule, unit);
      }
      final vial = Vial(
        id: 0,
        stage: _isPowder
            ? VialStage.powder
            : _together.isReserve
                ? VialStage.reserve
                : VialStage.inUse,
        name: _name.text.trim(),
        molecule: molecule,
        administrationRoute: AdministrationRoute.injection,
        ester: _ester,
        amount: contents.amount,
        parts: _isBlend ? _parts : const [],
        startStrength: contents.strength.value,
        mixedOn: _isPowder ? null : _mixedOn,
      ).withColumns(_details.toColumns());
      final problem = await store.addVials(
        vial,
        count: _together.number!,
        batch: _together.batchNamed(_name.text.trim()),
        keptFor: _keptFor,
      );
      if (problem == null && _isBlend) {
        await preferences.rememberShares(molecule, _parts);
      }
      return problem;
    }, closes: false)
        .then((isSaved) {
      if (isSaved && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final contents = _contents;
    final molecule = _molecule;
    return ModelForm(
      title: t.newVial,
      avatar: Symbols.vaccines_rounded,
      submitButtonLabel: t.add,
      submitButtonKey: const ValueKey('newVialAdd'),
      isFormValid: _isFormValid,
      saveChanges: _save,
      fields: [
        CompoundPickerField(
          value: molecule,
          onChanged: _onMoleculeChanged,
          label: t.molecule,
        ),
        if (_needsEster)
          FormDropdownField<Ester>(
            value: _ester,
            items: esterDropdownMenuItems(),
            onChanged: (ester) => setState(() => _ester = ester),
            label: t.ester,
          ),
        FormTextField(
          controller: _name,
          label: t.name,
          fieldKey: const ValueKey('newVialName'),
          inputType: TextInputType.text,
          onChanged: _refresh,
        ),
        FormSpacer(),
        TwoChoices(
          labels: [t.vialReady, t.vialPowder],
          keys: ['vialReady', 'vialPowder'],
          selected: _isPowder ? 1 : 0,
          onSelected: (index) => setState(() => _isPowder = index == 1),
        ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            SwitchTile(
              key: const ValueKey('vialBlend'),
              title: t.blend,
              subtitle: t.blendHint,
              value: _isBlend,
              onChanged: (isBlend) => setState(() => _isBlend = isBlend),
            ),
          ],
        ),
        if (_isBlend)
          BlendParts(
            parts: _parts,
            onChanged: (parts) => setState(() => _parts = parts),
            problem: _parts.isEmpty ? null : _blendProblem,
          )
        else ...[
          if (!_isPowder)
            TwoChoices(
              labels: [t.vialByTotal, t.vialByStrength],
              keys: ['vialByTotal', 'vialByStrength'],
              selected: _isByStrength ? 1 : 0,
              onSelected: (index) => setState(() => _isByStrength = index == 1),
            ),
          if (molecule != null && _unit != null)
            DoseUnitPicker(
              molecule: molecule,
              dosingBasis: DosingBasis.mass,
              selectedUnit: _unit!,
              onUnitChanged: _onUnitChanged,
            ),
          if (_knowsStrength)
            FormTextField(
              controller: _strength,
              label: t.vialStrength,
              fieldKey: const ValueKey('vialStrength'),
              suffixText: molecule?.strengthUnit(unit: _unit),
              inputType: const TextInputType.numberWithOptions(decimal: true),
              regexFormatter: RegexPatterns.floatNumber,
              errorText: _errorOf(_strength),
              onChanged: _refresh,
            )
          else
            FormTextField(
              controller: _amount,
              label: t.vialAmount,
              fieldKey: const ValueKey('vialAmount'),
              suffixText:
                  molecule?.localizedDisplayUnit(DosingBasis.mass, unit: _unit),
              inputType: const TextInputType.numberWithOptions(decimal: true),
              regexFormatter: RegexPatterns.floatNumber,
              errorText: _errorOf(_amount),
              onChanged: _refresh,
            ),
        ],
        if (!_isPowder)
          FormTextField(
            controller: _volume,
            label: t.vialVolume,
            fieldKey: const ValueKey('vialVolume'),
            suffixText: t.milliliters,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
            errorText: _errorOf(_volume),
            onChanged: _refresh,
          ),
        if (molecule != null && contents != null)
          VialContentsCard(
            molecule: molecule,
            unit: _unit,
            contents: contents,
            showsStrength: !_isPowder,
          ),
        FormTextField(
          controller: _together.count,
          label: t.vialCount,
          fieldKey: const ValueKey('vialCount'),
          inputType: TextInputType.number,
          regexFormatter: RegexPatterns.intNumber,
          onChanged: _refresh,
        ),
        _together.switches(
          _refresh,
          hasReserve: !_isPowder,
          reserveHint: t.vialReserveHint,
          others: [
            if (!_isPowder)
              SwitchTile(
                title: t.mixedOn,
                value: _mixedOn != null,
                onChanged: (value) =>
                    setState(() => _mixedOn = value ? clock.now() : null),
              ),
          ],
        ),
        KeptForField(
          person: _keptFor,
          onChanged: (person) => setState(() => _keptFor = person),
        ),
        if (_mixedOn case final mixedOn? when !_isPowder)
          FormDateTimeField(
            datetime: mixedOn,
            label: t.mixedOn,
            onChanged: (time) => setState(() => _mixedOn = time),
          ),
        ..._details.fields(_refresh),
      ],
    );
  }

  String? _errorOf(TextEditingController controller) => controller.text.isEmpty
      ? null
      : requiredStrictlyPositiveDecimal(controller.text);
}
