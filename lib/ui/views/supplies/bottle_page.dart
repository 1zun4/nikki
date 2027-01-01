import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/vial_store.dart';
import 'package:mona/ui/views/household/kept_for_field.dart';
import 'package:mona/ui/views/household/kept_for_tile.dart';
import 'package:mona/ui/views/supplies/batch_page.dart';
import 'package:mona/ui/views/supplies/bought_together.dart';
import 'package:mona/ui/views/supplies/files_card.dart';
import 'package:mona/ui/views/supplies/saving.dart';
import 'package:mona/ui/views/supplies/stage_tiles.dart';
import 'package:mona/ui/views/supplies/stocked_page.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_date_field.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:mona/util/ids.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
class BottlePage extends StatefulWidget {
  final MixingLiquid? bottle;
  final Rational? left;
  final String brand;
  final Decimal? volume;
  final int? keptFor;

  const BottlePage({
    super.key,
    this.bottle,
    this.left,
    this.brand = '',
    this.volume,
    this.keptFor,
  });

  @override
  State<BottlePage> createState() => _BottlePageState();
}

/// @agent claude-opus-5-6
class _BottlePageState extends State<BottlePage> with Saving<BottlePage> {
  late final _volume = TextEditingController(
      text: (widget.bottle?.volume ?? widget.volume)?.localizedInput);
  late final _brand =
      TextEditingController(text: widget.bottle?.brand ?? widget.brand);
  late final _lot = TextEditingController(text: widget.bottle?.lot);
  late final _note = TextEditingController(text: widget.bottle?.note);
  late Date? _openedOn = widget.bottle?.openedOn;
  late Date? _discardOn = widget.bottle?.discardOn;
  late Date? _expiresOn = widget.bottle?.expiresOn;
  final _together = BoughtTogether();
  late int? _keptFor = widget.keptFor;

  @override
  void dispose() {
    _volume.dispose();
    _brand.dispose();
    _lot.dispose();
    _note.dispose();
    _together.dispose();
    super.dispose();
  }

  StockedBottle? _partIn(SupplyItemProvider supplies) =>
      switch (widget.bottle) {
        final bottle? =>
          supplies.partOf(FileHolder.bottle, bottle.id) as StockedBottle?,
        null => null,
      };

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
      final brand = _brand.text.trim();
      final lot = _lot.text.trim();
      final note = _note.text.trim();
      final before = (await store.bottles())
              .where((it) => it.id == widget.bottle?.id)
              .firstOrNull ??
          MixingLiquid(
            id: randomId(),
            volume: _volume.text.toDecimal,
            stage: _together.isReserve ? VialStage.reserve : VialStage.inUse,
          );
      final bottle = before.withColumns({
        'volume': '${_volume.text.toDecimal}',
        'brand': brand.isEmpty ? null : brand,
        'lot': lot.isEmpty ? null : lot,
        'openedOn': _openedOn?.toString(),
        'discardOn': _discardOn?.toString(),
        'expiresOn': _expiresOn?.toString(),
        'note': note.isEmpty ? null : note,
      });
      if (widget.bottle == null) {
        await store.addBottles(
          bottle,
          count: _together.number!,
          batch: _together.batchNamed(brand.isEmpty ? t.mixingLiquid : brand),
          keptFor: _keptFor,
        );
      } else {
        await store.saveBottle(bottle);
      }
      return null;
    }, closes: false);
    if (isSaved && mounted) {
      Navigator.of(context, rootNavigator: widget.bottle == null).pop();
    }
  }

  Future<void> _changeStage(
    Future<void> Function(VialStore store) change,
  ) async {
    final before = _partIn(context.read<SupplyItemProvider>())!.bottle.openedOn;
    final isSaved = await save((store) async {
      await change(store);
      return null;
    }, closes: false);
    if (!isSaved || !mounted) return;
    final after = _partIn(context.read<SupplyItemProvider>())?.bottle.openedOn;
    if (after != before) setState(() => _openedOn = after);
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
  Widget build(BuildContext context) {
    final part = _partIn(context.watch<SupplyItemProvider>());
    return ModelForm(
      title: widget.bottle?.brand ?? t.mixingLiquid,
      avatar: Symbols.water_drop_rounded,
      submitButtonLabel: widget.bottle == null ? t.add : t.save,
      submitButtonKey: const ValueKey('bottleSave'),
      deleteButtonKey: const ValueKey('bottleDelete'),
      isFormValid: !isSaving &&
          _volume.text.isNotEmpty &&
          _volumeError == null &&
          _together.number != null,
      saveChanges: _save,
      onDelete: widget.bottle == null ? null : _delete,
      fields: [
        if (widget.left case final left?)
          TitledCard(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: LargeValue(
                  label: part == null
                      ? t.left
                      : '${t.left} • ${part.stage.localizedName}',
                  value: left.localizedVolume,
                ),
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
        FormDateField(
          date: _expiresOn,
          label: t.expiresOn,
          onChanged: (date) => setState(() => _expiresOn = date),
          onCleared: () => setState(() => _expiresOn = null),
        ),
        FormTextField(
          controller: _note,
          label: t.notes,
          fieldKey: const ValueKey('bottleNote'),
          inputType: TextInputType.multiline,
          multiline: true,
          onChanged: _refresh,
        ),
        if (widget.bottle == null) ...[
          FormTextField(
            controller: _together.count,
            label: t.vialCount,
            fieldKey: const ValueKey('bottleCount'),
            inputType: TextInputType.number,
            regexFormatter: RegexPatterns.intNumber,
            onChanged: _refresh,
          ),
          _together.switches(_refresh),
          KeptForField(
            person: _keptFor,
            onChanged: (person) => setState(() => _keptFor = person),
          ),
        ],
        if (part?.batchId case final batchId?)
          TitledCard(children: [BatchTile(id: batchId)]),
        if (part != null) ...[
          TitledCard(children: [
            AnotherTile(part),
            ...stageTiles(part, _changeStage),
          ]),
          KeptForTile(part),
          FilesCard(holder: part.holder, id: part.id),
        ],
      ],
    );
  }
}

/// @agent claude-opus-5-6
extension BottleName on MixingLiquid {
  String localizedLeft(Rational left) =>
      '${brand ?? t.bottle} • ${t.leftOf(left: left.localizedVolume)}';
}
