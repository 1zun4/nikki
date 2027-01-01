import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/supplies/adjust_vial_page.dart';
import 'package:mona/ui/views/supplies/counted_start_page.dart';
import 'package:mona/ui/views/supplies/mix_page.dart';
import 'package:mona/ui/views/supplies/saving.dart';
import 'package:mona/ui/views/supplies/strength_change.dart';
import 'package:mona/ui/views/supplies/vial_start_page.dart';
import 'package:mona/ui/widgets/forms/form_datetime_field.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:mona/util/fractions.dart';
import 'package:mona/util/ids.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:provider/provider.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
class VialLiquidPage extends StatefulWidget {
  final int vialId;
  final VialLiquid? liquid;

  const VialLiquidPage({super.key, required this.vialId, this.liquid});

  @override
  State<VialLiquidPage> createState() => _VialLiquidPageState();
}

/// @agent claude-opus-5-6
class _VialLiquidPageState extends State<VialLiquidPage>
    with Saving<VialLiquidPage> {
  late final int _id = widget.liquid?.id ?? randomId();
  late final _note = TextEditingController(text: widget.liquid?.note);
  late int? _bottleId = widget.liquid?.bottleId;
  late DateTime _time = widget.liquid?.time.toLocal() ?? clock.now();
  bool _hasNewTime = false;
  late Calculated? _added = switch (widget.liquid?.volume) {
    final volume? => (value: volume, problem: null),
    null => null,
  };

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  VialLiquid? get _liquid => switch (_added?.value) {
        final volume? => VialLiquid(
            id: _id,
            vialId: widget.vialId,
            bottleId: _bottleId,
            volume: volume,
            time: _hasNewTime ? _time : widget.liquid?.time ?? _time,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          ),
        null => null,
      };

  List<VialLiquid> _others(VialHistory history) => [
        for (final it in history.liquids)
          if (it.id != _id) it,
      ];

  void _replaceWith(Widget page) => Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => page),
      );

  Future<void> _delete(VialHistory history) async {
    final isConfirmed = await confirmStrengthChange(
      context,
      [(before: history, after: history.withLiquids(_others(history)))],
      title: t.deleteLiquid,
      confirmLabel: t.delete,
    );
    if (isConfirmed) {
      await save((store) => store.deleteLiquid(widget.liquid!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final history =
        context.watch<SupplyItemProvider>().historyOf(widget.vialId);
    if (history == null) return const Scaffold();
    final before = widget.liquid;
    final isAtMixing = before != null && history.isAtMixing(before);
    final liquid = _liquid;
    final others = _others(history);
    final after = liquid == null
        ? null
        : history.withLiquids(before == null
            ? [...others, liquid]
            : [for (final it in history.liquids) it.id == _id ? liquid : it]);
    final needsSprayVolume =
        history.now.liquid.problem == VialProblem.noSprayVolume;
    return ModelForm(
      title: before == null ? t.addLiquid : t.changeLiquid,
      avatar: Symbols.water_drop_rounded,
      submitButtonLabel: before == null ? t.add : t.save,
      submitButtonKey: const ValueKey('vialLiquidSave'),
      deleteButtonKey: const ValueKey('vialLiquidDelete'),
      isFormValid: !isSaving && liquid != null && !needsSprayVolume,
      saveChanges: () => save(
        (store) => before == null
            ? store.addLiquid(liquid!)
            : store.changeLiquid(liquid!),
      ),
      onDelete: before == null || isAtMixing ? null : () => _delete(history),
      fields: [
        if (needsSprayVolume) ...[
          Padding(
            padding: const EdgeInsets.all(contentInset),
            child: ProblemText(VialProblem.noSprayVolume.localizedText),
          ),
          TitledCard(
            children: [
              TappableListTile(
                key: const ValueKey('enterSprayVolume'),
                leading: const Icon(Symbols.edit_rounded),
                title: t.correctStart,
                onTap: () =>
                    _replaceWith(CountedStartPage(itemId: widget.vialId)),
              ),
            ],
          ),
        ] else
          LiquidFields(
            molecule: history.item.molecule,
            contents: (before == null ? history : history.withLiquids(others))
                .contentsBefore(_time, _id),
            added: _added,
            isAtMixing: isAtMixing,
            onChanged: (added) => setState(() => _added = added),
          ),
        if (_added?.problem case final problem?)
          Padding(
            padding: const EdgeInsets.all(contentInset),
            child: ProblemText(problem.localizedText),
          ),
        if (_added?.problem == VialProblem.takesLiquidAway)
          TitledCard(
            children: [
              TappableListTile(
                key: const ValueKey('liquidToAdjustment'),
                leading: const Icon(Symbols.straighten_rounded),
                title: t.adjustVial,
                onTap: () => _replaceWith(AdjustVialPage(item: history.item)),
              ),
              TappableListTile(
                key: const ValueKey('liquidToStart'),
                leading: const Icon(Symbols.edit_rounded),
                title: t.strengthWrongFromStart,
                onTap: () => _replaceWith(
                  switch (
                      history.liquids.where(history.isAtMixing).firstOrNull) {
                    final mixing? =>
                      VialLiquidPage(vialId: widget.vialId, liquid: mixing),
                    null when history.isCounted =>
                      CountedStartPage(itemId: widget.vialId),
                    null => VialStartPage(vialId: widget.vialId),
                  },
                ),
              ),
            ],
          ),
        BottleField(
          value: _bottleId,
          onChanged: (id) => setState(() => _bottleId = id),
        ),
        if (!isAtMixing)
          FormDateTimeField(
            datetime: _time,
            label: t.time,
            onChanged: (time) => setState(() {
              _time = time;
              _hasNewTime = true;
            }),
          ),
        FormTextField(
          controller: _note,
          label: t.notes,
          inputType: TextInputType.text,
          onChanged: () => setState(() {}),
        ),
        if (after != null) StrengthChange(before: history, after: after),
      ],
    );
  }
}

/// @agent claude-opus-5-6
enum _Known { added, volume, strength }

/// @agent claude-opus-5-6
class LiquidFields extends StatefulWidget {
  final Molecule molecule;
  final VialContents contents;
  final Calculated? added;
  final bool isAtMixing;
  final ValueChanged<Calculated?> onChanged;

  const LiquidFields({
    super.key,
    required this.molecule,
    required this.contents,
    required this.added,
    this.isAtMixing = false,
    required this.onChanged,
  });

  @override
  State<LiquidFields> createState() => _LiquidFieldsState();
}

/// @agent claude-opus-5-6
class _LiquidFieldsState extends State<LiquidFields> {
  final _controllers = {
    for (final known in _Known.values) known: TextEditingController(),
  };
  _Known _known = _Known.added;
  late final DoseUnit? _unit = widget.molecule.displayDoseUnit();

  @override
  void initState() {
    super.initState();
    _controllers[_Known.added]!.text = switch (widget.added?.value) {
      final volume? => volume.localized(digits: 3),
      null => '',
    };
    _fill(widget.added);
  }

  @override
  void didUpdateWidget(LiquidFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.contents;
    final now = widget.contents;
    if (before.amount == now.amount && before.strength == now.strength) return;
    if (_known == _Known.added) {
      _fill(widget.added);
    } else {
      final added = _calculate();
      _fill(added);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onChanged(added);
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Calculated? _calculate() {
    final entered = _controllers[_known]!.text.toDecimalOrNull;
    if (entered == null) return null;
    return switch (_known) {
      _Known.added => entered.toRational() > Rational.zero
          ? (value: entered.toRational(), problem: null)
          : (value: null, problem: VialProblem.notPositive),
      _Known.volume => widget.contents.liquidForVolume(entered.toRational()),
      _Known.strength => widget.contents.liquidForStrength(
          widget.molecule
              .toStoredAmount(entered, DosingBasis.mass, unit: _unit)
              .toRational(),
        ),
    };
  }

  void _fill(Calculated? added) {
    final after = switch (added?.value) {
      final volume? => widget.contents.withLiquid(volume),
      null => null,
    };
    for (final MapEntry(key: known, value: controller)
        in _controllers.entries) {
      if (known == _known) continue;
      controller.text = switch (known) {
            _Known.added => added?.value?.localized(digits: 3),
            _Known.volume => after?.liquid.value?.localized(digits: 3),
            _Known.strength => switch (after?.strength.value) {
                final strength? => widget.molecule
                    .localizedNumberOf(strength.stored, unit: _unit, digits: 4),
                null => null,
              },
          } ??
          '';
    }
  }

  void _onEdited(_Known known) {
    _known = known;
    final added = _calculate();
    _fill(added);
    widget.onChanged(added);
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.isAtMixing)
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: contentInset, vertical: 8),
              child: Text(t.liquidExplanation),
            ),
          for (final (known, label, suffix) in [
            (_Known.added, t.liquidAdded, t.milliliters),
            if (!widget.isAtMixing) ...[
              (_Known.volume, t.volumeAfterwards, t.milliliters),
              (
                _Known.strength,
                t.strengthAfterwards,
                widget.molecule.strengthUnit(
                  unit: _unit,
                  measure: widget.contents.measure,
                )
              ),
            ],
          ])
            FormTextField(
              controller: _controllers[known]!,
              label: label,
              fieldKey: ValueKey('liquid_${known.name}'),
              suffixText: suffix,
              inputType: const TextInputType.numberWithOptions(decimal: true),
              regexFormatter: RegexPatterns.floatNumber,
              onChanged: () => _onEdited(known),
            ),
        ],
      );
}
