// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

const _chipPadding = 8.0;

/// @agent claude-opus-5-6
class PlacementPicker extends StatelessWidget {
  final List<Placement> options;
  final List<Placement> selected;
  final ValueChanged<List<Placement>> onChanged;
  final Placement? suggested;
  final String Function(Placement placement)? lastUse;

  const PlacementPicker({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.suggested,
    this.lastUse,
  });

  void _toggle(Placement option) {
    List<Placement> newSelected;

    if (selected.contains(option)) {
      newSelected = selected.where((e) => e != option).toList();
    } else {
      newSelected = [...selected, option];
    }

    onChanged(newSelected);
  }

  Widget _label(BuildContext context, Placement option) {
    final details = [
      if (option == suggested) t.siteSuggested,
      if (lastUse case final lastUse?) lastUse(option),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: _chipPadding,
      children: [
        if (selected.contains(option))
          const Icon(Symbols.check_rounded, size: 18),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(option.localizedName, softWrap: true, maxLines: 4),
              if (details.isNotEmpty)
                Text(
                  details.join(' • '),
                  softWrap: true,
                  maxLines: 4,
                  style: TextStyle(
                    fontSize: Theme.of(context).textTheme.labelSmall?.fontSize,
                    fontWeight: option == suggested ? FontWeight.bold : null,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: LayoutBuilder(
        builder: (context, constraints) => Wrap(
          spacing: _chipPadding,
          runSpacing: _chipPadding,
          alignment: WrapAlignment.center,
          children: [
            for (final option in options)
              FilterChip(
                padding: const EdgeInsets.all(_chipPadding),
                labelPadding:
                    const EdgeInsets.symmetric(horizontal: _chipPadding),
                showCheckmark: false,
                label: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth - 4 * _chipPadding,
                  ),
                  child: _label(context, option),
                ),
                selected: selected.contains(option),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                onSelected: (_) => _toggle(option),
              ),
          ],
        ),
      ),
    );
  }
}
