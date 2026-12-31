import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mona/data/model/account_secret.dart';
import 'package:mona/data/model/session.dart';
import 'package:mona/services/server.dart';
import 'package:sodium/sodium.dart';

/// @agent claude-opus-5-6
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
      ('', null),
      ('https://', null),
      ('my server', null),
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
    });
  });

  test('a signature covers host, purpose, number and body', () async {
    final requests = <http.Request>[];
    final server = answering((request) {
      requests.add(request);
      return request.url.path == '/nonces'
          ? http.Response('{"nonce": "AbC-_1"}', 201)
          : http.Response(
              '{"account": "a", "session": "s", "token": "t"}', 201);
    });

    final signedIn =
        await server.createAccount(key, deviceName: 'Händi', invitation: 'X');

    expect(signedIn, (account: 'a', session: 's', token: 't'));
    final request = requests.last;
    expect(request.method, 'POST');
    expect(jsonDecode(request.body), {'name': 'Händi', 'invitation': 'X'});
    expect(requests.every((request) => !request.followRedirects), isTrue);
    final [scheme, fields] = request.headers['authorization']!.split(' ');
    final [publicKey, nonce, signature] = fields.split('.');
    expect(scheme, 'Signature');
    expect(nonce, 'AbC-_1');
    expect(decoded(publicKey), key.publicKey);
    expect(
      sodium.crypto.sign.verifyDetached(
        message: utf8.encode('nikki.example.org:8443\n'
            'POST /accounts\nAbC-_1\n${request.body}'),
        signature: decoded(signature),
        publicKey: key.publicKey,
      ),
      isTrue,
    );
  });

  test('sessions are read as the server sends them', () async {
    final server = answering((request) {
      expect(request.headers['authorization'], 'Bearer token');
      return http.Response.bytes(
          utf8.encode(jsonEncode([
            {
              'id': '1',
              'name': 'Händi',
              'kind': 'phone',
              'createdAt': '2026-12-30T10:00:00Z',
              'lastUsedAt': '2026-12-31T11:22:33Z',
            },
            {
              'id': '2',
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
      ('1', 'Händi', SessionKind.phone),
      ('2', 'Firefox', SessionKind.browser),
    ]);
    expect(sessions.first.lastUsedAt, DateTime.utc(2026, 12, 31, 11, 22, 33));
  });

  group('problems', () {
    for (final (status, body, problem) in [
      (403, '{"code": "sign_up_closed"}', ServerProblem.signUpClosed),
      (403, '{"code": "invitation_needed"}', ServerProblem.invitationNeeded),
      (404, '{"code": "unknown_account"}', ServerProblem.unknownAccount),
      (409, '{"code": "account_exists"}', ServerProblem.accountExists),
      (429, '{"code": "too_many_requests"}', ServerProblem.tooManyRequests),
      (418, '{"code": "something_new"}', ServerProblem.failed),
      (500, '{"code": "database"}', ServerProblem.failed),
      (500, '[]', ServerProblem.failed),
      (502, '<html>Bad gateway</html>', ServerProblem.unreachable),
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
  });
}
