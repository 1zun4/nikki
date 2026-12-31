import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mockito/mockito.dart';
import 'package:mona/data/model/account_secret.dart';
import 'package:mona/data/providers/account_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/i18n/helpers/server_problem_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/device_privacy.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/screen_lock.dart';
import 'package:mona/services/server.dart';
import 'package:mona/ui/views/home/settings/account/account_page.dart';
import 'package:mona/ui/views/home/settings/account/server_address_dialog.dart';
import 'package:mona/ui/views/home/settings/account/words_page.dart';
import 'package:mona/ui/views/home/settings/secret_settings_page.dart';
import 'package:mona/ui/views/home/settings/settings_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sodium/sodium.dart';

import '../../../../../mocks/mocks.mocks.dart';

const _accountId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const _phoneId = '11111111-1111-4111-8111-111111111111';
const _browserId = '22222222-2222-4222-8222-222222222222';
const _otherPhoneId = '33333333-3333-4333-8333-333333333333';
const _nonce = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
const _token =
    'tttttttttttttttttttttttttttttttttttttttttttttttttttttttttttttttt';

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
    final signedIn = {
      'account': _accountId,
      'session': _phoneId,
      'token': _token,
    };
    answers = {
      '/server': (200, {'signUp': 'invite'}),
      '/nonces': (201, {'nonce': _nonce}),
      '/accounts': (201, signedIn),
      '/sessions': (
        200,
        [
          for (final (id, name, kind) in [
            (_phoneId, 'Pixel 8', 'phone'),
            (_browserId, 'Firefox', 'browser'),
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
    final preferences = (await tester.runAsync(PreferencesService.init))!;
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
    expect(
      (await tester.runAsync(PreferencesService.init))!
          .serverAddress
          .toString(),
      'https://diary.example.org',
    );
  });

  group('signed in', () {
    Future<void> openSignedIn(WidgetTester tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'account': jsonEncode({
          'server': 'https://nikki.example.org',
          'id': _accountId,
          'session': _phoneId,
          'token': _token,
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
    final preferences = (await tester.runAsync(PreferencesService.init))!;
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
                      ? (
                          201,
                          {
                            'account': _accountId,
                            'session': _phoneId,
                            'token': _token,
                          }
                        )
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

  testWidgets(
      'words pages guard the screen and copy uses the sensitive channel',
      (tester) async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DevicePrivacy.channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DevicePrivacy.channel, null));

    await open(tester);
    await tap(tester, 'createAccount');
    await enter(tester, 'invitation', 'ABCD');
    await tap(tester, 'newAccountNext');

    expect(calls.map((c) => c.method), ['acquireSecure']);
    final words = [
      for (var number = 1; number <= 24; number++)
        tester.widget<Text>(find.byKey(ValueKey('word_$number'))).data!
    ].join(' ');
    await tester.ensureVisible(find.byKey(const ValueKey('copyWords')));
    await tester.pumpAndSettle();
    await tap(tester, 'copyWords');
    expect(
      calls.any((c) => c.method == 'copySensitive' && c.arguments == words),
      isTrue,
    );

    await tap(tester, 'wordsNext');
    expect(calls.where((c) => c.method == 'acquireSecure'), hasLength(2));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(calls.where((c) => c.method == 'releaseSecure'), hasLength(2));
  });

  testWidgets(
      'typing the 24th word does not flash unknown and umlauts stay flagged',
      (tester) async {
    await open(tester);
    await tap(tester, 'signInWithWords');
    final words = AccountSecret.random(sodium).words;

    await enter(tester, 'wordsField', '${words.take(23).join(' ')} u');
    expect(find.text(t.wordUnknown(word: 'u')), findsNothing);

    await enter(tester, 'wordsField', '${words.take(23).join(' ')} unawre');
    expect(find.text(t.wordUnknown(word: 'unawre')), findsOneWidget);

    await enter(tester, 'wordsField', '${words.take(23).join(' ')} u ');
    expect(find.text(t.wordUnknown(word: 'u')), findsOneWidget);

    await enter(tester, 'wordsField', 'ähead');
    expect(find.text(t.wordUnknown(word: 'ähead')), findsOneWidget);
  });

  testWidgets('cannot go back or close while a request is running',
      (tester) async {
    final completer = Completer<http.Response>();
    final preferences = (await tester.runAsync(PreferencesService.init))!;
    tester.view.physicalSize = const Size(1080, 4000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider(
          create: (_) => AccountProvider(
            preferences,
            lock: _OpenLock(),
            client: MockClient((request) {
              if (request.url.path == '/accounts') return completer.future;
              final (status, body) = answers[request.url.path]!;
              return Future.value(http.Response(jsonEncode(body), status));
            }),
          ),
        ),
      ],
      child: const MaterialApp(home: AccountPage()),
    ));
    await tester.pumpAndSettle();

    await tap(tester, 'createAccount');
    await enter(tester, 'invitation', 'ABCD');
    await tap(tester, 'newAccountNext');
    final words = [
      for (var number = 1; number <= 24; number++)
        tester.widget<Text>(find.byKey(ValueKey('word_$number'))).data!
    ].join(' ');
    await tap(tester, 'wordsNext');
    await enter(tester, 'wordsField', words);
    expect(find.byIcon(Symbols.close_rounded), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('enterWordsSubmit')));
    await tester.pump();
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byIcon(Symbols.close_rounded), findsNothing);
    await tester.pageBack();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text(t.enterWords), findsOneWidget);
    expect(find.text(t.yourWords), findsNothing);

    completer.complete(http.Response(
        jsonEncode({
          'account': _accountId,
          'session': _phoneId,
          'token': _token,
        }),
        201));
    await tester.pumpAndSettle();
    expect(find.text(t.accountCreated), findsOneWidget);
  });

  testWidgets('narrow words page uses one column and dialog scrolls',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final secret = AccountSecret(
        Uint8List.fromList([for (var byte = 0; byte < 32; byte++) byte]));

    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 640),
          textScaler: TextScaler.linear(1.0),
        ),
        child: WordsPage(secret: secret, deviceName: 'Phone'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byKey(const ValueKey('word_1'))).width,
        greaterThan(200));
    expect(tester.getSize(find.byKey(const ValueKey('word_24'))).height,
        lessThan(30));

    tester.view.physicalSize = const Size(411, 800);
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(411, 800),
          textScaler: TextScaler.linear(1.0),
        ),
        child: WordsPage(secret: secret, deviceName: 'Phone'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('word_1'))).dy,
      tester.getTopLeft(find.byKey(const ValueKey('word_13'))).dy,
    );

    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 568),
          textScaler: TextScaler.linear(2.0),
        ),
        child: WordsPage(secret: secret, deviceName: 'Phone'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byKey(const ValueKey('word_1'))).width,
        greaterThan(100));

    tester.view.physicalSize = const Size(568, 320);
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(568, 320),
          textScaler: TextScaler.linear(2.0),
        ),
        child: Scaffold(
          body: ServerAddressDialog(
              address: Uri.parse('https://nikki.example.org')),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await enter(tester, 'serverAddressField', 'bücher.example.org');
    expect(find.text(t.serverAddressNoUmlauts), findsOneWidget);
    expect(
      ServerProblem.serverBusy
          .localizedText(Uri.parse('https://nikki.example.org')),
      t.serverBusy(server: 'nikki.example.org'),
    );
  });

  testWidgets(
      'devices use id keys, do not refetch on cancel and label sign-out',
      (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      answers['/sessions'] = (
        200,
        [
          {
            'id': _phoneId,
            'name': 'Android phone',
            'kind': 'phone',
            'lastUsedAt': '2026-12-31T12:00:00Z',
          },
          {
            'id': _otherPhoneId,
            'name': 'Android phone',
            'kind': 'phone',
            'lastUsedAt': '2026-12-31T12:00:00Z',
          },
        ]
      );
      FlutterSecureStorage.setMockInitialValues({
        'account': jsonEncode({
          'server': 'https://nikki.example.org',
          'id': _accountId,
          'session': _phoneId,
          'token': _token,
          'deviceName': 'Android phone',
          'secret': base64.encode(Uint8List(32)),
        }),
      });
      await open(tester);

      expect(find.byKey(const ValueKey('device_$_phoneId')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('device_$_otherPhoneId')), findsOneWidget);
      expect(find.byTooltip(t.signOut), findsOneWidget);
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('device_$_otherPhoneId')))
            .label,
        contains(t.signOut),
      );

      final initialFetches =
          requests.where((r) => r.url.path == '/sessions').length;
      await tester.tap(find.byKey(const ValueKey('device_$_otherPhoneId')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.cancel));
      await tester.pumpAndSettle();
      expect(
        requests.where((r) => r.url.path == '/sessions').length,
        initialFetches,
      );
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('settings shows unreadable key and secret hides demo mode',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({'account': '[]'});
    final preferences = (await tester.runAsync(PreferencesService.init))!;
    final schedules = MockMedicationScheduleProvider();
    when(schedules.isLoading).thenReturn(false);
    when(schedules.schedules).thenReturn([]);
    tester.view.physicalSize = const Size(1080, 4000);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider<MedicationScheduleProvider>.value(
            value: schedules),
        ChangeNotifierProvider(
            create: (_) => DailyBackup(BackupService(preferences))),
        ChangeNotifierProvider(
          create: (_) => AccountProvider(
            preferences,
            lock: _OpenLock(),
            client: MockClient((_) async => http.Response('', 204)),
          ),
        ),
      ],
      child: const MaterialApp(home: SettingsPage()),
    ));
    await tester.pumpAndSettle();

    expect(find.text(t.accountUnreadable), findsOneWidget);
    expect(find.text(t.accountOff), findsNothing);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider(
          create: (_) => AccountProvider(
            preferences,
            lock: _OpenLock(),
            client: MockClient((_) async => http.Response('', 204)),
          ),
        ),
      ],
      child: const MaterialApp(home: SecretSettingsPage()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Demo mode'), findsNothing);

    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(MultiProvider(
      key: const ValueKey('signedOutSecret'),
      providers: [
        ChangeNotifierProvider.value(value: preferences),
        ChangeNotifierProvider(
          create: (_) => AccountProvider(
            preferences,
            lock: _OpenLock(),
            client: MockClient((_) async => http.Response('', 204)),
          ),
        ),
      ],
      child: const MaterialApp(home: SecretSettingsPage()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Demo mode'), findsOneWidget);
  });
}
