// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/supplies/bottle_page.dart';
import 'package:mona/ui/views/supplies/mix_page.dart';
import 'package:mona/ui/views/supplies/supply_item_card.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:provider/provider.dart';
import 'package:rational/rational.dart';

class PharmacyPage extends StatefulWidget {
  const PharmacyPage({super.key});

  @override
  State<PharmacyPage> createState() => _PharmacyPageState();
}

/// @agent claude-opus-5-6
class _PharmacyPageState extends State<PharmacyPage> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    context.watchOrNull<PreferencesService>();
    return Consumer<SupplyItemProvider>(
      builder: (context, supplyItemProvider, child) {
        final powders = supplyItemProvider.powders;
        final bottles = supplyItemProvider.bottles;
        final hasMedication =
            supplyItemProvider.medicationItems.isNotEmpty || powders.isNotEmpty;
        final hasConsumable =
            supplyItemProvider.consumableItems.isNotEmpty || bottles.isNotEmpty;
        final shouldDisplayFilter = hasMedication && hasConsumable;
        final effectiveFilter = _filter.isAvailable(
                hasMed: hasMedication, hasConsumable: hasConsumable)
            ? _filter
            : _Filter.all;
        final byStage = effectiveFilter.items(supplyItemProvider).groupListsBy(
              (item) => item is MedicationSupplyItem
                  ? supplyItemProvider.stageOf(item)
                  : VialStage.inUse,
            );
        List<Widget> cards(VialStage stage) => [
              for (final item in byStage[stage] ?? const <SupplyItem>[])
                SupplyItemCard(
                  key: ValueKey(item.id),
                  item: item,
                  stage: stage == VialStage.inUse ? null : stage.localizedName,
                ),
            ];

        return MainPageWrapper(
          isLoading: supplyItemProvider.isLoading,
          isEmpty: supplyItemProvider.items.isEmpty &&
              powders.isEmpty &&
              bottles.isEmpty,
          emptyMessage: t.empty_supplies,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (shouldDisplayFilter)
                  Padding(
                    padding:
                        pagePadding + const EdgeInsets.symmetric(vertical: 8),
                    child: Align(
                      alignment: Alignment.center,
                      child: _filterToggle(effectiveFilter, context),
                    ),
                  ),
                _grid(cards(VialStage.inUse)),
                for (final (title, cards) in [
                  (t.stageReserve, cards(VialStage.reserve)),
                  if (effectiveFilter != _Filter.consumable)
                    (
                      t.stagePowder,
                      [
                        for (final vial in powders)
                          _PowderCard(vial, key: ValueKey(vial.id)),
                      ],
                    ),
                  if (effectiveFilter != _Filter.medication)
                    (
                      t.mixingLiquids,
                      [
                        for (final (bottle, left) in bottles)
                          _BottleCard(bottle, left, key: ValueKey(bottle.id)),
                      ],
                    ),
                  (t.stageEmpty, cards(VialStage.empty)),
                  (t.stageDiscarded, cards(VialStage.discarded)),
                ])
                  if (cards.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    _grid(cards),
                  ],
                SizedBox(height: 80),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _grid(List<Widget> cards) => MasonryGridView.builder(
        padding: pagePadding -
            const EdgeInsets.symmetric(horizontal: 4) +
            const EdgeInsets.symmetric(vertical: 8),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverSimpleGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 300),
        itemCount: cards.length,
        itemBuilder: (context, index) => cards[index],
      );

  Widget _filterToggle(_Filter effectiveFilter, BuildContext context) {
    final theme = Theme.of(context);

    return M3EToggleButtonGroup(
      size: M3EButtonSize.sm,
      type: M3EButtonGroupType.connected,
      decoration: M3EToggleButtonDecoration.styleFrom(
        haptic: M3EHapticFeedback.light,
      ),
      selectedIndex: effectiveFilter.index,
      onSelectedIndexChanged: (index) {
        if (index == null) return;
        setState(() {
          _filter = _Filter.values[index];
        });
      },
      actions: [
        for (final filter in _Filter.values)
          M3EToggleButtonGroupAction(
            label: Text(filter.label),
            decoration: filter.decoration(theme),
          ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _PowderCard extends StatelessWidget {
  final Vial vial;

  const _PowderCard(this.vial, {super.key});

  @override
  Widget build(BuildContext context) => SupplyCard(
        hero: Icon(
          Symbols.grain_rounded,
          size: 100,
          color: Theme.of(context).colorScheme.onPrimary,
        ),
        background: Theme.of(context).colorScheme.primary,
        title: vial.name ?? t.vial,
        summary: '${vial.molecule!.localizedNameWithEster(vial.ester)} • '
            '${vial.molecule!.localizedMass(vial.amount ?? Decimal.zero)}',
        page: (_) => MixPage(powder: vial),
      );
}

/// @agent claude-opus-5-6
class _BottleCard extends StatelessWidget {
  final MixingLiquid bottle;
  final Rational left;

  const _BottleCard(this.bottle, this.left, {super.key});

  @override
  Widget build(BuildContext context) => SupplyCard(
        hero: Icon(
          Symbols.water_drop_rounded,
          size: 100,
          color: Theme.of(context).colorScheme.onSecondary,
        ),
        background: Theme.of(context).colorScheme.secondary,
        title: bottle.brand ?? t.mixingLiquid,
        summary: t.leftOf(left: left.localizedVolume),
        page: (_) => BottlePage(bottle: bottle, left: left),
      );
}

enum _Filter { all, medication, consumable }

extension _FilterX on _Filter {
  String get label => switch (this) {
        _Filter.all => t.allItemsFilter,
        _Filter.medication => t.medicationItemsFilter,
        _Filter.consumable => t.genericItems,
      };

  List<SupplyItem> items(SupplyItemProvider p) => switch (this) {
        _Filter.all => p.allItemsOrderedByName,
        _Filter.medication => p.medicationItemsOrderedByName,
        _Filter.consumable => p.consumableItemsOrderedByName,
      };

  M3EToggleButtonDecoration? decoration(ThemeData theme) => switch (this) {
        _Filter.consumable => M3EToggleButtonDecoration.styleFrom(
            checkedBackgroundColor: theme.colorScheme.secondary,
            checkedForegroundColor: theme.colorScheme.onSecondary,
          ),
        _ => null,
      };

  bool isAvailable({required bool hasMed, required bool hasConsumable}) =>
      switch (this) {
        _Filter.all => true,
        _Filter.medication => hasMed,
        _Filter.consumable => hasConsumable,
      };
}
