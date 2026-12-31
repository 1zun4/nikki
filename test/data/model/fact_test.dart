import 'dart:convert';
import 'dart:io';

import 'package:dart_mappable/dart_mappable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/fact.dart';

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
              const {'id', 'text', 'sources', 'disagreeing'},
              '${file.path} ${factMap['id']}');
          _checkStatementKeys(factMap, '${file.path} ${factMap['id']}');
          for (final other
              in (factMap['disagreeing'] as List<dynamic>?) ?? const []) {
            final otherMap = other as Map<String, dynamic>;
            _expectOnlyKeys(otherMap, const {'text', 'sources'},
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

    test('no English text is longer than 330 characters', () {
      for (final Statement(:text) in statements) {
        expect(text.en.length, lessThanOrEqualTo(330), reason: text.en);
        expect(text.de.length, lessThanOrEqualTo(360), reason: text.de);
      }
    });

    test('matches number words without matching bare "one" or adjacent numbers',
        () {
      expect(_quotedNumbers('one of three meal groups'), isNot(contains(1)));
      expect(_quotedNumbers('after one year'), contains(1));
      expect(_quotedNumbers('in 2020 100 adults'), [2020, 100]);
      expect(_quotedNumbers('31 968 patients'), [31968]);
    });

    test('every number stands in a quote', () {
      for (final Statement(:text, :sources) in statements) {
        final quoted = {
          for (final source in sources) ..._quotedNumbers(source.quote),
        };
        expect(_numbers(text.en).toSet().difference(quoted), isEmpty,
            reason: text.en);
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
  'seventy-three': 73,
  'sixty-two': 62,
  'thirty-seven': 37,
  'twenty-eight': 28,
  'fifteen': 15,
  'fourteen': 14,
  'eight': 8,
  'six': 6,
  'five': 5,
  'four': 4,
  'three': 3,
  'two': 2,
  'one year': 1,
};

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
List<num> _quotedNumbers(String quote) => _numbers(quote
    .toLowerCase()
    .replaceAllMapped(RegExp('\\b(${_words.keys.join('|')})\\b'),
        (match) => '${_words[match[0]]}')
    .replaceAll('·', '.')
    .replaceAllMapped(RegExp(r'(?<=\b\d{1,3}) (?=\d{3}\b)'), (_) => '')
    .replaceAll('₃', '3'));

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
List<num> _numbers(String text) => RegExp(r'\d+(?:[.,]\d+)*')
    .allMatches(text)
    .map((match) => num.parse(match[0]!.replaceAll(',', '')))
    .toList();

/// @agent claude-opus-5-6
List<num> _germanNumbers(String text) => _numbers(text.replaceAllMapped(
    RegExp('[.,]'), (match) => match[0] == ',' ? '.' : ','));
