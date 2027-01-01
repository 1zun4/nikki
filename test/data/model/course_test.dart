import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/course.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/i18n/helpers/course_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

import '../../library.dart';

const _title = {'en': 'Title', 'de': 'Titel'};
const _facts = {
  'facts': ['one'],
};

Map<String, dynamic> _lesson(
  String id, {
  List<Map<String, dynamic>> sections = const [_facts],
  Map<String, dynamic>? text,
}) =>
    {
      'id': id,
      'title': _title,
      if (text != null) 'text': text,
      'sections': sections,
    };

Course _course(List<List<Map<String, dynamic>>> modules) =>
    CourseMapper.fromMap({
      'modules': [
        for (final (index, lessons) in modules.indexed)
          {'id': 'module $index', 'title': _title, 'lessons': lessons},
      ],
    });

/// @agent claude-opus-5-6
void main() {
  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  group('the course of Nikki', () {
    final course = nikkisCourse();
    final facts = {
      for (final topic in factTopics())
        for (final fact in topic.facts) fact.id: fact,
    };

    test('shows only facts that exist, none twice in a lesson', () {
      for (final lesson in course.lessons) {
        expect(facts.keys, containsAll(lesson.facts), reason: lesson.id);
        expect(lesson.facts.toSet(), hasLength(lesson.facts.length),
            reason: lesson.id);
      }
    });

    test('has a fact in every lesson', () {
      for (final lesson in course.lessons) {
        expect(lesson.facts, isNotEmpty, reason: lesson.id);
      }
    });

    test('leads only to compounds of the catalogue', () {
      final compounds = [
        for (final lesson in course.lessons)
          for (final section in lesson.sections)
            if (section.compound case final compound?) compound,
      ];
      expect(compounds, isNotEmpty);
      for (final compound in compounds) {
        expect(CompoundCatalogue.byName(compound)?.key, compound);
      }
    });

    test('uses every place and every example', () {
      final sections = [
        for (final lesson in course.lessons) ...lesson.sections,
      ];
      expect({for (final it in sections) it.place}..remove(null),
          CoursePlace.values.toSet());
      expect({for (final it in sections) it.example}..remove(null),
          CourseExample.values.toSet());
    });

    test('asks questions and says nothing itself', () {
      for (final lesson in course.lessons) {
        expect(lesson.title.en, endsWith('?'), reason: lesson.id);
        expect(lesson.title.de, endsWith('?'), reason: lesson.id);
        for (final section in lesson.sections) {
          expect(section.question?.en, endsWith('?'), reason: lesson.id);
          expect(section.question?.de, endsWith('?'), reason: lesson.id);
        }
      }
    });

    test('has the subjects in this order', () {
      expect([for (final module in course.modules) module.id],
          ['substances', 'words', 'studies', 'labels', 'handling', 'records']);
    });

    test('shows who was studied, who paid and studies that disagree', () {
      Iterable<Fact> of(String lesson) =>
          course.lessonById(lesson)!.facts.map((id) => facts[id]!);
      expect(of('disagreement'),
          everyElement((Fact it) => it.disagreeing.isNotEmpty));
      expect(
        of('money').map((it) => it.text.en),
        everyElement(matches(RegExp('paid|funded|supported|own shares'))),
      );
      expect(of('storage').map((it) => it.aspect).toSet(),
          {FactAspect.storage, FactAspect.taking});
    });
  });

  group('a course', () {
    final course = _course([
      [_lesson('a'), _lesson('b')],
      [_lesson('c')],
    ]);
    String? next(Set<String> done, [String? last]) =>
        course.whereToContinue(done: done, last: last)?.id;

    test('begins with the first lesson that is not done', () {
      expect(next({}), 'a');
      expect(next({'a'}), 'b');
      expect(next({'a', 'b'}), 'c');
    });

    test('goes on where somebody stopped', () {
      expect(next({}, 'b'), 'b');
      expect(next({'b'}, 'b'), 'c');
      expect(next({'c'}, 'c'), 'a');
      expect(next({'b', 'c'}, 'b'), 'a');
    });

    test('has nothing left when everything is done', () {
      expect(next({'a', 'b', 'c'}, 'b'), isNull);
    });

    test('begins anew when the last lesson is gone', () {
      expect(next({'a', 'gone'}, 'gone'), 'b');
    });

    test('goes from one lesson to the next, across modules', () {
      expect(course.after(course.lessonById('a')!)?.id, 'b');
      expect(course.after(course.lessonById('b')!)?.id, 'c');
      expect(course.after(course.lessonById('c')!), isNull);
    });
  });

  group('refused is', () {
    Matcher refused(String reason) =>
        throwsA(predicate((error) => '$error'.contains(reason)));

    test('a fact that stands twice in a lesson', () {
      expect(
        () => _course([
          [
            _lesson('a', sections: [_facts, _facts])
          ]
        ]),
        refused('"a" has "one" twice'),
      );
    });

    test('a lesson that is there twice', () {
      expect(
        () => _course([
          [_lesson('a')],
          [_lesson('a')],
        ]),
        refused('"a" is there twice'),
      );
    });

    test('an empty lesson, section, module or course', () {
      expect(
          () => _course([
                [_lesson('a', sections: [])]
              ]),
          refused('"a" is empty'));
      expect(
          () => _course([
                [
                  _lesson('a', sections: [
                    {'question': _title}
                  ])
                ]
              ]),
          refused('leads nowhere'));
      expect(() => _course([[]]), refused('has no lessons'));
      expect(() => _course([]), refused('has no modules'));
    });

    test('a place that Nikki does not have', () {
      expect(
          () => _course([
                [
                  _lesson('a', sections: [
                    {'place': 'nowhere'}
                  ])
                ]
              ]),
          refused('nowhere'));
    });

    test('a text in one language only', () {
      expect(
          () => _course([
                [
                  _lesson('a', text: {'en': 'Hello', 'de': ''})
                ]
              ]),
          refused('is not translated'));
    });
  });

  group('an example', () {
    List<String> values(CourseExample example) => [
          for (final (label: _, :value) in example.localizedValues)
            value.replaceAll('\u00A0', ' ').replaceAll('\u2060', ''),
        ];

    test('halves with every half-life', () {
      expect(values(CourseExample.halfLives), ['50%', '25%', '12.5%']);
    });

    test('levels off when doses repeat', () {
      expect(values(CourseExample.steadyState),
          ['24 hours', '24 hours', '5 days', '2 × one dose', '1 × one dose']);
    });

    test('converts IU and mg', () {
      expect(values(CourseExample.units), ['2.5 µg', '1500 µg']);
      expect(CourseExample.units.localizedValues.first.label,
          '100\u00A0IU of vitamin D');
    });

    test('gives the strength of a mixed powder', () {
      expect(values(CourseExample.mixing), ['10 mg', '2 mL', '5 mg/mL']);
    });

    test('draws twice as much from twice the liquid', () {
      final [_, _, one, two] = values(CourseExample.drawing);
      expect(one, allOf(contains('10 units'), contains('0.1 mL')));
      expect(two, allOf(contains('20 units'), contains('0.2 mL')));
    });

    test('speaks German', () {
      LocaleSettings.setLocaleRawSync('de');
      expect(values(CourseExample.units).first, '2,5 µg');
    });
  });

  test('a text appears in the language of the app', () {
    final text = LessonText(en: 'Hello', de: 'Hallo');
    expect(text.localized, 'Hello');
    LocaleSettings.setLocaleRawSync('de');
    expect(text.localized, 'Hallo');
    expect(text.isEmpty, isFalse);
    expect(LessonText().isEmpty, isTrue);
  });
}
