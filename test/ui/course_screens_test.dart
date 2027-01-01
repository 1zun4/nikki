import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/course.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/i18n/helpers/course_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/body/measurements_page.dart';
import 'package:mona/ui/views/course/course_page.dart';
import 'package:mona/ui/views/course/lesson_page.dart';
import 'package:mona/ui/views/home/dose_calendar_page.dart';
import 'package:mona/ui/views/home/settings/application_sites_page.dart';
import 'package:mona/ui/views/home/settings/facts_page.dart';
import 'package:mona/ui/views/home/settings/schedules/new_schedule_main_info_page.dart';
import 'package:mona/ui/views/home/settings/units_page.dart';
import 'package:mona/ui/views/levels/blood_tests_page/new_blood_test_page.dart';
import 'package:mona/ui/views/levels/half_life_calculator_page.dart';
import 'package:mona/ui/views/levels/overview_page/overview_page.dart';
import 'package:mona/ui/views/library/compound_page.dart';
import 'package:mona/ui/views/library/library_page.dart';
import 'package:mona/ui/views/supplies/mixing_calculator_page.dart';
import 'package:mona/ui/views/supplies/new_vial_page.dart';
import 'package:mona/ui/views/symptoms/symptoms_page.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

import '../library.dart';
import 'legible_texts.dart';

final _title = LocalizedText(en: 'Title', de: 'Titel');

/// @agent claude-opus-5-6
void main() {
  late ReadersDiary diary;
  late SymptomProvider symptoms;
  final topics = factTopics();
  final course = nikkisCourse();

  setUpAll(loadFonts);

  setUp(() async {
    LocaleSettings.setLocaleRawSync('en');
    diary = await ReadersDiary.open(topics);
    symptoms = SymptomProvider(db: diary.db);
    await symptoms.fetchSymptoms();
  });

  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  Finder key(String name) => find.byKey(ValueKey(name));

  Future<void> show(WidgetTester tester, Widget page, {Course? course}) async {
    await tester.pumpWidget(diary.wrap(
      page,
      course: course,
      more: [
        ChangeNotifierProvider.value(value: symptoms),
        ChangeNotifierProvider.value(value: diary.measurements),
        ChangeNotifierProvider.value(value: diary.meals),
      ],
    ));
    await tester.settle();
  }

  Future<void> mark(WidgetTester tester, String lesson,
      {bool isDone = true}) async {
    await tester.runAsync(
        () => diary.preferences.setLessonDone(lesson, isDone: isDone));
    await tester.pumpAndSettle();
  }

  Finder inTile(String tile, Finder finder) =>
      find.descendant(of: key(tile), matching: finder);

  testWidgets('the library leads to the course', (tester) async {
    tester.sized();
    await show(tester, const LibraryPage());
    expect(inTile('libraryCourse', find.text(t.courseDescription)),
        findsOneWidget);
    await tester.tapShown(key('libraryCourse'));
    expect(find.byType(CoursePage), findsOneWidget);

    await tester.tapShown(key('lesson_iu'));
    await tester.pageBack();
    await tester.settle();
    await tester.pageBack();
    await tester.settle();
    expect(inTile('libraryCourse', find.text('Continue: What is an IU?')),
        findsOneWidget);
  });

  testWidgets('the course lists every lesson with its number of facts',
      (tester) async {
    tester.sized(const Size(412, 4000));
    await show(tester, const CoursePage());
    for (final module in course.modules) {
      expect(find.text(module.title.en), findsOneWidget);
    }
    for (final lesson in course.lessons) {
      expect(inTile('lesson_${lesson.id}', find.text(lesson.title.en)),
          findsOneWidget);
    }
    expect(inTile('lesson_iu', find.text('4 facts')), findsOneWidget);
  });

  testWidgets('a lesson is done when somebody says so, and can be undone',
      (tester) async {
    tester.sized(const Size(412, 4000));
    await show(tester, const CoursePage());
    await tester.tapShown(key('lesson_iu'));
    expect(diary.preferences.doneLessons, isEmpty);

    await tester.tapShown(key('lessonMarkDone'));
    expect(diary.preferences.doneLessons, {'iu'});
    expect(key('lessonMarkDone'), findsNothing);
    await tester.pageBack();
    await tester.settle();
    expect(inTile('lesson_iu', find.text('4 facts • Done')), findsOneWidget);
    expect(inTile('lesson_iu', find.byIcon(Symbols.check_circle_rounded)),
        findsOneWidget);
    expect(find.byIcon(Symbols.check_circle_rounded), findsOneWidget);

    await tester.tapShown(key('lesson_iu'));
    await tester.tapShown(key('lessonMarkOpen'));
    expect(diary.preferences.doneLessons, isEmpty);
    expect(key('lessonMarkDone'), findsOneWidget);
  });

  testWidgets('it goes on where somebody stopped', (tester) async {
    tester.sized(const Size(412, 4000));
    await show(tester, const CoursePage());
    expect(inTile('courseContinue', find.text(t.courseStart)), findsOneWidget);
    expect(inTile('courseContinue', find.text('What is a peptide?')),
        findsOneWidget);

    await tester.tapShown(key('lesson_storage'));
    await tester.pageBack();
    await tester.settle();
    expect(
        inTile('courseContinue', find.text(t.courseContinue)), findsOneWidget);
    expect(inTile('courseContinue', find.text('Where to keep it?')),
        findsOneWidget);

    await mark(tester, 'storage');
    expect(inTile('courseContinue', find.text('Does a diary help?')),
        findsOneWidget);
    await tester.tapShown(key('courseContinue'));
    expect(
        tester.widget<LessonPage>(find.byType(LessonPage)).lesson.id, 'diary');
  });

  testWidgets('nothing is left to continue when all is done', (tester) async {
    tester.sized(const Size(412, 4000));
    for (final lesson in course.lessons) {
      await mark(tester, lesson.id);
    }
    await show(tester, const CoursePage());
    expect(key('courseContinue'), findsNothing);
    expect(key('lesson_iu'), findsOneWidget);
  });

  testWidgets('the next lesson takes the place of this one', (tester) async {
    tester.sized(const Size(412, 6000));
    await show(tester, const CoursePage());
    await tester.tapShown(key('lesson_half_life'));
    await tester.tapShown(key('lessonNext'));
    expect(tester.widget<LessonPage>(find.byType(LessonPage)).lesson.id,
        'steady_state');
    expect(diary.preferences.lastLesson, 'steady_state');
    expect(diary.preferences.doneLessons, isEmpty);
    await tester.pageBack();
    await tester.settle();
    expect(find.byType(CoursePage), findsOneWidget);
  });

  testWidgets('the last lesson has no next one', (tester) async {
    tester.sized(const Size(412, 6000));
    await show(tester, LessonPage(course.lessons.last));
    expect(key('lessonNext'), findsNothing);
  });

  testWidgets('progress belongs to the person', (tester) async {
    tester.sized(const Size(412, 4000));
    await mark(tester, 'iu');
    await tester.pumpWidget(diary.wrap(
      const CoursePage(),
      preferences: diary.preferences.of(7),
    ));
    await tester.settle();
    expect(inTile('lesson_iu', find.text('4 facts')), findsOneWidget);
    expect(inTile('courseContinue', find.text(t.courseStart)), findsOneWidget);

    await show(tester, const CoursePage());
    expect(inTile('lesson_iu', find.text('4 facts • Done')), findsOneWidget);
  });

  testWidgets('a lesson shows its facts in order, each with its source',
      (tester) async {
    tester.sized(const Size(412, 9000));
    for (final lesson in course.lessons) {
      await tester.pumpWidget(const SizedBox());
      await show(tester, LessonPage(lesson));
      expect([
        for (final tile in tester.widgetList<FactTile>(find.byType(FactTile)))
          tile.fact.id,
      ], lesson.facts);
      for (final section in lesson.sections) {
        expect(find.text(section.question!.en), findsOneWidget);
      }
    }
  });

  testWidgets('an example says that it is one', (tester) async {
    tester.sized(const Size(412, 4000));
    await show(tester, LessonPage(course.lessonById('drawing')!));
    final example = find.ancestor(
        of: find.text('Example with made-up numbers'),
        matching: find.byType(TitledCard));
    expect(example, findsOneWidget);
    for (final (:label, :value) in CourseExample.drawing.localizedValues) {
      expect(find.descendant(of: example, matching: find.text(label)),
          findsOneWidget);
      expect(find.descendant(of: example, matching: find.text(value)),
          findsOneWidget);
    }
  });

  testWidgets('a lesson leads to a compound', (tester) async {
    tester.sized(const Size(412, 4000));
    await show(tester, LessonPage(course.lessonById('hormones')!));
    await tester.tapShown(find.text('About Semaglutide'));
    expect(
        tester
            .widget<CompoundPage>(find.byType(CompoundPage))
            .molecule
            .normalizedName,
        'semaglutide');
  });

  final places = [
    (
      CoursePlace.mixingCalculator,
      'Try the mixing calculator',
      MixingCalculatorPage
    ),
    (
      CoursePlace.halfLifeCalculator,
      'Try the half-life calculator',
      HalfLifeCalculatorPage
    ),
    (CoursePlace.newVial, 'Enter a vial', NewVialPage),
    (CoursePlace.newSchedule, 'Create a schedule', NewScheduleMainInfoPage),
    (CoursePlace.doseCalendar, 'Open the dose calendar', DoseCalendarPage),
    (CoursePlace.sites, 'Manage your application sites', ApplicationSitesPage),
    (CoursePlace.symptoms, 'Write down symptoms', SymptomsPage),
    (CoursePlace.newBloodTest, 'Enter a blood test', NewBloodTestPage),
    (CoursePlace.units, 'Choose your units', UnitsPage),
    (CoursePlace.measurements, 'Open your measurements', MeasurementsPage),
    (CoursePlace.overview, 'See everything on one chart', OverviewPage),
    (CoursePlace.facts, 'Search all facts', FactsPage),
  ];

  test('every place is known', () {
    expect([for (final (place, _, _) in places) place], CoursePlace.values);
  });

  for (final (place, title, page) in places) {
    testWidgets('${place.name} opens', (tester) async {
      tester.sized(const Size(412, 4000));
      final lesson = course.lessons.firstWhere(
          (it) => it.sections.any((section) => section.place == place));
      await show(tester, LessonPage(lesson));
      expect(find.text(title), findsOneWidget);
      await tester.tapShown(key('place_${place.name}'));
      expect(tester.takeException(), isNull);
      expect(find.byType(page), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }

  group('the text of a lesson', () {
    Lesson lesson(LessonText? text) => Lesson(
          id: 'a',
          title: _title,
          text: text,
          sections: [
            LessonSection(facts: const ['u100_units']),
          ],
        );

    testWidgets('is not shown as long as it is empty', (tester) async {
      for (final text in [null, LessonText()]) {
        await show(tester, LessonPage(lesson(text)));
        expect(key('lessonText'), findsNothing);
        expect(find.byType(FactTile), findsOneWidget);
      }
    });

    testWidgets('stands above the facts', (tester) async {
      await show(
          tester, LessonPage(lesson(LessonText(en: 'Hello', de: 'Hallo'))));
      expect(tester.getBottomLeft(find.text('Hello')).dy,
          lessThan(tester.getTopLeft(find.byType(FactTile)).dy));
    });

    for (final (language, text) in [
      ('en', 'One.\n\nTwo.'),
      ('de', 'Eins.\n\nZwei.'),
    ]) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets('is whole in $language at $textScale', (tester) async {
          tester.sized(const Size(320, 3000));
          LocaleSettings.setLocaleRawSync(language);
          final filled = lesson(LessonText(
            en: 'One.\n\nTwo.',
            de: 'Eins.\n\nZwei.',
          ));
          await tester.pumpWidget(diary.wrap(
            LessonPage(filled),
            textScale: textScale,
            locale: Locale(language),
          ));
          await tester.pumpAndSettle();
          expect(inTile('lessonText', find.text(text)), findsOneWidget);
          expect(cutTexts(tester), isEmpty);
        });
      }
    }
  });

  for (final language in ['en', 'de']) {
    for (final size in const [
      Size(320, 9000),
      Size(412, 9000),
      Size(800, 360),
    ]) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets(
            'every lesson in $language at ${size.width.toInt()} and $textScale',
            (tester) async {
          tester.sized(size);
          LocaleSettings.setLocaleRawSync(language);
          await mark(tester, 'peptides');
          await tester
              .runAsync(() => diary.preferences.setLastLesson('half_life'));
          for (final (name, page) in [
            ('course', const CoursePage()),
            for (final lesson in course.lessons)
              ('lesson_${lesson.id}', LessonPage(lesson)),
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
            await tester.pumpAndSettle();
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
