import 'package:mona/data/model/person.dart';
import 'package:mona/util/ids.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class PersonSettings {
  final DatabaseExecutor _db;
  final int person;
  final Map<(int, String), String> _values;

  PersonSettings(this._db, {this.person = yourself}) : _values = {};

  PersonSettings._sharing(this._db, this._values, this.person);

  PersonSettings of(int person) =>
      PersonSettings._sharing(_db, _values, person);

  Future<void> load() async {
    final rows = await _db.query('nikki_settings');
    _values
      ..clear()
      ..addAll({
        for (final row in rows)
          (row['person'] as int, row['key'] as String): row['value'] as String,
      });
  }

  Future<void> takeOver(SharedPreferences preferences, Set<String> keys) async {
    for (final key in keys.intersection(preferences.getKeys())) {
      if (!containsKey(key)) await _set(key, '${preferences.get(key)}');
      await preferences.remove(key);
    }
  }

  static int idOf(String key, {required int person}) =>
      idFor('nikki_settings', '$person/$key');

  bool containsKey(String key) => _values.containsKey((person, key));

  String? getString(String key) => _values[(person, key)];

  int? getInt(String key) => int.tryParse(getString(key) ?? '');

  bool? getBool(String key) => bool.tryParse(getString(key) ?? '');

  Future<void> setString(String key, String value) => _set(key, value);

  Future<void> setInt(String key, int value) => _set(key, '$value');

  Future<void> setBool(String key, bool value) => _set(key, '$value');

  Future<void> remove(String key) async {
    _values.remove((person, key));
    await _db.delete('nikki_settings', where: 'id = ?', whereArgs: [_id(key)]);
  }

  void batchSet(Batch batch, String key, String value) {
    batch.insert(
      'nikki_settings',
      {'id': _id(key), 'person': person, 'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  void batchRemove(Batch batch, String key) {
    batch.delete('nikki_settings', where: 'id = ?', whereArgs: [_id(key)]);
  }

  int _id(String key) => idOf(key, person: person);

  Future<void> _set(String key, String value) async {
    _values[(person, key)] = value;
    await _db.insert(
      'nikki_settings',
      {'id': _id(key), 'person': person, 'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
