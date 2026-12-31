import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/backup_folder_dialog.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class DailyBackupNotice extends StatelessWidget {
  final Widget child;

  const DailyBackupNotice({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final daily = context.watch<DailyBackup>();
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        if (daily.hasFailed)
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: pagePadding + const EdgeInsets.symmetric(vertical: 4),
            color: colorScheme.surface,
            children: [
              TappableListTile(
                leading: CircleAvatar(
                  backgroundColor: colorScheme.errorContainer,
                  child: Icon(
                    Symbols.error_rounded,
                    color: colorScheme.onErrorContainer,
                  ),
                ),
                title: t.dailyBackupFailed,
                subtitle:
                    t.dailyBackupFailedHint(folder: daily.folderName ?? ''),
                onTap: () => showBackupFolderDialog(context),
              ),
            ],
          ),
        Expanded(child: child),
      ],
    );
  }
}
