import 'package:flutter/services.dart';

/// @agent claude-opus-5-6
typedef FolderFile = ({String uri, String name, int? size});

/// @agent claude-opus-5-6
class BackupFolder {
  static const _channel = MethodChannel('net.ccbluex.nikki/backup_folder');

  final String uri;
  final String name;

  const BackupFolder(this.uri, this.name);

  static Future<BackupFolder?> pick() async =>
      switch (await _channel.invokeMapMethod<String, String>('pick')) {
        {'uri': final uri, 'name': final name} => BackupFolder(uri, name),
        _ => null,
      };

  static Future<String?> pickFile() => _channel.invokeMethod<String>('open');

  static Future<bool> delete(String file) async =>
      await _channel.invokeMethod<bool>('delete', file) ?? false;

  Future<void> release() => _channel.invokeMethod<void>('release', uri);

  Future<String> write(
    String path, {
    required String name,
    bool isBeside = false,
  }) async =>
      (await _channel.invokeMethod<String>('write', {
        'folder': uri,
        'name': name,
        'path': path,
        'isBeside': isBeside,
      }))!;

  Future<List<FolderFile>> files() async => [
        for (final file in await _channel
                .invokeListMethod<Map<Object?, Object?>>('list', uri) ??
            const <Map<Object?, Object?>>[])
          (
            uri: file['uri'] as String,
            name: file['name'] as String,
            size: file['size'] as int?,
          ),
      ];

  static Future<void> read(String file, {required String to}) =>
      _channel.invokeMethod<void>('read', {'uri': file, 'path': to});
}
