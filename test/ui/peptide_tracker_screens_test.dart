import 'dart:convert';
import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/peptide_tracker.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/settings/data/import_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../services/import/peptide_tracker_exports.dart';

/// @agent claude-opus-5-6
Map<String, Object?> _export({String notes = 'a bit sore'}) => anExport(
      account: {
        'measurement_system': 'Metric',
        'calendar_week_starts_on': 'Monday',
      },
      plans: [
        aPlan(notes: 'evenings', color: 'plaid'),
        aPlan(compound: 'Semaglutide', person: 'Kim', dosing: [
          aDosing(weekdays: ['Sunday'], amount: '0.5'),
        ]),
      ],
      changes: [
        aChange(
            to: 'Paused',
            reason: 'Travel',
            changed: 'Feb 2, 2026 8:00 AM GMT+1'),
        aChange(
            from: 'Paused', to: 'Active', changed: 'Feb 9, 2026 8:00 AM GMT+1'),
      ],
      planned: [
        aPlannedDose('Jan 5, 2026 9:00 PM GMT+1'),
        aPlannedDose('Jan 7, 2026 9:00 PM GMT+1',
            status: 'Skipped', reason: 'Forgot'),
        aPlannedDose('Jan 9, 2026 9:00 PM GMT+1'),
      ],
      doses: [
        aLoggedDose('Jan 5, 2026 9:10 PM GMT+1', notes: notes),
        aLoggedDose('Jan 9, 2026 9:05 PM GMT+1', site: 'Right Abdomen'),
        aLoggedDose('Jan 11, 2026 10:00 AM GMT+1',
            compound: 'Semaglutide',
            person: 'Kim',
            amount: '0.5',
            drawn: '0.2'),
      ],
      inventory: [
        aStoredVial(label: 'Blue cap', left: '1.5'),
        aStoredVial(label: 'Red cap', left: '1.8'),
        aStoredVial(
            compound: 'Semaglutide', person: 'Kim', left: '1.9', notes: 'n'),
        aPowder(brand: 'Nordlab'),
      ],
      liquids: [aLiquid(opened: 'Jan 4, 2026')],
      batches: [aStoredBatch()],
      sites: [aSite('Left Thigh'), aSite('Right Abdomen')],
      limits: [
        aLimit('Vials', '25', '%'),
        aLimit('Boxes', '2', 'boxes'),
        aLimit('Bags', '2', 'bags')
      ],
      checks: [
        aCheck(answered: 'Jan 12, 2026 9:00 AM GMT+1', answer: 'Felt fine'),
        aCheck(from: 'Jan 12, 2026', to: 'Jan 18, 2026'),
      ],
      more: {
        'profile_answers': {
          'responses': {'goal': 'sleep', 'experience_level': 'new'},
        },
      },
    );

/// @agent claude-opus-5-6
Future<String> _vialQuestion() async {
  final incoming =
      await const PeptideTracker().read(asExport(_export()), dayStart: 240);
  return incoming!.questions.last.id;
}

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  late Database db;
  late PreferencesService preferences;
  late ({
    MedicationScheduleProvider schedules,
    MedicationIntakeProvider intakes,
    SupplyItemProvider supplies,
    BloodTestProvider bloodTests,
    MeasurementProvider measurements,
    MealProvider meals,
  }) providers;

  setUpAll(() async {
    await initializeDateFormatting();
    final fonts = {
      'Roboto': [
        for (final weight in ['Regular', 'Medium', 'Bold'])
          '${Platform.environment['FLUTTER_ROOT']}'
              '/bin/cache/artifacts/material_fonts/Roboto-$weight.ttf',
      ],
    };
    for (final MapEntry(:key, :value) in fonts.entries) {
      final loader = FontLoader(key);
      for (final path in value) {
        loader.addFont(File(path).readAsBytes().then(ByteData.sublistView));
      }
      await loader.load();
    }
    if (!Platform.environment.containsKey('PICTURES')) return;
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json'))
            as List<Object?>;
    for (final family in manifest.cast<Map<String, Object?>>()) {
      final loader = FontLoader('${family['family']}');
      for (final font in family['fonts'] as List) {
        loader.addFont(rootBundle.load('${(font as Map)['asset']}'));
      }
      await loader.load();
    }
  });

  setUp(() async {
    LocaleSettings.setLocaleRawSync('en');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_timezone'),
            (_) async => {'identifier': 'Europe/Paris'});
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
    providers = await db.providers(preferences);
  });

  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  Future<void> waitFor(WidgetTester tester, bool Function() isDone) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 2000 && !isDone(); i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(isDone(), isTrue);
    await tester.pumpAndSettle();
  }

  Future<void> settle(WidgetTester tester) => waitFor(
      tester, () => find.byType(CircularProgressIndicator).evaluate().isEmpty);

  Future<void> answer(WidgetTester tester, String id, String label) async {
    await tester.tap(find.byKey(ValueKey('importQuestion_$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(label).last);
    await tester.pumpAndSettle();
    await waitFor(
      tester,
      () => find
          .descendant(
            of: find.byKey(ValueKey('importQuestion_$id')),
            matching: find.textContaining(label),
          )
          .evaluate()
          .isNotEmpty,
    );
  }

  Future<GlobalKey> open(
    WidgetTester tester,
    Uint8List file, {
    Size size = const Size(412, 4000),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    PreferencesService? as,
  }) async {
    final picture = GlobalKey();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(RepaintBoundary(
      key: picture,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: as ?? preferences),
          ChangeNotifierProvider.value(value: providers.schedules),
          ChangeNotifierProvider.value(value: providers.intakes),
          ChangeNotifierProvider.value(value: providers.supplies),
          ChangeNotifierProvider.value(value: providers.bloodTests),
          ChangeNotifierProvider.value(value: providers.measurements),
          ChangeNotifierProvider.value(value: providers.meals),
        ],
        child: MaterialApp(
          locale: LocaleSettings.currentLocale.flutterLocale,
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          debugShowCheckedModeBanner: false,
          theme:
              ThemeData(brightness: brightness, colorSchemeSeed: Colors.pink),
          builder: (context, inner) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: withMaterialUiTheme(
              scheme: Theme.of(context).colorScheme,
              child: inner!,
            ),
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => ImportPage(file))),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await settle(tester);
    return picture;
  }

  Future<void> import(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('importConfirm')));
    await waitFor(tester, () => find.byType(ImportPage).evaluate().isEmpty);
  }

  testWidgets('shows what the file holds, and what it cannot use',
      (tester) async {
    await open(tester, asExport(_export()));

    expect(find.text('Peptide Tracker'), findsOneWidget);
    expect(find.text('Saved on Mar 1, 2026'), findsOneWidget);
    expect(find.text('Who is Kim?'), findsOneWidget);
    expect(find.textContaining('2 doses, Jan 5, 2026 – Jan 9, 2026'),
        findsOneWidget);
    expect(find.text('1 of 2 can be imported'), findsOneWidget);
    expect(find.text(t.importUnknown), findsOneWidget);
    expect(find.textContaining('kind of supply: Nikki has no place'),
        findsOneWidget);
    expect(find.textContaining('notes: '), findsNothing);
    final minor = find.byKey(const ValueKey('importMinorParts'));
    for (final name in ['color', 'Answers about you: goal, experience']) {
      expect(find.descendant(of: minor, matching: find.textContaining(name)),
          findsOneWidget);
    }
    expect(find.textContaining('evenings'), findsNothing);
    expect(await tester.runAsync(db.intakes), isEmpty);
    expect(await tester.runAsync(() => db.query('nikki_people')), hasLength(1));
  });

  testWidgets('asks again with each answer and keeps the answers',
      (tester) async {
    await open(tester, asExport(_export()));
    await answer(tester, 'person/kim', 'Leave out');
    await answer(tester, await _vialQuestion(), 'Blue cap, mixed on');
    await import(tester);

    expect(find.byType(ImportPage), findsNothing);
    final doses = (await tester.runAsync(db.intakes))!;
    expect(doses, hasLength(2));
    final supplies = (await tester.runAsync(db.supplies))!;
    expect({
      for (final it in doses.values) supplies[it.medicationSupplyItemId]?.name,
    }, {
      'Blue cap'
    });

    await tester.tap(find.text('open'));
    await settle(tester);
    expect(find.text(t.importNothingNew), findsOneWidget);
    expect(find.textContaining('Leave out'), findsOneWidget);
    expect(find.textContaining('Blue cap, mixed on'), findsOneWidget);
  });

  testWidgets('offers a changed dose in words', (tester) async {
    await open(tester, asExport(_export()));
    await import(tester);
    await open(tester, asExport(_export(notes: 'fine')));

    expect(find.text(t.importChanged), findsOneWidget);
    expect(find.textContaining('Notes: a bit sore → fine'), findsOneWidget);
    await tester.tap(find.textContaining('Notes: a bit sore → fine'));
    await tester.pumpAndSettle();
    await import(tester);
    final notes = [
      for (final it in (await tester.runAsync(db.intakes))!.values) it.notes,
    ];
    expect(notes, contains('fine'));
    expect(notes, isNot(contains('a bit sore')));
  });

  testWidgets('a height without a unit is asked about, yours stays',
      (tester) async {
    await tester.runAsync(() => preferences.setGoalWeightKg(70));
    final file = asExport(anExport(
      account: {'height': '70', 'goal_weight': '64.5 kg'},
    ));
    await open(tester, file);
    expect(find.text('Height in the file: 70. Which unit?'), findsOneWidget);
    expect(find.textContaining('70.0 kg → 64.5 kg'), findsOneWidget);
    await answer(tester, 'unit/height', '70 in');
    await import(tester);
    expect(preferences.heightCm, closeTo(177.8, 0.001));
    expect(preferences.goalWeightKg, 70);
  });

  testWidgets('height and goal of an export are only yours', (tester) async {
    final file = asExport(anExport(
      account: {'height': '178 cm', 'goal_weight': '64.5 kg'},
    ));
    final theirs = (await tester.runAsync(() async {
      await db.insert('nikki_people', {'id': 7, 'name': 'Alex'});
      return preferences.of(7);
    }))!;
    await open(tester, file, as: theirs);
    expect(find.text('Height'), findsNothing);
    expect(find.text(t.importHeightOnlyYours), findsOneWidget);
  });

  testWidgets('going back writes nothing', (tester) async {
    final before = await tester.runAsync(db.dump);
    await open(tester, asExport(_export()));
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(await tester.runAsync(db.dump), before);
  });

  testWidgets('a file without a time zone says what to do', (tester) async {
    await open(tester, asExport(anExport(timezone: 'Nowhere')));
    expect(find.textContaining('Set your time zone in Peptide Tracker'),
        findsOneWidget);
    expect(find.byKey(const ValueKey('importConfirm')), findsNothing);
  });

  testWidgets('can be used with a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, asExport(_export()));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    expect(find.bySemanticsLabel(RegExp(r'^Logged doses\n3$')), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Who is Kim?')),
      isSemantics(hasTapAction: true),
    );
    semantics.dispose();
  });

  for (final width in [320.0, 412.0]) {
    for (final textScale in [1.0, 2.0]) {
      for (final language in ['en', 'de']) {
        for (final brightness in Brightness.values) {
          testWidgets(
              'fits $width dp, text $textScale, $language, ${brightness.name}',
              (tester) async {
            LocaleSettings.setLocaleRawSync(language);
            final file = asExport(_export());

            Future<void> check(GlobalKey picture, String name) async {
              if (Platform.environment['PICTURES'] case final folder?) {
                await tester.runAsync(() async {
                  final image = await (picture.currentContext!
                          .findRenderObject()! as RenderRepaintBoundary)
                      .toImage(pixelRatio: 2);
                  final png =
                      await image.toByteData(format: ImageByteFormat.png);
                  File('$folder/${name}_${language}_${width.toInt()}_'
                          '${textScale.toInt()}_${brightness.name}.png')
                      .writeAsBytesSync(png!.buffer.asUint8List());
                });
              }
              expect(tester.takeException(), isNull, reason: name);
              for (final text
                  in tester.allRenderObjects.whereType<RenderParagraph>()) {
                final plain = text.text.toPlainText();
                if (plain == t.importFromApp) continue;
                expect(text.didExceedMaxLines, isFalse, reason: plain);
                for (final word in RegExp(r'[^\s-]+').allMatches(plain)) {
                  expect(
                    text
                        .getBoxesForSelection(TextSelection(
                          baseOffset: word.start,
                          extentOffset: word.end,
                        ))
                        .map((box) => box.top.round())
                        .toSet(),
                    hasLength(lessThan(2)),
                    reason: '$name: ${word[0]}',
                  );
                }
              }
            }

            var picture = await open(tester, file,
                size: Size(width, textScale == 1 ? 3000 : 6500),
                textScale: textScale,
                brightness: brightness);
            await check(picture, 'preview');
            await tester
                .tap(find.byKey(const ValueKey('importQuestion_person/kim')));
            await tester.pumpAndSettle();
            await check(picture, 'question');
            picture = await open(tester, file,
                size: Size(width, 640),
                textScale: textScale,
                brightness: brightness);
            await check(picture, 'top');
          });
        }
      }
    }
  }
}
