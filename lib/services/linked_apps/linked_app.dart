import 'package:mona/services/linked_apps/fetched_days.dart';

/// @agent claude-opus-5-6
typedef AskCode = Future<String?> Function(String sentTo,
    {required bool again});

/// @agent claude-opus-5-6
enum AppProblem implements Exception {
  unreachable,
  busy,
  wrongPassword,
  needsBrowser,
  signedOut,
  nonsense,
  failed,
  notStored,
}

/// @agent claude-opus-5-6
typedef AppReport = ({int leftOut, int skippedDays});

/// @agent claude-opus-5-6
class Tokens {
  final Future<void> Function(Map<String, String> tokens)? _save;
  Map<String, String> _values;

  Tokens(this._values, {Future<void> Function(Map<String, String>)? save})
      : _save = save;

  String? operator [](String name) => _values[name];

  Future<void> renew(Map<String, String> renewed) async {
    _values = {..._values, ...renewed};
    await _save?.call(_values);
  }
}

/// @agent claude-opus-5-6
abstract interface class LinkedApp {
  String get id;
  String get name;
  String get source;

  Future<Map<String, String>?> signIn(String user, String password,
      {required AskCode askCode});

  Future<AppReport> sync(Tokens tokens, FetchedDays days,
      {void Function(int done, int total)? onProgress});
}
