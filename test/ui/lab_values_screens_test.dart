import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/lab_marker.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/units.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/levels/blood_tests_page/blood_test_page.dart';
import 'package:mona/ui/views/levels/blood_tests_page/edit_blood_test_page.dart';
import 'package:mona/ui/views/levels/blood_tests_page/new_blood_test_page.dart';
import 'package:mona/ui/views/levels/lab_values/lab_chart.dart';
import 'package:mona/ui/views/levels/lab_values/lab_marker_page.dart';
import 'package:mona/ui/views/levels/lab_values/lab_marker_picker_page.dart';
import 'package:mona/ui/views/levels/lab_values/lab_result_page.dart';
import 'package:mona/ui/views/levels/levels_page/levels_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../diary.dart';
import '../fixtures.dart';
import 'legible_texts.dart';

/// @agent claude-opus-5-6
class _ReportPicker extends FileSelectorPlatform {
  final String path;

  _ReportPicker(this.path);

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async =>
      XFile(path);
}

LabResult _result(
  int id,
  String marker,
  String value,
  String unit, {
  LabBound bound = LabBound.exact,
  String? referenceRange,
}) =>
    LabResult(
      id: id,
      marker: marker,
      value: value,
      unit: unit,
      bound: bound,
      referenceRange: referenceRange,
    );

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  final now = DateTime(2026, 12, 12, 12);

  late Database db;
  late PreferencesService preferences;
  late MedicationScheduleProvider schedules;
  late MedicationIntakeProvider intakes;
  late SupplyItemProvider supplies;
  late BloodTestProvider bloodTests;
  late ScheduleStateProvider states;
  late List<FactTopic> topics;

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
    final flutter = Platform.environment['FLUTTER_ROOT'];
    final fonts = '$flutter/bin/cache/artifacts/material_fonts';
    await (FontLoader('Roboto')
          ..addFont(File('$fonts/Roboto-Regular.ttf')
              .readAsBytes()
              .then(ByteData.sublistView)))
        .load();
    topics = [
      for (final name in ['igf1', 'biotin'])
        FactTopicMapper.fromJson(
            File('assets/facts/$name.json').readAsStringSync()),
    ];
  });

  setUp(() async {
    LocaleSettings.setLocaleRawSync('en');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_timezone'),
            (_) async => {'identifier': 'Europe/Paris'});
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
    (
      :schedules,
      :intakes,
      :supplies,
      :bloodTests,
      measurements: _,
      meals: _,
    ) = await db.providers(preferences);
    states = ScheduleStateProvider(db: db);
    await states.fetchStates();
  });

  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  Widget wrap(
    Widget child, {
    double textScale = 1,
    Brightness brightness = Brightness.light,
    Locale locale = const Locale('en'),
  }) =>
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: preferences),
          ChangeNotifierProvider.value(value: schedules),
          ChangeNotifierProvider.value(value: intakes),
          ChangeNotifierProvider.value(value: supplies),
          ChangeNotifierProvider.value(value: bloodTests),
          ChangeNotifierProvider.value(value: states),
          ChangeNotifierProvider(create: (_) => FactProvider(topics: topics)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ThemeData(
            fontFamily: 'Roboto',
            colorScheme: ColorScheme.fromSeed(
                seedColor: Colors.pink, brightness: brightness),
          ),
          builder: (context, inner) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: withMaterialUiTheme(
              scheme: Theme.of(context).colorScheme,
              child: inner!,
            ),
          ),
          home: Scaffold(body: child),
        ),
      );

  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)));
      await tester.idle();
    }
    await tester.pumpAndSettle();
  }

  Future<void> show(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(wrap(const SizedBox()));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => page));
    await flush(tester);
  }

  void sized(WidgetTester tester, [Size size = const Size(412, 3200)]) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Finder key(String name) => find.byKey(ValueKey(name));

  Future<void> tapKey(WidgetTester tester, String name) async {
    await tester.ensureVisible(key(name).last);
    await tester.pumpAndSettle();
    await tester.tap(key(name).last);
    await flush(tester);
  }

  Future<void> type(WidgetTester tester, String name, String text) async {
    await tester.enterText(key(name).last, text);
    await tester.pumpAndSettle();
  }

  Future<void> run(Future<void> Function() body) =>
      withClock(Clock.fixed(now), body);

  Future<void> addTest(
    WidgetTester tester,
    int id,
    DateTime time,
    List<LabResult> results, {
    String? estradiol,
  }) =>
      tester.runAsync(() => bloodTests.add(
            BloodTest(
              id: id,
              dateTime: time.toUtc(),
              timeZone: 'Europe/Paris',
              estradiolLevels: estradiol == null
                  ? null
                  : UnitValue(Decimal.parse(estradiol), EstradiolUnit.pg_mL),
            ),
            labResults: results,
          ));

  Future<void> addMarker(
    WidgetTester tester,
    String marker,
    String value, {
    int bound = 0,
    String? unit,
    String? typedUnit,
    String? referenceRange,
  }) async {
    await tapKey(tester, 'addLabResult');
    if (LabMarker.named(marker) == null) {
      await type(tester, 'labMarkerSearch', marker);
      await tapKey(tester, 'labMarkerByName');
    } else {
      await tapKey(tester, 'labMarker_$marker');
    }
    await type(tester, 'labValue', value);
    for (var i = 0; i < bound; i++) {
      await tapKey(tester, 'labBound');
    }
    if (unit != null) await tapKey(tester, 'labUnit_$unit');
    if (typedUnit != null) await type(tester, 'labUnit', typedUnit);
    if (referenceRange != null) {
      await type(tester, 'labReferenceRange', referenceRange);
    }
    await tapKey(tester, 'saveLabResult');
  }

  LineChartData chartOf(WidgetTester tester, [int index = 0]) => tester
      .widgetList<LineChart>(find.byType(LineChart))
      .elementAt(index)
      .data;

  FlDotPainter dotOf(LineChartBarData bar, [int index = 0]) =>
      bar.dotData.getDotPainter(bar.spots[index], 0, bar, index);

  testWidgets('a test with only other values is saved, changed and shown',
      (tester) async {
    sized(tester);
    await run(() async {
      await show(tester, NewBloodTestPage());
      await addMarker(tester, 'crp', '0,60', bound: 1, referenceRange: '< 5,0');
      await addMarker(tester, 'hba1c', '31', unit: 'mmol/mol');
      await addMarker(tester, 'Anti-TPO', '100', bound: 2, typedUnit: 'IU/ml');
      expect(find.text('Anti-TPO'), findsOneWidget);
      await tester.tap(find.text(t.add));
      await flush(tester);

      final test = bloodTests.bloodTestsSortedDesc.single;
      expect(test.estradiolLevels, isNull);
      expect(test.testosteroneLevels, isNull);
      final results = bloodTests.labResultsOf(test);
      expect([
        for (final it in results) (it.marker, it.bound, it.value, it.unit)
      ], [
        ('crp', LabBound.below, '0.60', 'mg/L'),
        ('hba1c', LabBound.exact, '31', 'mmol/mol'),
        ('Anti-TPO', LabBound.above, '100', 'IU/ml'),
      ]);
      expect(results.first.referenceRange, '< 5,0');

      await show(tester, const LevelsPage());
      expect(find.text(t.empty_levels), findsNothing);
      expect(key('labMarker_crp'), findsOneWidget);
      await tapKey(tester, 'labMarker_crp');
      expect(find.text('<\u00A00.60\u00A0mg/L'), findsOneWidget);
      expect(
          find.textContaining(RegExp(r'this report: < 5,0$')), findsOneWidget);

      await tapKey(tester, 'labEntry_${results.first.id}');
      await tapKey(tester, 'labResult_0');
      expect(find.text('0.60'), findsOneWidget);
      await type(tester, 'labValue', '0.7');
      await tapKey(tester, 'saveLabResult');
      await tapKey(tester, 'labResult_2');
      await tapKey(tester, 'deleteLabResult');
      expect(bloodTests.labResultsOf(test), results);
      await tester.tap(find.text(t.save));
      await flush(tester);

      expect(
        [for (final it in bloodTests.labResultsOf(test)) (it.id, it.value)],
        [(results[0].id, '0.7'), (results[1].id, '31')],
      );
    });
  });

  testWidgets('the add button never covers the last tile', (tester) async {
    sized(tester, const Size(400, 500));
    await run(() async {
      await addTest(tester, 1, DateTime(2026, 11, 28, 8), [
        _result(1, 'prolactin', '12', 'µg/L'),
        _result(2, 'ferritin', '71', 'µg/L'),
        _result(3, 'vitaminB12', '498', 'ng/L'),
        _result(4, 'crp', '1.2', 'mg/L'),
      ]);
      await show(tester, const LevelsPage());
      final scroll = find.byType(SingleChildScrollView).first;
      await tester.drag(scroll, const Offset(0, -3000));
      await flush(tester);
      expect(tester.getBottomLeft(key('labMarker_crp')).dy,
          lessThanOrEqualTo(tester.getBottomLeft(scroll).dy - 88));
    });
  });

  testWidgets('the list of tests shows three values and counts the rest',
      (tester) async {
    sized(tester);
    await run(() async {
      await addTest(tester, 1, now, [
        _result(1, 'crp', '0.60', 'mg/L', bound: LabBound.below),
        _result(2, 'egfr', '90', 'mL/min'),
        _result(3, 'Anti-TPO', '5', ''),
        _result(4, 'zinc', '80', 'µg/dL'),
      ]);
      await show(tester, BloodTestPage());
      expect(
        find.text('CRP : <\u00A00.60\u00A0mg/L\n'
            'eGFR : 90\u00A0mL/min\n'
            'Anti-TPO : 5\n'
            '${t.labMoreValues(count: 1)}'),
        findsOneWidget,
      );
    });
  });

  testWidgets('leaving the page of a value changes nothing', (tester) async {
    sized(tester);
    await run(() async {
      await addTest(tester, 1, now, [_result(1, 'crp', '5', 'mg/L')]);
      final test = bloodTests.bloodTestsSortedDesc.single;
      await show(tester, EditBloodTestPage(bloodtest: test));
      await tapKey(tester, 'labResult_0');
      await type(tester, 'labValue', '9');
      await tester.tap(find.byType(CloseButton).last);
      await flush(tester);
      expect(find.text('5\u00A0mg/L'), findsOneWidget);
      await tapKey(tester, 'addLabResult');
      await tester.tap(find.byType(CloseButton).last);
      await flush(tester);
      expect(key('labResult_1'), findsNothing);
    });
  });

  testWidgets('a value needs a number, a listed marker needs a unit',
      (tester) async {
    sized(tester);
    await run(() async {
      Future<bool> canSave() async {
        final before = find.byType(LabResultPage).evaluate().length;
        await tapKey(tester, 'saveLabResult');
        return find.byType(LabResultPage).evaluate().length < before;
      }

      await show(tester, const LabResultPage(marker: 'crp'));
      expect(await canSave(), isFalse);
      await type(tester, 'labValue', '1.234,5');
      expect(find.text(t.labThousands(separator: '.')), findsOneWidget);
      expect(await canSave(), isFalse);
      await type(tester, 'labValue', '5');
      await type(tester, 'labUnit', ' ');
      expect(find.text(t.requiredField), findsOneWidget);
      expect(await canSave(), isFalse);
      await type(tester, 'labUnit', 'mg/l');
      expect(await canSave(), isTrue);

      await show(tester, const LabResultPage(marker: 'INR'));
      await type(tester, 'labValue', '1,1');
      expect(await canSave(), isTrue);
    });
  });

  testWidgets('a pasted value keeps its sign and is never put together',
      (tester) async {
    sized(tester);
    await run(() async {
      await show(tester, const LabResultPage(marker: 'crp'));
      await type(tester, 'labValue', '< 0.60');
      final field = tester.widget<TextField>(key('labValue')).controller!;
      expect(field.text, '0.60');
      expect(field.selection, const TextSelection.collapsed(offset: 4));

      await show(tester, NewBloodTestPage());
      await addMarker(tester, 'crp', '< 0.60');
      await addMarker(tester, 'psa', '>100');
      expect(find.text('<\u00A00.60\u00A0mg/L'), findsOneWidget);
      expect(find.text('>\u00A0100\u00A0ng/mL'), findsOneWidget);

      await addMarker(tester, 'egfr', '90 mL/min/1.73 m²');
      expect(find.byType(LabResultPage), findsOneWidget);
      expect(find.text(t.labOnlyNumber), findsOneWidget);
      await type(tester, 'labValue', '90');
      await tapKey(tester, 'saveLabResult');
      expect(find.text('90\u00A0mL/min/1.73 m²'), findsOneWidget);
    });
  });

  testWidgets('estradiol and testosterone are read as strictly',
      (tester) async {
    sized(tester);
    await run(() async {
      Finder field(String label) => find.widgetWithText(TextField, label);
      await show(tester, NewBloodTestPage());
      await tester.enterText(field(t.testosteroneLevelLabel), '12-15');
      await tester.pumpAndSettle();
      expect(find.text(t.labOnlyNumber), findsOneWidget);
      await tester.tap(find.text(t.add));
      await flush(tester);
      expect(bloodTests.bloodTestsSortedDesc, isEmpty);

      await tester.enterText(field(t.testosteroneLevelLabel), '');
      await tester.enterText(field(t.estradiolLevelLabel), '< 5');
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.add));
      await flush(tester);
      final low = bloodTests.bloodTestsSortedDesc.single.estradiolLevels!;
      expect((low.value, low.comparison),
          (Decimal.fromInt(5), ValueComparison.below));
    });
  });

  testWidgets('a German level is the same after opening and saving',
      (tester) async {
    sized(tester);
    await run(() async {
      LocaleSettings.setLocaleRawSync('de');
      await addTest(tester, 1, now, const [], estradiol: '1.234');
      await show(tester,
          EditBloodTestPage(bloodtest: bloodTests.bloodTestsSortedDesc.single));
      expect(find.widgetWithText(TextField, '1,234'), findsOneWidget);
      await tester.tap(find.text(t.save));
      await flush(tester);
      expect(bloodTests.bloodTestsSortedDesc.single.estradiolLevels!.value,
          Decimal.parse('1.234'));
    });
  });

  testWidgets('values of any size are drawn', (tester) async {
    sized(tester, const Size(320, 3200));
    await run(() async {
      for (final values in [
        ['9' * 15],
        ['9' * 15, '1'],
        ['0.${'0' * 13}1'],
        ['0'],
      ]) {
        await tester.runAsync(() => db.delete('blood_tests'));
        for (final (index, value) in values.indexed) {
          await addTest(tester, index, DateTime(2026, 6, index + 1, 9),
              [_result(index + 1, 'crp', value, 'mg/L')]);
        }
        await show(tester, const LabMarkerPage('crp'));
        expect(tester.takeException(), isNull);
        final chart = chartOf(tester);
        expect(chart.lineBarsData.single.spots.map((it) => it.y),
            values.map(double.parse));
        for (final spot in chart.lineBarsData.single.spots) {
          expect(spot.y, inInclusiveRange(chart.minY, chart.maxY));
        }
      }
    });
  });

  testWidgets('a test before four stands at its hour', (tester) async {
    sized(tester);
    await run(() async {
      for (final (index, time) in [
        DateTime(2026, 6, 1, 22),
        DateTime(2026, 6, 2, 2),
        DateTime(2026, 6, 2, 9),
      ].indexed) {
        await addTest(tester, index, time,
            [_result(index + 1, 'crp', '${index + 1}', 'mg/L')]);
      }
      await show(tester, const LabMarkerPage('crp'));
      final x = [
        for (final spot in chartOf(tester).lineBarsData.single.spots)
          spot.x * 24,
      ];
      expect(x[1] - x[0], closeTo(4, 1e-6));
      expect(x[2] - x[1], closeTo(7, 1e-6));
      expect(chartOf(tester).maxX * 24, greaterThan(x[2]));
    });
  });

  testWidgets('the list finds names and never makes a second one',
      (tester) async {
    sized(tester, const Size(412, 900));
    await run(() async {
      await addTest(tester, 1, now, [
        _result(1, 'Anti-TPO', '5', 'IU/mL'),
        _result(2, 'zinc', '80', 'µg/L'),
      ]);
      LocaleSettings.setLocaleRawSync('de');
      await show(tester, const LabMarkerPickerPage());
      expect(find.text(t.labInDiary), findsOneWidget);
      await type(tester, 'labMarkerSearch', 'gpt');
      expect(key('labMarker_alt'), findsOneWidget);
      expect(key('labMarkerByName'), findsNothing);
      await type(tester, 'labMarkerSearch', 'Sodium');
      expect(find.text('Natrium'), findsOneWidget);
      await type(tester, 'labMarkerSearch', 'anti-tpo');
      expect(key('labMarker_Anti-TPO'), findsOneWidget);
      expect(key('labMarkerByName'), findsNothing);
      await type(tester, 'labMarkerSearch', 'Östradiol');
      expect(key('labMarkerByName'), findsNothing);
      expect(find.textContaining(t.labOwnField, findRichText: true),
          findsOneWidget);
      await type(tester, 'labMarkerSearch', 'Östr');
      expect(find.textContaining(t.labOwnField, findRichText: true),
          findsOneWidget);
      expect(key('labMarkerByName'), findsOneWidget);
      await type(tester, 'labMarkerSearch', 'INR');
      expect(
          find.textContaining(t.labOwnField, findRichText: true), findsNothing);
      expect(key('labMarkerByName'), findsOneWidget);
    });
  });

  testWidgets('the unit of the last value is offered first', (tester) async {
    sized(tester);
    await run(() async {
      await addTest(tester, 1, now, [
        _result(1, 'zinc', '12', 'µmol/L'),
        _result(2, 'Anti-TPO', '5', 'IU/mL'),
      ]);
      await show(tester, NewBloodTestPage());
      await addMarker(tester, 'zinc', '13');
      await tapKey(tester, 'addLabResult');
      await tapKey(tester, 'labMarker_Anti-TPO');
      await type(tester, 'labValue', '6');
      await tapKey(tester, 'saveLabResult');
      expect(find.text('13\u00A0µmol/L'), findsOneWidget);
      expect(find.text('6\u00A0IU/mL'), findsOneWidget);
    });
  });

  testWidgets('a value below the limit is a triangle that joins no line',
      (tester) async {
    sized(tester);
    await run(() async {
      for (final (day, value, bound) in [
        (1, '6', LabBound.exact),
        (2, '7', LabBound.exact),
        (3, '5', LabBound.below),
        (4, '8', LabBound.exact),
        (5, '100', LabBound.above),
      ]) {
        await addTest(tester, day, DateTime(2026, 6, day, 9),
            [_result(day, 'ferritin', value, 'µg/L', bound: bound)]);
      }
      await show(tester, const LabMarkerPage('ferritin'));

      final bars = chartOf(tester).lineBarsData;
      expect([
        for (final bar in bars)
          for (final it in bar.spots) it.y
      ], [
        6,
        7,
        5,
        8,
        100
      ]);
      expect([for (final bar in bars) bar.spots.length], [2, 1, 1, 1]);
      expect(dotOf(bars[0]), isA<FlDotCirclePainter>());
      expect(dotOf(bars[1]),
          isA<LabBoundPainter>().having((it) => it.bound, '', LabBound.below));
      expect(dotOf(bars[2]), isA<FlDotCirclePainter>());
      expect(dotOf(bars[3]),
          isA<LabBoundPainter>().having((it) => it.bound, '', LabBound.above));
      for (final (legend, text) in [
        ('labLegend_below', t.labBelowLegend),
        ('labLegend_above', t.labAboveLegend),
      ]) {
        expect(find.descendant(of: key(legend), matching: find.text(text)),
            findsOneWidget);
      }
      expect(
        find.bySemanticsLabel(RegExp('Jun 2, 2026: 7\u00A0µg/L\n'
            'Jun 3, 2026: <\u00A05\u00A0µg/L, ${t.labBelow}\n')),
        findsOneWidget,
      );

      final chart = chartOf(tester);
      final touched = chart.lineTouchData.touchTooltipData.getTooltipItems([
        LineBarSpot(bars[1], 1, bars[1].spots.single),
      ]);
      expect(touched.single!.text, 'Jun 3, 2026\n<\u00A05\u00A0µg/L');
    });
  });

  test('a triangle points down for "<" and up for ">"', () {
    void Function(Canvas) drawing(LabBound bound) =>
        (canvas) => LabBoundPainter(bound: bound, color: Colors.teal, size: 12)
            .draw(canvas, FlSpot.zero, const Offset(10, 10));

    expect(
      drawing(LabBound.below),
      paints
        ..path(
          includes: const [Offset(10, 14.5), Offset(6, 5)],
          excludes: const [Offset(6, 14.5)],
        ),
    );
    expect(
      drawing(LabBound.above),
      paints
        ..path(
          includes: const [Offset(10, 5.5), Offset(6, 15)],
          excludes: const [Offset(6, 5.5)],
        ),
    );
  });

  testWidgets('an exact value alone has no legend', (tester) async {
    sized(tester);
    await run(() async {
      await addTest(tester, 1, now, [_result(1, 'crp', '5', 'mg/L')]);
      await show(tester, const LabMarkerPage('crp'));
      expect(chartOf(tester).lineBarsData.single.spots, hasLength(1));
      expect(key('labLegend_below'), findsNothing);
      expect(key('labLegend_above'), findsNothing);
    });
  });

  testWidgets('values in different units are never in one chart',
      (tester) async {
    sized(tester);
    await run(() async {
      await addTest(tester, 1, DateTime(2026, 6, 1, 9), [
        _result(1, 'glucose', '90', 'mg/dL'),
        _result(2, 'glucose', '5.0', 'mmol/L'),
      ]);
      await addTest(tester, 2, DateTime(2026, 7, 1, 9),
          [_result(3, 'glucose', '95', 'mg/dl')]);
      await show(tester, const LabMarkerPage('glucose'));

      expect(
        [
          for (final chart
              in tester.widgetList<LineChart>(find.byType(LineChart)))
            [
              for (final bar in chart.data.lineBarsData)
                for (final spot in bar.spots) spot.y,
            ],
        ],
        [
          [90, 95],
          [5],
        ],
      );
      expect(find.textContaining(t.labUnitsApart, findRichText: true),
          findsOneWidget);

      await show(tester, const LevelsPage());
      final spots = chartOf(tester).lineBarsData.expand((it) => it.spots);
      expect(spots.map((it) => it.y), [90, 95]);
      expect(spots.first.x, lessThan(spots.last.x));
    });
  });

  testWidgets('the report is attached to a new test and goes with it',
      (tester) async {
    sized(tester);
    await run(() async {
      final folder = Directory.systemTemp.createTempSync();
      addTearDown(() => folder.deleteSync(recursive: true));
      final report = File('${folder.path}/report.pdf')
        ..writeAsStringSync('%PDF-1.4 invented');
      FileSelectorPlatform.instance = _ReportPicker(report.path);

      await show(tester, NewBloodTestPage());
      await addMarker(tester, 'crp', '5');
      await tapKey(tester, 'addLabReport');
      expect(find.byType(EditBloodTestPage), findsOneWidget);
      final id = bloodTests.bloodTestsSortedDesc.single.id;
      await tapKey(tester, 'chooseFile');
      final file = supplies.filesOf(FileHolder.bloodTest, id).single;
      expect(find.text('report.pdf'), findsOneWidget);
      expect(supplies.contentOf(file)!.existsSync(), isTrue);

      await tester.tap(find.text(t.delete));
      await tester.pumpAndSettle();
      await tapKey(tester, 'confirmDeleteConfirmButton');
      expect(bloodTests.bloodTestsSortedDesc, isEmpty);
      expect(supplies.contentOf(file)!.existsSync(), isFalse);
    });
  });

  testWidgets('facts on IGF-I stand at a test with IGF-I and estrogen',
      (tester) async {
    sized(tester);
    await run(() async {
      await addTest(tester, 1, now, [_result(1, 'igf1', '100', 'ng/mL')]);
      await addTest(tester, 2, now, [_result(2, 'crp', '5', 'mg/L')]);
      BloodTest test(int id) =>
          bloodTests.bloodTestsSortedDesc.firstWhere((it) => it.id == id);
      final fact = key('collapsibleFact_igf1_trans_women');

      await show(tester, EditBloodTestPage(bloodtest: test(1)));
      expect(fact, findsNothing);
      await tester.runAsync(() => intakes.add(anInjection(
          takenDateTime: now.subtract(const Duration(days: 20)).toUtc())));
      await show(tester, EditBloodTestPage(bloodtest: test(1)));
      expect(fact, findsOneWidget);
      expect(key('collapsibleFact_biotin_lab_tests'), findsNothing);
      await show(tester, EditBloodTestPage(bloodtest: test(2)));
      expect(fact, findsNothing);
    });
  });

  testWidgets('dates below the chart keep apart for every span',
      (tester) async {
    await run(() async {
      LocaleSettings.setLocaleRawSync('de');
      for (final width in [320.0, 360.0, 412.0]) {
        sized(tester, Size(width, 900));
        for (final textScale in [1.0, 1.3, 2.0]) {
          for (final days in [0, 1, 2, 3, 10, 45, 200, 299, 301, 900, 5000]) {
            BloodTest test(int id, DateTime time) => BloodTest(
                id: id, dateTime: time.toUtc(), timeZone: 'Europe/Paris');
            await tester.pumpWidget(wrap(
              SizedBox(
                height: 230,
                child: LabChart(entries: [
                  (
                    test: test(1, now.subtract(Duration(days: days))),
                    result: _result(1, 'platelets', '250000', '/µL')
                  ),
                  (
                    test: test(2, now),
                    result: _result(2, 'platelets', '251000', '/µL')
                  ),
                ]),
              ),
              textScale: textScale,
              locale: const Locale('de'),
            ));
            await tester.pumpAndSettle();
            final reason = '$width $textScale $days';
            expect(tester.takeException(), isNull, reason: reason);
            expectLabelsApart(tester, reason);
            expect(cutTexts(tester), isEmpty, reason: reason);
            final dates = [
              for (final date in find
                  .descendant(
                    of: find.byWidgetPredicate((it) => switch (it.key) {
                          ValueKey(:final String value) =>
                            value.startsWith('labChartDate_'),
                          _ => false,
                        }),
                    matching: find.byType(Text),
                  )
                  .evaluate())
                (date.widget as Text).data,
            ];
            expect(dates.length, greaterThanOrEqualTo(3), reason: reason);
            expect(dates.toSet(), hasLength(dates.length), reason: reason);
            final data = chartOf(tester);
            for (final spot in data.lineBarsData.expand((it) => it.spots)) {
              expect(spot.x, inInclusiveRange(0, data.maxX), reason: reason);
            }
          }
        }
      }
    });
  });

  for (final language in ['en', 'de']) {
    for (final width in [320.0, 412.0]) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets('every page in $language at $width and $textScale',
            (tester) async {
          sized(tester, Size(width, 3200));
          LocaleSettings.setLocaleRawSync(language);
          await run(() async {
            await tester.runAsync(() => intakes.add(anInjection(
                takenDateTime: now.subtract(const Duration(days: 5)).toUtc(),
                ester: Ester.enanthate)));
            await addTest(tester, 1, DateTime(2025, 10, 3, 8), [
              _result(1, 'egfr', '104.5', 'mL/min/1.73 m²',
                  referenceRange: '> 90'),
              _result(2, 'crp', '0.60', 'mg/L',
                  bound: LabBound.below, referenceRange: '< 5.0'),
              _result(3, 'igf1', '118', 'ng/mL', referenceRange: '96 - 228'),
              _result(4, 'alkalinePhosphatase', '61', 'U/L'),
              _result(10, 'alt', '22', 'U/L'),
              _result(11, 'shbg', '61', 'nmol/L'),
              _result(12, 'lh', '0.3', 'IU/L'),
              _result(5, 'transferrinSaturation', '24', '%'),
            ]);
            await addTest(
                tester,
                2,
                DateTime(2026, 11, 28, 8),
                [
                  _result(6, 'egfr', '101', 'mL/min/1.73 m²'),
                  _result(7, 'crp', '1.2', 'mg/L', referenceRange: '< 5.0'),
                  _result(8, 'crp', '0.12', 'mg/dL'),
                  _result(9, 'vitaminB12', '2000', 'pg/mL',
                      bound: LabBound.above),
                ],
                estradiol: '180');
            final first = bloodTests.bloodTestsSortedDesc.last;
            for (final (name, page) in [
              ('levels', const LevelsPage()),
              ('marker', const LabMarkerPage('crp')),
              ('picker', const LabMarkerPickerPage()),
              (
                'value',
                LabResultPage(
                    marker: 'egfr',
                    result: bloodTests.labResultsOf(first).first)
              ),
              ('new', NewBloodTestPage()),
              ('edit', EditBloodTestPage(bloodtest: first)),
              ('tests', BloodTestPage()),
            ]) {
              final screen = GlobalKey();
              await tester.pumpWidget(const SizedBox());
              await tester.pumpWidget(RepaintBoundary(
                key: screen,
                child: wrap(page,
                    textScale: textScale,
                    brightness:
                        width == 320 ? Brightness.dark : Brightness.light,
                    locale: Locale(language)),
              ));
              await flush(tester);
              expect(tester.takeException(), isNull, reason: name);
              if (Platform.environment['PICTURES'] case final folder?) {
                await tester.runAsync(() async {
                  final image = await (screen.currentContext!
                          .findRenderObject()! as RenderRepaintBoundary)
                      .toImage();
                  final png =
                      await image.toByteData(format: ImageByteFormat.png);
                  File('$folder/${name}_${language}_${width.toInt()}_'
                          '${textScale.toInt()}.png')
                      .writeAsBytesSync(png!.buffer.asUint8List());
                });
              }
              expectLabelsApart(tester, name);
              final monasLabels = {
                t.estradiolLevelLabel,
                t.testosteroneLevelLabel,
              };
              expect(brokenWords(tester).difference(monasLabels), isEmpty,
                  reason: name);
              expect(cutTexts(tester).difference(monasLabels), isEmpty,
                  reason: name);
            }
          });
        });
      }
    }
  }
}
