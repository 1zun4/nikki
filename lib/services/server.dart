import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mona/data/model/account_secret.dart';
import 'package:mona/data/model/session.dart';

/// @agent claude-opus-5-6
enum SignUp { closed, invite, open }

/// @agent claude-opus-5-6
enum ServerProblem implements Exception {
  signUpClosed('sign_up_closed'),
  invitationNeeded('invitation_needed'),
  accountExists('account_exists'),
  unknownAccount('unknown_account'),
  unknownSession('unknown_session'),
  unauthorized('unauthorized'),
  tooManyRequests('too_many_requests'),
  tooManySessions('too_many_sessions'),
  failed(null),
  notNikki(null),
  unreachable(null);

  final String? code;

  const ServerProblem(this.code);
}

/// @agent claude-opus-5-6
typedef SignedIn = ({String account, String session, String token});

/// @agent claude-opus-5-6
class Server {
  final Uri address;
  final http.Client _client;

  Server(this.address, {http.Client? client})
      : _client = client ?? http.Client();

  static Uri? addressIn(String text, {bool allowHttp = kDebugMode}) {
    final typed = text.trim();
    final uri = Uri.tryParse(typed.contains('://') ? typed : 'https://$typed');
    if (uri == null ||
        !(uri.isScheme('https') || allowHttp && uri.isScheme('http')) ||
        !RegExp(r'^[a-z0-9.:-]+$').hasMatch(uri.host) ||
        uri.userInfo.isNotEmpty ||
        !{'', '/'}.contains(uri.path) ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    return Uri(scheme: uri.scheme, host: uri.host, port: uri.port);
  }

  Future<SignUp> signUp() async => switch (await _send('GET', '/server')) {
        {'signUp': final String signUp} =>
          SignUp.values.asNameMap()[signUp] ?? (throw ServerProblem.notNikki),
        _ => throw ServerProblem.notNikki,
      };

  Future<SignedIn> createAccount(
    SigningKey key, {
    required String deviceName,
    String? invitation,
  }) =>
      _signIn(key, '/accounts', {
        'name': deviceName,
        if (invitation != null) 'invitation': invitation,
      });

  Future<SignedIn> startSession(SigningKey key, {required String deviceName}) =>
      _signIn(key, '/sessions', {
        'name': deviceName,
        'kind': SessionKind.phone.name,
      });

  Future<List<Session>> sessions(String token) async {
    final sessions =
        await _send('GET', '/sessions', authorization: 'Bearer $token');
    if (sessions is! List) throw ServerProblem.notNikki;
    return sessions.cast<Map<String, dynamic>>().map(Session.fromJson).toList();
  }

  Future<void> endSession(SigningKey key, String id) =>
      _signed(key, 'DELETE', '/sessions/$id');

  Future<void> deleteAccount(SigningKey key) =>
      _signed(key, 'DELETE', '/account');

  Future<SignedIn> _signIn(
          SigningKey key, String path, Map<String, Object> body) async =>
      switch (await _signed(key, 'POST', path, body)) {
        {
          'account': final String account,
          'session': final String session,
          'token': final String token,
        } =>
          (account: account, session: session, token: token),
        _ => throw ServerProblem.notNikki,
      };

  Future<Object?> _signed(SigningKey key, String method, String path,
      [Map<String, Object>? body]) async {
    final nonce = switch (await _send('POST', '/nonces')) {
      {'nonce': final String nonce} => nonce,
      _ => throw ServerProblem.notNikki,
    };
    final text = body == null ? '' : jsonEncode(body);
    final signature = key.sign(
        utf8.encode('${address.authority}\n$method $path\n$nonce\n$text'));
    return _send(
      method,
      path,
      body: text,
      authorization: 'Signature ${_base64(key.publicKey)}.$nonce'
          '.${_base64(signature)}',
    );
  }

  Future<Object?> _send(String method, String path,
      {String body = '', String? authorization}) async {
    final request = http.Request(method, address.replace(path: path))
      ..followRedirects = false
      ..body = body
      ..headers.addAll({
        'content-type': 'application/json',
        if (authorization != null) 'authorization': authorization,
      });
    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
    } on Exception {
      throw ServerProblem.unreachable;
    }
    return _answer(response);
  }

  Object? _answer(http.Response response) {
    if (response.statusCode == 204) return null;
    final Object? answer;
    try {
      answer = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw response.statusCode >= 500
          ? ServerProblem.unreachable
          : ServerProblem.notNikki;
    }
    if (response.statusCode < 300) return answer;
    final code = answer is Map ? answer['code'] : null;
    throw ServerProblem.values.firstWhere(
      (problem) => problem.code != null && problem.code == code,
      orElse: () => ServerProblem.failed,
    );
  }

  static String _base64(Uint8List bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');
}
