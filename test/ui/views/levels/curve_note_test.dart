import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/levels/curve_note.dart';
import 'package:mona/ui/views/levels/levels_page/levels_page.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_page.dart';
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

  Future<PreferencesService> show(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(412, 915),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(rootBundle.clear);
    SharedPreferences.setMockInitialValues({});
    final preferences = await PreferencesService.init();
    final intakes = GenericRepositoryMock<MedicationIntake>()
      ..insert(anInjection(
          takenDateTime:
              DateTime.now().toUtc().subtract(const Duration(days: 2))));
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => FactProvider()),
        ChangeNotifierProvider(
            create: (_) => MedicationIntakeProvider(repository: intakes)),
        ChangeNotifierProvider(
            create: (_) => BloodTestProvider(
                repository: GenericRepositoryMock<BloodTest>())),
        ChangeNotifierProvider.value(value: preferences),
      ],
      child: MaterialApp(home: Scaffold(body: page)),
    ));
    await tester.pumpAndSettle();
    return preferences;
  }

  testWidgets('the Levels page says that the curve is an estimate',
      (tester) async {
    await show(tester, const LevelsPage());

    expect(find.text(estimate), findsOneWidget);
    expect(uncertainty, findsOneWidget);
    expect(find.text('Community model, estrannaise.js'), findsOneWidget);
    expect(find.text(t.curveCalibration), findsOneWidget);
  });

  testWidgets('tapping the curve note does not open the chart', (tester) async {
    await show(tester, const LevelsPage());

    await tester.tap(find.text(estimate));
    await tester.pumpAndSettle();

    expect(find.byType(ChartPage), findsNothing);

    await tester.tap(find.text(t.estradiolLevelsTitle));
    await tester.pumpAndSettle();

    expect(find.byType(ChartPage), findsOneWidget);
  });

  testWidgets('says when calibration is off', (tester) async {
    final preferences = await show(tester, const LevelsPage());

    await preferences.setCalibrationEnabled(false);
    await tester.pump();

    expect(find.text(t.curveCalibration), findsNothing);
    expect(find.text(t.curveCalibrationOff), findsOneWidget);
  });

  testWidgets('the label on the chart opens the whole note', (tester) async {
    await show(tester, ChartPage());
    expect(find.text(estimate), findsOneWidget);
    expect(uncertainty, findsNothing);

    await tester.tap(find.text(estimate));
    await tester.pumpAndSettle();

    expect(uncertainty, findsOneWidget);
    expect(find.text(t.curveCalibration), findsOneWidget);
  });

  testWidgets('the label takes no height from the chart in landscape',
      (tester) async {
    await show(tester, ChartPage(), size: const Size(640, 360));

    expect(
      find.descendant(
          of: find.byType(AppBar), matching: find.byType(CurveLabel)),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
