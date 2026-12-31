// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/supplies/bottle_page.dart';
import 'package:mona/ui/views/supplies/new_consumable_item_specifics_page.dart';
import 'package:mona/ui/views/supplies/new_counted_item_page.dart';
import 'package:mona/ui/views/supplies/new_medication_item_specifics_page.dart';
import 'package:mona/ui/views/supplies/new_vial_page.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

enum _ItemType { medication, consumable }

class NewItemPage extends StatefulWidget {
  @override
  State<NewItemPage> createState() => _NewItemPageState();
}

/// @agent claude-opus-5-6
class _NewItemPageState extends State<NewItemPage> {
  late TextEditingController _nameController;
  _ItemType _type = _ItemType.medication;

  String? get _nameError => SupplyItem.validateName(_nameController.text);

  bool get _isFormValid => _nameError == null;

  void _refresh() => setState(() {});

  void _next() {
    final name = _nameController.text;

    final route = switch (_type) {
      _ItemType.medication => MaterialPageRoute<void>(
          builder: (context) => NewMedicationItemSpecificsPage(name: name),
        ),
      _ItemType.consumable => MaterialPageRoute<void>(
          builder: (context) => NewConsumableItemSpecificsPage(name: name),
        ),
    };
    Navigator.of(context).push(route);
  }

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ModelForm(
      title: t.newItem,
      avatar: Symbols.medication_rounded,
      submitButtonLabel: t.next,
      submitButtonKey: const ValueKey('newItemNext'),
      isFormValid: _isFormValid,
      saveChanges: _next,
      closeAll: () => Navigator.of(context, rootNavigator: true).pop(),
      fields: [
        FormTextField(
          controller: _nameController,
          label: t.name,
          fieldKey: const ValueKey('newItemName'),
          onChanged: _refresh,
          inputType: TextInputType.text,
        ),
        FormSpacer(),
        _typeToggle(context),
        FormSpacer(),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            TappableListTile(
              key: const ValueKey('newItemVial'),
              leading: const Icon(Symbols.vaccines_rounded),
              title: t.vial,
              subtitle: t.vialHint,
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () => _open(NewVialPage(name: _nameController.text)),
            ),
            for (final (key, route, title, hint) in [
              ('newItemPen', AdministrationRoute.injection, t.pen, t.penHint),
              (
                'newItemNasalSpray',
                AdministrationRoute.intranasal,
                t.nasalSpray,
                t.nasalSprayHint
              ),
              (
                'newItemTablets',
                AdministrationRoute.oral,
                t.tablets,
                t.tabletsHint
              ),
            ])
              TappableListTile(
                key: ValueKey(key),
                leading: Icon(route.icon),
                title: title,
                subtitle: hint,
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () => _open(
                  NewCountedItemPage(name: _nameController.text, route: route),
                ),
              ),
            TappableListTile(
              key: const ValueKey('newItemMixingLiquid'),
              leading: const Icon(Symbols.water_drop_rounded),
              title: t.mixingLiquid,
              subtitle: t.mixingLiquidHint,
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () => _open(BottlePage(brand: _nameController.text)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _typeToggle(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: M3EToggleButtonGroup(
        type: M3EButtonGroupType.standard,
        size: M3EButtonSize.md,
        decoration: M3EToggleButtonDecoration.styleFrom(
          haptic: M3EHapticFeedback.light,
        ),
        selectedIndex: _type.index,
        onSelectedIndexChanged: (index) {
          if (index == null) return;
          setState(() {
            _type = _ItemType.values[index];
          });
        },
        actions: [
          M3EToggleButtonGroupAction(
              label: Text(t.medicationItemType,
                  key: const ValueKey('newItemTypeMedication'))),
          M3EToggleButtonGroupAction(
              label: Text(t.genericItemType,
                  key: const ValueKey('newItemTypeConsumable'))),
        ],
      ),
    );
  }
}
