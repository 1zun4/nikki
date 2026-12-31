import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/providers/sync_provider.dart';
import 'package:mona/i18n/helpers/sync_problem_l10n.dart';
import 'package:mona/services/sync/linked_app.dart';
import 'package:mona/ui/views/home/settings/linked_apps/linked_apps_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class SyncNotice extends StatelessWidget {
  const SyncNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final failed = [
      for (final link in context.watch<SyncProvider>().links)
        if (link.localizedProblem != null &&
            link.problem != SyncProblem.unreachable)
          link,
    ];
    if (failed.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: M3ESegmentedColumn(
        padding: EdgeInsets.zero,
        color: colorScheme.surface,
        children: [
          for (final link in failed)
            TappableListTile(
              key: ValueKey('${link.app.id}Notice'),
              leading: CircleAvatar(
                backgroundColor: colorScheme.errorContainer,
                child: Icon(
                  Symbols.error_rounded,
                  color: colorScheme.onErrorContainer,
                ),
              ),
              title: link.app.name,
              subtitle: link.localizedProblem,
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const LinkedAppsPage())),
            ),
        ],
      ),
    );
  }
}
