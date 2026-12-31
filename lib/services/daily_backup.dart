import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mona/services/backup_service.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class DailyBackup extends ChangeNotifier with WidgetsBindingObserver {
  static const _channel = MethodChannel('net.ccbluex.nikki/backup_folder');

  static const _folderKey = 'daily_backup_folder';
  static const _folderNameKey = 'daily_backup_folder_name';
  static const _lastKey = 'daily_backup_last';
  static const _filesKey = 'daily_backup_files';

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
    final folder = await _channel.invokeMapMethod<String, String>('pick');
    if (folder == null) return;
    await _giveUpFolder(unless: folder['uri']);
    await _prefs!.setString(_folderKey, folder['uri']!);
    await _prefs!.setString(_folderNameKey, folder['name']!);
    _notify();
    await _run();
  }

  Future<void> stop() async {
    await _giveUpFolder();
    _notify();
  }

  Future<void> _giveUpFolder({String? unless}) async {
    await _running;
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    final folder = prefs.getString(_folderKey);
    final same = folder != null && folder == unless;
    if (folder != null && !same) {
      try {
        await _channel.invokeMethod<void>('release', folder);
      } catch (_) {}
    }
    for (final key in [
      _folderKey,
      _folderNameKey,
      _lastKey,
      if (!same) _filesKey,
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
    final folder = prefs.getString(_folderKey);
    if (folder == null ||
        DateUtils.isSameDay(last, clock.now()) ||
        !await _backups.hasDiaryEntries()) {
      if (loaded && folder != null) _notify();
      return;
    }
    _isWriting = true;
    _notify();
    try {
      final backup = await _backups.writeBackup('daily');
      final String? file;
      try {
        file = await _channel.invokeMethod<String>('write', {
          'folder': folder,
          'name': basename(backup.path),
          'path': backup.path,
        });
      } finally {
        backup.deleteSync();
      }
      await prefs.setString(_lastKey, clock.now().toIso8601String());
      await _keepSeven([...?prefs.getStringList(_filesKey), file!]);
      _hasFailed = false;
    } catch (_) {
      _hasFailed = true;
    } finally {
      _isWriting = false;
      _notify();
    }
  }

  Future<void> _keepSeven(List<String> files) async {
    while (files.length > 7) {
      final oldest = files.removeAt(0);
      try {
        await _channel.invokeMethod<void>('delete', oldest);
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
