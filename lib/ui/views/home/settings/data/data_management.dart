import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/distribution.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/locale_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/import/measurements_csv.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/settings/data/import_page.dart';
import 'package:mona/ui/widgets/backup_folder_dialog.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class DataManagement extends StatefulWidget {
  final bool? showDailyBackup;

  const DataManagement({super.key, this.showDailyBackup});

  @override
  State<DataManagement> createState() => _DataManagementState();
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class _DataManagementState extends State<DataManagement> {
  late final _backups = BackupService(context.read<PreferencesService>());

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _import() async {
    final file = await BackupService.pickFile(includeCsv: true);
    if (file == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => ImportPage(file)),
    );
  }

  Future<void> _exportMeasurementsCsv() async {
    MeasurementProvider? provider;
    try {
      provider = context.read<MeasurementProvider>();
    } on ProviderNotFoundException {
      provider = null;
    }
    final items = provider?.measurements ?? const [];
    if (items.isEmpty) {
      _say(t.exportMeasurementsCsvEmpty);
      return;
    }
    try {
      final box = context.findRenderObject() as RenderBox?;
      final origin =
          box != null ? box.localToGlobal(Offset.zero) & box.size : null;
      if (await shareMeasurementsCsv(items, sharePositionOrigin: origin)) {
        _say(t.exportMeasurementsCsvDone);
      }
    } catch (e) {
      _say(t.exportFailed(error: e));
    }
  }

  Future<void> _backUp() async {
    try {
      final box = context.findRenderObject() as RenderBox?;
      final origin =
          box != null ? box.localToGlobal(Offset.zero) & box.size : null;
      if (await _backups.exportData(sharePositionOrigin: origin)) {
        _say(t.backupSaved);
      }
    } catch (e) {
      _say(t.exportFailed(error: e));
    }
  }

  Future<void> _restore() async {
    try {
      final file = await BackupService.pickFile();
      if (file == null) return;
      final backup = BackupService.restorable(file);
      if (!mounted) return;
      final savedAt = switch (backup.savedAt) {
        final date? => DateFormat.yMMMd(context.intlLanguageTag)
            .add_jm()
            .format(date.toLocal()),
        null => '?',
      };
      final confirmed = await Dialogs.confirmDeleteDialog(
        context: context,
        title: t.restoreQuestion,
        content: t.restoreWarning(date: savedAt),
        confirm: t.restore,
      );
      if (confirmed != true || !mounted) return;

      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => const PopScope(
          canPop: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
      try {
        await _backups.restore(backup);
        if (!mounted) return;
        context.read<LocaleProvider>().reload();
        await context.reloadDiary();
      } finally {
        if (mounted) Navigator.of(context, rootNavigator: true).pop();
      }
      _say(t.restoreDone);
    } on FormatException catch (e) {
      _say(t.restoreFailed(error: e.message));
    } catch (e) {
      _say(t.restoreFailed(error: e));
    }
  }

  String _dailyBackupState(DailyBackup daily) {
    final folder = daily.folderName;
    if (folder == null) return t.dailyBackupOff;
    if (daily.hasFailed) return t.dailyBackupFailed;
    final last = daily.last;
    if (last == null) {
      return daily.isWriting
          ? t.dailyBackupSaving(folder: folder)
          : t.dailyBackupWaiting(folder: folder);
    }
    return t.dailyBackupOn(
      folder: folder,
      date: DateFormat.yMMMd(context.intlLanguageTag).add_jm().format(last),
    );
  }

  @override
  Widget build(BuildContext context) {
    final daily = context.watch<DailyBackup>();
    final showDailyBackup = widget.showDailyBackup ?? isAndroid;

    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      children: [
        TappableListTile(
          key: const ValueKey('importFromAppTile'),
          title: t.importFromApp,
          subtitle: t.importFromAppDescription,
          trailing: const Icon(Symbols.download_rounded),
          onTap: _import,
        ),
        TappableListTile(
          key: const ValueKey('backUpTile'),
          title: t.backUp,
          subtitle: t.backUpDescription,
          trailing: const Icon(Symbols.upload_rounded),
          onTap: _backUp,
        ),
        TappableListTile(
          key: const ValueKey('exportMeasurementsCsvTile'),
          title: t.exportMeasurementsCsv,
          subtitle: t.exportMeasurementsCsvDescription,
          trailing: const Icon(Symbols.table_view_rounded),
          onTap: _exportMeasurementsCsv,
        ),
        TappableListTile(
          key: const ValueKey('restoreTile'),
          title: t.restore,
          subtitle: t.restoreDescription,
          trailing: const Icon(Symbols.settings_backup_restore_rounded),
          onTap: _restore,
        ),
        if (showDailyBackup)
          SwitchTile(
            key: const ValueKey('dailyBackupSwitch'),
            title: t.dailyBackup,
            subtitle: _dailyBackupState(daily),
            value: daily.isOn,
            onChanged: (isOn) =>
                isOn ? showBackupFolderDialog(context) : daily.stop(),
          ),
        if (showDailyBackup && daily.isOn && daily.hasFailed)
          TappableListTile(
            key: const ValueKey('dailyBackupRetryTile'),
            leading: Icon(
              Symbols.error_rounded,
              color: Theme.of(context).colorScheme.error,
            ),
            title: t.dailyBackupChooseFolder,
            subtitle: t.dailyBackupFailedHint(folder: daily.folderName ?? ''),
            onTap: () => showBackupFolderDialog(context),
          ),
      ],
    );
  }
}
