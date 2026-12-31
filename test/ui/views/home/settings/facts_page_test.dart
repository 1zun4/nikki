import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/helpers/fact_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/home/settings/facts_page.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  tearDown(() => LocaleSettings.setLocaleSync(AppLocale.en));
  Future<void> show(WidgetTester tester) async {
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
    final ordered = matchingFactTopics(provider.topics, '');
    final titles = [for (final topic in ordered) topic.title.localized];
    final list = tester.widget<ListView>(find.byType(ListView));

    expect(list.childrenDelegate.estimatedChildCount, ordered.length);
    expect(
      [
        for (final topic in ordered)
          for (final fact in topic.facts) fact.id,
      ],
      unorderedEquals([
        for (final topic in provider.topics)
          for (final fact in topic.facts) fact.id,
      ]),
    );
    expect(titles.indexOf('Biotin and blood tests'),
        lessThan(titles.indexOf('Vitamin D3')));
    expect(find.text(ordered.first.title.localized), findsOneWidget);
    expect(facts(tester), contains(ordered.first.facts.first.id));
  });

  testWidgets('finds facts by words, topic and source', (tester) async {
    await show(tester);

    final provider =
        tester.element(find.byType(FactsPage)).read<FactProvider>();
    List<String> matchedIds(String query) => [
          for (final topic in matchingFactTopics(provider.topics, query))
            for (final fact in topic.facts) fact.id,
        ];

    await search(tester, 'coffee\u00a0IRON');
    expect(facts(tester), ['iron_coffee']);

    await search(tester, 'coffee\tiron');
    expect(facts(tester), ['iron_coffee']);

    await search(tester, 'Eisen');
    expect(facts(tester), contains('iron_coffee'));

    final greekMu = matchedIds('μg');
    expect(matchedIds('µg'), unorderedEquals(greekMu));
    expect(greekMu, containsAll(['iron_coffee', 'igf1_oral_estrogen']));

    expect(
        matchedIds('tirzepatide'),
        containsAll([
          'tirzepatide_oral_medicines',
          'tirzepatide_contraceptive_pill',
          'tirzepatide_contraception',
          'tirzepatide_half_life',
          'glp_1_pancreas_studies',
        ]));
    expect(matchedIds('pancreas'),
        containsAll(['glp_1_pancreas_warning', 'glp_1_pancreas_studies']));
    expect(
        matchedIds('semaglutide'),
        containsAll([
          'semaglutide_status_diabetes',
          'semaglutide_contraceptive_pill',
          'semaglutide_levothyroxine',
        ]));
    expect(matchedIds('thyroid'),
        containsAll(['glp_1_thyroid_warning', 'glp_1_thyroid_studies']));
    expect(
        matchedIds('liraglutide'),
        containsAll([
          'liraglutide_status_diabetes',
          'liraglutide_contraceptive_pill',
        ]));
    expect(
        matchedIds('dulaglutide'),
        containsAll([
          'dulaglutide_status',
          'dulaglutide_contraceptive_pill',
        ]));
    expect(matchedIds('Wegovy'), contains('semaglutide_dose_wegovy'));
    expect(matchedIds('Trulicity'), contains('dulaglutide_storage'));

    await search(tester, '23427007');
    expect(facts(tester), ['vitamin_d3_fat_peak', 'vitamin_d3_fat_25_oh_d']);

    expect(matchedIds('BMI'),
        containsAll(['bmi_who_classes', 'bmi_body_fat_accuracy']));
    expect(matchedIds('').length, greaterThan(10));
  });

  testWidgets('finds English terms when the app speaks German', (tester) async {
    LocaleSettings.setLocaleSync(AppLocale.de);
    await show(tester);

    await search(tester, 'blood tests');
    expect(facts(tester),
        containsAll(['biotin_lab_tests', 'biotin_estradiol_testosterone']));

    final provider =
        tester.element(find.byType(FactsPage)).read<FactProvider>();
    final tirzepatideIds = [
      for (final topic in matchingFactTopics(provider.topics, 'tirzepatide'))
        for (final fact in topic.facts) fact.id,
    ];
    expect(tirzepatideIds,
        containsAll(['tirzepatide_oral_medicines', 'tirzepatide_half_life']));

    await search(tester, 'ethinyl estradiol');
    expect(facts(tester), contains('dulaglutide_contraceptive_pill'));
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

    await search(tester, '1984334');

    expect(facts(tester), ['iron_calcium_supplement']);
    expect(find.textContaining('61 normal volunteer subjects'), findsNothing);
  });
}
