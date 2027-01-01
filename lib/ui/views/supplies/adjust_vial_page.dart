import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/supplies/saving.dart';
import 'package:mona/ui/views/supplies/vial_contents_card.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class AdjustVialPage extends StatefulWidget {
  final MedicationSupplyItem item;

  const AdjustVialPage({super.key, required this.item});

  @override
  State<AdjustVialPage> createState() => _AdjustVialPageState();
}

/// @agent claude-opus-5-6
class _AdjustVialPageState extends State<AdjustVialPage>
    with Saving<AdjustVialPage> {
  final _volume = TextEditingController();
  final _note = TextEditingController();
  AdjustmentReason _reason = AdjustmentReason.counted;

  @override
  void dispose() {
    _volume.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final contents =
        context.watch<SupplyItemProvider>().contentsOf(widget.item);
    final molecule = widget.item.molecule;
    final error =
        _volume.text.isEmpty ? null : requiredPositiveDecimal(_volume.text);
    final left = _volume.text.isEmpty || error != null
        ? null
        : contents.amountIn(_volume.text.toDecimal.toRational());
    final isTooMuch = left != null && left > widget.item.totalDose;
    return ModelForm(
      title: t.adjustVial,
      avatar: Symbols.straighten_rounded,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('adjustVialSave'),
      isFormValid: !isSaving && left != null && !isTooMuch,
      saveChanges: () => save(
        (store) => store.adjust(
          widget.item.id,
          left: left!,
          reason: _reason,
          note: switch (_note.text.trim()) { '' => null, final text => text },
        ),
      ),
      fields: [
        TitledCard(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: LargeValue(
                label: t.left,
                value: contents.localizedVolume,
              ),
            ),
          ],
        ),
        FormTextField(
          controller: _volume,
          label: t.leftInVialNow,
          fieldKey: const ValueKey('adjustVialVolume'),
          suffixText: contents.measure.localizedUnit(2),
          inputType: const TextInputType.numberWithOptions(decimal: true),
          regexFormatter: RegexPatterns.floatNumber,
          errorText: isTooMuch ? t.problemMoreThanItHeld : error,
          onChanged: () => setState(() {}),
        ),
        FormDropdownField<AdjustmentReason>(
          value: _reason,
          label: t.adjustmentReason,
          items: [
            for (final reason in AdjustmentReason.values)
              DropdownMenuItem(
                value: reason,
                child: Text(reason.localizedName),
              ),
          ],
          onChanged: (reason) => setState(() => _reason = reason ?? _reason),
        ),
        FormTextField(
          controller: _note,
          label: t.notes,
          fieldKey: const ValueKey('adjustVialNote'),
          inputType: TextInputType.text,
          onChanged: () {},
        ),
        if (left != null && !isTooMuch)
          VialContentsCard(
            molecule: molecule,
            contents: contents.withAmount(left),
            title: t.mixedResult,
          ),
      ],
    );
  }
}
