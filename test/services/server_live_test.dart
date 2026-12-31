import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mona/data/model/account_secret.dart';
import 'package:mona/data/model/session.dart';
import 'package:mona/services/server.dart';
import 'package:sodium/sodium.dart';

final _address = Platform.environment['NIKKI_TEST_SERVER'];
final _invitations = Platform.environment['NIKKI_TEST_INVITATIONS'];
final _traces = Platform.environment['NIKKI_TEST_TRACES'];

/// @agent claude-opus-5-6
class _Recorder extends http.BaseClient {
  final _client = http.Client();
  final traffic = StringBuffer();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    traffic.writeln(
        '$request ${request.headers} ${(request as http.Request).body}');
    final response =
        await http.Response.fromStream(await _client.send(request));
    traffic
        .writeln('${response.statusCode} ${response.headers} ${response.body}');
    return http.StreamedResponse(
        Stream.value(response.bodyBytes), response.statusCode,
        headers: response.headers);
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  test('an account from invitation to deletion', () async {
    final sodium = await SodiumInit.init();
    final recorder = _Recorder();
    final server = Server(Uri.parse(_address!), client: recorder);
    final [first, second] = _invitations!.split(',');
    final secret = AccountSecret.random(sodium);
    final key = secret.signingKey(sodium);

    expect(await server.signUp(), SignUp.invite);
    for (final invitation in [null, 'WRONG']) {
      await expectLater(
        server.createAccount(key, deviceName: 'Phone', invitation: invitation),
        throwsA(ServerProblem.invitationNeeded),
      );
    }
    final phone =
        await server.createAccount(key, deviceName: 'Händi', invitation: first);
    await expectLater(
      server.createAccount(key, deviceName: 'Phone', invitation: second),
      throwsA(ServerProblem.accountExists),
    );

    final [session] = await server.sessions(phone.token);
    expect((session.id, session.name, session.kind),
        (phone.session, 'Händi', SessionKind.phone));
    expect(DateTime.now().difference(session.lastUsedAt).inMinutes.abs(),
        lessThan(2));

    final sameKey = AccountSecret.fromWords(secret.words)!.signingKey(sodium);
    final tablet = await server.startSession(sameKey, deviceName: 'Tablet');
    expect(tablet.account, phone.account);
    expect(await server.sessions(tablet.token), hasLength(2));

    await server.endSession(sameKey, phone.session);
    await expectLater(
        server.sessions(phone.token), throwsA(ServerProblem.unauthorized));
    await expectLater(server.endSession(sameKey, phone.session),
        throwsA(ServerProblem.unknownSession));

    final stranger = AccountSecret.random(sodium).signingKey(sodium);
    await expectLater(server.startSession(stranger, deviceName: 'Phone'),
        throwsA(ServerProblem.unknownAccount));

    await server.deleteAccount(key);
    await expectLater(
        server.sessions(tablet.token), throwsA(ServerProblem.unauthorized));
    await expectLater(server.startSession(key, deviceName: 'Phone'),
        throwsA(ServerProblem.unknownAccount));

    final kept = AccountSecret.random(sodium);
    final keptKey = kept.signingKey(sodium);
    final keptSession = await server.createAccount(keptKey,
        deviceName: 'Phone', invitation: second);

    if (_traces case final folder?) {
      File('$folder/traffic.txt')
          .writeAsStringSync(recorder.traffic.toString());
      File('$folder/public.txt')
          .writeAsStringSync(_spellings(keptKey.publicKey).join('\n'));
      File('$folder/tokens.txt').writeAsStringSync([
        phone.token,
        tablet.token,
        keptSession.token,
      ].join('\n'));
      File('$folder/secrets.txt').writeAsStringSync([
        for (final secret in [secret, kept]) ...[
          ..._spellings(secret.bytes),
          ..._spellings(_signingSeed(sodium, secret)),
          ..._spellings(secret.dataKey(sodium).extractBytes()),
          for (var i = 0; i < 23; i++) secret.words.skip(i).take(2).join(' '),
        ]
      ].join('\n'));
    }
  }, skip: _address == null ? 'NIKKI_TEST_SERVER is not set' : null);

  test('a signature for another host is refused', () async {
    final sodium = await SodiumInit.init();
    final key = AccountSecret.random(sodium).signingKey(sodium);
    final address = Uri.parse(_address!);
    final server = Server(address, client: _OtherHost());

    await expectLater(server.startSession(key, deviceName: 'Phone'),
        throwsA(ServerProblem.unknownAccount));
    await expectLater(
      Server(address.replace(host: 'evil.example.org'), client: _OtherHost())
          .startSession(key, deviceName: 'Phone'),
      throwsA(ServerProblem.unauthorized),
    );
  }, skip: _address == null ? 'NIKKI_TEST_SERVER is not set' : null);
}

/// @agent claude-opus-5-6
class _OtherHost extends http.BaseClient {
  final _client = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _client.send(http.Request(
          request.method, Uri.parse(_address!).replace(path: request.url.path))
        ..headers.addAll(request.headers)
        ..body = (request as http.Request).body);
}

/// @agent gemini-4-neon
Uint8List _signingSeed(Sodium sodium, AccountSecret secret) {
  final master = sodium.secureCopy(secret.bytes);
  try {
    final seed = sodium.crypto.kdfHkdfSha256
        .expand(masterKey: master, context: 'nikki sign-in', outLen: 32);
    try {
      return seed.extractBytes();
    } finally {
      seed.dispose();
    }
  } finally {
    master.dispose();
  }
}

/// @agent claude-opus-5-6
List<String> _spellings(Uint8List bytes) => [
      [for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0')].join(),
      base64.encode(bytes).replaceAll('=', ''),
      base64Url.encode(bytes).replaceAll('=', ''),
      bytes.join(', '),
    ];
