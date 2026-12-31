import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:mona/services/backup_folder.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/util/ids.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class DailyBackup extends ChangeNotifier with WidgetsBindingObserver {
  static const _folderKey = 'daily_backup_folder';
  static const _folderNameKey = 'daily_backup_folder_name';
  static const _lastKey = 'daily_backup_last';
  static const _filesKey = 'daily_backup_files';
  static const _idKey = 'daily_backup_id';
  static const _besidesKey = 'daily_backup_besides';

  final BackupService _backups;
  SharedPreferences? _prefs;
  Future<void> _running = Future.value();
  bool _hasFailed = false;
  bool _isWriting = false;
  bool _disposed = false;

  DailyBackup(this._backups) {
    WidgetsBinding.instance.addObserver(this);
    _run();
  }

  bool get isOn => _prefs?.containsKey(_folderKey) ?? false;

  String? get folderName => _prefs?.getString(_folderNameKey);

  BackupFolder? get folder => switch (_prefs?.getString(_folderKey)) {
        final uri? => BackupFolder(uri, folderName ?? ''),
        null => null,
      };

  DateTime? get last => DateTime.tryParse(_prefs?.getString(_lastKey) ?? '');

  bool get hasFailed => _hasFailed;

  bool get isWriting => _isWriting;

  @visibleForTesting
  Future<void> get running => _running;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _run();
  }

  Future<void> chooseFolder() async {
    final folder = await BackupFolder.pick();
    if (folder == null) return;
    await _giveUpFolder(unless: folder);
    await _prefs!.setString(_folderKey, folder.uri);
    await _prefs!.setString(_folderNameKey, folder.name);
    _notify();
    await _run();
  }

  Future<void> stop() async {
    await _giveUpFolder();
    _notify();
  }

  Future<void> _giveUpFolder({BackupFolder? unless}) async {
    await _running;
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    final folder = this.folder;
    final same = folder != null && folder.uri == unless?.uri;
    if (folder != null && !same) {
      try {
        await folder.release();
      } catch (_) {}
    }
    for (final key in [
      _folderKey,
      _folderNameKey,
      _lastKey,
      if (!same) ...[_filesKey, _idKey, _besidesKey],
    ]) {
      await prefs.remove(key);
    }
    _hasFailed = false;
  }

  Future<void> _run() => _running =
      _running.catchError((_) {}).then((_) => _backUpUnlessDoneToday());

  Future<void> _backUpUnlessDoneToday() async {
    if (_disposed) return;
    final loaded = _prefs == null;
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    final folder = this.folder;
    if (folder == null ||
        DateUtils.isSameDay(last, clock.now()) ||
        !await _backups.hasDiaryEntries()) {
      if (loaded && folder != null) _notify();
      return;
    }
    _isWriting = true;
    _notify();
    try {
      final String file;
      final backup = await _backups.writeDailyBackup(await _folderId());
      final (:diary, :besides) = backup;
      final name = basename(diary.path);
      try {
        await _writeBesides(folder, besides);
        await _setBesides(_besides..[name] = [...besides.keys]);
        file = await folder.write(diary.path, name: name);
      } finally {
        diary.deleteSync();
      }
      await _setBesides(_besides
        ..remove(name)
        ..[file] = [...besides.keys]);
      await prefs.setString(_lastKey, clock.now().toIso8601String());
      await _keepSeven([...?prefs.getStringList(_filesKey), file]);
      await _deleteUnnamedBesides(folder);
      _hasFailed = false;
    } catch (_) {
      _hasFailed = true;
    } finally {
      _isWriting = false;
      _notify();
    }
  }

  Future<String> _folderId() async {
    if (_prefs!.getString(_idKey) case final id?) return id;
    final id = randomId().toRadixString(16);
    await _prefs!.setString(_idKey, id);
    return id;
  }

  Map<String, List<String>> get _besides => {
        for (final MapEntry(key: diary, value: names)
            in (jsonDecode(_prefs!.getString(_besidesKey) ?? '{}')
                    as Map<String, Object?>)
                .entries)
          diary: (names as List<Object?>).cast(),
      };

  Future<void> _setBesides(Map<String, List<String>> besides) =>
      _prefs!.setString(_besidesKey, jsonEncode(besides));

  Future<void> _writeBesides(
    BackupFolder folder,
    Map<String, String> besides,
  ) async {
    if (besides.isEmpty) return;
    final there = {for (final file in await folder.files()) file.name: file};
    for (final MapEntry(key: name, value: path) in besides.entries) {
      final content = File(path);
      if (!content.existsSync()) continue;
      if (there[name] case final copy?) {
        if (copy.size == null || copy.size == content.lengthSync()) continue;
        await BackupFolder.delete(copy.uri);
      }
      await folder.write(path, name: name, isBeside: true);
    }
  }

  Future<void> _deleteUnnamedBesides(BackupFolder folder) async {
    final named = _besides;
    if (named.values.every((names) => names.isEmpty)) return;
    try {
      final files = await folder.files();
      final kept = {
        ..._prefs!.getStringList(_filesKey)!,
        for (final file in files) ...[file.uri, file.name],
      };
      named.removeWhere((diary, _) => !kept.contains(diary));
      final names = {for (final it in named.values) ...it};
      final own = 'nikki_${await _folderId()}_';
      final left = [
        for (final file in files)
          if (file.name.startsWith(own) &&
              !names.contains(file.name) &&
              !await BackupFolder.delete(file.uri))
            file.name,
      ];
      await _setBesides({...named, if (left.isNotEmpty) '': left});
    } catch (_) {}
  }

  Future<void> _keepSeven(List<String> files) async {
    while (files.length > 7) {
      final oldest = files.removeAt(0);
      try {
        await BackupFolder.delete(oldest);
      } catch (_) {}
    }
    await _prefs!.setStringList(_filesKey, files);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
