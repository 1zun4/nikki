import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/stock_l10n.dart';
import 'package:mona/ui/extensions/narrow_screen.dart';
import 'package:mona/ui/views/supplies/stocked_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class StockNoticesCard extends StatelessWidget {
  final List<StockNotice> notices;
  final StockLimits limits;

  const StockNoticesCard(this.notices, {super.key, required this.limits});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: colorScheme.surface,
      children: [
        for (final notice in notices)
          TappableListTile(
            key: ValueKey('stock_${notice.part.id}'),
            leading: CircleAvatar(
              backgroundColor: colorScheme.errorContainer,
              child: Icon(
                Symbols.warning_rounded,
                color: colorScheme.onErrorContainer,
              ),
            ),
            title: notice.part.localizedName,
            subtitle: [
              ...notice.localizedReasons(limits, context.intlLanguageTag),
              if (notice.isLow)
                notice.part.localizedLeft(context.watch<SupplyItemProvider>()),
            ].join('\n'),
            trailing: context.isNarrow
                ? null
                : const Icon(Symbols.chevron_right_rounded),
            onTap: switch (notice.part.page) {
              final page? => () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        fullscreenDialog: true, builder: page),
                  ),
              null => null,
            },
          ),
      ],
    );
  }
}
