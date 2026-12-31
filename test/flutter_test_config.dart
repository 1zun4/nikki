import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// @agent claude-opus-5-6
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  setUp(() async {
    selectedPerson = yourself;
    await AppDatabase.getInstance(inMemory: true).close();
    AppDatabase.reset();
    AppDatabase.getInstance(inMemory: true);
  });
  await testMain();
}
