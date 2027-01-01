import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/levels/curve_note.dart';
import 'package:mona/ui/views/levels/levels_page/levels_page.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_page.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/providers/generic_repository_mock.dart';
import '../../../fixtures.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  const estimate = 'Estimate. Model by WHSAH, injection values made for Mona';
  final uncertainty =
      find.textContaining('all current models tend to underestimate');
  final values = find.textContaining('values for injections are not');

  Future<PreferencesService> show(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(412, 915),
    bool pushed = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(rootBundle.clear);
    SharedPreferences.setMockInitialValues({});
    final preferences = (await tester.runAsync(PreferencesService.init))!;
    final intakes = GenericRepositoryMock<MedicationIntake>()
      ..insert(anInjection(
          takenDateTime:
              DateTime.now().toUtc().subtract(const Duration(days: 2))));
    final supplies = (await tester.runAsync(() async {
      final provider =
          SupplyItemProvider(repository: GenericRepositoryMock<SupplyItem>());
      while (provider.isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      return provider;
    }))!;
    final bloodTests = (await tester.runAsync(() async {
      final provider =
          BloodTestProvider(repository: GenericRepositoryMock<BloodTest>());
      while (provider.isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      return provider;
    }))!;
    final home = pushed
        ? Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => page)),
              child: const Text('Open'),
            ),
          )
        : Scaffold(body: page);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => FactProvider()),
        ChangeNotifierProvider(
            create: (_) => MedicationIntakeProvider(repository: intakes)),
        ChangeNotifierProvider.value(value: bloodTests),
        ChangeNotifierProvider(
            create: (_) => MedicationScheduleProvider(
                preferences: preferences,
                repository: GenericRepositoryMock<MedicationSchedule>())),
        ChangeNotifierProvider.value(value: supplies),
        ChangeNotifierProvider.value(value: preferences),
      ],
      child: MaterialApp(home: home),
    ));
    await tester.pumpAndSettle();
    if (pushed) {
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }
    return preferences;
  }

  testWidgets('the Levels page shows the one-line label and opens both facts',
      (tester) async {
    await show(tester, const LevelsPage());

    expect(find.text(estimate), findsOneWidget);
    expect(uncertainty, findsNothing);
    expect(values, findsNothing);

    await tester.tap(find.text(estimate));
    await tester.pumpAndSettle();

    expect(find.byType(ChartPage), findsNothing);
    expect(find.byType(FactTile), findsNWidgets(2));
    expect(uncertainty, findsOneWidget);
    expect(values, findsOneWidget);
    expect(find.text('Community model, estrannaise.js'), findsOneWidget);
    expect(find.text('Community model, WHSAH (Mona)'), findsOneWidget);
    expect(find.text(t.curveCalibration), findsOneWidget);
  });

  testWidgets('tapping the graph opens the chart', (tester) async {
    await show(tester, const LevelsPage());

    await tester.tap(find.text(t.estradiolLevelsTitle));
    await tester.pumpAndSettle();

    expect(find.byType(ChartPage), findsOneWidget);
  });

  testWidgets('says when calibration is off', (tester) async {
    final preferences = await show(tester, const LevelsPage());

    await tester.runAsync(() => preferences.setCalibrationEnabled(false));
    await tester.tap(find.text(estimate));
    await tester.pumpAndSettle();

    expect(find.text(t.curveCalibration), findsNothing);
    expect(find.text(t.curveCalibrationOff), findsOneWidget);
  });

  testWidgets('the label on the chart opens the whole note', (tester) async {
    await show(tester, ChartPage());
    expect(find.text(estimate), findsOneWidget);
    expect(uncertainty, findsNothing);

    await tester.tap(find.text(estimate));
    await tester.pumpAndSettle();

    expect(find.byType(FactTile), findsNWidgets(2));
    expect(uncertainty, findsOneWidget);
    expect(values, findsOneWidget);
    expect(find.text(t.curveCalibration), findsOneWidget);
  });

  testWidgets('landscape uses an info icon and leaves the back button clear',
      (tester) async {
    await show(tester, ChartPage(), size: const Size(640, 360), pushed: true);

    final info = find.descendant(
        of: find.byType(AppBar), matching: find.byIcon(Symbols.info_rounded));
    expect(info, findsOneWidget);
    expect(find.byTooltip(estimate), findsOneWidget);

    await tester.tap(info);
    await tester.pumpAndSettle();
    expect(find.byType(FactTile), findsNWidgets(2));

    Navigator.of(tester.element(find.byType(CurveNote))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.byType(ChartPage), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
