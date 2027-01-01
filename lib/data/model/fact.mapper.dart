// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'fact.dart';

class FactAspectMapper extends EnumMapper<FactAspect> {
  FactAspectMapper._();

  static FactAspectMapper? _instance;
  static FactAspectMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = FactAspectMapper._());
    }
    return _instance!;
  }

  static FactAspect fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  FactAspect decode(dynamic value) {
    switch (value) {
      case r'status':
        return FactAspect.status;
      case r'mechanism':
        return FactAspect.mechanism;
      case r'studied':
        return FactAspect.studied;
      case r'halfLife':
        return FactAspect.halfLife;
      case r'dose':
        return FactAspect.dose;
      case r'taking':
        return FactAspect.taking;
      case r'storage':
        return FactAspect.storage;
      case r'sideEffects':
        return FactAspect.sideEffects;
      case r'warnings':
        return FactAspect.warnings;
      case r'units':
        return FactAspect.units;
      case r'labs':
        return FactAspect.labs;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(FactAspect self) {
    switch (self) {
      case FactAspect.status:
        return r'status';
      case FactAspect.mechanism:
        return r'mechanism';
      case FactAspect.studied:
        return r'studied';
      case FactAspect.halfLife:
        return r'halfLife';
      case FactAspect.dose:
        return r'dose';
      case FactAspect.taking:
        return r'taking';
      case FactAspect.storage:
        return r'storage';
      case FactAspect.sideEffects:
        return r'sideEffects';
      case FactAspect.warnings:
        return r'warnings';
      case FactAspect.units:
        return r'units';
      case FactAspect.labs:
        return r'labs';
    }
  }
}

extension FactAspectMapperExtension on FactAspect {
  String toValue() {
    FactAspectMapper.ensureInitialized();
    return MapperContainer.globals.toValue<FactAspect>(this) as String;
  }
}

class SourceKindMapper extends EnumMapper<SourceKind> {
  SourceKindMapper._();

  static SourceKindMapper? _instance;
  static SourceKindMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = SourceKindMapper._());
    }
    return _instance!;
  }

  static SourceKind fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  SourceKind decode(dynamic value) {
    switch (value) {
      case r'study':
        return SourceKind.study;
      case r'review':
        return SourceKind.review;
      case r'medicineLabel':
        return SourceKind.medicineLabel;
      case r'guideline':
        return SourceKind.guideline;
      case r'report':
        return SourceKind.report;
      case r'communityModel':
        return SourceKind.communityModel;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(SourceKind self) {
    switch (self) {
      case SourceKind.study:
        return r'study';
      case SourceKind.review:
        return r'review';
      case SourceKind.medicineLabel:
        return r'medicineLabel';
      case SourceKind.guideline:
        return r'guideline';
      case SourceKind.report:
        return r'report';
      case SourceKind.communityModel:
        return r'communityModel';
    }
  }
}

extension SourceKindMapperExtension on SourceKind {
  String toValue() {
    SourceKindMapper.ensureInitialized();
    return MapperContainer.globals.toValue<SourceKind>(this) as String;
  }
}

class QuoteCheckMapper extends EnumMapper<QuoteCheck> {
  QuoteCheckMapper._();

  static QuoteCheckMapper? _instance;
  static QuoteCheckMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = QuoteCheckMapper._());
    }
    return _instance!;
  }

  static QuoteCheck fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  QuoteCheck decode(dynamic value) {
    switch (value) {
      case r'pubMed':
        return QuoteCheck.pubMed;
      case r'openFda':
        return QuoteCheck.openFda;
      case r'hand':
        return QuoteCheck.hand;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(QuoteCheck self) {
    switch (self) {
      case QuoteCheck.pubMed:
        return r'pubMed';
      case QuoteCheck.openFda:
        return r'openFda';
      case QuoteCheck.hand:
        return r'hand';
    }
  }
}

extension QuoteCheckMapperExtension on QuoteCheck {
  String toValue() {
    QuoteCheckMapper.ensureInitialized();
    return MapperContainer.globals.toValue<QuoteCheck>(this) as String;
  }
}

class FactTopicMapper extends ClassMapperBase<FactTopic> {
  FactTopicMapper._();

  static FactTopicMapper? _instance;
  static FactTopicMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = FactTopicMapper._());
      LocalizedTextMapper.ensureInitialized();
      FactMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'FactTopic';

  static LocalizedText _$title(FactTopic v) => v.title;
  static const Field<FactTopic, LocalizedText> _f$title = Field(
    'title',
    _$title,
  );
  static List<Fact> _$facts(FactTopic v) => v.facts;
  static const Field<FactTopic, List<Fact>> _f$facts = Field('facts', _$facts);

  @override
  final MappableFields<FactTopic> fields = const {
    #title: _f$title,
    #facts: _f$facts,
  };

  static FactTopic _instantiate(DecodingData data) {
    return FactTopic(title: data.dec(_f$title), facts: data.dec(_f$facts));
  }

  @override
  final Function instantiate = _instantiate;

  static FactTopic fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<FactTopic>(map);
  }

  static FactTopic fromJson(String json) {
    return ensureInitialized().decodeJson<FactTopic>(json);
  }
}

mixin FactTopicMappable {}

class LocalizedTextMapper extends ClassMapperBase<LocalizedText> {
  LocalizedTextMapper._();

  static LocalizedTextMapper? _instance;
  static LocalizedTextMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LocalizedTextMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'LocalizedText';

  static String _$en(LocalizedText v) => v.en;
  static const Field<LocalizedText, String> _f$en = Field('en', _$en);
  static String _$de(LocalizedText v) => v.de;
  static const Field<LocalizedText, String> _f$de = Field('de', _$de);

  @override
  final MappableFields<LocalizedText> fields = const {#en: _f$en, #de: _f$de};

  static LocalizedText _instantiate(DecodingData data) {
    return LocalizedText(en: data.dec(_f$en), de: data.dec(_f$de));
  }

  @override
  final Function instantiate = _instantiate;

  static LocalizedText fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LocalizedText>(map);
  }

  static LocalizedText fromJson(String json) {
    return ensureInitialized().decodeJson<LocalizedText>(json);
  }
}

mixin LocalizedTextMappable {}

class FactMapper extends ClassMapperBase<Fact> {
  FactMapper._();

  static FactMapper? _instance;
  static FactMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = FactMapper._());
      StatementMapper.ensureInitialized();
      FactAspectMapper.ensureInitialized();
      LocalizedTextMapper.ensureInitialized();
      HalfLifeMapper.ensureInitialized();
      TimeToPeakMapper.ensureInitialized();
      EsterMapper.ensureInitialized();
      FactSourceMapper.ensureInitialized();
      StatementMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'Fact';

  static String _$id(Fact v) => v.id;
  static const Field<Fact, String> _f$id = Field('id', _$id);
  static List<String> _$compounds(Fact v) => v.compounds;
  static const Field<Fact, List<String>> _f$compounds = Field(
    'compounds',
    _$compounds,
    opt: true,
    def: const [],
  );
  static List<String> _$alongside(Fact v) => v.alongside;
  static const Field<Fact, List<String>> _f$alongside = Field(
    'alongside',
    _$alongside,
    opt: true,
    def: const [],
  );
  static List<String> _$markers(Fact v) => v.markers;
  static const Field<Fact, List<String>> _f$markers = Field(
    'markers',
    _$markers,
    opt: true,
    def: const [],
  );
  static FactAspect? _$aspect(Fact v) => v.aspect;
  static const Field<Fact, FactAspect> _f$aspect = Field(
    'aspect',
    _$aspect,
    opt: true,
  );
  static LocalizedText? _$label(Fact v) => v.label;
  static const Field<Fact, LocalizedText> _f$label = Field(
    'label',
    _$label,
    opt: true,
  );
  static HalfLife? _$halfLife(Fact v) => v.halfLife;
  static const Field<Fact, HalfLife> _f$halfLife = Field(
    'halfLife',
    _$halfLife,
    opt: true,
  );
  static TimeToPeak? _$timeToPeak(Fact v) => v.timeToPeak;
  static const Field<Fact, TimeToPeak> _f$timeToPeak = Field(
    'timeToPeak',
    _$timeToPeak,
    opt: true,
  );
  static List<String> _$routes(Fact v) => v.routes;
  static const Field<Fact, List<String>> _f$routes = Field(
    'routes',
    _$routes,
    opt: true,
    def: const [],
  );
  static Ester? _$ester(Fact v) => v.ester;
  static const Field<Fact, Ester> _f$ester = Field('ester', _$ester, opt: true);
  static LocalizedText _$text(Fact v) => v.text;
  static const Field<Fact, LocalizedText> _f$text = Field('text', _$text);
  static List<FactSource> _$sources(Fact v) => v.sources;
  static const Field<Fact, List<FactSource>> _f$sources = Field(
    'sources',
    _$sources,
  );
  static List<Statement> _$disagreeing(Fact v) => v.disagreeing;
  static const Field<Fact, List<Statement>> _f$disagreeing = Field(
    'disagreeing',
    _$disagreeing,
    opt: true,
    def: const [],
  );

  @override
  final MappableFields<Fact> fields = const {
    #id: _f$id,
    #compounds: _f$compounds,
    #alongside: _f$alongside,
    #markers: _f$markers,
    #aspect: _f$aspect,
    #label: _f$label,
    #halfLife: _f$halfLife,
    #timeToPeak: _f$timeToPeak,
    #routes: _f$routes,
    #ester: _f$ester,
    #text: _f$text,
    #sources: _f$sources,
    #disagreeing: _f$disagreeing,
  };

  static Fact _instantiate(DecodingData data) {
    return Fact(
      id: data.dec(_f$id),
      compounds: data.dec(_f$compounds),
      alongside: data.dec(_f$alongside),
      markers: data.dec(_f$markers),
      aspect: data.dec(_f$aspect),
      label: data.dec(_f$label),
      halfLife: data.dec(_f$halfLife),
      timeToPeak: data.dec(_f$timeToPeak),
      routes: data.dec(_f$routes),
      ester: data.dec(_f$ester),
      text: data.dec(_f$text),
      sources: data.dec(_f$sources),
      disagreeing: data.dec(_f$disagreeing),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static Fact fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<Fact>(map);
  }

  static Fact fromJson(String json) {
    return ensureInitialized().decodeJson<Fact>(json);
  }
}

mixin FactMappable {}

class StatementMapper extends ClassMapperBase<Statement> {
  StatementMapper._();

  static StatementMapper? _instance;
  static StatementMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = StatementMapper._());
      FactMapper.ensureInitialized();
      LocalizedTextMapper.ensureInitialized();
      FactSourceMapper.ensureInitialized();
      HalfLifeMapper.ensureInitialized();
      TimeToPeakMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'Statement';

  static LocalizedText _$text(Statement v) => v.text;
  static const Field<Statement, LocalizedText> _f$text = Field('text', _$text);
  static List<FactSource> _$sources(Statement v) => v.sources;
  static const Field<Statement, List<FactSource>> _f$sources = Field(
    'sources',
    _$sources,
  );
  static HalfLife? _$halfLife(Statement v) => v.halfLife;
  static const Field<Statement, HalfLife> _f$halfLife = Field(
    'halfLife',
    _$halfLife,
    opt: true,
  );
  static TimeToPeak? _$timeToPeak(Statement v) => v.timeToPeak;
  static const Field<Statement, TimeToPeak> _f$timeToPeak = Field(
    'timeToPeak',
    _$timeToPeak,
    opt: true,
  );

  @override
  final MappableFields<Statement> fields = const {
    #text: _f$text,
    #sources: _f$sources,
    #halfLife: _f$halfLife,
    #timeToPeak: _f$timeToPeak,
  };

  static Statement _instantiate(DecodingData data) {
    return Statement(
      text: data.dec(_f$text),
      sources: data.dec(_f$sources),
      halfLife: data.dec(_f$halfLife),
      timeToPeak: data.dec(_f$timeToPeak),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static Statement fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<Statement>(map);
  }

  static Statement fromJson(String json) {
    return ensureInitialized().decodeJson<Statement>(json);
  }
}

mixin StatementMappable {}

class FactSourceMapper extends ClassMapperBase<FactSource> {
  FactSourceMapper._();

  static FactSourceMapper? _instance;
  static FactSourceMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = FactSourceMapper._());
      SourceKindMapper.ensureInitialized();
      LocalizedTextMapper.ensureInitialized();
      QuoteCheckMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'FactSource';

  static SourceKind _$kind(FactSource v) => v.kind;
  static const Field<FactSource, SourceKind> _f$kind = Field('kind', _$kind);
  static LocalizedText? _$who(FactSource v) => v.who;
  static const Field<FactSource, LocalizedText> _f$who = Field(
    'who',
    _$who,
    opt: true,
  );
  static String? _$name(FactSource v) => v.name;
  static const Field<FactSource, String> _f$name = Field(
    'name',
    _$name,
    opt: true,
  );
  static String? _$pmid(FactSource v) => v.pmid;
  static const Field<FactSource, String> _f$pmid = Field(
    'pmid',
    _$pmid,
    opt: true,
  );
  static String? _$doi(FactSource v) => v.doi;
  static const Field<FactSource, String> _f$doi = Field(
    'doi',
    _$doi,
    opt: true,
  );
  static String? _$erratum(FactSource v) => v.erratum;
  static const Field<FactSource, String> _f$erratum = Field(
    'erratum',
    _$erratum,
    opt: true,
  );
  static String? _$setId(FactSource v) => v.setId;
  static const Field<FactSource, String> _f$setId = Field(
    'setId',
    _$setId,
    opt: true,
  );
  static String? _$euNumber(FactSource v) => v.euNumber;
  static const Field<FactSource, String> _f$euNumber = Field(
    'euNumber',
    _$euNumber,
    opt: true,
  );
  static String? _$url(FactSource v) => v.url;
  static const Field<FactSource, String> _f$url = Field(
    'url',
    _$url,
    opt: true,
  );
  static String _$quote(FactSource v) => v.quote;
  static const Field<FactSource, String> _f$quote = Field('quote', _$quote);
  static QuoteCheck _$checkedBy(FactSource v) => v.checkedBy;
  static const Field<FactSource, QuoteCheck> _f$checkedBy = Field(
    'checkedBy',
    _$checkedBy,
  );
  static DateTime _$checkedOn(FactSource v) => v.checkedOn;
  static const Field<FactSource, DateTime> _f$checkedOn = Field(
    'checkedOn',
    _$checkedOn,
  );

  @override
  final MappableFields<FactSource> fields = const {
    #kind: _f$kind,
    #who: _f$who,
    #name: _f$name,
    #pmid: _f$pmid,
    #doi: _f$doi,
    #erratum: _f$erratum,
    #setId: _f$setId,
    #euNumber: _f$euNumber,
    #url: _f$url,
    #quote: _f$quote,
    #checkedBy: _f$checkedBy,
    #checkedOn: _f$checkedOn,
  };

  static FactSource _instantiate(DecodingData data) {
    return FactSource(
      kind: data.dec(_f$kind),
      who: data.dec(_f$who),
      name: data.dec(_f$name),
      pmid: data.dec(_f$pmid),
      doi: data.dec(_f$doi),
      erratum: data.dec(_f$erratum),
      setId: data.dec(_f$setId),
      euNumber: data.dec(_f$euNumber),
      url: data.dec(_f$url),
      quote: data.dec(_f$quote),
      checkedBy: data.dec(_f$checkedBy),
      checkedOn: data.dec(_f$checkedOn),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static FactSource fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<FactSource>(map);
  }

  static FactSource fromJson(String json) {
    return ensureInitialized().decodeJson<FactSource>(json);
  }
}

mixin FactSourceMappable {}
