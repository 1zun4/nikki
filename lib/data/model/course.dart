import 'package:collection/collection.dart';
import 'package:dart_mappable/dart_mappable.dart';
import 'package:mona/data/model/fact.dart';

part 'course.mapper.dart';

/// @agent claude-opus-5-6
@MappableEnum()
enum CoursePlace {
  mixingCalculator,
  halfLifeCalculator,
  newVial,
  newSchedule,
  doseCalendar,
  sites,
  symptoms,
  newBloodTest,
  units,
  measurements,
  overview,
  facts,
}

/// @agent claude-opus-5-6
@MappableEnum()
enum CourseExample { halfLives, steadyState, units, mixing, drawing }

/// @agent claude-opus-5-6
@MappableClass(generateMethods: GenerateMethods.decode)
class Course with CourseMappable {
  final List<CourseModule> modules;

  Course({required this.modules}) {
    if (modules.isEmpty) throw ArgumentError('the course has no modules');
    final ids = <String>{};
    for (final id in [
      for (final module in modules) module.id,
      for (final lesson in lessons) lesson.id,
    ]) {
      if (!ids.add(id)) throw ArgumentError('"$id" is there twice');
    }
  }

  List<Lesson> get lessons => [
        for (final module in modules) ...module.lessons,
      ];

  Lesson? lessonById(String? id) =>
      lessons.firstWhereOrNull((it) => it.id == id);

  Lesson? after(Lesson lesson) =>
      lessons.skipWhile((it) => it.id != lesson.id).skip(1).firstOrNull;

  Lesson? whereToContinue({required Set<String> done, String? last}) {
    final stopped = lessonById(last);
    final ahead = stopped == null
        ? lessons
        : [
            ...lessons.skipWhile((it) => it != stopped),
            ...lessons.takeWhile((it) => it != stopped),
          ];
    return ahead.firstWhereOrNull((it) => !done.contains(it.id));
  }
}

/// @agent claude-opus-5-6
@MappableClass(generateMethods: GenerateMethods.decode)
class CourseModule with CourseModuleMappable {
  final String id;
  final LocalizedText title;
  final List<Lesson> lessons;

  CourseModule({
    required this.id,
    required this.title,
    required this.lessons,
  }) {
    if (lessons.isEmpty) throw ArgumentError('"$id" has no lessons');
  }
}

/// @agent claude-opus-5-6
@MappableClass(generateMethods: GenerateMethods.decode)
class Lesson with LessonMappable {
  final String id;
  final LocalizedText title;
  final LessonText? text;
  final List<LessonSection> sections;

  Lesson({
    required this.id,
    required this.title,
    this.text,
    required this.sections,
  }) {
    if (id.trim().isEmpty) throw ArgumentError('a lesson has no id');
    if (sections.isEmpty) throw ArgumentError('"$id" is empty');
    final seen = <String>{};
    for (final fact in facts) {
      if (!seen.add(fact)) throw ArgumentError('"$id" has "$fact" twice');
    }
  }

  List<String> get facts => [for (final section in sections) ...section.facts];
}

/// @agent claude-opus-5-6
@MappableClass(generateMethods: GenerateMethods.decode)
class LessonSection with LessonSectionMappable {
  final LocalizedText? question;
  final List<String> facts;
  final CourseExample? example;
  final String? compound;
  final CoursePlace? place;

  LessonSection({
    this.question,
    this.facts = const [],
    this.example,
    this.compound,
    this.place,
  }) {
    if (facts.isEmpty && example == null && compound == null && place == null) {
      throw ArgumentError('"${question?.en}" leads nowhere');
    }
  }
}

/// @agent claude-opus-5-6
@MappableClass(generateMethods: GenerateMethods.decode)
class LessonText with LessonTextMappable {
  final String en;
  final String de;

  LessonText({this.en = '', this.de = ''}) {
    if (en.trim().isEmpty != de.trim().isEmpty) {
      throw ArgumentError('"$en$de" is not translated');
    }
  }

  bool get isEmpty => en.trim().isEmpty;
}
