import 'dart:convert';

import 'package:mona/data/model/account_secret.dart';

/// @agent claude-opus-5-6
class Account {
  final Uri server;
  final String id;
  final String session;
  final String token;
  final String deviceName;
  final AccountSecret secret;

  const Account({
    required this.server,
    required this.id,
    required this.session,
    required this.token,
    required this.deviceName,
    required this.secret,
  });

  Account.fromJson(Map<String, dynamic> json)
      : server = Uri.parse(json['server'] as String),
        id = json['id'] as String,
        session = json['session'] as String,
        token = json['token'] as String,
        deviceName = json['deviceName'] as String,
        secret = AccountSecret(base64.decode(json['secret'] as String));

  Map<String, dynamic> toJson() => {
        'server': server.toString(),
        'id': id,
        'session': session,
        'token': token,
        'deviceName': deviceName,
        'secret': base64.encode(secret.bytes),
      };
}
