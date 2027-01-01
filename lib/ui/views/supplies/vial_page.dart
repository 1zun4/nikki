import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/household/kept_for_tile.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/views/supplies/adjust_vial_page.dart';
import 'package:mona/ui/views/supplies/batch_page.dart';
import 'package:mona/ui/views/supplies/counted_start_page.dart';
import 'package:mona/ui/views/supplies/edit_item_page.dart';
import 'package:mona/ui/views/supplies/files_card.dart';
import 'package:mona/ui/views/supplies/saving.dart';
import 'package:mona/ui/views/supplies/stage_tiles.dart';
import 'package:mona/ui/views/supplies/stock_notice_lines.dart';
import 'package:mona/ui/views/supplies/strength_change.dart';
import 'package:mona/ui/views/supplies/vial_details_page.dart';
import 'package:mona/ui/views/supplies/vial_drawing.dart';
import 'package:mona/ui/views/supplies/vial_liquid_page.dart';
import 'package:mona/ui/views/supplies/vial_start_page.dart';
import 'package:mona/ui/widgets/about_compound_tile.dart';
import 'package:mona/ui/widgets/collapsible_facts_card.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';
import 'package:rational/rational.dart';

const _sharedPenFactId = 'glp_1_never_share_pen';

/// @agent claude-opus-5-6
class VialPage extends StatefulWidget {
  final int id;

  const VialPage({super.key, required this.id});

  @override
  State<VialPage> createState() => _VialPageState();
}

/// @agent claude-opus-5-6
class _VialPageState extends State<VialPage> with Saving<VialPage> {
  bool _showsAll = false;
  bool _isClosing = false;

  void _open(Widget page) => Navigator.of(context).push(
        MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => page),
      );

  Future<void> _answer(VialStep step, {required bool keepsDraw}) async {
    final intakes = context.read<MedicationIntakeProvider>();
    try {
      await save(
        (store) => keepsDraw
            ? store.keepDrawnVolume(widget.id, step)
            : store.keepDose(widget.id, step),
        closes: false,
      );
    } finally {
      await intakes.fetchIntakes();
    }
  }

  Future<void> _deleteAdjustment(
    VialHistory history,
    SupplyAdjustment adjustment,
  ) async {
    final isConfirmed = await confirmStrengthChange(
      context,
      [
        (
          before: history,
          after: history.copyWith(adjustments: [
            for (final it in history.adjustments)
              if (it.id != adjustment.id) it,
          ]),
        ),
      ],
      title: t.deleteAdjustment,
      confirmLabel: t.delete,
    );
    if (isConfirmed) {
      await save((store) => store.deleteAdjustment(adjustment), closes: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final supplies = context.watch<SupplyItemProvider>();
    context.watchOrNull<PreferencesService>();
    final item = supplies.getItemById(widget.id);
    final history = supplies.historyOf(widget.id);
    if (item is! MedicationSupplyItem || history == null) {
      if (!supplies.isLoading && !_isClosing) {
        _isClosing = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final route = mounted ? ModalRoute.of(context) : null;
          if (route != null) Navigator.of(context).removeRoute(route);
        });
      }
      return const Scaffold();
    }
    final part = supplies.partOf(FileHolder.supplyItem, item.id)!;
    final stage = part.stage;
    final vial = history.vial;
    return Scaffold(
      appBar: AppBar(
        title: Text(item.name),
        actions: [
          IconButton(
            key: const ValueKey('editVial'),
            tooltip: t.editItem,
            icon: const Icon(Symbols.edit_rounded),
            onPressed: () => _open(EditItemPage(item: item)),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _contents(context, history, stage),
              _notice(context, part),
              _questions(context, history),
              _actions(history, part),
              if (vial != null && vial.parts.isNotEmpty)
                TitledCard(
                  title: t.blendParts,
                  children: [
                    for (final (part, share)
                        in partsOfDose([(history, history.now.amount)]))
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: LargeValue(
                          label: part.molecule.localizedName,
                          value: part.localizedShare(share),
                        ),
                      ),
                  ],
                ),
              if (vial?.batchId case final batchId?)
                TitledCard(children: [BatchTile(id: batchId)]),
              _details(context, history),
              KeptForTile(part, closesItself: true),
              FilesCard(holder: part.holder, id: part.id),
              CollapsibleFactsCard(facts: _factsOf(context, history)),
              TitledCard(children: [AboutCompoundTile(item.molecule)]),
              _history(context, history),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  List<Fact> _factsOf(BuildContext context, VialHistory history) {
    final compounds = {
      history.item.molecule.normalizedName,
      for (final part in history.vial?.parts ?? const [])
        part.normalizedCompound,
    };
    return [
      for (final fact
          in context.watchOrNull<FactProvider>()?.allFacts ?? const <Fact>[])
        if ((fact.aspect == FactAspect.taking ||
                fact.aspect == FactAspect.storage) &&
            fact.alongside.isEmpty &&
            fact.holdsFor(history.item.administrationRoute.name) &&
            (fact.id != _sharedPenFactId || history.pen != null) &&
            fact.compounds.any(compounds.contains))
          fact,
    ];
  }

  Widget _contents(BuildContext context, VialHistory history, VialStage stage) {
    final colors = Theme.of(context).colorScheme;
    final molecule = history.item.molecule;
    final now = history.now;
    return TitledCard(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 16,
            runSpacing: 16,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: history.isCounted ||
                          history.item.administrationRoute !=
                              AdministrationRoute.injection
                      ? Icon(
                          history.item.administrationRoute.icon,
                          size: 88,
                          color: colors.onPrimary,
                        )
                      : VialDrawing(
                          ratio: history.item.getRatio(),
                          size: 88,
                        ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  Chip(label: Text(stage.localizedName)),
                  LargeValue(
                    label: t.left,
                    value: now.localizedVolume,
                    color: colors.tertiary,
                  ),
                  if (!now.countsOnly(molecule))
                    LargeValue(
                      label: t.leftOfTotal(
                        total: molecule.localizedMass(history.item.totalDose),
                      ),
                      value: molecule.localizedMass(now.amount),
                    ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: LargeValue(
            key: const ValueKey('strengthNow'),
            label: '${history.pen == null ? t.vialStrength : t.pen} • '
                '${molecule.localizedNameWithEster(history.item.ester)}',
            value: now.localizedStrength(molecule),
          ),
        ),
      ],
    );
  }

  Widget _notice(BuildContext context, Stocked part) {
    final limits = context.readOrNull<PreferencesService>()?.stockLimits ??
        const StockLimits();
    final notice =
        context.watchSupplyNotices().firstWhereOrNull((it) => it.part == part);
    if (notice == null) return const SizedBox.shrink();
    return TitledCard(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: StockNoticeLines(
            notice,
            limits: limits,
            showsLaterRunOut: true,
          ),
        ),
      ],
    );
  }

  Widget _questions(BuildContext context, VialHistory history) {
    final molecule = history.item.molecule;
    final steps = history.dosesWithOtherStrength;
    if (steps.isEmpty) return const SizedBox.shrink();
    return TitledCard(
      title: t.doseQuestions,
      children: [
        for (final step in steps)
          if ((
            step.drawnVolume,
            step.doseOfDrawnVolume,
            step.volumeOfDose,
            step.after.strength.value,
          )
              case (
                final drawn?,
                final doseOfDrawn?,
                final volumeOfDose?,
                final real?,
              ))
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      const Icon(Symbols.help_rounded),
                      Expanded(
                        child: Text([
                          if (context.nameOfOtherTaking(step.dose!.intakeId)
                              case final name?)
                            name,
                          t.doseQuestion(
                            date: _dateOf(context, step.time),
                            typed: molecule.localizedStrength(
                              step.dose!.strength!.toRational(),
                              measure: history.measure,
                            ),
                            real: molecule.localizedStrength(
                              real,
                              measure: history.measure,
                            ),
                          ),
                        ].join('\n')),
                      ),
                    ],
                  ),
                  OutlinedButton(
                    key: ValueKey('keepDrawn_${step.dose!.intakeId}'),
                    onPressed:
                        isSaving ? null : () => _answer(step, keepsDraw: true),
                    child: Text(
                      history.measure == Measure.milliliters
                          ? t.keepDrawnAnswer(
                              draw: _drawText(drawn, history.measure),
                              dose: molecule.localizedMass(doseOfDrawn),
                            )
                          : t.keepCountAnswer(
                              count: _drawText(drawn, history.measure),
                              dose: molecule.localizedMass(doseOfDrawn),
                            ),
                    ),
                  ),
                  OutlinedButton(
                    key: ValueKey('keepDose_${step.dose!.intakeId}'),
                    onPressed:
                        isSaving ? null : () => _answer(step, keepsDraw: false),
                    child: Text(
                      t.keepDoseAnswer(
                        draw: _drawText(volumeOfDose, history.measure),
                        dose: molecule.localizedMass(step.dose!.amount),
                      ),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }

  Widget _actions(VialHistory history, Stocked part) {
    final stage = part.stage;
    final isUsable = stage == VialStage.inUse || stage == VialStage.reserve;
    return TitledCard(
      children: [
        if (isUsable && history.takesLiquid)
          TappableListTile(
            key: const ValueKey('addLiquid'),
            leading: const Icon(Symbols.water_drop_rounded),
            title: t.addLiquid,
            subtitle:
                history.isCounted ? t.addSprayLiquidHint : t.addLiquidHint,
            onTap: () => _open(VialLiquidPage(vialId: widget.id)),
          ),
        if (stage != VialStage.discarded)
          TappableListTile(
            key: const ValueKey('adjustVial'),
            leading: const Icon(Symbols.straighten_rounded),
            title: t.adjustVial,
            subtitle: t.adjustVialHint,
            onTap: () => _open(AdjustVialPage(item: history.item)),
          ),
        ...stageTiles(
          part,
          (change) => save((store) async {
            await change(store);
            return null;
          }, closes: false),
        ),
      ],
    );
  }

  Widget _details(BuildContext context, VialHistory history) {
    final vial = history.vial;
    final format = DateFormat.yMMMd(context.intlLanguageTag);
    return TitledCard(
      title: t.vialDetails,
      children: [
        for (final (label, value) in [
          (t.syringeSize, vial?.syringe?.localizedName),
          (
            t.mixedOn,
            vial?.mixedOn == null ? null : _dateOf(context, vial!.mixedOn)
          ),
          (t.openedOn, vial?.openedOn?.format(format)),
          (t.expiresOn, vial?.expiresOn?.format(format)),
          (t.discardOn, vial?.discardOn?.format(format)),
          (t.brand, vial?.brand),
          (t.lotNumber, vial?.lot),
          (t.pharmacy, vial?.pharmacy),
          (t.notes, vial?.note),
        ])
          if (value != null) TappableListTile(title: value, subtitle: label),
        TappableListTile(
          key: const ValueKey('editVialDetails'),
          leading: const Icon(Symbols.edit_note_rounded),
          title: t.editDetails,
          onTap: () => _open(VialDetailsPage(
            vial: vial ??
                Vial(
                  id: widget.id,
                  supplyItemId: widget.id,
                  stage: VialStage.inUse,
                ),
            name: history.item.name,
            hasSyringe: !history.isCounted,
          )),
        ),
      ],
    );
  }

  Widget _history(BuildContext context, VialHistory history) {
    final entries = [
      _start(context, history),
      for (final liquid in history.liquids)
        if (history.isAtMixing(liquid)) _mixing(context, liquid),
      for (final (index, step) in history.steps.indexed)
        _step(
          context,
          history,
          step,
          index == 0 ? history.start : history.steps[index - 1].after,
        ),
    ].reversed.toList();
    final isLong = entries.length > 12 && !_showsAll;
    return TitledCard(
      title: t.doseHistory,
      children: [
        ...isLong ? entries.take(10) : entries,
        if (isLong)
          TappableListTile(
            leading: const Icon(Symbols.expand_more_rounded),
            title: t.moreHistory(count: entries.length),
            onTap: () => setState(() => _showsAll = true),
          ),
      ],
    );
  }

  Widget _start(BuildContext context, VialHistory history) => TappableListTile(
        key: const ValueKey('vialStart'),
        leading: const Icon(Symbols.vaccines_rounded),
        title:
            '${t.vialFilled}: ${history.start.countsOnly(history.item.molecule) ? history.start.localizedVolume : history.item.molecule.localizedMass(history.item.totalDose)}',
        subtitle: [
          if (!history.start.countsOnly(history.item.molecule))
            history.start.localizedVolume,
          history.start.localizedStrength(history.item.molecule),
        ].join(' • '),
        trailing: const Icon(Symbols.chevron_right_rounded),
        onTap: () => _open(
          history.isCounted
              ? CountedStartPage(itemId: widget.id)
              : VialStartPage(vialId: widget.id),
        ),
      );

  Widget _mixing(BuildContext context, VialLiquid liquid) => TappableListTile(
        key: ValueKey('liquid_${liquid.id}'),
        leading: const Icon(Symbols.water_drop_rounded),
        title: '${t.vialMixed}: +${liquid.volume.localizedVolume}',
        subtitle: [
          _dateOf(context, liquid.time),
          if (_bottleOf(liquid) case final brand?) brand,
        ].join(' • '),
        trailing: const Icon(Symbols.chevron_right_rounded),
        onTap: () => _open(VialLiquidPage(vialId: widget.id, liquid: liquid)),
      );

  String? _bottleOf(VialLiquid liquid) => context
      .read<SupplyItemProvider>()
      .bottles
      .firstWhereOrNull((it) => it.$1.id == liquid.bottleId)
      ?.$1
      .brand;

  Widget _step(
    BuildContext context,
    VialHistory history,
    VialStep step,
    VialContents before,
  ) {
    final molecule = history.item.molecule;
    final date = _dateOf(context, step.time);
    final left = [
      step.after.localizedVolume,
      if (!step.after.countsOnly(molecule))
        molecule.localizedMass(step.after.amount),
    ].join(', ');
    final rest = [
      t.historyLeft(left: left),
      if (step.after.strength.value case final strength?
          when before.strength.value != strength)
        t.historyNewStrength(
          strength: step.after.localizedStrength(molecule),
        ),
    ].join('\n');
    if (step.liquid case final liquid?) {
      return TappableListTile(
        key: ValueKey('liquid_${liquid.id}'),
        leading: const Icon(Symbols.water_drop_rounded),
        title: '${t.historyLiquid}: +${liquid.volume.localizedVolume}',
        subtitle: [
          date,
          if (_bottleOf(liquid) case final brand?) brand,
          if (liquid.note case final note?) note,
          rest,
        ].join('\n'),
        trailing: const Icon(Symbols.chevron_right_rounded),
        onTap: () => _open(VialLiquidPage(vialId: widget.id, liquid: liquid)),
      );
    }
    if (step.adjustment case final adjustment?) {
      final sign = adjustment.change > Decimal.zero ? '+' : '';
      return Material(
        type: MaterialType.transparency,
        child: ListTile(
          key: ValueKey('adjustment_${adjustment.id}'),
          leading: const Icon(Symbols.straighten_rounded),
          title: Text('${t.historyAdjustment}: '
              '$sign${molecule.localizedMass(adjustment.change)}'),
          subtitle: Text('$date\n${adjustment.localizedReason}\n$rest'),
          trailing: IconButton(
            tooltip: t.deleteAdjustment,
            icon: const Icon(Symbols.delete_rounded),
            onPressed: () => _deleteAdjustment(history, adjustment),
          ),
        ),
      );
    }
    final dose = step.dose!;
    final intake = context
        .read<MedicationIntakeProvider>()
        .takenIntakes
        .firstWhereOrNull((it) => it.id == dose.intakeId);
    final volume = step.drawnVolume ?? step.volumeOfDose;
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        key: ValueKey('dose_${dose.intakeId}'),
        leading: Icon(step.hasOtherStrength
            ? Symbols.help_rounded
            : history.item.administrationRoute.icon),
        title: FittingText([
          if (volume == null || !step.after.countsOnly(molecule))
            molecule.localizedMass(dose.amount),
          if (volume != null) _drawText(volume, history.measure),
        ].join(' • ')),
        subtitle: Text([
          if (context.nameOfOtherTaking(dose.intakeId) case final name?) name,
          date,
          if (dose.lost > Decimal.zero)
            t.historyWaste(
              amount: dose.lost.toRational().localizedIn(history.measure),
            ),
          if (context
                  .read<SupplyItemProvider>()
                  .vialsOfDose(dose.intakeId)
                  .length >
              1)
            t.splitVials,
          rest,
        ].join('\n')),
        trailing:
            intake == null ? null : const Icon(Symbols.chevron_right_rounded),
        onTap: intake == null ? null : () => _open(EditIntakePage(intake)),
      ),
    );
  }

  String _drawText(Rational volume, Measure measure) =>
      measure == Measure.milliliters
          ? t.drawPair(
              units: unitsIn(volume).localizedUnits,
              volume: volume.localizedVolume,
            )
          : volume.localizedIn(measure);

  String _dateOf(BuildContext context, DateTime? time) {
    if (time == null) return t.undated;
    final locale = context.intlLanguageTag;
    final local = time.toLocal();
    return '${DateFormat.yMMMd(locale).format(local)}, '
        '${TimeOfDay.fromDateTime(local).format(context)}';
  }
}
