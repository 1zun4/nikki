import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/supplies/saving.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_date_field.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:mona/util/ids.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
class BottlePage extends StatefulWidget {
  final MixingLiquid? bottle;
  final Rational? left;
  final String brand;

  const BottlePage({super.key, this.bottle, this.left, this.brand = ''});

  @override
  State<BottlePage> createState() => _BottlePageState();
}

/// @agent claude-opus-5-6
class _BottlePageState extends State<BottlePage> with Saving<BottlePage> {
  late final _volume =
      TextEditingController(text: widget.bottle?.volume.localizedInput);
  late final _brand =
      TextEditingController(text: widget.bottle?.brand ?? widget.brand);
  late final _lot = TextEditingController(text: widget.bottle?.lot);
  late Date? _openedOn = widget.bottle?.openedOn;
  late Date? _discardOn = widget.bottle?.discardOn;

  @override
  void dispose() {
    _volume.dispose();
    _brand.dispose();
    _lot.dispose();
    super.dispose();
  }

  Rational get _used => switch ((widget.bottle, widget.left)) {
        (final bottle?, final left?) => bottle.volume.toRational() - left,
        _ => Rational.zero,
      };

  String? get _volumeError {
    if (_volume.text.isEmpty) return null;
    final error = requiredStrictlyPositiveDecimal(_volume.text);
    if (error != null) return error;
    return _volume.text.toDecimal.toRational() < _used
        ? '${t.bottleUsed}: ${_used.localizedVolume}'
        : null;
  }

  Future<void> _save() async {
    final isSaved = await save((store) async {
      await store.saveBottle(MixingLiquid(
        id: widget.bottle?.id ?? randomId(),
        volume: _volume.text.toDecimal,
        brand: _brand.text.trim().isEmpty ? null : _brand.text.trim(),
        lot: _lot.text.trim().isEmpty ? null : _lot.text.trim(),
        openedOn: _openedOn,
        discardOn: _discardOn,
      ));
      return null;
    }, closes: false);
    if (isSaved && mounted) {
      Navigator.of(context, rootNavigator: widget.bottle == null).pop();
    }
  }

  Future<void> _delete() async {
    final isConfirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deleteVialQuestion(
          name: _brand.text.isEmpty ? t.bottle : _brand.text),
    );
    if (isConfirmed != true) return;
    await save((store) async {
      await store.deleteBottle(widget.bottle!.id);
      return null;
    });
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) => ModelForm(
        title: widget.bottle?.brand ?? t.mixingLiquid,
        avatar: Symbols.water_drop_rounded,
        submitButtonLabel: widget.bottle == null ? t.add : t.save,
        submitButtonKey: const ValueKey('bottleSave'),
        deleteButtonKey: const ValueKey('bottleDelete'),
        isFormValid:
            !isSaving && _volume.text.isNotEmpty && _volumeError == null,
        saveChanges: _save,
        onDelete: widget.bottle == null ? null : _delete,
        fields: [
          if (widget.left case final left?)
            TitledCard(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: LargeValue(label: t.left, value: left.localizedVolume),
                ),
              ],
            ),
          FormTextField(
            controller: _volume,
            label: t.bottleVolume,
            fieldKey: const ValueKey('bottleVolume'),
            suffixText: t.milliliters,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
            errorText: _volumeError,
            onChanged: _refresh,
          ),
          FormTextField(
            controller: _brand,
            label: t.brand,
            fieldKey: const ValueKey('bottleBrand'),
            inputType: TextInputType.text,
            onChanged: _refresh,
          ),
          FormTextField(
            controller: _lot,
            label: t.lotNumber,
            inputType: TextInputType.text,
            onChanged: _refresh,
          ),
          FormDateField(
            date: _openedOn,
            label: t.openedOn,
            onChanged: (date) => setState(() => _openedOn = date),
            onCleared: () => setState(() => _openedOn = null),
          ),
          FormDateField(
            date: _discardOn,
            label: t.discardOn,
            onChanged: (date) => setState(() => _discardOn = date),
            onCleared: () => setState(() => _discardOn = null),
          ),
        ],
      );
}

/// @agent claude-opus-5-6
extension BottleName on MixingLiquid {
  String localizedLeft(Rational left) =>
      '${brand ?? t.bottle} • ${t.leftOf(left: left.localizedVolume)}';
}
