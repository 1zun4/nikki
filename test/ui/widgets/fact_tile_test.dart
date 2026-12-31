import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/fact_tile.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  FactSource study(int people, String pmid) => FactSource(
        kind: SourceKind.study,
        who: LocalizedText(en: '$people adults', de: '$people Erwachsene'),
        pmid: pmid,
        quote: 'Quote of $pmid',
        checkedBy: QuoteCheck.pubMed,
        checkedOn: DateTime(2026, 12, 31),
      );

  final agreed = Fact(
    id: 'agreed',
    text: LocalizedText(en: 'Fat helped.', de: 'Fett half.'),
    sources: [study(50, '25441954')],
  );
  final disputed = Fact(
    id: 'disputed',
    text: agreed.text,
    sources: agreed.sources,
    disagreeing: [
      Statement(
        text: LocalizedText(en: 'Fat did not help.', de: 'Fett half nicht.'),
        sources: [study(62, '23427007')],
      ),
    ],
  );

  Future<void> show(WidgetTester tester, Fact fact) => tester.pumpWidget(
        MaterialApp(home: Scaffold(body: FactTile(fact))),
      );

  Iterable<SemanticsNode> semanticsOf(WidgetTester tester) =>
      tester.semantics.simulatedAccessibilityTraversal();

  tearDown(() => LocaleSettings.setLocaleSync(AppLocale.en));

  testWidgets('shows the statement, the kind of source and the people',
      (tester) async {
    await show(tester, agreed);

    expect(find.text('Fat helped.'), findsOneWidget);
    expect(find.text('Study, 50 adults'), findsOneWidget);
    expect(find.text(t.factsOtherStudies), findsNothing);
  });

  testWidgets('shows what disagrees with its own source', (tester) async {
    await show(tester, disputed);

    expect(find.text(t.factsOtherStudies), findsOneWidget);
    expect(find.text('Fat did not help.'), findsOneWidget);
    expect(find.text('Study, 62 adults'), findsOneWidget);
  });

  testWidgets('opens the page of the source with one tap', (tester) async {
    final opened = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        opened.add((call.arguments as Map)['url']);
        return true;
      },
    );
    await show(tester, disputed);

    await tester.tap(find.byIcon(Symbols.open_in_new_rounded).last);

    expect(opened, ['https://pubmed.ncbi.nlm.nih.gov/23427007/']);
  });

  testWidgets('unfolds the quote and how it was checked', (tester) async {
    await show(tester, disputed);
    expect(find.textContaining('Quote of'), findsNothing);

    await tester.tap(find.text('Study, 50 adults'));
    await tester.pump();

    expect(find.text('“Quote of 25441954”'), findsOneWidget);
    expect(find.textContaining('Quote of 23427007'), findsNothing);
    expect(
      find.text('PubMed 25441954\nQuote compared with PubMed, Dec 31, 2026'),
      findsOneWidget,
    );
  });

  testWidgets('reads every statement out with its own source', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, disputed);

    expect(
      [
        for (final node in semanticsOf(tester))
          if (node.label.isNotEmpty) node.label,
      ],
      [
        'Fat helped.',
        'Study, 50 adults',
        t.factsOtherStudies,
        'Fat did not help.',
        'Study, 62 adults',
      ],
    );

    await tester.tap(find.text('Study, 50 adults'));
    await tester.pump();

    final openedLabels = [
      for (final node in semanticsOf(tester))
        if (node.label.isNotEmpty) node.label,
    ];
    expect(
      openedLabels.indexOf('Study, 50 adults'),
      lessThan(openedLabels.indexWhere((l) => l.contains('Quote of 25441954'))),
    );
    expect(openedLabels.first, 'Fat helped.');
    semantics.dispose();
  });

  testWidgets('keeps the right inset on the disagreeing heading',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await show(tester, disputed);

    expect(
      tester.getTopRight(find.text(t.factsOtherStudies)).dx,
      lessThanOrEqualTo(tester.getTopRight(find.text('Fat helped.')).dx),
    );
  });

  testWidgets('speaks German', (tester) async {
    LocaleSettings.setLocaleSync(AppLocale.de);

    await show(tester, disputed);

    expect(find.text('Fett half.'), findsOneWidget);
    expect(find.text('Studie, 50 Erwachsene'), findsOneWidget);
    expect(find.text('Andere Studien fanden etwas anderes'), findsOneWidget);
  });
}
