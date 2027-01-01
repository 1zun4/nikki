import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'diary.dart';

/// @agent claude-opus-5-6
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  setUp(() async {
    final folder = Directory.systemTemp.createTempSync('nikki_test');
    addTearDown(() => folder.deleteSync(recursive: true));
    PathProviderPlatform.instance = _TestFolders(folder.path);
    selectedPerson = yourself;
    await AppDatabase.getInstance(inMemory: true).close();
    AppDatabase.reset();
    AppDatabase.getInstance(inMemory: true);
  });
  await testMain();
}

/// @agent claude-opus-5-6
class _TestFolders extends PathProviderPlatform {
  final String _path;

  _TestFolders(this._path);

  @override
  Future<String?> getTemporaryPath() => _folder('cache');

  @override
  Future<String?> getApplicationSupportPath() => _folder('support');

  Future<String> _folder(String name) async =>
      (Directory('$_path/$name')..createSync()).path;
}
