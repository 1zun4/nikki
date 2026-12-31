// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Frozzie "Frozzie89"
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
void showTimeTaken(BuildContext context) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(t.timeTaken)));

/// @agent claude-opus-5-6
class TimeListCard extends StatelessWidget {
  final List<TimeOfDay> times;
  final List<String?>? details;
  final IconData rowIcon;
  final String addLabel;
  final VoidCallback onAdd;
  final ValueChanged<int> onEdit;
  final ValueChanged<int> onDelete;
  final List<Widget> trailingChildren;
  final Key? addTileKey;

  const TimeListCard({
    super.key,
    required this.times,
    this.details,
    required this.rowIcon,
    required this.addLabel,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    this.trailingChildren = const [],
    this.addTileKey,
  });

  @override
  Widget build(BuildContext context) {
    final addCardIndex = times.length;
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: EdgeInsets.symmetric(vertical: 8),
      onTap: (index) {
        if (index == addCardIndex) onAdd();
      },
      children: [
        for (int i = 0; i < times.length; i++)
          TappableListTile(
            leading: Icon(rowIcon),
            title: times[i].format(context),
            subtitle: details?[i],
            onTap: () => onEdit(i),
            trailing: IconButton(
              tooltip: t.delete,
              icon: const Icon(Symbols.delete_outline_rounded),
              onPressed: () => onDelete(i),
            ),
          ),
        TappableListTile(
          key: addTileKey,
          leading: const Icon(Symbols.add_rounded),
          title: addLabel,
          onTap: onAdd,
        ),
        ...trailingChildren,
      ],
    );
  }
}
