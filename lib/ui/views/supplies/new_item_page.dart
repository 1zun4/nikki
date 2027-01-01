// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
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

const _tabletRoutes = {
  AdministrationRoute.oral,
  AdministrationRoute.sublingual,
  AdministrationRoute.suppository,
  AdministrationRoute.other,
};

/// @agent claude-opus-5-6
class NewItemPage extends StatefulWidget {
  final MedicationSchedule? schedule;

  const NewItemPage({super.key, this.schedule});

  @override
  State<NewItemPage> createState() => _NewItemPageState();
}

/// @agent claude-opus-5-6
class _NewItemPageState extends State<NewItemPage> {
  late TextEditingController _nameController;
  _ItemType _type = _ItemType.medication;

  String? get _nameError => SupplyItem.validateName(_nameController.text);

  MedicationSchedule? get _schedule => widget.schedule;

  late final int? _keptFor = _schedule == null ? null : context.personShown;

  bool _isFor(Set<AdministrationRoute> routes) =>
      _schedule == null || routes.contains(_schedule!.administrationRoute);

  bool get _isFormValid => _nameError == null;

  void _refresh() => setState(() {});

  void _next() {
    final name = _nameController.text;

    final route = switch (_type) {
      _ItemType.medication => MaterialPageRoute<void>(
          builder: (context) => NewMedicationItemSpecificsPage(
            name: name,
            schedule: _schedule,
            keptFor: _keptFor,
          ),
        ),
      _ItemType.consumable => MaterialPageRoute<void>(
          builder: (context) => NewConsumableItemSpecificsPage(
            name: name,
            keptFor: _keptFor,
          ),
        ),
    };
    Navigator.of(context).push(route);
  }

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: _schedule?.molecule.localizedName);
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
            if (_isFor(const {AdministrationRoute.injection}))
              TappableListTile(
                key: const ValueKey('newItemVial'),
                leading: const Icon(Symbols.vaccines_rounded),
                title: t.vial,
                subtitle: t.vialHint,
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () => _open(NewVialPage(
                  name: _nameController.text,
                  schedule: _schedule,
                  keptFor: _keptFor,
                )),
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
                _tabletRoutes.contains(_schedule?.administrationRoute)
                    ? _schedule!.administrationRoute
                    : AdministrationRoute.oral,
                t.tablets,
                t.tabletsHint
              ),
            ])
              if (_isFor({route}))
                TappableListTile(
                  key: ValueKey(key),
                  leading: Icon(route.icon),
                  title: title,
                  subtitle: hint,
                  trailing: const Icon(Symbols.chevron_right_rounded),
                  onTap: () => _open(
                    NewCountedItemPage(
                      name: _nameController.text,
                      route: route,
                      schedule: _schedule,
                      keptFor: _keptFor,
                    ),
                  ),
                ),
            if (_schedule == null)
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
            if (_schedule?.molecule.localizedName case final name?) {
              if (_type == _ItemType.consumable &&
                  _nameController.text == name) {
                _nameController.clear();
              } else if (_type == _ItemType.medication &&
                  _nameController.text.isEmpty) {
                _nameController.text = name;
              }
            }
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
