import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mona/services/backup_service.dart';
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

  DailyBackup(this._backups) {
    WidgetsBinding.instance.addObserver(this);
    _run();
  }

  bool get isOn => _prefs?.containsKey(_folderKey) ?? false;

  String? get folderName => _prefs?.getString(_folderNameKey);

  DateTime? get last => DateTime.tryParse(_prefs?.getString(_lastKey) ?? '');

  bool get hasFailed => _hasFailed;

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
    await _run();
  }

  Future<void> stop() async {
    await _giveUpFolder();
    notifyListeners();
  }

  Future<void> _giveUpFolder({String? unless}) async {
    await _running;
    final folder = _prefs!.getString(_folderKey);
    if (folder != null && folder != unless) {
      await _channel.invokeMethod<void>('release', folder);
    }
    for (final key in [_folderKey, _folderNameKey, _lastKey, _filesKey]) {
      await _prefs!.remove(key);
    }
    _hasFailed = false;
  }

  Future<void> _run() =>
      _running = _running.then((_) => _backUpUnlessDoneToday());

  Future<void> _backUpUnlessDoneToday() async {
    final loaded = _prefs == null;
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    final folder = prefs.getString(_folderKey);
    if (folder == null || DateUtils.isSameDay(last, clock.now())) {
      if (loaded && folder != null) notifyListeners();
      return;
    }
    try {
      final file = await _channel.invokeMethod<String>('write', {
        'folder': folder,
        'name': BackupService.fileName('daily'),
        'content': await _backups.backupJson(),
      });
      await prefs.setString(_lastKey, clock.now().toIso8601String());
      await _keepSeven([...?prefs.getStringList(_filesKey), file!]);
      _hasFailed = false;
    } catch (_) {
      _hasFailed = true;
    }
    notifyListeners();
  }

  Future<void> _keepSeven(List<String> files) async {
    while (files.length > 7) {
      await _channel.invokeMethod<void>('delete', files.removeAt(0));
    }
    await _prefs!.setStringList(_filesKey, files);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
