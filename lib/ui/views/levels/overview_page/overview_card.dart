import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/levels/overview_page/overview_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
class OverviewCard extends StatelessWidget {
  const OverviewCard({super.key});

  @override
  Widget build(BuildContext context) => M3ESegmentedColumn(
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.symmetric(vertical: 8),
        color: Theme.of(context).colorScheme.surface,
        children: [
          TappableListTile(
            key: const ValueKey('openOverview'),
            leading: const Icon(Symbols.stacked_line_chart_rounded),
            title: t.overviewTitle,
            subtitle: t.overviewSubtitle,
            trailing: const Icon(Symbols.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const OverviewPage()),
            ),
          ),
        ],
      );
}
