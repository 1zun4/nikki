import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/home/settings/facts_page.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  tearDown(() => LocaleSettings.setLocaleSync(AppLocale.en));
  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 9000);
    addTearDown(tester.view.reset);
    addTearDown(rootBundle.clear);
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => FactProvider(),
      child: const MaterialApp(home: FactsPage()),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const ValueKey('factsSearch')), text);
    await tester.pump();
  }

  List<String> facts(WidgetTester tester) => [
        for (final tile in tester.widgetList<FactTile>(find.byType(FactTile)))
          tile.fact.id,
      ];

  testWidgets('lists every fact below its topic', (tester) async {
    await show(tester);

    final provider =
        tester.element(find.byType(FactsPage)).read<FactProvider>();
    final listFinder = find.byType(ListView);
    final list = tester.widget<ListView>(listFinder);
    final delegate = list.childrenDelegate as SliverChildBuilderDelegate;
    final context = tester.element(listFinder);
    final items = [
      for (var i = 0; i < delegate.estimatedChildCount!; i++)
        delegate.builder(context, i)!,
    ];

    await tester.pumpWidget(MaterialApp(
      home:
          Scaffold(body: SingleChildScrollView(child: Column(children: items))),
    ));

    expect(
      facts(tester),
      unorderedEquals([
        for (final topic in provider.topics)
          for (final fact in topic.facts) fact.id,
      ]),
    );
    final expectedTitles = [
      for (final topic in provider.topics) topic.title.en,
    ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    for (var i = 1; i < expectedTitles.length; i++) {
      expect(
        tester.getTopLeft(find.text(expectedTitles[i - 1])).dy,
        lessThan(tester.getTopLeft(find.text(expectedTitles[i])).dy),
      );
    }
  });

  testWidgets('finds facts by words, topic and source', (tester) async {
    await show(tester);

    await search(tester, 'coffee\u00a0IRON');
    expect(facts(tester), ['iron_coffee']);

    await search(tester, 'coffee\tiron');
    expect(facts(tester), ['iron_coffee']);

    await search(tester, 'Eisen');
    expect(facts(tester), contains('iron_coffee'));

    await search(tester, 'μg');
    final greekMu = facts(tester);
    await search(tester, 'µg');
    expect(facts(tester), unorderedEquals(greekMu));
    expect(greekMu, containsAll(['iron_coffee', 'igf1_oral_estrogen']));

    await search(tester, 'tirzepatide');
    expect(
        facts(tester), ['tirzepatide_oral_medicines', 'tirzepatide_half_life']);

    await search(tester, '23427007');
    expect(facts(tester), ['vitamin_d3_fat_peak', 'vitamin_d3_fat_25_oh_d']);

    await search(tester, 'BMI');
    expect(facts(tester),
        containsAll(['bmi_who_classes', 'bmi_body_fat_accuracy']));

    await search(tester, '');
    final list = tester.widget<ListView>(find.byType(ListView));
    final delegate = list.childrenDelegate as SliverChildBuilderDelegate;
    expect(delegate.estimatedChildCount, greaterThan(5));
  });

  testWidgets('finds English terms when the app speaks German', (tester) async {
    LocaleSettings.setLocaleSync(AppLocale.de);
    await show(tester);

    await search(tester, 'blood tests');
    expect(facts(tester),
        containsAll(['biotin_lab_tests', 'biotin_estradiol_testosterone']));

    await search(tester, 'tirzepatide');
    expect(
        facts(tester), ['tirzepatide_oral_medicines', 'tirzepatide_half_life']);
  });

  testWidgets('says when nothing matches', (tester) async {
    await show(tester);

    await search(tester, 'xyz');

    expect(facts(tester), isEmpty);
    expect(find.text(t.factsNoMatch), findsOneWidget);
  });

  testWidgets('does not leave a source open for another fact', (tester) async {
    await show(tester);
    await search(tester, 'coffee');
    await tester.tap(find.text('Study, 34 women with low iron stores'));
    await tester.pump();
    expect(find.textContaining('coffee decreased FIA by 54%'), findsOneWidget);

    await search(tester, 'rolls');

    expect(facts(tester), ['iron_calcium_rolls']);
    expect(find.textContaining('126 human subjects'), findsNothing);
  });
}
