import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/account_secret.dart';
import 'package:mona/services/server.dart';
import 'package:patrol/patrol.dart';
import 'package:sodium/sodium.dart';

import 'support/helpers.dart';

const _address = String.fromEnvironment('NIKKI_TEST_SERVER');

const _settingsAccountTile = ValueKey('settingsAccountTile');
const _serverAddress = ValueKey('serverAddress');
const _serverAddressField = ValueKey('serverAddressField');
const _serverAddressSave = ValueKey('serverAddressSave');
const _createAccount = ValueKey('createAccount');
const _newAccountNext = ValueKey('newAccountNext');
const _wordsNext = ValueKey('wordsNext');
const _signInWithWords = ValueKey('signInWithWords');
const _wordsField = ValueKey('wordsField');
const _deviceName = ValueKey('deviceName');
const _enterWordsSubmit = ValueKey('enterWordsSubmit');
const _signInAgain = ValueKey('signInAgain');
const _signOut = ValueKey('signOut');
const _deleteAccount = ValueKey('deleteAccount');

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  final server = Server(Uri.parse(_address));

  patrolTest('creates an account after asking the words back', ($) async {
    await $.launchApp();
    await $.openAccount();
    await $.changeServer(_address);

    await $(_createAccount).scrollTo().tap();
    await $(_deviceName).enterText('Pixel 8');
    await $(_newAccountNext).tap();
    final words = [
      for (var number = 1; number <= 24; number++)
        $(ValueKey('word_$number')).text!
    ];
    await $(_wordsNext).tap();

    await $(_wordsField).enterText([...words.skip(1), words.first].join(' '));
    await $(RegExp('^(A word is wrong|These are not)')).waitUntilVisible();
    await $(_wordsField).enterText(words.join('\n'));
    await $(_enterWordsSubmit).tap();

    await $('Account created').waitUntilVisible();
    await $(RegExp('^This phone\nMay do everything')).waitUntilVisible();
    expect($('Pixel 8'), findsOneWidget);
    final key = await _signingKey(AccountSecret.fromWords(words)!);
    final other = await server.startSession(key, deviceName: 'Test');
    expect(
      (await server.sessions(other.token)).map((session) => session.name),
      containsAll(['Pixel 8', 'Test']),
    );

    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $(_settingsAccountTile)
        .containing(Uri.parse(_address).authority)
        .scrollTo();
  });

  patrolTest('signs in with the words and signs out another phone', ($) async {
    final (secret, other) = await _account(server);
    await $.launchApp();
    await $.openAccount();
    await $.changeServer(_address);
    await $.signIn(secret);

    await $('Old phone').scrollTo().tap();
    await $(confirmDeleteButton).tap();

    for (var i = 0; i < 100 && $('Old phone').exists; i++) {
      await $.pump(const Duration(milliseconds: 100));
    }
    expect($('Old phone'), findsNothing);
    expect($(RegExp('^This phone')), findsOneWidget);
    await expectLater(
        server.sessions(other.token), throwsA(ServerProblem.unauthorized));
  });

  patrolTest('signs in again after another phone signed it out', ($) async {
    final (secret, other) = await _account(server);
    await $.launchApp();
    await $.openAccount();
    await $.changeServer(_address);
    await $.signIn(secret);
    final sessions = await server.sessions(other.token);
    final own = sessions.singleWhere((session) => session.id != other.session);
    await server.endSession(await _signingKey(secret), own.id);

    await $.tester.pageBack();
    await $.pumpAndSettle();
    await $(_settingsAccountTile).scrollTo().tap();
    await $('This phone is signed out').waitUntilVisible();
    await $(_signInAgain).tap();

    await $(RegExp('^This phone\n')).waitUntilVisible();
    expect(await server.sessions(other.token), hasLength(2));
  });

  patrolTest('signs out and is then unknown to the phone', ($) async {
    final (secret, other) = await _account(server);
    await $.launchApp();
    await $.openAccount();
    await $.changeServer(_address);
    await $.signIn(secret);

    await $(_signOut).scrollTo().tap();
    await $(confirmDeleteButton).tap();

    await $(_createAccount).waitUntilExists();
    expect(await server.sessions(other.token), hasLength(1));
  });

  patrolTest('deletes the account for every phone', ($) async {
    final (secret, other) = await _account(server);
    await $.launchApp();
    await $.openAccount();
    await $.changeServer(_address);
    await $.signIn(secret);

    await $(_deleteAccount).scrollTo().tap();
    await $(confirmDeleteButton).tap();

    await $('Account deleted').waitUntilVisible();
    await expectLater(
        server.sessions(other.token), throwsA(ServerProblem.unauthorized));
    await $(_signInWithWords).scrollTo().tap();
    await $(_wordsField).enterText(secret.words.join(' '));
    await $(_enterWordsSubmit).tap();
    await $(RegExp('has no account with these words')).waitUntilVisible();
  });

  patrolTest('says when the server cannot be reached', ($) async {
    await $.launchApp();
    await $.openAccount();
    await $.changeServer('https://127.0.0.1:1');

    await $(_createAccount).scrollTo().tap();

    await $("127.0.0.1:1 can't be reached").waitUntilVisible();
  });
}

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> openAccount() async {
    await this(Symbols.settings_rounded).tap();
    await this(_settingsAccountTile)
        .containing('Off. Nikki works without one.')
        .scrollTo()
        .tap();
  }

  Future<void> changeServer(String address) async {
    await this(_serverAddress).scrollTo().tap();
    await this(_serverAddressField).enterText(address);
    await this(_serverAddressSave).tap();
  }

  Future<void> signIn(AccountSecret secret) async {
    await this(_signInWithWords).scrollTo().tap();
    await this(_wordsField).enterText(secret.words.join(' '));
    await this(_enterWordsSubmit).tap();
    await this(RegExp('^This phone\n')).waitUntilVisible();
  }
}

/// @agent claude-opus-5-6
Future<(AccountSecret, SignedIn)> _account(Server server) async {
  final secret = AccountSecret.random(await SodiumInit.init());
  final signedIn = await server.createAccount(await _signingKey(secret),
      deviceName: 'Old phone');
  return (secret, signedIn);
}

/// @agent claude-opus-5-6
Future<SigningKey> _signingKey(AccountSecret secret) async =>
    secret.signingKey(await SodiumInit.init());
