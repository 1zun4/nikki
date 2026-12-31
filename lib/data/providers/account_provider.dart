import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:mona/data/model/account.dart';
import 'package:mona/data/model/account_secret.dart';
import 'package:mona/data/model/session.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/screen_lock.dart';
import 'package:mona/services/secure_storage.dart';
import 'package:mona/services/server.dart';
import 'package:sodium/sodium.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class AccountProvider extends ChangeNotifier {
  static const _key = 'account';

  final PreferencesService _preferences;
  final FlutterSecureStorage _storage;
  final ScreenLock _lock;
  final http.Client _client;

  Account? _account;
  bool _isLoading = true;
  bool _isUnreadable = false;
  bool _isSignedOut = false;

  AccountProvider(
    this._preferences, {
    FlutterSecureStorage storage = secureStorage,
    ScreenLock lock = const ScreenLock(),
    http.Client? client,
  })  : _storage = storage,
        _lock = lock,
        _client = client ?? http.Client() {
    _load();
  }

  Account? get account => _account;

  bool get hasAccount => _account != null || _isUnreadable;

  bool get isLoading => _isLoading;

  bool get isUnreadable => _isUnreadable;

  bool get isSignedOut => _isSignedOut;

  Server get server =>
      Server(_account?.server ?? _preferences.serverAddress, client: _client);

  Future<void> _load() async {
    try {
      final stored = await _storage.read(key: _key);
      if (stored != null) {
        final decoded = jsonDecode(stored);
        if (decoded is! Map<String, dynamic>) throw const FormatException();
        _account = Account.fromJson(decoded);
      }
    } on Object {
      _isUnreadable = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<AccountSecret> newSecret() async =>
      AccountSecret.random(await SodiumInit.init());

  Future<void> create(AccountSecret secret,
          {required String deviceName, String? invitation}) =>
      _signIn(secret, deviceName, (key) async {
        try {
          return await server.createAccount(key,
              deviceName: deviceName, invitation: invitation);
        } on ServerProblem catch (problem) {
          if (problem != ServerProblem.accountExists) rethrow;
          return server.startSession(key, deviceName: deviceName);
        }
      });

  Future<void> signIn(AccountSecret secret, {required String deviceName}) =>
      _signIn(secret, deviceName,
          (key) => server.startSession(key, deviceName: deviceName));

  Future<bool> signInAgain() async {
    if (!await _lock.unlock()) return false;
    final Account(:secret, :deviceName) = _account!;
    await signIn(secret, deviceName: deviceName);
    return true;
  }

  Future<List<Session>> sessions() async {
    try {
      return await server.sessions(_account!.token);
    } on ServerProblem catch (problem) {
      if (problem == ServerProblem.unauthorized) {
        _isSignedOut = true;
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<bool> endSession(Session session) async {
    if (!await _lock.unlock()) return false;
    await _tell((key) => server.endSession(key, session.id));
    return true;
  }

  Future<bool> signOut({bool tellServer = true}) async {
    if (!await _lock.unlock()) return false;
    if (tellServer) {
      await _tell((key) => server.endSession(key, _account!.session));
    }
    await _forget();
    return true;
  }

  Future<bool> delete() async {
    if (!await _lock.unlock()) return false;
    await _tell(server.deleteAccount);
    await _forget();
    return true;
  }

  Future<void> _signIn(AccountSecret secret, String deviceName,
      Future<SignedIn> Function(SigningKey) signIn) async {
    if (_isUnreadable) {
      await _storage.deleteAll(
          aOptions: const AndroidOptions(resetOnError: true));
    }
    final address = server.address;
    final signedIn = await _withKey(secret, signIn);
    final account = Account(
      server: address,
      id: signedIn.account,
      session: signedIn.session,
      token: signedIn.token,
      deviceName: deviceName,
      secret: secret,
    );
    await _storage.write(key: _key, value: jsonEncode(account));
    _account = account;
    _isUnreadable = false;
    _isSignedOut = false;
    notifyListeners();
  }

  Future<void> _tell(Future<void> Function(SigningKey) end) async {
    try {
      await _withKey(_account!.secret, end);
    } on ServerProblem catch (problem) {
      if (problem != ServerProblem.unknownSession &&
          problem != ServerProblem.unknownAccount) {
        rethrow;
      }
    }
  }

  Future<T> _withKey<T>(
      AccountSecret secret, Future<T> Function(SigningKey) use) async {
    final key = secret.signingKey(await SodiumInit.init());
    try {
      return await use(key);
    } finally {
      key.dispose();
    }
  }

  Future<void> _forget() async {
    await _storage.delete(key: _key);
    _account = null;
    _isSignedOut = false;
    notifyListeners();
  }
}
