import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/distribution.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/locale_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_file.dart';
import 'package:mona/services/backup_folder.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/body/measurements_page.dart';
import 'package:mona/ui/views/home/settings/data/export_for_mona_page.dart';
import 'package:mona/ui/views/home/settings/data/import_page.dart';
import 'package:mona/ui/widgets/backup_folder_dialog.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/photos_in_backups_tile.dart';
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

  bool _isBackingUp = false;
  BackupFolder? _borrowed;

  Future<void> _exportMeasurementsCsv() => exportMeasurementsCsv(context);

  Future<void> _backUp() async {
    if (_isBackingUp) return;
    _isBackingUp = true;
    try {
      final box = context.findRenderObject() as RenderBox?;
      final origin =
          box != null ? box.localToGlobal(Offset.zero) & box.size : null;
      if (await _backups.exportData(sharePositionOrigin: origin)) {
        _say(t.backupSaved);
      }
    } catch (e) {
      _say(t.exportFailed(error: e));
    } finally {
      _isBackingUp = false;
    }
  }

  Future<void> _restore() async {
    File? file;
    BackupFile? backup;
    try {
      file = await BackupService.pickBackup();
      if (file == null) return;
      backup = BackupService.restorableIn(file);
      await _restoreFrom(backup);
    } on FormatException catch (e) {
      _say(t.restoreFailed(error: e.message));
    } catch (e) {
      _say(t.restoreFailed(error: e));
    } finally {
      backup?.close();
      if (file != null) await FileStore.deletePicked(file.path);
      await _giveBackFolder();
    }
  }

  Future<void> _giveBackFolder() async {
    final folder = _borrowed;
    _borrowed = null;
    if (folder == null || !mounted) return;
    if (context.read<DailyBackup>().folder?.uri == folder.uri) return;
    await folder.release();
  }

  Future<void> _restoreFrom(BackupFile backup) async {
    if (!mounted) return;
    final savedAt = switch (backup.savedAt) {
      final date? => DateFormat.yMMMd(context.intlLanguageTag)
          .add_jm()
          .format(date.toLocal()),
      null => '?',
    };
    final photosStay = !backup.hasPhotosOf(yourself) &&
        ((context.readOrNull<Household>()?.yours.photos ??
                    context.readOrNull<PhotoProvider>())
                ?.photos
                .isNotEmpty ??
            false);
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.restoreQuestion,
      content: [
        t.restoreWarning(date: savedAt),
        if (photosStay) t.restoreKeepsPhotos,
      ].join('\n\n'),
      confirm: t.restore,
    );
    if (confirmed != true || !mounted) return;

    final besides = await _besidesOf(backup);
    if (besides == null || !mounted) return;
    final missing = await _whileWaiting(() async {
      final locale = context.read<LocaleProvider>();
      var missing = 0;
      await context.reloadDiary(after: () async {
        missing = await _backups.restore(backup, besides: besides);
        locale.reload();
      });
      return missing;
    });
    _say(missing == 0 ? t.restoreDone : t.filesNotRestored(count: missing));
  }

  Future<T> _whileWaiting<T>(Future<T> Function() action) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
    try {
      return await action();
    } finally {
      if (mounted) navigator.pop();
    }
  }

  Future<Map<StoredFile, String>?> _besidesOf(BackupFile backup) async {
    final daily = context.read<DailyBackup>().folder;
    final missing = await _backups.missingBesides(backup);
    final found = <StoredFile, String>{};
    Future<void> lookIn(BackupFolder folder) async {
      final files = {
        for (final file in await folder.files()) file.name: file.uri,
      };
      for (final MapEntry(key: file, value: name) in missing.entries) {
        if (files[name] case final uri?) found[file] = uri;
      }
    }

    if (missing.isEmpty) return found;
    if (daily != null) {
      try {
        await lookIn(daily);
      } on PlatformException {
        found.clear();
      }
    }
    if (found.length == missing.length || !mounted) return found;
    final choosesFolder = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(t.besidesQuestion),
        content: Text(t.besidesHint(count: missing.length - found.length)),
        actions: [
          TextButton(
            key: const ValueKey('restoreWithoutFiles'),
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.restoreWithoutFiles),
          ),
          TextButton(
            key: const ValueKey('chooseBesides'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(t.dailyBackupChooseFolder),
          ),
        ],
      ),
    );
    if (choosesFolder == null) return null;
    final folder = choosesFolder ? await BackupFolder.pick() : null;
    if (folder != null) {
      _borrowed = folder;
      await lookIn(folder);
    }
    return found;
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
    final isYours = context.read<PreferencesService>().person == yourself;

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
          key: const ValueKey('exportForMonaTile'),
          title: t.exportForMona,
          subtitle: t.exportForMonaDescription,
          trailing: const Icon(Symbols.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => const ExportForMonaPage(),
            ),
          ),
        ),
        if (isYours)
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
        if (isYours) const PhotosInBackupsTile(),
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
