import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mona/data/model/account_secret.dart';
import 'package:mona/data/model/session.dart';
import 'package:mona/services/server.dart';
import 'package:sodium/sodium.dart';

const _account1 = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const _session1 = '11111111-1111-4111-8111-111111111111';
const _session2 = '22222222-2222-4222-8222-222222222222';
const _nonce = 'AbC-_1AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
const _token =
    't0123456789abcdefABCDEF_-0123456789abcdefABCDEF_-0123456789abcd0';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  late Sodium sodium;
  late SigningKey key;

  setUpAll(() async {
    sodium = await SodiumInit.init();
    key = AccountSecret.random(sodium).signingKey(sodium);
  });

  Server answering(http.Response Function(http.Request) answer) =>
      Server(Uri.parse('https://nikki.example.org:8443'),
          client: MockClient((request) async => answer(request)));

  Uint8List decoded(String text) => base64Url.decode(base64Url.normalize(text));

  group('addressIn', () {
    for (final (text, address) in [
      ('nikki.example.org', 'https://nikki.example.org'),
      (' https://Nikki.example.org/ ', 'https://nikki.example.org'),
      ('nikki.example.org:8443', 'https://nikki.example.org:8443'),
      ('https://nikki.example.org:443', 'https://nikki.example.org'),
      ('192.168.1.2:8080', 'https://192.168.1.2:8080'),
      ('[::1]:8080', 'https://[::1]:8080'),
      ('nikki.example.org:65535', 'https://nikki.example.org:65535'),
      ('', null),
      ('https://', null),
      ('my server', null),
      ('.', null),
      ('..', null),
      ('---', null),
      ('a..b', null),
      ('-bad-.example.org', null),
      ('1.2.3.999', null),
      ('nikki.example.org:0', null),
      ('nikki.example.org:99999', null),
      ('bücher.example.org', null),
      ('http://nikki.example.org', null),
      ('ftp://nikki.example.org', null),
      ('https://nikki.example.org/path', null),
      ('https://nikki.example.org?query', null),
      ('https://nikki.example.org#part', null),
      ('https://me@nikki.example.org', null),
    ]) {
      test('"$text" is ${address ?? 'refused'}', () {
        expect(Server.addressIn(text, allowHttp: false)?.toString(), address);
      });
    }

    test('only a debug build talks without encryption', () {
      const address = 'http://10.0.2.2:8080';
      expect(Server.addressIn(address, allowHttp: true).toString(), address);
      expect(Server.addressIn(address) != null, kDebugMode);
    });

    test('umlauts are detected for a clear message', () {
      expect(Server.hasNonAscii('bücher.example.org'), isTrue);
      expect(Server.hasNonAscii('nikki.example.org'), isFalse);
    });
  });

  test('a signature covers host, purpose, number and body', () async {
    final requests = <http.Request>[];
    final server = answering((request) {
      requests.add(request);
      return request.url.path == '/nonces'
          ? http.Response('{"nonce": "$_nonce"}', 201)
          : http.Response(
              '{"account": "$_account1", "session": "$_session1", '
              '"token": "$_token"}',
              201);
    });

    final signedIn =
        await server.createAccount(key, deviceName: 'Händi', invitation: 'X');

    expect(signedIn, (account: _account1, session: _session1, token: _token));
    final request = requests.last;
    expect(request.method, 'POST');
    expect(jsonDecode(request.body), {'name': 'Händi', 'invitation': 'X'});
    expect(requests.every((request) => !request.followRedirects), isTrue);
    final [scheme, fields] = request.headers['authorization']!.split(' ');
    final [publicKey, nonce, signature] = fields.split('.');
    expect(scheme, 'Signature');
    expect(nonce, _nonce);
    expect(decoded(publicKey), key.publicKey);
    expect(
      sodium.crypto.sign.verifyDetached(
        message: utf8.encode('nikki.example.org:8443\n'
            'POST /accounts\n$_nonce\n${request.body}'),
        signature: decoded(signature),
        publicKey: key.publicKey,
      ),
      isTrue,
    );
  });

  test('invalid nonce, account, session or token is refused as not nikki',
      () async {
    for (final badNonce in [
      '',
      'AAAA',
      'A' * 42,
      'A' * 44,
      'AAAA\n${'A' * 38}',
      '${'A' * 42}=',
      '${'A' * 42}+',
    ]) {
      final paths = <String>[];
      final server = answering((request) {
        paths.add(request.url.path);
        return http.Response(jsonEncode({'nonce': badNonce}), 201);
      });
      await expectLater(
        server.createAccount(key, deviceName: 'Phone'),
        throwsA(ServerProblem.notNikki),
      );
      expect(paths, ['/nonces']);
    }

    for (final badBody in [
      {'account': '', 'session': _session1, 'token': _token},
      {'account': 'a', 'session': _session1, 'token': _token},
      {'account': _account1, 'session': '../account', 'token': _token},
      {'account': _account1, 'session': '', 'token': _token},
      {'account': _account1, 'session': _session1, 'token': 't' * 63},
      {'account': _account1, 'session': _session1, 'token': 't' * 65},
      {
        'account': _account1,
        'session': _session1,
        'token': 'tok\r\nX-Evil: 1${'a' * 50}',
      },
      {'account': _account1, 'session': _session1, 'token': '${'t' * 63}='},
    ]) {
      final server = answering((request) => request.url.path == '/nonces'
          ? http.Response(jsonEncode({'nonce': _nonce}), 201)
          : http.Response(jsonEncode(badBody), 201));
      await expectLater(
        server.createAccount(key, deviceName: 'Phone'),
        throwsA(ServerProblem.notNikki),
      );
      await expectLater(
        server.startSession(key, deviceName: 'Phone'),
        throwsA(ServerProblem.notNikki),
      );
    }
  });

  test('sessions are read as the server sends them', () async {
    final server = answering((request) {
      expect(request.headers['authorization'], 'Bearer token');
      return http.Response.bytes(
          utf8.encode(jsonEncode([
            {
              'id': _session1,
              'name': 'Händi',
              'kind': 'phone',
              'createdAt': '2026-12-30T10:00:00Z',
              'lastUsedAt': '2026-12-31T11:22:33Z',
            },
            {
              'id': _session2,
              'name': 'Firefox',
              'kind': 'browser',
              'createdAt': '2026-12-30T10:00:00Z',
              'lastUsedAt': '2026-12-31T11:22:33Z',
            },
          ])),
          200);
    });

    final sessions = await server.sessions('token');

    expect(
        sessions.map((session) => (session.id, session.name, session.kind)), [
      (_session1, 'Händi', SessionKind.phone),
      (_session2, 'Firefox', SessionKind.browser),
    ]);
    expect(sessions.first.lastUsedAt, DateTime.utc(2026, 12, 31, 11, 22, 33));
  });

  test('malformed sessions and non-uuid ids are refused as not nikki',
      () async {
    for (final body in [
      '[123]',
      jsonEncode([
        {
          'id': '../account',
          'name': 'Phone',
          'kind': 'phone',
          'lastUsedAt': '2026-12-31T11:22:33Z',
        }
      ]),
      jsonEncode([
        {
          'id': _session1,
          'name': 'Phone',
          'kind': 'tablet',
          'lastUsedAt': '2026-12-31T11:22:33Z',
        }
      ]),
      jsonEncode([
        {
          'id': _session1,
          'name': 'Phone',
          'kind': 'phone',
          'lastUsedAt': 'not-a-date',
        }
      ]),
    ]) {
      final server = answering((_) => http.Response(body, 200));
      await expectLater(
          server.sessions('token'), throwsA(ServerProblem.notNikki));
    }

    var called = 0;
    final server = answering((_) {
      called++;
      return http.Response('', 204);
    });
    for (final badId in ['../account', 'abc\nPOST /account', '1']) {
      await expectLater(
        () => server.endSession(key, badId),
        throwsA(ServerProblem.notNikki),
      );
    }
    expect(called, 0);
  });

  group('problems', () {
    for (final (status, body, problem) in [
      (403, '{"code": "sign_up_closed"}', ServerProblem.signUpClosed),
      (403, '{"code": "invitation_needed"}', ServerProblem.invitationNeeded),
      (404, '{"code": "unknown_account"}', ServerProblem.unknownAccount),
      (409, '{"code": "account_exists"}', ServerProblem.accountExists),
      (429, '{"code": "too_many_requests"}', ServerProblem.tooManyRequests),
      (
        429,
        '<html>429 Too Many Requests</html>',
        ServerProblem.tooManyRequests
      ),
      (429, '{"error": "slow down"}', ServerProblem.tooManyRequests),
      (429, '', ServerProblem.tooManyRequests),
      (408, '', ServerProblem.unreachable),
      (408, '<html>Timeout</html>', ServerProblem.unreachable),
      (418, '{"code": "something_new"}', ServerProblem.failed),
      (500, '{"code": "database"}', ServerProblem.failed),
      (500, '[]', ServerProblem.failed),
      (502, '<html>Bad gateway</html>', ServerProblem.unreachable),
      (503, '', ServerProblem.unreachable),
      (503, '<html>Service Unavailable</html>', ServerProblem.unreachable),
      (503, '{"error": "maintenance"}', ServerProblem.unreachable),
      (503, '{"code": "server_busy"}', ServerProblem.serverBusy),
      (404, '', ServerProblem.notNikki),
      (301, '', ServerProblem.notNikki),
      (200, '<html>Hotel WLAN</html>', ServerProblem.notNikki),
      (200, '{"hello": "world"}', ServerProblem.notNikki),
      (200, '{"signUp": "sometimes"}', ServerProblem.notNikki),
      (200, '[]', ServerProblem.notNikki),
    ]) {
      test('$status $body is ${problem.name}', () {
        final server = answering((_) => http.Response(body, status));
        expect(server.signUp(), throwsA(problem));
      });
    }

    test('a dead line is unreachable', () {
      final server = answering((_) => throw http.ClientException('dead'));
      expect(server.signUp(), throwsA(ServerProblem.unreachable));
    });

    test('a hanging server times out after 20 seconds', () {
      fakeAsync((async) {
        final server = Server(
          Uri.parse('https://nikki.example.org'),
          client: MockClient((_) => Completer<http.Response>().future),
        );
        Object? caught;
        server.signUp().catchError((Object error) {
          caught = error;
          return SignUp.closed;
        });
        async.elapse(const Duration(seconds: 19));
        expect(caught, isNull);
        async.elapse(const Duration(seconds: 2));
        expect(caught, ServerProblem.unreachable);
      });
    });
  });
}
