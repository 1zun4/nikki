import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/supplies/bottle_page.dart';
import 'package:mona/ui/views/supplies/edit_consumable_item_page.dart'
    as consumable;
import 'package:mona/ui/views/supplies/edit_item_page.dart' as medication;
import 'package:mona/ui/views/supplies/mix_page.dart';
import 'package:mona/ui/views/supplies/new_consumable_item_specifics_page.dart';
import 'package:mona/ui/views/supplies/new_counted_item_page.dart';
import 'package:mona/ui/views/supplies/new_item_page.dart';
import 'package:mona/ui/views/supplies/new_medication_item_specifics_page.dart';
import 'package:mona/ui/views/supplies/new_vial_page.dart';
import 'package:mona/ui/views/supplies/vial_page.dart';
import 'package:mona/ui/widgets/nested_navigator.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
extension SupplyItemPage on SupplyItem {
  WidgetBuilder? page({required bool hasHistory}) => switch (this) {
        MedicationSupplyItem(:final id, :final administrationRoute)
            when hasHistory || administrationRoute.usesContainers =>
          (_) => VialPage(id: id),
        final MedicationSupplyItem item => (_) =>
            medication.EditItemPage(item: item),
        final ConsumableSupplyItem item => (_) =>
            consumable.EditItemPage(item: item),
        _ => null,
      };
}

/// @agent claude-opus-5-6
extension StockedPage on Stocked {
  WidgetBuilder? get page => switch (this) {
        StockedItem(:final item, :final vial) =>
          item.page(hasHistory: vial != null),
        StockedPowder(:final vial) => (_) => MixPage(powder: vial),
        StockedBottle(:final bottle, :final left) => (_) =>
            BottlePage(bottle: bottle, left: left),
      };
}

/// @agent claude-opus-5-6
class AnotherTile extends StatelessWidget {
  final Stocked part;

  const AnotherTile(this.part, {super.key});

  Widget _form(VialHistory? history) => switch (part) {
        StockedItem(item: final MedicationSupplyItem item, :final owner)
            when history != null && history.isCounted =>
          NewCountedItemPage(
            name: item.name,
            route: item.administrationRoute,
            like: history,
            keptFor: owner,
          ),
        StockedItem(item: final MedicationSupplyItem item, :final owner)
            when history != null &&
                item.administrationRoute == AdministrationRoute.injection =>
          NewVialPage(name: item.name, like: history.another, keptFor: owner),
        StockedItem(item: final MedicationSupplyItem item, :final owner) =>
          NewMedicationItemSpecificsPage(
            name: item.name,
            like: item,
            keptFor: owner,
          ),
        StockedItem(item: final ConsumableSupplyItem item, :final owner) =>
          NewConsumableItemSpecificsPage(
            name: item.name,
            like: item,
            keptFor: owner,
          ),
        StockedPowder(:final vial, :final owner) => NewVialPage(
            name: vial.name ?? '',
            like: vial.another,
            keptFor: owner,
          ),
        StockedBottle(:final bottle, :final owner) => BottlePage(
            brand: bottle.brand ?? '',
            volume: bottle.volume,
            keptFor: owner,
          ),
        _ => const NewItemPage(),
      };

  @override
  Widget build(BuildContext context) => TappableListTile(
        key: const ValueKey('anotherLikeThis'),
        leading: const Icon(Symbols.content_copy_rounded),
        title: t.anotherLikeThis,
        subtitle: switch (part) {
          StockedItem(item: ConsumableSupplyItem()) => null,
          _ => t.anotherLikeThisHint,
        },
        trailing: const Icon(Symbols.chevron_right_rounded),
        onTap: () {
          final history = context.read<SupplyItemProvider>().historyOf(part.id);
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => NestedNavigator(initialPage: _form(history)),
            ),
          );
        },
      );
}
