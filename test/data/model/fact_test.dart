import 'dart:convert';
import 'dart:io';

import 'package:dart_mappable/dart_mappable.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/injection_type.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  const validSetId = '487cd7e7-434c-4925-99fa-aa80b1cc776b';

  Map<String, dynamic> source({String kind = 'study'}) => {
        'kind': kind,
        'who': {'en': '50 adults', 'de': '50 Erwachsene'},
        'name': 'Name',
        'pmid': '25441954',
        'quote': 'The mean peak was 32% greater.',
        'checkedBy': 'pubMed',
        'checkedOn': '2026-12-31',
      };

  Map<String, dynamic> topic(Map<String, dynamic> source) => {
        'title': {'en': 'Vitamin D3', 'de': 'Vitamin D3'},
        'facts': [
          {
            'id': 'vitamin_d3',
            'text': {'en': '32% higher', 'de': '32 % höher'},
            'sources': [source],
          },
        ],
      };

  final rejected = throwsA(isA<MapperException>());

  test('reads a complete entry', () {
    final fact = FactTopicMapper.fromMap(topic(source())).facts.single;

    expect(fact.id, 'vitamin_d3');
    expect(fact.sources.single.who!.de, '50 Erwachsene');
    expect(fact.sources.single.checkedOn, DateTime(2026, 12, 31));
    expect(fact.disagreeing, isEmpty);
  });

  test('refuses a topic without facts or a fact with a blank id', () {
    final emptyTopic = topic(source())..['facts'] = <Object>[];
    final blankId = topic(source());
    blankId['facts'][0]['id'] = '  ';

    expect(() => FactTopicMapper.fromMap(emptyTopic), rejected);
    expect(() => FactTopicMapper.fromMap(blankId), rejected);
  });

  test('refuses a statement without a source', () {
    final entry = topic(source());
    entry['facts'][0]['sources'] = <Object>[];

    expect(() => FactTopicMapper.fromMap(entry), rejected);
  });

  test('knows what a fact is about', () {
    final entry = topic(source());
    entry['facts'][0]
      ..['compounds'] = ['iron']
      ..['alongside'] = ['calcium']
      ..['aspect'] = 'taking';
    final fact = FactTopicMapper.fromMap(entry).facts.single;

    expect(fact.compounds, ['iron']);
    expect(fact.alongside, ['calcium']);
    expect(fact.aspect, FactAspect.taking);
  });

  for (final (name, about) in [
    (
      'a capital letter',
      {
        'compounds': ['Iron'],
      }
    ),
    (
      'a space around it',
      {
        'compounds': ['iron '],
      }
    ),
    (
      'no compound beside what it is taken with',
      {
        'alongside': ['calcium'],
      }
    ),
    ('an unknown aspect', {'aspect': 'benefit'}),
  ]) {
    test('refuses a fact with $name', () {
      final entry = topic(source());
      (entry['facts'][0] as Map<String, dynamic>).addAll(about);

      expect(() => FactTopicMapper.fromMap(entry), rejected);
    });
  }

  for (final language in ['en', 'de']) {
    test('refuses a statement that is missing in $language', () {
      final missing = topic(source());
      (missing['facts'][0]['text'] as Map).remove(language);
      final blank = topic(source());
      blank['facts'][0]['text'][language] = ' ';

      expect(() => FactTopicMapper.fromMap(missing), rejected);
      expect(() => FactTopicMapper.fromMap(blank), rejected);
    });
  }

  final spoiled = <String, Map<String, dynamic>>{
    'without a quote': source()..remove('quote'),
    'with an empty quote': source()..['quote'] = ' ',
    'with an empty part of a quote': source()..['quote'] = '32% […]',
    'without a check': source()..remove('checkedBy'),
    'without a date': source()..remove('checkedOn'),
    'of unknown kind': source(kind: 'website'),
    'that says nobody was studied': source()..remove('who'),
    'that does not say how many were studied': source()
      ..['who'] = {'en': 'Adults', 'de': 'Erwachsene'},
    'without a PubMed id': source()
      ..remove('pmid')
      ..['url'] = 'https://example.org',
    'with a blank PubMed id': source()..['pmid'] = ' ',
    'with a non-numeric PubMed id': source()..['pmid'] = 'abc',
    'with a blank PubMed id next to a url': source(kind: 'guideline')
      ..['pmid'] = ''
      ..['url'] = 'https://example.org'
      ..['checkedBy'] = 'hand',
    'with a blank doi': source()..['doi'] = ' ',
    'with a non-numeric erratum': source()..['erratum'] = 'abc',
    'compared with a service it is not in': source()..['checkedBy'] = 'openFda',
    'that is a label without a name': source(kind: 'medicineLabel')
      ..remove('name')
      ..['setId'] = validSetId,
    'that is a label with a blank name': source(kind: 'medicineLabel')
      ..['name'] = ' '
      ..['setId'] = validSetId,
    'that is a label with a broken setId': source(kind: 'medicineLabel')
      ..remove('pmid')
      ..['checkedBy'] = 'openFda'
      ..['setId'] = 'not-a-uuid',
    'that is a label with an invalid EU number': source(kind: 'medicineLabel')
      ..remove('pmid')
      ..['checkedBy'] = 'hand'
      ..['euNumber'] = 'none'
      ..['url'] = 'https://example.org',
    'that is a label without an approval': source(kind: 'medicineLabel')
      ..['url'] = 'https://example.org',
    'that is a guideline without an address': source(kind: 'guideline')
      ..remove('pmid')
      ..['checkedBy'] = 'hand',
    'that is a guideline with a blank address': source(kind: 'guideline')
      ..remove('pmid')
      ..['url'] = ' '
      ..['checkedBy'] = 'hand',
    'with an http address': source(kind: 'guideline')
      ..remove('pmid')
      ..['url'] = 'http://example.org'
      ..['checkedBy'] = 'hand',
    'with an unparseable address': source(kind: 'guideline')
      ..remove('pmid')
      ..['url'] = 'https://[::1'
      ..['checkedBy'] = 'hand',
  };
  for (final MapEntry(key: name, value: source) in spoiled.entries) {
    test('refuses a source $name', () {
      expect(() => FactTopicMapper.fromMap(topic(source)), rejected);
    });
  }

  test('links to PubMed, DailyMed or the given address', () {
    String link(Map<String, dynamic> source) =>
        '${FactSourceMapper.fromMap(source).link}';

    expect(link(source()), 'https://pubmed.ncbi.nlm.nih.gov/25441954/');
    expect(
      link(source(kind: 'medicineLabel')
        ..remove('pmid')
        ..['checkedBy'] = 'openFda'
        ..['setId'] = validSetId),
      'https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=$validSetId',
    );
    expect(
      link(source(kind: 'medicineLabel')
        ..remove('pmid')
        ..['checkedBy'] = 'hand'
        ..['euNumber'] = 'EU/1/22/1685/001'
        ..['url'] = 'https://www.ema.europa.eu/label.pdf'),
      'https://www.ema.europa.eu/label.pdf',
    );
  });

  group('assets/facts', () {
    final files = Directory('assets/facts')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.json'))
        .toList();
    final topics = {
      for (final file in files)
        file.path: FactTopicMapper.fromJson(file.readAsStringSync()),
    };
    final facts = topics.values.expand((topic) => topic.facts).toList();
    final statements = facts.expand((fact) => fact.statements).toList();

    test('every file contains only known keys', () {
      for (final file in files) {
        final raw = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        _expectOnlyKeys(raw, const {'title', 'facts'}, file.path);
        _expectOnlyKeys(raw['title'] as Map<String, dynamic>,
            const {'en', 'de'}, '${file.path} title');
        for (final fact in raw['facts'] as List<dynamic>) {
          final factMap = fact as Map<String, dynamic>;
          _expectOnlyKeys(
              factMap,
              const {
                'id',
                'compounds',
                'alongside',
                'markers',
                'aspect',
                'halfLife',
                'timeToPeak',
                'routes',
                'ester',
                'label',
                'text',
                'sources',
                'disagreeing',
              },
              '${file.path} ${factMap['id']}');
          _checkStatementKeys(factMap, '${file.path} ${factMap['id']}');
          for (final key in const ['halfLife', 'timeToPeak']) {
            if (factMap[key] case final Map<String, dynamic> span) {
              _expectOnlyKeys(span, const {'from', 'to', 'unit'},
                  '${file.path} ${factMap['id']} $key');
            }
          }
          for (final other
              in (factMap['disagreeing'] as List<dynamic>?) ?? const []) {
            final otherMap = other as Map<String, dynamic>;
            _expectOnlyKeys(
                otherMap,
                const {'text', 'sources', 'halfLife', 'timeToPeak'},
                '${file.path} ${factMap['id']} disagreeing');
            _checkStatementKeys(
                otherMap, '${file.path} ${factMap['id']} disagreeing');
          }
        }
      }
    });

    test('every id exists once', () {
      final ids = facts.map((fact) => fact.id).toList();

      expect(ids, unorderedEquals(ids.toSet()));
    });

    test('a sourced half-life in hours, for its routes', () {
      expect({
        for (final fact in facts)
          if (fact.halfLife case final halfLife?)
            for (final compound in fact.compounds)
              [compound, if (fact.ester case final ester?) ester.name]
                  .join(' '): (
                _rounded(halfLife.shortestHours),
                _rounded(halfLife.longestHours),
                fact.routes.join(' '),
              ),
      }, {
        'bicalutamide': (139.2, 139.2, 'oral'),
        'bremelanotide': (2.7, 2.7, 'injection'),
        'cagrilintide': (159, 195, 'injection'),
        'ciprofloxacin': (4, 4, 'oral'),
        'cjc-1295 dac': (139.2, 194.4, 'injection'),
        'cyproterone acetate': (54, 54, 'oral'),
        'doxycycline': (18, 22, 'oral'),
        'dulaglutide': (120, 120, 'injection'),
        'dutasteride': (840, 840, 'oral'),
        'ethinyl estradiol': (18, 18, 'oral'),
        'finasteride': (5, 6, 'oral'),
        'glibenclamide': (10, 10, 'oral'),
        'gliclazide': (11, 11, 'oral'),
        'glipizide': (2, 5, 'oral'),
        'isotretinoin': (21, 21, 'oral'),
        'levonorgestrel': (34, 34, 'oral'),
        'liraglutide': (13, 13, 'injection'),
        'metformin': (6.2, 6.2, 'oral'),
        'pioglitazone': (3, 7, 'oral'),
        'progesterone': (19.6, 28.1, 'intramuscular'),
        'raloxifene': (27.7, 27.7, 'oral'),
        'rapamycin': (62, 62, 'oral'),
        'retatrutide': (144, 144, 'injection'),
        'semaglutide': (168, 168, 'injection oral'),
        'setmelanotide': (11, 11, 'injection'),
        'somatropin': (2.5, 2.8, 'injection'),
        'spironolactone': (1.4, 1.4, 'oral'),
        'ta-1': (2, 2, 'injection'),
        'tamoxifen': (120, 168, 'oral'),
        'tesofensine': (234, 234, 'oral'),
        'testosterone cypionate': (192, 192, 'intramuscular'),
        'testosterone undecylate': (501.6, 813.6, 'intramuscular'),
        'tirzepatide': (120, 144, 'injection'),
      });
    });

    test('a sourced time to the peak in hours, for its routes', () {
      expect({
        for (final fact in facts)
          if (fact.timeToPeak case final peak?)
            for (final compound in fact.compounds)
              [compound, if (fact.ester case final ester?) ester.name]
                  .join(' '): (
                _rounded(peak.shortestHours),
                _rounded(peak.longestHours),
                fact.routes.join(' '),
              ),
      }, {
        'bicalutamide': (31.3, 31.3, 'oral'),
        'bremelanotide': (1, 1, 'injection'),
        'cagrilintide': (24, 72, 'injection'),
        'ciprofloxacin': (1, 2, 'oral'),
        'cyproterone acetate': (2, 3, 'oral'),
        'dulaglutide': (24, 72, 'injection'),
        'dutasteride': (2, 3, 'oral'),
        'ethinyl estradiol': (2, 2, 'oral'),
        'finasteride': (1.3, 1.3, 'oral'),
        'glibenclamide': (4, 4, 'oral'),
        'gliclazide': (2.8, 2.8, 'oral'),
        'levonorgestrel': (2, 2, 'oral'),
        'liraglutide': (8, 12, 'injection'),
        'pioglitazone': (2, 2, 'oral'),
        'progesterone': (8.2, 9.2, 'intramuscular'),
        'semaglutide': (1, 1, 'oral'),
        'setmelanotide': (8, 8, 'injection'),
        'somatropin': (4, 4, 'injection'),
        'spironolactone': (2.6, 2.6, 'oral'),
        'ta-1': (2, 2, 'injection'),
        'tamoxifen': (5, 5, 'oral'),
        'testosterone cypionate': (71.7, 71.7, 'intramuscular'),
        'tirzepatide': (24, 24, 'injection'),
      });
    });

    test('a peak is its own fact, with a route and a quote', () {
      for (final fact in facts) {
        if (fact.timeToPeak == null) continue;
        expect(fact.aspect, FactAspect.halfLife, reason: fact.id);
        expect(fact.halfLife, isNull, reason: fact.id);
        expect(fact.compounds, isNotEmpty, reason: fact.id);
        expect(fact.routes, isNotEmpty, reason: fact.id);
        expect(
            fact.statements.every((statement) =>
                statement.timeToPeak == null ||
                statement.sources
                    .expand((source) => source.quoteParts)
                    .any(statement.timeToPeak!.isIn)),
            isTrue,
            reason: fact.id);
      }
    });

    test('routes that exist', () {
      final routes = {
        for (final route in AdministrationRoute.values) route.name,
        for (final type in InjectionType.values) type.name,
      };
      expect(
          facts
              .where((fact) => !routes.containsAll(fact.routes))
              .map((fact) => fact.id),
          isEmpty);
    });

    test('a disagreement of more than twofold', () {
      expect({
        for (final fact in facts)
          if (fact.disagreeingHalfLife case final other?)
            fact.id: (other.shortestHours, other.longestHours),
      }, {
        'levonorgestrel_half_life': (8, 18),
        'somatropin_half_life': (4.28, 10),
      });
    });

    test('every number is the same in both languages in the same order', () {
      for (final text in [
        for (final topic in topics.values) topic.title,
        for (final statement in statements) ...[
          statement.text,
          for (final source in statement.sources)
            if (source.who case final who?) who,
        ],
      ]) {
        expect(_germanNumbers(text.de), _numbers(text.en), reason: text.en);
      }
    });

    test('matches number words without matching bare "one" or adjacent numbers',
        () {
      expect(_quotedNumbers('one of three meal groups'), isNot(contains(1)));
      expect(_quotedNumbers('after one year'), contains(1));
      expect(_quotedNumbers('in 2020 100 adults'), [2020, 100]);
      expect(_quotedNumbers('31 968 patients'), [31968]);
      expect(_quotedNumbers('3,8 +/- 0,5 hours'), [3.8, 0.5]);
      expect(_quotedNumbers('1,000 mg a day'), [1000]);
    });

    test('every number stands in a quote', () {
      for (final Statement(:text, :sources) in statements) {
        final quoted = {
          for (final source in sources) ..._quotedNumbers(source.quote),
        };
        final shares = {
          for (final source in sources) ..._quotedSharesAsPercent(source.quote),
        };
        final missing = {
          for (final (:value, :isPercent) in _textNumbers(text.en))
            if (!quoted.contains(value) &&
                !(isPercent && shares.contains(value)))
              value,
        };
        expect(missing, isEmpty, reason: text.en);
        for (final FactSource(:who, :quote) in sources) {
          expect(
              _numbers(who?.en ?? '')
                  .toSet()
                  .difference(_quotedNumbers(quote).toSet()),
              isEmpty,
              reason: who?.en);
        }
      }
    });

    test('no text is longer than 330 characters', () {
      for (final Statement(:text) in statements) {
        expect(text.en.length, lessThanOrEqualTo(330), reason: text.en);
        expect(text.de.length, lessThanOrEqualTo(330), reason: text.de);
      }
    });

    test('every fact in a library file names its compounds and aspect', () {
      final library = {
        for (final fact in facts)
          if (!const {null, FactAspect.units, FactAspect.labs}
              .contains(fact.aspect))
            ...fact.compounds,
      };
      expect(
        library,
        containsAll(
            ['semaglutide', 'tirzepatide', 'liraglutide', 'dulaglutide']),
      );
      for (final MapEntry(key: path, value: topic) in topics.entries) {
        if (!topic.facts.any((fact) => fact.compounds.any(library.contains))) {
          continue;
        }
        for (final fact in topic.facts) {
          expect(fact.compounds, isNotEmpty, reason: '$path ${fact.id}');
          expect(fact.aspect, isNotNull, reason: '$path ${fact.id}');
        }
      }
    });
  });

  test('number matching ignores compound words, one and subscript 2', () {
    expect(_quotedNumbers('One group had forty-six two-by-two CO₂'), isEmpty);
    expect(_quotedNumbers('Fourteen adults, eight-hour and 120 643 patients'),
        [14, 8, 120643]);
  });

  test('a share in a quote carries only its percentage in text', () {
    expect(
        _quotedSharesAsPercent('0.042 and 0.452 and 1.5 and 0.0'), {4.2, 45.2});
    expect(_textNumbers('4.2% of 0.25 g'), [
      (value: 4.2, isPercent: true),
      (value: 0.25, isPercent: false),
    ]);
  });
}

/// @agent gemini-4-neon
void _checkStatementKeys(Map<String, dynamic> statement, String where) {
  _expectOnlyKeys(statement['text'] as Map<String, dynamic>, const {'en', 'de'},
      '$where text');
  for (final source in statement['sources'] as List<dynamic>) {
    final sourceMap = source as Map<String, dynamic>;
    _expectOnlyKeys(
      sourceMap,
      const {
        'kind',
        'who',
        'name',
        'pmid',
        'doi',
        'erratum',
        'setId',
        'euNumber',
        'url',
        'quote',
        'checkedBy',
        'checkedOn',
      },
      '$where source',
    );
    if (sourceMap['who'] case final Map<String, dynamic> who) {
      _expectOnlyKeys(who, const {'en', 'de'}, '$where who');
    }
  }
}

/// @agent gemini-4-neon
void _expectOnlyKeys(
    Map<String, dynamic> map, Set<String> allowed, String where) {
  expect(map.keys.toSet().difference(allowed), isEmpty, reason: where);
}

const _words = {
  'forty-five': 45,
  'forty-one': 41,
  'fifty-one': 51,
  'seventy-seven': 77,
  'seventy-three': 73,
  'thirty-seven': 37,
  'twenty-nine': 29,
  'twenty-eight': 28,
  'twenty-four': 24,
  'twenty-two': 22,
  'twenty-one': 21,
  'eight-hour': 8,
  'sixty-two': 62,
  'sixty-one': 61,
  'fourteen': 14,
  'thirteen': 13,
  'one year': 1,
  'sixteen': 16,
  'fifteen': 15,
  'twelve': 12,
  'three': 3,
  'seven': 7,
  'eight': 8,
  'thirty': 30,
  'fifty': 50,
  'sixty': 60,
  'four': 4,
  'five': 5,
  'nine': 9,
  'two': 2,
  'six': 6,
  'ten': 10,
};

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
double _rounded(double hours) => (hours * 10).roundToDouble() / 10;

/// @agent claude-opus-5-6
List<num> _quotedNumbers(String quote) => _numbers(quote
    .toLowerCase()
    .replaceAllMapped(RegExp(r'(?<![\d.,])(\d+),(\d{1,2})(?![\d.,])'),
        (match) => '${match[1]}.${match[2]}')
    .replaceAllMapped(RegExp('(?<![a-z-])(${_words.keys.join('|')})(?![a-z-])'),
        (match) => '${_words[match[0]]}')
    .replaceAll('·', '.')
    .replaceAllMapped(RegExp(r'(?<=\b\d{1,3})\s(?=\d{3}\b)'), (_) => '')
    .replaceAll('₃', '3'));

/// @agent gemini-4-neon
Set<num> _quotedSharesAsPercent(String quote) => {
      for (final match in RegExp(r'(?<![\d.])0\.(\d+)(?!\d)').allMatches(quote))
        if (Decimal.parse(match[0]!) > Decimal.zero)
          num.parse(
              (Decimal.parse(match[0]!) * Decimal.fromInt(100)).toString()),
    };

/// @agent gemini-4-neon
List<({num value, bool isPercent})> _textNumbers(String text) =>
    RegExp(r'(\d+(?:[.,]\d+)*)(%?)')
        .allMatches(text)
        .map((match) => (
              value: num.parse(match[1]!.replaceAll(',', '')),
              isPercent: match[2] == '%',
            ))
        .toList();

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
List<num> _numbers(String text) => RegExp(r'\d+(?:[.,]\d+)*')
    .allMatches(text)
    .map((match) => num.parse(match[0]!.replaceAll(',', '')))
    .toList();

/// @agent claude-opus-5-6
List<num> _germanNumbers(String text) => _numbers(text.replaceAllMapped(
    RegExp('[.,]'), (match) => match[0] == ',' ? '.' : ','));
