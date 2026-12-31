import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mona/data/model/session.dart';
import 'package:mona/data/providers/account_provider.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/screen_lock.dart';
import 'package:mona/services/secure_storage.dart';
import 'package:mona/services/server.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// @agent claude-opus-5-6
class _Lock extends ScreenLock {
  bool opens = true;

  @override
  Future<bool> unlock() async => opens;
}

/// @agent claude-opus-5-6
class _LostKeystore extends FlutterSecureStorage {
  bool _isLost = true;

  void _check() {
    if (_isLost) throw PlatformException(code: 'Exception encountered');
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) {
    _check();
    return super.read(key: key);
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) {
    _check();
    return super.write(key: key, value: value);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (aOptions?.toMap()['resetOnError'] == 'true') _isLost = false;
    _check();
  }
}

/// @agent gemini-4-neon
class _FailingDeleteStorage extends _LostKeystore {
  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw PlatformException(code: 'cannot reset');
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  const accountId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  const sessionId = '11111111-1111-4111-8111-111111111111';
  const otherId = '22222222-2222-4222-8222-222222222222';
  final nonce = 'A' * 43;
  final token = 't' * 64;
  final newToken = 'n' * 64;

  late PreferencesService preferences;
  late _Lock lock;
  late List<String> asked;
  late Map<String, (int, Object?)> answers;

  final signedIn = {'account': accountId, 'session': sessionId, 'token': token};

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    preferences = await PreferencesService.init();
    lock = _Lock();
    asked = [];
    answers = {
      'POST /nonces': (201, {'nonce': nonce}),
      'POST /accounts': (201, signedIn),
      'POST /sessions': (201, signedIn),
      'DELETE /account': (204, null),
      'DELETE /sessions/$sessionId': (204, null),
      'DELETE /sessions/$otherId': (204, null),
    };
  });

  Future<AccountProvider> provider(
      {FlutterSecureStorage storage = secureStorage}) async {
    final provider = AccountProvider(
      preferences,
      storage: storage,
      lock: lock,
      client: MockClient((request) async {
        final purpose = '${request.method} ${request.url.path}';
        if (purpose != 'POST /nonces') asked.add(purpose);
        final (status, body) =
            answers[purpose] ?? (throw http.ClientException('offline'));
        return http.Response(body == null ? '' : jsonEncode(body), status);
      }),
    );
    await pumpEventQueue();
    expect(provider.isLoading, isFalse);
    return provider;
  }

  Future<AccountProvider> signedInProvider() async {
    final signedIn = await provider();
    await signedIn.signIn(await signedIn.newSecret(), deviceName: 'Phone');
    asked.clear();
    return signedIn;
  }

  Session session(String id) => Session.fromJson({
        'id': id,
        'name': 'Tablet',
        'kind': 'phone',
        'lastUsedAt': '2026-12-31T00:00:00Z',
      });

  test('there is no account until somebody makes one', () async {
    final untouched = await provider();

    expect(untouched.account, isNull);
    expect(untouched.hasAccount, isFalse);
    expect(untouched.server.address.toString(), 'https://nikki.ccbluex.net');
    expect(asked, isEmpty);
  });

  test('a new account survives a restart, in the secure storage only',
      () async {
    final first = await provider();
    final secret = await first.newSecret();
    await first.create(secret, deviceName: 'Phone');

    final account = (await provider()).account!;

    expect(account.secret.bytes, secret.bytes);
    expect((account.id, account.session, account.token),
        (accountId, sessionId, token));
    expect(account.deviceName, 'Phone');
    expect((await secureStorage.readAll()).keys, ['account']);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    expect(secureStorage.aOptions.toMap()['resetOnError'], 'false');
  });

  test('creating again after a lost answer signs in', () async {
    answers['POST /accounts'] = (409, {'code': 'account_exists'});
    final retried = await provider();

    await retried.create(await retried.newSecret(), deviceName: 'Phone');

    expect(asked, ['POST /accounts', 'POST /sessions']);
    expect(retried.account, isNotNull);
  });

  test('nothing is kept when the server refuses', () async {
    answers['POST /accounts'] = (403, {'code': 'invitation_needed'});
    answers['POST /sessions'] = (404, {'code': 'unknown_account'});
    final refused = await provider();
    final secret = await refused.newSecret();

    await expectLater(refused.create(secret, deviceName: 'Phone'),
        throwsA(ServerProblem.invitationNeeded));
    await expectLater(refused.signIn(secret, deviceName: 'Phone'),
        throwsA(ServerProblem.unknownAccount));

    expect(refused.account, isNull);
    expect(await secureStorage.readAll(), isEmpty);
  });

  test('a lying sign-in answer stores nothing', () async {
    final lying = await provider();
    final secret = await lying.newSecret();
    answers['POST /accounts'] = (
      201,
      {'account': '', 'session': sessionId, 'token': 'bad\r\nheader'},
    );
    answers['POST /sessions'] = (
      201,
      {'account': accountId, 'session': '../account', 'token': token},
    );

    await expectLater(lying.create(secret, deviceName: 'Phone'),
        throwsA(ServerProblem.notNikki));
    await expectLater(lying.signIn(secret, deviceName: 'Phone'),
        throwsA(ServerProblem.notNikki));

    expect(lying.account, isNull);
    expect(await secureStorage.readAll(), isEmpty);
  });

  test('an account stays with its server', () async {
    final moved = await signedInProvider();

    await preferences.setServerAddress(Uri.parse('https://other.example.org'));

    expect(moved.server.address.toString(), 'https://nikki.ccbluex.net');
    await moved.signOut();
    expect(moved.server.address.toString(), 'https://other.example.org');
  });

  test('a key that cannot be read asks for the words, which repair it',
      () async {
    final storage = _LostKeystore();
    final broken = await provider(storage: storage);
    expect(broken.isUnreadable, isTrue);
    expect(broken.hasAccount, isTrue);
    expect(broken.account, isNull);

    await broken.signIn(await broken.newSecret(), deviceName: 'Phone');

    expect(broken.isUnreadable, isFalse);
    expect((await provider(storage: storage)).account, isNotNull);
  });

  test('a phone that was signed out keeps its key and can sign in again',
      () async {
    final ended = await signedInProvider();
    final secret = ended.account!.secret;
    answers['GET /sessions'] = (401, {'code': 'unauthorized'});

    await expectLater(ended.sessions(), throwsA(ServerProblem.unauthorized));
    expect(ended.isSignedOut, isTrue);
    expect(ended.account!.secret, secret);

    lock.opens = false;
    expect(await ended.signInAgain(), isFalse);
    expect(ended.isSignedOut, isTrue);

    lock.opens = true;
    answers['POST /sessions'] = (201, {...signedIn, 'token': newToken});
    expect(await ended.signInAgain(), isTrue);
    expect(ended.isSignedOut, isFalse);
    expect(ended.account!.token, newToken);
    expect(ended.account!.deviceName, 'Phone');
    expect(ended.account!.secret.bytes, secret.bytes);
  });

  test('malformed storage content ends as unreadable without hanging',
      () async {
    for (final broken in ['[]', '{}', '"text"', 'not json']) {
      FlutterSecureStorage.setMockInitialValues({'account': broken});
      final loaded = await provider();
      expect(loaded.isLoading, isFalse);
      expect(loaded.isUnreadable, isTrue);
      expect(loaded.hasAccount, isTrue);
      expect(loaded.account, isNull);
    }
  });

  test('storage is reset before asking the server when unreadable', () async {
    final storage = _FailingDeleteStorage();
    final broken = await provider(storage: storage);
    expect(broken.isUnreadable, isTrue);

    await expectLater(
      broken.create(await broken.newSecret(), deviceName: 'Phone'),
      throwsA(isA<PlatformException>()),
    );
    expect(asked, isEmpty);
  });

  test('nothing ends without the screen lock', () async {
    final locked = await signedInProvider();
    lock.opens = false;

    expect(await locked.endSession(session(otherId)), isFalse);
    expect(await locked.signOut(), isFalse);
    expect(await locked.signOut(tellServer: false), isFalse);
    expect(await locked.delete(), isFalse);

    expect(asked, isEmpty);
    expect(locked.account, isNotNull);
  });

  test('ending another session leaves this phone signed in', () async {
    final phone = await signedInProvider();

    expect(await phone.endSession(session(otherId)), isTrue);

    expect(asked, ['DELETE /sessions/$otherId']);
    expect(phone.account, isNotNull);
  });

  for (final (name, purpose, leave) in [
    (
      'signing out',
      'DELETE /sessions/$sessionId',
      (AccountProvider provider) => provider.signOut()
    ),
    (
      'deleting the account',
      'DELETE /account',
      (AccountProvider provider) => provider.delete()
    ),
  ]) {
    test('$name tells the server and forgets the key', () async {
      final leaving = await signedInProvider();

      expect(await leave(leaving), isTrue);

      expect(asked, [purpose]);
      expect(leaving.account, isNull);
      expect(await secureStorage.readAll(), isEmpty);
    });

    test('$name keeps the key while the server cannot be reached', () async {
      final leaving = await signedInProvider();
      answers.remove(purpose);

      await expectLater(leave(leaving), throwsA(ServerProblem.unreachable));

      expect(leaving.account, isNotNull);
      expect(await secureStorage.readAll(), isNotEmpty);
    });

    test('$name works when the server knows nothing of it any more', () async {
      final leaving = await signedInProvider();
      answers[purpose] = (404, {'code': 'unknown_account'});

      expect(await leave(leaving), isTrue);

      expect(leaving.account, isNull);
    });
  }

  test('signing out works without the server when asked to', () async {
    final leaving = await signedInProvider();
    answers.clear();

    expect(await leaving.signOut(tellServer: false), isTrue);

    expect(asked, isEmpty);
    expect(leaving.account, isNull);
  });

  test('a secret never leaves in a request', () async {
    final sent = StringBuffer();
    final watched = AccountProvider(
      preferences,
      lock: lock,
      client: MockClient((request) async {
        sent.writeln('${request.url} ${request.headers} ${request.body}');
        final (status, body) =
            answers['${request.method} ${request.url.path}']!;
        return http.Response(body == null ? '' : jsonEncode(body), status);
      }),
    );
    await pumpEventQueue();
    final secret = await watched.newSecret();

    await watched.create(secret, deviceName: 'Phone');
    await watched.signInAgain();
    await watched.endSession(session(otherId));
    await watched.delete();

    final traffic = sent.toString();
    expect(traffic, contains('/account'));
    expect(traffic, isNot(contains(secret.words.take(2).join(' '))));
    for (final text in [
      base64.encode(secret.bytes),
      base64Url.encode(secret.bytes).replaceAll('=', ''),
    ]) {
      expect(traffic, isNot(contains(text)));
    }
  });
}
