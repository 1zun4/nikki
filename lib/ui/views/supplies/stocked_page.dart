import 'package:flutter/material.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/ui/views/supplies/bottle_page.dart';
import 'package:mona/ui/views/supplies/edit_consumable_item_page.dart'
    as consumable;
import 'package:mona/ui/views/supplies/edit_item_page.dart' as medication;
import 'package:mona/ui/views/supplies/mix_page.dart';
import 'package:mona/ui/views/supplies/vial_page.dart';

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
