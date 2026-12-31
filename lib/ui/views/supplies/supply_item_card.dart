// SPDX-FileCopyrightText: 2026 Alice Lorido "yakissa" <alice@lori.do>
// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:flutter/material.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/ui/extensions/consumable_type_icon.dart';
import 'package:mona/ui/views/supplies/edit_consumable_item_page.dart'
    as consumable;
import 'package:mona/ui/views/supplies/edit_item_page.dart' as medication;
import 'package:mona/ui/views/supplies/vial_drawing.dart';
import 'package:mona/ui/views/supplies/vial_page.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class SupplyItemCard extends StatelessWidget {
  final SupplyItem item;
  final String? stage;

  const SupplyItemCard({super.key, required this.item, this.stage});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isConsumable = item is ConsumableSupplyItem;
    final heroBackground =
        isConsumable ? colorScheme.secondary : colorScheme.primary;

    return SupplyCard(
      hero: _buildHeroIcon(context),
      background: heroBackground,
      title: item.name,
      stage: stage,
      summary: context.watch<SupplyItemProvider>().localizedSummaryOf(item),
      page: _page,
    );
  }

  WidgetBuilder? get _page => switch (item) {
        MedicationSupplyItem(
          administrationRoute: AdministrationRoute.injection,
          :final id
        ) =>
          (_) => VialPage(id: id),
        final MedicationSupplyItem m => (_) => medication.EditItemPage(item: m),
        final ConsumableSupplyItem g => (_) => consumable.EditItemPage(item: g),
        _ => null,
      };

  Widget _buildHeroIcon(BuildContext context) {
    const size = 100.0;
    final colorScheme = Theme.of(context).colorScheme;

    return switch (item) {
      final MedicationSupplyItem m
          when m.administrationRoute == AdministrationRoute.injection =>
        VialDrawing(ratio: m.getRatio(), size: size),
      final MedicationSupplyItem m => Icon(
          m.administrationRoute.icon,
          size: size,
          color: colorScheme.onPrimary,
        ),
      final ConsumableSupplyItem g => Icon(
          g.icon,
          size: size,
          color: colorScheme.onSecondary,
        ),
      _ => const SizedBox.shrink(),
    };
  }
}

/// @agent claude-opus-5-6
class SupplyCard extends StatelessWidget {
  final Widget hero;
  final Color background;
  final String title;
  final String? stage;
  final String summary;
  final WidgetBuilder? page;

  const SupplyCard({
    super.key,
    required this.hero,
    required this.background,
    required this.title,
    this.stage,
    required this.summary,
    required this.page,
  });

  @override
  Widget build(BuildContext context) {
    final page = this.page;
    return Card.filled(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: page == null
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                      fullscreenDialog: true, builder: page),
                ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  width: double.infinity,
                  color: background,
                  child: Center(child: hero),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  if (stage case final stage?)
                    Text(stage, style: Theme.of(context).textTheme.labelLarge),
                  Text(summary, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
