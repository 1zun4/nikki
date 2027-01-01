// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'course.dart';

class CoursePlaceMapper extends EnumMapper<CoursePlace> {
  CoursePlaceMapper._();

  static CoursePlaceMapper? _instance;
  static CoursePlaceMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CoursePlaceMapper._());
    }
    return _instance!;
  }

  static CoursePlace fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  CoursePlace decode(dynamic value) {
    switch (value) {
      case r'mixingCalculator':
        return CoursePlace.mixingCalculator;
      case r'halfLifeCalculator':
        return CoursePlace.halfLifeCalculator;
      case r'newVial':
        return CoursePlace.newVial;
      case r'newSchedule':
        return CoursePlace.newSchedule;
      case r'doseCalendar':
        return CoursePlace.doseCalendar;
      case r'sites':
        return CoursePlace.sites;
      case r'symptoms':
        return CoursePlace.symptoms;
      case r'newBloodTest':
        return CoursePlace.newBloodTest;
      case r'units':
        return CoursePlace.units;
      case r'measurements':
        return CoursePlace.measurements;
      case r'overview':
        return CoursePlace.overview;
      case r'facts':
        return CoursePlace.facts;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(CoursePlace self) {
    switch (self) {
      case CoursePlace.mixingCalculator:
        return r'mixingCalculator';
      case CoursePlace.halfLifeCalculator:
        return r'halfLifeCalculator';
      case CoursePlace.newVial:
        return r'newVial';
      case CoursePlace.newSchedule:
        return r'newSchedule';
      case CoursePlace.doseCalendar:
        return r'doseCalendar';
      case CoursePlace.sites:
        return r'sites';
      case CoursePlace.symptoms:
        return r'symptoms';
      case CoursePlace.newBloodTest:
        return r'newBloodTest';
      case CoursePlace.units:
        return r'units';
      case CoursePlace.measurements:
        return r'measurements';
      case CoursePlace.overview:
        return r'overview';
      case CoursePlace.facts:
        return r'facts';
    }
  }
}

extension CoursePlaceMapperExtension on CoursePlace {
  String toValue() {
    CoursePlaceMapper.ensureInitialized();
    return MapperContainer.globals.toValue<CoursePlace>(this) as String;
  }
}

class CourseExampleMapper extends EnumMapper<CourseExample> {
  CourseExampleMapper._();

  static CourseExampleMapper? _instance;
  static CourseExampleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CourseExampleMapper._());
    }
    return _instance!;
  }

  static CourseExample fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  CourseExample decode(dynamic value) {
    switch (value) {
      case r'halfLives':
        return CourseExample.halfLives;
      case r'steadyState':
        return CourseExample.steadyState;
      case r'units':
        return CourseExample.units;
      case r'mixing':
        return CourseExample.mixing;
      case r'drawing':
        return CourseExample.drawing;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(CourseExample self) {
    switch (self) {
      case CourseExample.halfLives:
        return r'halfLives';
      case CourseExample.steadyState:
        return r'steadyState';
      case CourseExample.units:
        return r'units';
      case CourseExample.mixing:
        return r'mixing';
      case CourseExample.drawing:
        return r'drawing';
    }
  }
}

extension CourseExampleMapperExtension on CourseExample {
  String toValue() {
    CourseExampleMapper.ensureInitialized();
    return MapperContainer.globals.toValue<CourseExample>(this) as String;
  }
}

class CourseMapper extends ClassMapperBase<Course> {
  CourseMapper._();

  static CourseMapper? _instance;
  static CourseMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CourseMapper._());
      CourseModuleMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'Course';

  static List<CourseModule> _$modules(Course v) => v.modules;
  static const Field<Course, List<CourseModule>> _f$modules = Field(
    'modules',
    _$modules,
  );

  @override
  final MappableFields<Course> fields = const {#modules: _f$modules};

  static Course _instantiate(DecodingData data) {
    return Course(modules: data.dec(_f$modules));
  }

  @override
  final Function instantiate = _instantiate;

  static Course fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<Course>(map);
  }

  static Course fromJson(String json) {
    return ensureInitialized().decodeJson<Course>(json);
  }
}

mixin CourseMappable {}

class CourseModuleMapper extends ClassMapperBase<CourseModule> {
  CourseModuleMapper._();

  static CourseModuleMapper? _instance;
  static CourseModuleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CourseModuleMapper._());
      LocalizedTextMapper.ensureInitialized();
      LessonMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CourseModule';

  static String _$id(CourseModule v) => v.id;
  static const Field<CourseModule, String> _f$id = Field('id', _$id);
  static LocalizedText _$title(CourseModule v) => v.title;
  static const Field<CourseModule, LocalizedText> _f$title = Field(
    'title',
    _$title,
  );
  static List<Lesson> _$lessons(CourseModule v) => v.lessons;
  static const Field<CourseModule, List<Lesson>> _f$lessons = Field(
    'lessons',
    _$lessons,
  );

  @override
  final MappableFields<CourseModule> fields = const {
    #id: _f$id,
    #title: _f$title,
    #lessons: _f$lessons,
  };

  static CourseModule _instantiate(DecodingData data) {
    return CourseModule(
      id: data.dec(_f$id),
      title: data.dec(_f$title),
      lessons: data.dec(_f$lessons),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static CourseModule fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<CourseModule>(map);
  }

  static CourseModule fromJson(String json) {
    return ensureInitialized().decodeJson<CourseModule>(json);
  }
}

mixin CourseModuleMappable {}

class LessonMapper extends ClassMapperBase<Lesson> {
  LessonMapper._();

  static LessonMapper? _instance;
  static LessonMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LessonMapper._());
      LocalizedTextMapper.ensureInitialized();
      LessonTextMapper.ensureInitialized();
      LessonSectionMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'Lesson';

  static String _$id(Lesson v) => v.id;
  static const Field<Lesson, String> _f$id = Field('id', _$id);
  static LocalizedText _$title(Lesson v) => v.title;
  static const Field<Lesson, LocalizedText> _f$title = Field('title', _$title);
  static LessonText? _$text(Lesson v) => v.text;
  static const Field<Lesson, LessonText> _f$text = Field(
    'text',
    _$text,
    opt: true,
  );
  static List<LessonSection> _$sections(Lesson v) => v.sections;
  static const Field<Lesson, List<LessonSection>> _f$sections = Field(
    'sections',
    _$sections,
  );

  @override
  final MappableFields<Lesson> fields = const {
    #id: _f$id,
    #title: _f$title,
    #text: _f$text,
    #sections: _f$sections,
  };

  static Lesson _instantiate(DecodingData data) {
    return Lesson(
      id: data.dec(_f$id),
      title: data.dec(_f$title),
      text: data.dec(_f$text),
      sections: data.dec(_f$sections),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static Lesson fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<Lesson>(map);
  }

  static Lesson fromJson(String json) {
    return ensureInitialized().decodeJson<Lesson>(json);
  }
}

mixin LessonMappable {}

class LessonTextMapper extends ClassMapperBase<LessonText> {
  LessonTextMapper._();

  static LessonTextMapper? _instance;
  static LessonTextMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LessonTextMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'LessonText';

  static String _$en(LessonText v) => v.en;
  static const Field<LessonText, String> _f$en = Field(
    'en',
    _$en,
    opt: true,
    def: '',
  );
  static String _$de(LessonText v) => v.de;
  static const Field<LessonText, String> _f$de = Field(
    'de',
    _$de,
    opt: true,
    def: '',
  );

  @override
  final MappableFields<LessonText> fields = const {#en: _f$en, #de: _f$de};

  static LessonText _instantiate(DecodingData data) {
    return LessonText(en: data.dec(_f$en), de: data.dec(_f$de));
  }

  @override
  final Function instantiate = _instantiate;

  static LessonText fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LessonText>(map);
  }

  static LessonText fromJson(String json) {
    return ensureInitialized().decodeJson<LessonText>(json);
  }
}

mixin LessonTextMappable {}

class LessonSectionMapper extends ClassMapperBase<LessonSection> {
  LessonSectionMapper._();

  static LessonSectionMapper? _instance;
  static LessonSectionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LessonSectionMapper._());
      LocalizedTextMapper.ensureInitialized();
      CourseExampleMapper.ensureInitialized();
      CoursePlaceMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LessonSection';

  static LocalizedText? _$question(LessonSection v) => v.question;
  static const Field<LessonSection, LocalizedText> _f$question = Field(
    'question',
    _$question,
    opt: true,
  );
  static List<String> _$facts(LessonSection v) => v.facts;
  static const Field<LessonSection, List<String>> _f$facts = Field(
    'facts',
    _$facts,
    opt: true,
    def: const [],
  );
  static CourseExample? _$example(LessonSection v) => v.example;
  static const Field<LessonSection, CourseExample> _f$example = Field(
    'example',
    _$example,
    opt: true,
  );
  static String? _$compound(LessonSection v) => v.compound;
  static const Field<LessonSection, String> _f$compound = Field(
    'compound',
    _$compound,
    opt: true,
  );
  static CoursePlace? _$place(LessonSection v) => v.place;
  static const Field<LessonSection, CoursePlace> _f$place = Field(
    'place',
    _$place,
    opt: true,
  );

  @override
  final MappableFields<LessonSection> fields = const {
    #question: _f$question,
    #facts: _f$facts,
    #example: _f$example,
    #compound: _f$compound,
    #place: _f$place,
  };

  static LessonSection _instantiate(DecodingData data) {
    return LessonSection(
      question: data.dec(_f$question),
      facts: data.dec(_f$facts),
      example: data.dec(_f$example),
      compound: data.dec(_f$compound),
      place: data.dec(_f$place),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LessonSection fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LessonSection>(map);
  }

  static LessonSection fromJson(String json) {
    return ensureInitialized().decodeJson<LessonSection>(json);
  }
}

mixin LessonSectionMappable {}
