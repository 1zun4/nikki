import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mona/data/model/account_secret.dart';
import 'package:mona/data/providers/account_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/screen_lock.dart';
import 'package:mona/ui/views/home/settings/account/account_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sodium/sodium.dart';

/// @agent claude-opus-5-6
class _OpenLock extends ScreenLock {
  @override
  Future<bool> unlock() async => true;
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  late Map<String, (int, Object?)> answers;
  late List<http.Request> requests;
  late Sodium sodium;

  setUpAll(() async => sodium = await SodiumInit.init());

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    LocaleSettings.setLocaleSync(AppLocale.en);
    requests = [];
    final signedIn = {'account': 'a', 'session': 's', 'token': 't'};
    answers = {
      '/server': (200, {'signUp': 'invite'}),
      '/nonces': (201, {'nonce': 'AAAA'}),
      '/accounts': (201, signedIn),
      '/sessions': (
        200,
        [
          for (final (id, name, kind) in [
            ('s', 'Pixel 8', 'phone'),
            ('b', 'Firefox', 'browser'),
          ])
            {
              'id': id,
              'name': name,
              'kind': kind,
              'lastUsedAt': '2026-12-31T12:00:00Z',
            },
        ]
      ),
    };
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    addTearDown(tester.view.reset);
    final preferences = await PreferencesService.init();
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider(
          create: (_) => AccountProvider(
            preferences,
            lock: _OpenLock(),
            client: MockClient((request) async {
              requests.add(request);
              final (status, body) = answers[request.url.path] ??
                  (throw http.ClientException('offline'));
              return http.Response(
                  body == null ? '' : jsonEncode(body), status);
            }),
          ),
        ),
      ],
      child: const MaterialApp(home: AccountPage()),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(ValueKey(key)), text);
    await tester.pumpAndSettle();
  }

  testWidgets('says what the server learns before anything is created',
      (tester) async {
    await open(tester);

    final create =
        tester.getTopLeft(find.byKey(const ValueKey('createAccount')));
    for (final text in [
      t.accountIntroduction,
      t.serverLearns,
      t.serverNeverLearns,
      t.wordsAreTheOnlyWayIn,
      t.whoeverHasTheWords,
    ]) {
      expect(tester.getTopLeft(find.text(text)).dy, lessThan(create.dy));
    }
    expect(requests, isEmpty);
  });

  testWidgets('a closed server is named before any words are shown',
      (tester) async {
    answers['/server'] = (200, {'signUp': 'closed'});
    await open(tester);

    await tap(tester, 'createAccount');

    expect(
        find.text(t.signUpClosed(server: 'nikki.ccbluex.net')), findsOneWidget);
    expect(find.text(t.yourWords), findsNothing);
  });

  testWidgets('the words are asked back before the account is created',
      (tester) async {
    await open(tester);
    await tap(tester, 'createAccount');
    await enter(tester, 'invitation', ' ABCD ');
    await tap(tester, 'newAccountNext');
    final words = [
      for (var number = 1; number <= 24; number++)
        tester.widget<Text>(find.byKey(ValueKey('word_$number'))).data!
    ];
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, 'newAccountNext');
    expect(find.text(words.first), findsWidgets);
    await tap(tester, 'wordsNext');

    await enter(tester, 'wordsField', '${words.first} nonsense ');
    expect(find.text(t.wordUnknown(word: 'nonsense')), findsOneWidget);
    await enter(
        tester, 'wordsField', AccountSecret.random(sodium).words.join(' '));
    expect(find.text(t.wordsDiffer), findsOneWidget);
    await enter(tester, 'wordsField', words.take(23).join(' '));
    expect(find.text(t.wordCount(count: 23)), findsOneWidget);
    await tap(tester, 'enterWordsSubmit');
    expect(requests.map((request) => request.url.path), ['/server']);

    await enter(tester, 'wordsField', words.join(' '));
    await tap(tester, 'enterWordsSubmit');

    expect(find.text(t.accountCreated), findsOneWidget);
    expect(find.text('Firefox'), findsOneWidget);
    final sent =
        requests.singleWhere((request) => request.url.path == '/accounts');
    expect(jsonDecode(sent.body),
        {'name': t.deviceNameDefault, 'invitation': 'ABCD'});
  });

  testWidgets('a refused invitation leaves the words on the page',
      (tester) async {
    answers['/accounts'] = (403, {'code': 'invitation_needed'});
    await open(tester);
    await tap(tester, 'createAccount');
    await enter(tester, 'invitation', 'USED');
    await tap(tester, 'newAccountNext');
    final words = [
      for (var number = 1; number <= 24; number++)
        tester.widget<Text>(find.byKey(ValueKey('word_$number'))).data!
    ].join(' ');
    await tap(tester, 'wordsNext');
    await enter(tester, 'wordsField', words);

    await tap(tester, 'enterWordsSubmit');

    expect(find.text(t.invitationNeeded), findsOneWidget);
    expect(find.text(words), findsOneWidget);
  });

  testWidgets('the words never reach the keyboard\'s memory', (tester) async {
    await open(tester);
    await tap(tester, 'signInWithWords');

    final field =
        tester.widget<TextField>(find.byKey(const ValueKey('wordsField')));

    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
    expect(field.enableIMEPersonalizedLearning, isFalse);
  });

  testWidgets('only a complete address of a server is taken', (tester) async {
    await open(tester);

    await tap(tester, 'serverAddress');
    await enter(tester, 'serverAddressField', 'not a server');
    expect(find.text(t.serverAddressInvalid), findsOneWidget);
    await tap(tester, 'serverAddressSave');
    expect(find.byType(AlertDialog), findsOneWidget);
    await enter(tester, 'serverAddressField', 'Diary.example.org');
    await tap(tester, 'serverAddressSave');

    expect(find.text('diary.example.org'), findsOneWidget);
    expect((await PreferencesService.init()).serverAddress.toString(),
        'https://diary.example.org');
  });

  group('signed in', () {
    Future<void> openSignedIn(WidgetTester tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'account': jsonEncode({
          'server': 'https://nikki.example.org',
          'id': 'a',
          'session': 's',
          'token': 't',
          'deviceName': 'Pixel 8',
          'secret': base64.encode(Uint8List(32)),
        }),
      });
      await open(tester);
    }

    testWidgets('every device says what it may do', (tester) async {
      await openSignedIn(tester);

      expect(find.text('${t.thisPhone}\n${t.phoneMayDoEverything}'),
          findsOneWidget);
      expect(find.textContaining(t.browserMayUseTheDiary), findsOneWidget);
    });

    testWidgets('a session that ended elsewhere can be started again',
        (tester) async {
      answers['/sessions'] = (401, {'code': 'unauthorized'});
      await openSignedIn(tester);

      expect(find.text(t.signedOutElsewhere), findsOneWidget);
      expect(find.byKey(const ValueKey('signInAgain')), findsOneWidget);
    });

    testWidgets('an unreachable server is asked again', (tester) async {
      final sessions = answers.remove('/sessions')!;
      await openSignedIn(tester);
      expect(find.text(t.serverUnreachable(server: 'nikki.example.org')),
          findsOneWidget);

      answers['/sessions'] = sessions;
      await tap(tester, 'fetchDevicesAgain');

      expect(find.text('Firefox'), findsOneWidget);
    });

    testWidgets('signing out without the server asks twice', (tester) async {
      await openSignedIn(tester);

      await tap(tester, 'signOut');
      await tap(tester, 'confirmDeleteConfirmButton');
      expect(find.text(t.signOutWithoutServer), findsOneWidget);
      expect(find.text(t.serverUnreachable(server: 'nikki.example.org')),
          findsOneWidget);
      await tap(tester, 'confirmDeleteConfirmButton');

      expect(find.byKey(const ValueKey('createAccount')), findsOneWidget);
    });

    testWidgets('deleting says that the diary stays', (tester) async {
      answers['/account'] = (204, null);
      await openSignedIn(tester);

      await tap(tester, 'deleteAccount');
      expect(find.text(t.deleteAccountExplanation), findsOneWidget);
      await tap(tester, 'confirmDeleteConfirmButton');

      expect(find.text(t.accountDeleted), findsOneWidget);
      expect(find.byKey(const ValueKey('createAccount')), findsOneWidget);
    });
  });

  testWidgets('signing in shows the devices at the top of the page',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final preferences = await PreferencesService.init();
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider(
          create: (_) => AccountProvider(
            preferences,
            lock: _OpenLock(),
            client: MockClient((request) async {
              requests.add(request);
              final (status, body) =
                  request.method == 'POST' && request.url.path == '/sessions'
                      ? (201, {'account': 'a', 'session': 's', 'token': 't'})
                      : answers[request.url.path] ??
                          (throw http.ClientException('offline'));
              return http.Response(
                  body == null ? '' : jsonEncode(body), status);
            }),
          ),
        ),
      ],
      child: const MaterialApp(home: AccountPage()),
    ));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('signInWithWords')), 200);
    await tester.ensureVisible(find.byKey(const ValueKey('signInWithWords')));
    await tester.pumpAndSettle();
    await tap(tester, 'signInWithWords');
    await enter(
        tester, 'wordsField', AccountSecret.random(sodium).words.join(' '));
    await tap(tester, 'enterWordsSubmit');

    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scrollable.position.pixels, 0);
    expect(find.text('Pixel 8').hitTestable(), findsOneWidget);
  });
}
