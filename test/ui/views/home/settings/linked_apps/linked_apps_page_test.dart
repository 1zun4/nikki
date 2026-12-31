import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/linked_apps/fetched_days.dart';
import 'package:mona/services/linked_apps/linked_app.dart';
import 'package:mona/ui/views/home/settings/linked_apps/linked_apps_page.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class _App implements AccountApp {
  @override
  final String id;
  @override
  final String name;
  @override
  final String source;

  AppProblem? problem;
  AppReport report = (leftOut: 0, skippedDays: 0);
  Future<void>? held;

  _App(this.id, this.name, this.source);

  @override
  Future<Map<String, String>?> signIn(String user, String password,
      {required AskCode askCode}) async {
    await held;
    if (password == 'wrong') throw AppProblem.wrongPassword;
    if (source != 'scale') return {'access': 'a'};
    final first = await askCode('m***@example.org', again: false);
    if (first == null) return null;
    return await askCode('m***@example.org', again: true) == null
        ? null
        : {'app': 'a'};
  }

  @override
  Future<AppReport> sync(Tokens tokens, FetchedDays days,
      {void Function(int done, int total)? onProgress}) async {
    await held;
    return problem == null ? report : throw problem!;
  }
}

/// @agent claude-opus-5-6
void main() {
  late _App miFit;
  late _App yazio;

  setUpAll(() => initializeDateFormatting('de'));

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    miFit = _App('mi_fit', 'Mi Fit', 'scale');
    yazio = _App('yazio', 'YAZIO', 'yazio');
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> open(WidgetTester tester, AppLocale locale) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => LocaleSettings.setLocale(locale));
    await tester.runAsync(() => AppDatabase.getInstance().database);
    addTearDown(() => LocaleSettings.setLocaleSync(AppLocale.en));
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) =>
          LinkedAppProvider(onStored: () async {}, apps: [miFit, yazio]),
      child: MaterialApp(
        darkTheme: ThemeData.dark(),
        themeMode: ThemeMode.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: const LinkedAppsPage(),
      ),
    ));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    await tester.scrollUntilVisible(finder, 80,
        scrollable: find.byType(Scrollable).first);
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> signIn(WidgetTester tester, String id, String password) async {
    await tap(tester, '${id}SignIn');
    await tester.enterText(
        find.byKey(const ValueKey('appUserField')), 'me@example.org');
    await tester.enterText(
        find.byKey(const ValueKey('appPasswordField')), password);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('appSignInButton')));
    await settle(tester);
  }

  for (final locale in [AppLocale.en, AppLocale.de]) {
    testWidgets(
        'large ${locale.languageCode} text on a small phone fits, '
        'from signing in to signing out', (tester) async {
      yazio.report = (leftOut: 2, skippedDays: 1);
      await open(tester, locale);
      await signIn(tester, 'yazio', 'wrong');
      expect(find.text(t.appWrongPassword(app: 'YAZIO')), findsOneWidget);
      final password = tester
          .widget<TextField>(find.byKey(const ValueKey('appPasswordField')));
      expect(password.obscureText, isTrue);
      expect(password.autofillHints, [AutofillHints.password]);
      expect(find.byType(AutofillGroup), findsOneWidget);
      await tester.tap(find.byTooltip(t.showPassword));
      await tester.pump();
      expect(
          tester
              .widget<TextField>(find.byKey(const ValueKey('appPasswordField')))
              .obscureText,
          isFalse);
      expect(find.byTooltip(t.hidePassword), findsOneWidget);

      await tester.enterText(
          find.byKey(const ValueKey('appPasswordField')), 'right');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('appSignInButton')));
      await settle(tester);
      expect(find.byType(TextField), findsNothing);
      await tap(tester, 'yazioSync');
      expect(find.textContaining(t.appLeftOut(count: 2)), findsOneWidget);
      expect(find.textContaining(t.appSkippedDays(count: 1)), findsOneWidget);

      yazio.problem = AppProblem.signedOut;
      await tap(tester, 'yazioSync');
      await tester.dragUntilVisible(find.byKey(const ValueKey('yazioProblem')),
          find.byType(ListView), const Offset(0, 80));
      expect(find.text(t.appSignedOut(app: 'YAZIO')), findsOneWidget);
      await tap(tester, 'yazioSignOut');
      await tester.tap(find.byKey(const ValueKey('signOutKeepData')));
      await settle(tester);
      expect(find.byKey(const ValueKey('yazioSignOut'), skipOffstage: false),
          findsNothing);
    });
  }

  testWidgets('a wrong code is asked for again, cancelling signs nobody in',
      (tester) async {
    await open(tester, AppLocale.de);
    await signIn(tester, 'mi_fit', 'right');
    expect(find.text(t.codeSentTo(target: 'm***@example.org')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('codeField')), '111');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('codeConfirm')));
    await settle(tester);
    expect(find.text(t.wrongCode), findsOneWidget);
    await tester.tap(find.text(t.cancel));
    await settle(tester);
    expect(find.byKey(const ValueKey('appSignInButton')), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('leaving the page cancels the sign-in', (tester) async {
    await open(tester, AppLocale.en);
    final answer = Completer<void>();
    yazio.held = answer.future;
    await signIn(tester, 'yazio', 'right');
    await tester.tap(find.byType(CloseButton));
    await settle(tester);
    answer.complete();
    await settle(tester);
    expect(find.byKey(const ValueKey('yazioSignIn'), skipOffstage: false),
        findsOneWidget);
    expect(find.byKey(const ValueKey('yazioSignOut'), skipOffstage: false),
        findsNothing);
  });

  testWidgets('signing out shows that it is busy', (tester) async {
    await open(tester, AppLocale.en);
    await signIn(tester, 'yazio', 'right');
    final answer = Completer<void>();
    yazio.held = answer.future;
    await tap(tester, 'yazioSync');
    await tap(tester, 'yazioSignOut');
    await tester.tap(find.byKey(const ValueKey('signOutKeepData')));
    await settle(tester);
    final signOut =
        find.byKey(const ValueKey('yazioSignOut'), skipOffstage: false);
    expect(
        find.descendant(
            of: signOut,
            matching:
                find.byType(CircularProgressIndicator, skipOffstage: false),
            skipOffstage: false),
        findsOneWidget);
    answer.complete();
    await settle(tester);
    expect(signOut, findsNothing);
  });

  for (final locale in [AppLocale.en, AppLocale.de]) {
    testWidgets('no ${locale.languageCode} text of a field is cut',
        (tester) async {
      await tester.runAsync(() async {
        final font = File('${Platform.environment['FLUTTER_ROOT']}'
                '/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf')
            .readAsBytesSync();
        await (FontLoader('Roboto')
              ..addFont(Future.value(ByteData.sublistView(font))))
            .load();
      });
      List<String> cut() => [
            for (final element in find
                .descendant(
                    of: find.byType(TextField), matching: find.byType(RichText))
                .evaluate())
              if (element.renderObject case final RenderParagraph text
                  when text.didExceedMaxLines)
                text.text.toPlainText(),
          ];
      await open(tester, locale);
      await tap(tester, 'mi_fitSignIn');
      expect(find.text(t.xiaomiUserHint), findsOneWidget);
      expect(cut(), isEmpty);
      await tester.enterText(
          find.byKey(const ValueKey('appUserField')), 'me@example.org');
      await tester.enterText(
          find.byKey(const ValueKey('appPasswordField')), 'right');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('appSignInButton')));
      await settle(tester);
      final code = find.byKey(const ValueKey('codeField'));
      expect(tester.widget<TextField>(code).autofillHints,
          [AutofillHints.oneTimeCode]);
      await tester.enterText(code, '111');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('codeConfirm')));
      await settle(tester);
      expect(find.text(t.wrongCode), findsOneWidget);
      expect(cut(), isEmpty);
      await tester.tap(find.text(t.cancel));
      await settle(tester);
    });
  }
}
