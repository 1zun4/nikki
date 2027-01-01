import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/home/settings/facts_page.dart';
import 'package:mona/ui/views/home/settings/schedules/schedule_page.dart';
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/views/levels/compound_curve_page/compound_curve_page.dart';
import 'package:mona/ui/views/levels/curve_note.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_page.dart';
import 'package:mona/ui/views/library/compound_group_page.dart';
import 'package:mona/ui/views/library/compound_page.dart';
import 'package:mona/ui/views/library/compound_tile.dart';
import 'package:mona/ui/views/library/library_page.dart';
import 'package:mona/ui/views/supplies/edit_item_page.dart';
import 'package:mona/ui/widgets/about_compound_tile.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/schedule_facts_card.dart';

import '../library.dart';
import 'legible_texts.dart';

const _semaglutide = Molecule(name: 'Semaglutide', massUnit: 'mg');
const _cagriSema = Molecule(name: 'CagriSema', massUnit: 'mg');
const _adipotide = Molecule(name: 'Adipotide', massUnit: 'mg');
const _moonDust = Molecule(name: 'Moon dust', massUnit: 'mg');

Molecule _known(String key) => CompoundCatalogue.byName(key)!.toMolecule();

/// @agent claude-opus-5-6
void main() {
  late ReadersDiary diary;
  final topics = factTopics();

  setUpAll(loadFonts);

  setUp(() async {
    LocaleSettings.setLocaleRawSync('en');
    diary = await ReadersDiary.open(topics);
  });

  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  Finder key(String name) => find.byKey(ValueKey(name));

  Future<void> show(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(diary.wrap(page));
    await tester.settle();
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(key('librarySearch'), text);
    await tester.pumpAndSettle();
  }

  List<String> compounds(WidgetTester tester) => [
        for (final tile
            in tester.widgetList<CompoundTile>(find.byType(CompoundTile)))
          tile.compound.key,
      ];

  List<String> facts(WidgetTester tester) => [
        for (final tile in tester.widgetList<FactTile>(find.byType(FactTile)))
          tile.fact.id,
      ];

  double top(WidgetTester tester, Finder finder) =>
      tester.getTopLeft(finder.first).dy;

  group('library', () {
    testWidgets('starts with what is taken or in the cupboard', (tester) async {
      tester.sized();
      await tester.runAsync(() async {
        await diary.schedule(1, _semaglutide);
        await diary.supply(2, _adipotide);
        await diary.supply(3, _semaglutide);
        await diary.preferences.saveCompound(Compound(name: 'Moon dust'));
        await diary.preferences.saveCompound(Compound(name: 'Star dust'));
        await diary.supply(4, _moonDust);
      });
      await show(tester, const LibraryPage());

      expect(compounds(tester),
          ['semaglutide', 'adipotide', 'moon dust', 'star dust']);
      expect(top(tester, find.text('In your diary')),
          lessThan(top(tester, find.text('Semaglutide'))));
      expect(top(tester, find.text('Own compounds')),
          lessThan(top(tester, find.text('Star dust'))));
      expect(top(tester, find.text('Own compounds')),
          greaterThan(top(tester, find.text('Moon dust'))));
      expect(top(tester, find.text('By topic')),
          greaterThan(top(tester, find.text('Star dust'))));
    });

    testWidgets('leaves out a schedule that ended and a box that is empty',
        (tester) async {
      tester.sized();
      await tester.runAsync(() async {
        await diary.schedule(1, _semaglutide);
        await diary.states.setState(ScheduleState(
            scheduleId: 1,
            endDate: Date.today().subtract(const Duration(days: 9))));
        await diary.supply(2, _adipotide);
        final box = diary.supplies.getItemById(2)! as MedicationSupplyItem;
        await diary.supplies.updateItem(box.copyWith(usedDose: box.totalDose));
      });
      await show(tester, const LibraryPage());
      expect(compounds(tester), isEmpty);
    });

    testWidgets('shows no empty sections', (tester) async {
      tester.sized();
      await show(tester, const LibraryPage());
      expect(find.text('In your diary'), findsNothing);
      expect(find.text('Own compounds'), findsNothing);
      expect(find.text('By topic'), findsOneWidget);
    });

    testWidgets('finds by synonym, own compounds apart', (tester) async {
      tester.sized();
      await tester.runAsync(() =>
          diary.preferences.saveCompound(Compound(name: 'Ozempic leftovers')));
      await show(tester, const LibraryPage());
      await search(tester, 'ozempic');

      expect(compounds(tester), ['semaglutide', 'ozempic leftovers']);
      expect(top(tester, find.text('Own compounds')),
          greaterThan(top(tester, find.text('Semaglutide'))));
      expect(find.text('By topic'), findsNothing);

      await tester.tapShown(find.byTooltip('Clear'));
      expect(find.text('By topic'), findsOneWidget);
    });

    testWidgets('puts names that start with it first', (tester) async {
      tester.sized();
      await show(tester, const LibraryPage());
      await search(tester, 'vitamin k');
      expect(compounds(tester).take(2), ['vitamin k1', 'vitamin k2']);
      await search(tester, 'testosterone');
      expect(compounds(tester), ['testosterone', 'dihydrotestosterone']);
    });

    testWidgets('searches the facts when no name matches', (tester) async {
      tester.sized();
      await show(tester, const LibraryPage());
      await search(tester, 'coffee');
      expect(compounds(tester), isEmpty);
      expect(find.text('No compound with this name'), findsOneWidget);

      await tester.tapShown(key('librarySearchFacts'));
      expect(find.byType(FactsPage), findsOneWidget);
      expect(facts(tester), ['iron_coffee']);
    });

    testWidgets('a topic lists its compounds and leads to a page',
        (tester) async {
      tester.sized();
      await show(tester, const LibraryPage());
      await tester.tapShown(find.text('Brain and sleep'));
      expect(find.byType(CompoundGroupPage), findsOneWidget);
      expect(compounds(tester),
          CompoundCatalogue.groups[CompoundGroup.brainAndSleep]);

      await tester.tapShown(find.text('Semax'));
      expect(find.byType(CompoundPage), findsOneWidget);
      expect(facts(tester), isNotEmpty);
    });

    testWidgets('says in the list who has facts', (tester) async {
      tester.sized(const Size(412, 4000));
      await show(tester, const LibraryPage());
      await search(tester, 'adipotide');
      expect(find.textContaining('No facts in Nikki'), findsOneWidget);
      await search(tester, 'klow');
      expect(find.textContaining('facts on its parts'), findsOneWidget);
      await search(tester, 'snap-8');
      expect(find.textContaining('1 fact'), findsOneWidget);
    });
  });

  group('compound', () {
    testWidgets('has one card per aspect, in order, with every source',
        (tester) async {
      tester.sized(const Size(412, 30000));
      await show(tester, const CompoundPage(molecule: _semaglutide));

      final titles = [
        'Approval and authorities',
        'What it is',
        'Studied in people',
        'Dose in the label or a study',
        'How to take it',
        'Half-life',
        'Side effects',
        'Warnings',
        'Storage',
      ];
      final tops = [for (final it in titles) top(tester, find.text(it))];
      expect(tops, [...tops]..sort());
      expect(find.text('Units'), findsNothing);
      expect(find.textContaining('Ozempic, Wegovy'), findsWidgets);
      for (final tile
          in tester.widgetList<FactTile>(find.byType(FactTile)).take(5)) {
        expect(tile.fact.sources, isNotEmpty);
      }

      for (final more in ['studied', 'dose']) {
        await tester.tapShown(key('more_$more'));
      }
      expect(
        facts(tester),
        unorderedEquals([
          for (final fact in diary.facts.factsNaming('semaglutide')) fact.id,
        ]),
      );
    });

    testWidgets('shows all warnings at once, one tap from the top',
        (tester) async {
      tester.sized(const Size(412, 800));
      await show(tester, const CompoundPage(molecule: _semaglutide));
      final warnings = [
        for (final fact in diary.facts.factsNaming('semaglutide'))
          if (fact.aspect == FactAspect.warnings) fact.id,
      ];
      expect(key('more_warnings'), findsNothing);
      expect(facts(tester), containsAll(warnings));
      expect(find.text('${warnings.length} warnings').hitTestable(),
          findsOneWidget);
      expect(find.text('Warnings').hitTestable(), findsNothing);

      await tester.tap(key('jumpToWarnings'));
      await tester.pumpAndSettle();
      expect(find.text('Warnings').hitTestable(), findsOneWidget);
    });

    testWidgets('shows at once what has to be known for taking it',
        (tester) async {
      tester.sized(const Size(412, 30000));
      await show(tester, CompoundPage(molecule: _known('tirzepatide')));
      expect(
        facts(tester),
        containsAll(['tirzepatide_contraception', 'glp_1_never_share_pen']),
      );
      expect(key('more_taking'), findsNothing);
    });

    testWidgets('says which facts are about several compounds', (tester) async {
      tester.sized(const Size(412, 30000));
      await show(tester, const CompoundPage(molecule: _semaglutide));
      expect(
        find.text('About several: Semaglutide, Tirzepatide, Liraglutide '
            'and Dulaglutide'),
        findsOneWidget,
      );
      expect(find.textContaining('On a part of it'), findsNothing);
    });

    testWidgets('a combination shows the facts of its parts as that',
        (tester) async {
      tester.sized(const Size(412, 30000));
      await show(tester, CompoundPage(molecule: _known('klow')));
      expect(
          find.text('Nikki has no facts on KLOW as a combination. '
              'Below are the facts on its parts.'),
          findsOneWidget);
      expect(find.text('On a part of it: BPC-157'), findsWidgets);
      expect(facts(tester), isNotEmpty);

      await show(tester, const CompoundPage(molecule: _cagriSema));
      expect(key('noFacts'), findsNothing);
      expect(find.textContaining('On a part of it: Semaglutide'), findsWidgets);
    });

    testWidgets('a blend of your own shows the facts of its parts',
        (tester) async {
      tester.sized(const Size(412, 30000));
      await tester.runAsync(() => diary.supplies.changeVials((store) async {
            await store.saveVial(Vial(
              id: 6,
              stage: VialStage.powder,
              molecule: _moonDust,
              administrationRoute: AdministrationRoute.injection,
              amount: Decimal.ten,
              parts: [
                CompoundPart(compound: 'BPC-157', amount: Decimal.fromInt(5)),
                CompoundPart(compound: 'Adipotide', amount: Decimal.fromInt(5)),
              ],
            ));
            return null;
          }));
      await show(tester, const CompoundPage(molecule: _moonDust));
      expect(find.text('On a part of it: BPC-157'), findsWidgets);
      expect(
          find.text('Nikki has no facts on Moon dust as a combination. '
              'Below are the facts on its parts.'),
          findsOneWidget);
      await show(tester, const LibraryPage());
      expect(find.textContaining('facts on its parts'), findsWidgets);

      await show(
        tester,
        const CompoundPage(
            molecule: Molecule(name: 'BPC-157/Semaglutide', massUnit: 'mg')),
      );
      expect(find.text('On a part of it: BPC-157'), findsWidgets);
      expect(find.textContaining('On a part of it: Semaglutide'), findsWidgets);
    });

    testWidgets('a tablet shows the facts on its ingredients', (tester) async {
      tester.sized(const Size(412, 30000));
      final tablet = Compound(name: 'My tablet', rawUnit: 'pieces', parts: [
        CompoundPart(compound: 'iron', amount: Decimal.fromInt(14)),
        CompoundPart(compound: 'zinc', amount: Decimal.fromInt(10)),
      ]);
      await tester.runAsync(() => diary.preferences.saveCompound(tablet));
      await show(tester, CompoundPage(molecule: tablet.toMolecule()));
      expect(find.text('14 mg Iron, 10 mg Zinc'), findsOneWidget);
      expect(find.textContaining('On a part of it: Iron'), findsWidgets);
      expect(find.textContaining('On a part of it: Zinc'), findsWidgets);
    });

    testWidgets('without facts it says that Nikki has none', (tester) async {
      tester.sized();
      for (final (molecule, name) in [
        (_adipotide, 'Adipotide'),
        (_moonDust, 'Moon dust'),
      ]) {
        await show(tester, CompoundPage(molecule: molecule));
        expect(find.text('Nikki has no facts on $name.'), findsOneWidget);
        expect(find.byType(FactTile), findsNothing);
        expect(key('jumpToWarnings'), findsNothing);
      }
    });

    testWidgets('leaves out a box that is empty', (tester) async {
      tester.sized(const Size(412, 4000));
      await tester.runAsync(() async {
        await diary.supply(2, _adipotide);
        await diary.supply(3, _adipotide);
        final box = diary.supplies.getItemById(2)! as MedicationSupplyItem;
        await diary.supplies.updateItem(box.copyWith(usedDose: box.totalDose));
      });
      await show(tester, const CompoundPage(molecule: _adipotide));
      expect(key('librarySupply_2'), findsNothing);
      expect(key('librarySupply_3'), findsOneWidget);
    });

    testWidgets('leads to the schedule, the supply and the curve',
        (tester) async {
      tester.sized(const Size(412, 4000));
      await tester.runAsync(() async {
        await diary.schedule(1, _semaglutide);
        await diary.schedule(2, _adipotide);
        await diary.supply(3, _semaglutide);
        await diary.intake(4, _semaglutide);
      });
      for (final (tile, page) in [
        ('librarySchedule_1', SchedulePage),
        ('librarySupply_3', EditItemPage),
        ('libraryCurve', CompoundCurvePage),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await show(tester, const CompoundPage(molecule: _semaglutide));
        expect(key('librarySchedule_2'), findsNothing);
        await tester.tapShown(key(tile));
        expect(find.byType(page), findsOneWidget, reason: tile);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('a part is found in the diary through its combination',
        (tester) async {
      tester.sized(const Size(412, 4000));
      await tester.runAsync(() => diary.schedule(1, _cagriSema));
      await show(tester, const CompoundPage(molecule: _semaglutide));
      expect(key('librarySchedule_1'), findsOneWidget);
    });

    testWidgets('a part is found in a blend, by its typed parts',
        (tester) async {
      tester.sized(const Size(412, 4000));
      await tester.runAsync(() => diary.supplies.changeVials((store) async {
            await store.saveVial(Vial(
              id: 5,
              stage: VialStage.powder,
              molecule: _moonDust,
              administrationRoute: AdministrationRoute.injection,
              amount: Decimal.ten,
              parts: [
                CompoundPart(compound: 'Adipotide', amount: Decimal.ten),
              ],
            ));
            return null;
          }));
      await show(tester, const CompoundPage(molecule: _adipotide));
      expect(key('librarySupply_5'), findsOneWidget);
      await show(tester, const CompoundPage(molecule: _semaglutide));
      expect(key('librarySupply_5'), findsNothing);
    });

    testWidgets('a curve stands only at its own compound', (tester) async {
      tester.sized(const Size(412, 4000));
      await tester.runAsync(() async {
        await diary.intake(1, _semaglutide);
        await diary.intake(2, KnownMolecules.estradiol, ester: Ester.enanthate);
      });
      await show(tester, const CompoundPage(molecule: _semaglutide));
      expect(key('libraryCurve'), findsOneWidget);
      await show(tester, const CompoundPage(molecule: _adipotide));
      expect(key('libraryCurve'), findsNothing);
    });

    testWidgets('estradiol leads to its own chart', (tester) async {
      tester.sized(const Size(412, 4000));
      await show(
          tester, const CompoundPage(molecule: KnownMolecules.estradiol));
      expect(key('libraryCurve'), findsNothing);

      await tester.runAsync(() =>
          diary.intake(1, KnownMolecules.estradiol, ester: Ester.enanthate));
      await tester.settle();
      await tester.tapShown(key('libraryCurve'));
      expect(find.byType(ChartPage), findsOneWidget);
    });

    testWidgets('a diary without it has no section for it', (tester) async {
      tester.sized(const Size(412, 4000));
      await tester.runAsync(() => diary.schedule(1, _adipotide));
      await show(tester, const CompoundPage(molecule: _semaglutide));
      expect(find.text('In your diary'), findsNothing);
    });
  });

  group('the way to the compound', () {
    Future<void> follow(WidgetTester tester, Widget page, Molecule to) async {
      await tester.pumpWidget(const SizedBox());
      await show(tester, page);
      await tester.tapShown(find.byType(AboutCompoundTile));
      expect(
          tester.widget<CompoundPage>(find.byType(CompoundPage)).molecule, to);
      expect(tester.takeException(), isNull);
    }

    testWidgets('from a schedule, a dose, a supply and the curves',
        (tester) async {
      tester.sized(const Size(412, 6000));
      await tester.runAsync(() async {
        await diary.schedule(1, _semaglutide);
        await diary.supply(3, _semaglutide);
        await diary.intake(4, _semaglutide);
      });
      final schedule = diary.schedules.schedules.single;
      await follow(tester, const SchedulePage(scheduleId: 1), _semaglutide);
      await follow(tester, TakeMedicationPage(schedule), _semaglutide);
      await follow(
          tester, EditIntakePage(diary.intakes.intakes.single), _semaglutide);
      await follow(
          tester,
          EditItemPage(
              item: diary.supplies.getItemById(3)! as MedicationSupplyItem),
          _semaglutide);
      await follow(
          tester,
          CompoundCurvePage(curveKey: (
            compound: 'semaglutide',
            unit: 'mg',
            route: schedule.administrationRoute,
            injectionType: null,
            ester: null,
          )),
          _semaglutide);
      await follow(
          tester,
          const Scaffold(body: SingleChildScrollView(child: CurveNote())),
          KnownMolecules.estradiol);
    });

    testWidgets('all facts at a schedule are its page', (tester) async {
      tester.sized(const Size(412, 4000));
      await tester.runAsync(() => diary.schedule(1, _semaglutide));
      await show(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: ScheduleFactsCard(
              molecule: _semaglutide,
              route: diary.schedules.schedules.single.administrationRoute,
              excludeScheduleId: 1,
            ),
          ),
        ),
      );
      await tester.tapShown(find.text('All facts on Semaglutide'));
      expect(find.byType(CompoundPage), findsOneWidget);
    });
  });

  group('going in circles', () {
    int openPages(WidgetTester tester) =>
        tester.widgetList(find.byType(Scaffold, skipOffstage: false)).length;

    testWidgets('opens no page twice', (tester) async {
      tester.sized(const Size(412, 6000));
      await tester.runAsync(() async {
        await diary.schedule(1, _semaglutide);
        await diary.supply(3, _semaglutide);
      });
      await show(tester, const LibraryPage());
      await tester.tapShown(key('compound_semaglutide'));
      for (var round = 0; round < 3; round++) {
        await tester.tapShown(key('librarySchedule_1'));
        expect(find.byType(SchedulePage), findsOneWidget);
        await tester.tapShown(find.byType(AboutCompoundTile));
        expect(find.byType(CompoundPage), findsOneWidget);
        await tester.tapShown(key('librarySupply_3'));
        expect(find.byType(EditItemPage), findsOneWidget);
        await tester.tapShown(find.byType(AboutCompoundTile));
        expect(find.byType(CompoundPage), findsOneWidget);
        expect(openPages(tester), lessThanOrEqualTo(4));
      }
    });

    testWidgets('keeps what was typed in a form', (tester) async {
      tester.sized(const Size(412, 6000));
      await tester.runAsync(() => diary.supply(3, _semaglutide));
      await show(tester, const LibraryPage());
      await tester.tapShown(key('compound_semaglutide'));
      await tester.tapShown(key('librarySupply_3'));
      await tester.enterText(
          find.byWidgetPredicate(
              (it) => it is EditableText && it.controller.text == 'Box 3'),
          'New name');
      await tester.tapShown(find.byType(AboutCompoundTile));
      await tester.tapShown(key('librarySupply_3'));
      expect(find.text('New name'), findsOneWidget);
    });
  });

  testWidgets('the longest page is built quickly', (tester) async {
    tester.sized(const Size(360, 640));
    await show(tester, const SizedBox());
    final watch = Stopwatch()..start();
    await tester
        .pumpWidget(diary.wrap(const CompoundPage(molecule: _semaglutide)));
    final built = watch.elapsedMilliseconds;
    await tester.pumpWidget(const SizedBox());
    await show(tester, const LibraryPage());
    watch.reset();
    for (final text in ['s', 'se', 'sem', 'sema']) {
      await tester.enterText(key('librarySearch'), text);
      await tester.pump();
    }
    final searched = watch.elapsedMilliseconds;
    debugPrint('page $built ms, four searches $searched ms');
    expect(built, lessThan(2000));
    expect(searched, lessThan(2000));
  });

  for (final language in ['en', 'de']) {
    for (final size in const [
      Size(320, 9000),
      Size(412, 9000),
      Size(800, 360),
    ]) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets(
            'every page in $language at ${size.width.toInt()} and $textScale',
            (tester) async {
          tester.sized(size);
          LocaleSettings.setLocaleRawSync(language);
          await tester.runAsync(() async {
            await diary.schedule(1, _semaglutide);
            await diary.supply(3, _semaglutide);
            await diary.intake(4, _semaglutide);
            await diary.preferences.saveCompound(Compound(name: 'Moon dust'));
          });
          for (final (name, page) in [
            ('library', const LibraryPage()),
            (
              'topic',
              const CompoundGroupPage(
                  group: CompoundGroup.tissueAndImmuneSystem)
            ),
            ('semaglutide', const CompoundPage(molecule: _semaglutide)),
            ('cagrisema', const CompoundPage(molecule: _cagriSema)),
            ('klow', CompoundPage(molecule: _known('klow'))),
            ('adipotide', const CompoundPage(molecule: _adipotide)),
          ]) {
            final screen = GlobalKey();
            await tester.pumpWidget(const SizedBox());
            await tester.pumpWidget(RepaintBoundary(
              key: screen,
              child: diary.wrap(page,
                  textScale: textScale,
                  locale: Locale(language),
                  brightness:
                      size.width == 320 ? Brightness.dark : Brightness.light),
            ));
            await tester.settle();
            expect(tester.takeException(), isNull, reason: name);
            await tester.takePicture(screen,
                '${name}_${language}_${size.width.toInt()}_${textScale.toInt()}');
            expect(cutTexts(tester), isEmpty, reason: name);
            expect(brokenWords(tester).where((it) => it.length < 13), isEmpty,
                reason: name);
          }
        });
      }
    }
  }
}
