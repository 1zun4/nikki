import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/supplies/blend_parts.dart';
import 'package:mona/ui/views/supplies/counted_start_page.dart';
import 'package:mona/ui/views/supplies/saving.dart';
import 'package:mona/ui/views/supplies/strength_change.dart';
import 'package:mona/ui/views/supplies/vial_contents_card.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/fractions.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
class VialStartPage extends StatefulWidget {
  final int vialId;

  const VialStartPage({super.key, required this.vialId});

  @override
  State<VialStartPage> createState() => _VialStartPageState();
}

/// @agent claude-opus-5-6
class _VialStartPageState extends State<VialStartPage>
    with Saving<VialStartPage> {
  late final VialHistory _before =
      context.read<SupplyItemProvider>().historyOf(widget.vialId)!;
  late final DoseUnit? _unit = _before.item.molecule.displayDoseUnit();
  late final bool _isMixed = _before.liquids.any(_before.isAtMixing);
  late final String _amountText = _before.item.molecule
      .toDisplayAmount(_before.start.amount, DosingBasis.mass, unit: _unit)
      .localizedInput;
  late final String _volumeText =
      _before.start.volume.value?.localized(digits: 3) ?? '';
  late final String _strengthText = switch (_before.start.strength.value) {
    final strength? => _before.item.molecule
        .localizedNumberOf(strength.stored, unit: _unit, digits: 4),
    null => '',
  };
  late final _amount = TextEditingController(text: _amountText);
  late final _volume = TextEditingController(text: _volumeText);
  late final _strength = TextEditingController(text: _strengthText);
  bool _isByStrength = false;

  @override
  void dispose() {
    for (final controller in [_amount, _volume, _strength]) {
      controller.dispose();
    }
    super.dispose();
  }

  Decimal? _stored(TextEditingController controller) =>
      switch (controller.text.toDecimalOrNull) {
        final entered? => _before.item.molecule
            .toStoredAmount(entered, DosingBasis.mass, unit: _unit),
        null => null,
      };

  Rational? get _enteredVolume => _volume.text == _volumeText
      ? _before.start.volume.value
      : _volume.text.toDecimalOrNull?.toRational();

  VialContents? get _contents {
    final volume = _enteredVolume;
    if (volume == null) return null;
    if (_isByStrength) {
      final strength = _strength.text == _strengthText
          ? _before.start.strength.value
          : _stored(_strength)?.toRational();
      return strength == null
          ? null
          : VialContents.ofStrength((volume * strength).stored, strength);
    }
    final amount = _stored(_amount);
    return amount == null
        ? null
        : VialContents.powder(amount).withLiquid(volume);
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final history =
        context.watch<SupplyItemProvider>().historyOf(widget.vialId);
    if (history == null) return const Scaffold();
    if (history.isCounted) return CountedStartPage(itemId: widget.vialId);
    final molecule = history.item.molecule;
    final contents = _contents;
    final strength = contents?.strength.value;
    final isChanged = contents != null &&
        contents.amount > Decimal.zero &&
        strength != null &&
        (contents.amount != history.start.amount ||
            strength != history.start.strength.value);
    return ModelForm(
      title: t.correctStart,
      avatar: Symbols.vaccines_rounded,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('vialStartSave'),
      isFormValid: !isSaving && isChanged,
      saveChanges: () => save(
        (store) => store.correctStart(
          widget.vialId,
          totalDose: contents!.amount,
          strength: strength!,
        ),
      ),
      fields: [
        if (!_isMixed)
          TwoChoices(
            labels: [t.vialByTotal, t.vialByStrength],
            keys: ['startByTotal', 'startByStrength'],
            selected: _isByStrength ? 1 : 0,
            onSelected: (index) => setState(() => _isByStrength = index == 1),
          ),
        if (_isByStrength)
          _field(
            _strength,
            key: 'startStrength',
            label: t.vialStrength,
            suffix: molecule.strengthUnit(unit: _unit),
          )
        else
          _field(
            _amount,
            key: 'startAmount',
            label: t.vialAmount,
            suffix:
                molecule.localizedDisplayUnit(DosingBasis.mass, unit: _unit),
          ),
        if (!_isMixed)
          _field(
            _volume,
            key: 'startVolume',
            label: t.vialVolume,
            suffix: t.milliliters,
          ),
        if (contents != null)
          VialContentsCard(
            molecule: molecule,
            unit: _unit,
            contents: contents,
            title: t.vialFilled,
          ),
        if (isChanged)
          StrengthChange(
            before: history,
            after: history.withStart(
              totalDose: contents.amount,
              strength: strength,
            ),
          ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller, {
    required String key,
    required String label,
    required String suffix,
  }) =>
      FormTextField(
        controller: controller,
        label: label,
        fieldKey: ValueKey(key),
        suffixText: suffix,
        inputType: const TextInputType.numberWithOptions(decimal: true),
        regexFormatter: RegexPatterns.floatNumber,
        errorText: controller.text.isEmpty
            ? null
            : requiredStrictlyPositiveDecimal(controller.text),
        onChanged: _refresh,
      );
}
