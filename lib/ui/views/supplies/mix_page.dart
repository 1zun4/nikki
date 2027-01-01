import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/stock_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/household/kept_for_tile.dart';
import 'package:mona/ui/views/supplies/batch_page.dart';
import 'package:mona/ui/views/supplies/bottle_page.dart';
import 'package:mona/ui/views/supplies/files_card.dart';
import 'package:mona/ui/views/supplies/saving.dart';
import 'package:mona/ui/views/supplies/stage_tiles.dart';
import 'package:mona/ui/views/supplies/stock_notice_lines.dart';
import 'package:mona/ui/views/supplies/stocked_page.dart';
import 'package:mona/ui/views/supplies/used_by_card.dart';
import 'package:mona/ui/views/supplies/vial_contents_card.dart';
import 'package:mona/ui/views/supplies/vial_details_page.dart';
import 'package:mona/ui/widgets/about_compound_tile.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_datetime_field.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:mona/util/ids.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class MixPage extends StatefulWidget {
  final Vial powder;

  const MixPage({super.key, required this.powder});

  @override
  State<MixPage> createState() => _MixPageState();
}

/// @agent claude-opus-5-6
class _MixPageState extends State<MixPage> with Saving<MixPage> {
  final List<(TextEditingController, int?)> _liquids = [
    (TextEditingController(), null),
  ];
  DateTime _mixedOn = clock.now();

  @override
  void dispose() {
    for (final (controller, _) in _liquids) {
      controller.dispose();
    }
    super.dispose();
  }

  Vial _powderOf(SupplyItemProvider supplies) =>
      supplies.powders
          .where((vial) => vial.id == widget.powder.id)
          .firstOrNull ??
      widget.powder;

  bool get _areComplete => _liquids.every(
        (it) => requiredStrictlyPositiveDecimal(it.$1.text) == null,
      );

  Future<void> _mix() => save(
        (store) => store.mix(
          _powderOf(context.read<SupplyItemProvider>()),
          [
            for (final (controller, bottleId) in _liquids)
              VialLiquid(
                id: randomId(),
                vialId: widget.powder.id,
                bottleId: bottleId,
                volume: controller.text.toDecimal.toRational(),
                time: _mixedOn,
              ),
          ],
          mixedOn: _mixedOn,
        ),
      );

  Future<void> _delete() async {
    final isConfirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deleteVialQuestion(name: widget.powder.name ?? t.vial),
    );
    if (isConfirmed != true) return;
    await save((store) async {
      await store.deletePowder(widget.powder.id);
      return null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final supplies = context.watch<SupplyItemProvider>();
    final powder = _powderOf(supplies);
    final part =
        supplies.partOf(FileHolder.vial, powder.id) ?? StockedPowder(powder);
    final molecule = powder.molecule!;
    final contents = _areComplete
        ? _liquids.fold(
            VialContents.powder(powder.amount ?? Decimal.zero),
            (contents, it) =>
                contents.withLiquid(it.$1.text.toDecimal.toRational()),
          )
        : null;
    return ModelForm(
      title: powder.name ?? t.vial,
      avatar: Symbols.vaccines_rounded,
      submitButtonLabel: t.mixVial,
      submitButtonIcon: Symbols.water_drop_rounded,
      submitButtonKey: const ValueKey('mixVial'),
      deleteButtonKey: const ValueKey('deletePowder'),
      isFormValid:
          !isSaving && _areComplete && powder.stage == VialStage.powder,
      saveChanges: _mix,
      onDelete: _delete,
      actions: [
        IconButton(
          tooltip: t.editDetails,
          icon: const Icon(Symbols.edit_rounded),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => VialDetailsPage(
                vial: powder,
                name: powder.name ?? t.vial,
              ),
            ),
          ),
        ),
      ],
      fields: [
        TitledCard(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: LargeValue(
                label: '${molecule.localizedNameWithEster(powder.ester)}'
                    ' • ${powder.stage.localizedName}',
                value: molecule.localizedMass(powder.amount ?? Decimal.zero),
              ),
            ),
            for (final part in powder.parts)
              Padding(
                padding: const EdgeInsets.all(16),
                child: LargeValue(
                  label: part.molecule.localizedName,
                  value: part.localizedShare(part.amount.toRational()),
                ),
              ),
          ],
        ),
        for (final (index, (controller, bottleId)) in _liquids.indexed) ...[
          if (supplies.bottlesToMixWith.isNotEmpty)
            BottleField(
              key: ObjectKey(controller),
              value: bottleId,
              onChanged: (id) =>
                  setState(() => _liquids[index] = (controller, id)),
            ),
          FormTextField(
            controller: controller,
            label: t.mixingLiquidAdded,
            fieldKey: ValueKey('mixingVolume_$index'),
            suffixText: t.milliliters,
            suffixIcon: index == 0
                ? null
                : IconButton(
                    tooltip: t.removeBottle,
                    icon: const Icon(Symbols.delete_rounded),
                    onPressed: () => setState(() => _liquids.removeAt(index)),
                  ),
            inputType: const TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
            errorText: controller.text.isEmpty
                ? null
                : requiredStrictlyPositiveDecimal(controller.text),
            onChanged: () => setState(() {}),
          ),
        ],
        if (_liquids.length < 4)
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(vertical: 8),
            children: [
              TappableListTile(
                key: const ValueKey('anotherBottle'),
                leading: const Icon(Symbols.add_rounded),
                title: t.anotherBottle,
                onTap: () => setState(
                    () => _liquids.add((TextEditingController(), null))),
              ),
            ],
          ),
        FormDateTimeField(
          datetime: _mixedOn,
          label: t.mixedOn,
          onChanged: (time) => setState(() => _mixedOn = time),
        ),
        if (contents != null)
          VialContentsCard(
            molecule: molecule,
            contents: contents,
            title: t.mixedResult,
          ),
        if (part.localizedDue(context.intlLanguageTag) case final due?)
          TitledCard(children: [
            TappableListTile(
              leading: const Icon(Symbols.event_rounded),
              title: due,
            ),
          ]),
        StockNoticeCard(part),
        UsedByCard(part),
        if (powder.note case final note?)
          TitledCard(children: [
            TappableListTile(
              leading: const Icon(Symbols.notes_rounded),
              title: note,
              subtitle: t.notes,
            ),
          ]),
        if (powder.batchId case final batchId?)
          TitledCard(children: [BatchTile(id: batchId)]),
        TitledCard(
          children: [
            AnotherTile(part),
            ...stageTiles(
              part,
              (change) => save((store) async {
                await change(store);
                return null;
              }, closes: false),
            ),
          ],
        ),
        KeptForTile(part),
        FilesCard(holder: part.holder, id: part.id),
        TitledCard(children: [AboutCompoundTile(molecule)]),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class BottleField extends StatelessWidget {
  final int? value;
  final ValueChanged<int?> onChanged;

  const BottleField({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final supplies = context.watch<SupplyItemProvider>();
    final bottles = [
      for (final (bottle, left) in supplies.bottles)
        if (bottle.id == value ||
            supplies.bottlesToMixWith.any((it) => it.id == bottle.id))
          (bottle, left),
    ];
    return FormDropdownField<int?>(
      value: bottles.any((it) => it.$1.id == value) ? value : null,
      label: t.bottle,
      items: [
        DropdownMenuItem(child: Text(t.bottleNone)),
        for (final (bottle, left) in bottles)
          DropdownMenuItem(
            value: bottle.id,
            child: Text(bottle.localizedLeft(left)),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
