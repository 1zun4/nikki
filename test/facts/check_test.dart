import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mona/data/model/fact.dart';

import '../../tool/facts/check.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  late List<http.Request> requests;
  late Map<String, http.Response Function(http.Request request)> answers;

  http.Response recorded(String file, {int status = 200}) =>
      http.Response.bytes(File('test/facts/$file').readAsBytesSync(), status);

  setUp(() {
    requests = [];
    answers = {
      'eutils.ncbi.nlm.nih.gov': (_) => recorded('pubmed.xml'),
      'api.fda.gov': (_) => recorded('zepbound.json'),
    };
  });

  Future<FactCheck> check(
    List<FactSource> sources, {
    List<Statement> disagreeing = const [],
  }) async {
    final client = MockClient((request) async {
      requests.add(request);
      return answers[request.url.host]!(request);
    });
    final check = FactCheck(client, pause: Duration.zero);
    await check.run([
      Fact(
        id: 'fact',
        text: LocalizedText(en: 'Text', de: 'Text'),
        sources: sources,
        disagreeing: disagreeing,
      ),
    ]);
    return check;
  }

  FactSource paper(
    String pmid,
    String quote, {
    String? doi,
    String? erratum,
    QuoteCheck checkedBy = QuoteCheck.pubMed,
  }) =>
      FactSource(
        kind: SourceKind.study,
        who: LocalizedText(en: '34 women', de: '34 Frauen'),
        pmid: pmid,
        doi: doi,
        erratum: erratum,
        quote: quote,
        checkedBy: checkedBy,
        checkedOn: DateTime(2026, 12, 31),
      );

  FactSource label(
    String quote, {
    String setId = '487cd7e7-434c-4925-99fa-aa80b1cc776b',
  }) =>
      FactSource(
        kind: SourceKind.medicineLabel,
        name: 'Label',
        setId: setId,
        quote: quote,
        checkedBy: QuoteCheck.openFda,
        checkedOn: DateTime(2026, 12, 31),
      );

  test('finds the parts of a quote through markup and odd spaces', () async {
    final result = await check([
      paper(
          '37357807',
          'In iron-depleted women (n = 34; median serum ferritin 19.4 μg/L), '
              'we administered 100 mg iron doses labeled with 54 Fe, 57 Fe, '
              'or 58 Fe […] coffee decreased FIA by 54% (p = .004)',
          doi: '10.1002/AJH.26987'),
      label('has the potential to impact the absorption'),
    ]);

    expect(result.found, hasLength(2));
    expect(result.problems, isEmpty);
    expect(result.warnings, isEmpty);
  });

  test('a quote that is gone is a problem', () async {
    final result = await check([
      paper('37357807', 'coffee decreased FIA by 54% […] decreased FIA by 45%'),
      label('has no impact on the absorption'),
    ]);

    expect(result.found, isEmpty);
    expect(result.problems, [
      'fact: PubMed 37357807 does not say "decreased FIA by 45%"',
      contains('does not say "has no impact on the absorption"'),
    ]);
  });

  test('a quote in another order is a problem', () async {
    final result = await check([
      paper('37357807', 'decreased FIA by 66% […] decreased FIA by 54%'),
    ]);

    expect(result.problems.single, endsWith('say "decreased FIA by 54%"'));
  });

  test('refuses matches across fields without ellipsis', () async {
    final result = await check([
      paper('37357807', 'iron deficient women. In iron-depleted women'),
    ]);

    expect(result.found, isEmpty);
    expect(
        result.problems.single,
        contains(
            'does not say "iron deficient women. In iron-depleted women"'));
  });

  test('refuses partial number or word matches and short parts', () async {
    final result = await check([
      paper('37357807', 'coffee decreased FIA by 5'),
      paper('37357807', '9.4 μg/L), we administered'),
      paper('37357807', 'coffee decreased'),
    ]);

    expect(result.found, isEmpty);
    expect(result.problems, [
      'fact: PubMed 37357807 does not say "coffee decreased FIA by 5"',
      'fact: PubMed 37357807 does not say "9.4 μg/L), we administered"',
      'fact: PubMed 37357807 has a quote part shorter than 3 words: "coffee decreased"',
    ]);
  });

  test('a short part counts when it is a whole section', () async {
    answers['eutils.ncbi.nlm.nih.gov'] = (_) => http.Response('''
<PubmedArticleSet>
  <PubmedArticle>
    <MedlineCitation>
      <PMID>111</PMID>
      <Article><ArticleTitle>T</ArticleTitle><Abstract><AbstractText>Alpha beta gamma delta.</AbstractText><AbstractText Label="FUNDING">Example Pharma.</AbstractText></Abstract></Article>
    </MedlineCitation>
  </PubmedArticle>
</PubmedArticleSet>
''', 200);

    final result = await check([
      paper('111', 'Alpha beta gamma […] Example Pharma.'),
      paper('111', 'Alpha beta gamma […] Example'),
    ]);

    expect(result.found, ['fact']);
    expect(result.problems, [
      'fact: PubMed 111 has a quote part shorter than 3 words: "Example"',
    ]);
  });

  test('a retracted paper is a problem, whoever checked the quote', () async {
    const quote = 'Elevated serum 25(OH)D levels are associated with a '
        'reduced likelihood of death in gout patients.';

    final result = await check([
      paper('40057967', quote),
      paper('40057967', 'Full text quote', checkedBy: QuoteCheck.hand),
    ]);

    expect(result.found, isEmpty);
    expect(result.problems, [
      'fact: PubMed 40057967 was retracted',
      'fact: PubMed 40057967 was retracted',
    ]);
  });

  test('flags expressions of concern, partial retractions and unread errata',
      () async {
    answers['eutils.ncbi.nlm.nih.gov'] = (_) => http.Response('''
<PubmedArticleSet>
  <PubmedArticle>
    <MedlineCitation>
      <PMID>111</PMID>
      <Article><ArticleTitle>T</ArticleTitle><Abstract><AbstractText>Alpha beta gamma delta.</AbstractText></Abstract></Article>
      <CommentsCorrectionsList>
        <CommentsCorrections RefType="ExpressionOfConcernIn"><PMID>991</PMID></CommentsCorrections>
      </CommentsCorrectionsList>
    </MedlineCitation>
  </PubmedArticle>
  <PubmedArticle>
    <MedlineCitation>
      <PMID>222</PMID>
      <Article><ArticleTitle>T</ArticleTitle><Abstract><AbstractText>Alpha beta gamma delta.</AbstractText></Abstract></Article>
      <CommentsCorrectionsList>
        <CommentsCorrections RefType="PartialRetractionIn"><PMID>992</PMID></CommentsCorrections>
      </CommentsCorrectionsList>
    </MedlineCitation>
  </PubmedArticle>
  <PubmedArticle>
    <MedlineCitation>
      <PMID>333</PMID>
      <Article><ArticleTitle>T</ArticleTitle><Abstract><AbstractText>Alpha beta gamma delta.</AbstractText></Abstract></Article>
      <CommentsCorrectionsList>
        <CommentsCorrections RefType="ErratumIn"><PMID>993</PMID></CommentsCorrections>
      </CommentsCorrectionsList>
    </MedlineCitation>
  </PubmedArticle>
</PubmedArticleSet>
''', 200);

    final result = await check([
      paper('111', 'Alpha beta gamma'),
      paper('222', 'Alpha beta gamma'),
      paper('333', 'Alpha beta gamma'),
      paper('333', 'Alpha beta gamma', erratum: '993'),
    ]);

    expect(result.found, ['fact', 'fact']);
    expect(result.problems, [
      'fact: PubMed 111 has an expression of concern',
      'fact: PubMed 222 was retracted',
    ]);
    expect(result.errata, ['fact: PubMed 333 (erratum 993)']);
  });

  test('checks sources below disagreeing statements', () async {
    final result = await check(
      [paper('37357807', 'coffee decreased FIA by 54%')],
      disagreeing: [
        Statement(
          text: LocalizedText(en: 'Other', de: 'Anders'),
          sources: [paper('37357807', 'coffee increased FIA by 99%')],
        ),
      ],
    );

    expect(result.found, ['fact']);
    expect(result.problems, [
      'fact: PubMed 37357807 does not say "coffee increased FIA by 99%"',
    ]);
  });

  test('a paper that PubMed does not know is a problem', () async {
    final result = await check([paper('1', 'Any three words')]);

    expect(result.problems, ['fact: PubMed 1 is not in PubMed']);
  });

  test('a doi of another paper is a problem', () async {
    final result = await check([
      paper('37357807', 'coffee decreased FIA', doi: '10.1000/other'),
    ]);

    expect(result.problems.single, endsWith('has the doi 10.1002/ajh.26987'));
  });

  test('a homeopathic label is a problem', () async {
    answers['api.fda.gov'] = (_) => recorded('homeopathic.json');

    final result =
        await check([label('For the temporary relief of symptoms including:')]);

    expect(result.found, isEmpty);
    expect(result.problems.single, endsWith('has no approval number'));
  });

  test('a label that openFDA does not know is a problem', () async {
    answers['api.fda.gov'] = (_) => http.Response(
        '{"error":{"code":"NOT_FOUND","message":"No matches found!"}}', 404);

    final result = await check([label('Any three words')]);

    expect(result.problems.single, endsWith('is not in openFDA'));
  });

  test('services that are down only leave warnings and list unchecked facts',
      () async {
    answers = {
      'eutils.ncbi.nlm.nih.gov': (_) => http.Response(
          '<PubmedArticleSet><Error>service error</Error></PubmedArticleSet>',
          200),
      'api.fda.gov': (_) => http.Response('', 503),
    };

    final result = await check(
        [paper('37357807', 'Any three words'), label('Any three words')]);

    expect(result.problems, isEmpty);
    expect(result.found, isEmpty);
    expect(result.warnings, [
      startsWith('eutils.ncbi.nlm.nih.gov did not answer'),
      startsWith('api.fda.gov did not answer'),
    ]);
    expect(result.unchecked, [
      'fact: PubMed 37357807',
      'fact: DailyMed 487cd7e7-434c-4925-99fa-aa80b1cc776b',
    ]);
  });

  test('one failing label does not stop the next label from being checked',
      () async {
    const failedSetId = '11111111-1111-1111-1111-111111111111';
    answers['api.fda.gov'] = (request) =>
        request.url.queryParameters['search']!.contains(failedSetId)
            ? http.Response('', 503)
            : recorded('zepbound.json');

    final result = await check([
      label('Any three words', setId: failedSetId),
      label('has the potential to impact the absorption'),
    ]);

    expect(result.found, ['fact']);
    expect(result.unchecked, ['fact: DailyMed $failedSetId']);
    expect(result.warnings, [startsWith('api.fda.gov did not answer')]);
    expect(result.problems, isEmpty);
  });

  test('asks again when a service fails once', () async {
    answers['eutils.ncbi.nlm.nih.gov'] = (_) =>
        requests.length == 1 ? http.Response('', 502) : recorded('pubmed.xml');

    final result = await check([paper('37357807', 'coffee decreased FIA')]);

    expect(result.found, hasLength(1));
    expect(result.warnings, isEmpty);
  });

  test('lists what was checked by hand with its date', () async {
    final result = await check([
      paper('37357807', 'Full text quote', checkedBy: QuoteCheck.hand),
    ]);

    expect(result.byHand, ['2026-12-31 fact: PubMed 37357807']);
    expect(result.problems, isEmpty);
  });

  test('asks once for all papers and says nothing about who asks', () async {
    await check([
      paper('37357807', 'coffee decreased FIA'),
      paper('37357807', 'water in the morning'),
      paper('40057967', 'death in gout patients'),
    ]);

    expect(requests.single.url.queryParameters, {
      'db': 'pubmed',
      'retmode': 'xml',
      'id': '37357807,40057967',
    });
    expect(requests.single.headers, isEmpty);
  });

  test('runs without Flutter', () {
    final seen = <String>{};
    void follow(String path) {
      if (!seen.add(path)) return;
      for (final match in RegExp(r"^(?:import|part) '([^']+)'", multiLine: true)
          .allMatches(File(path).readAsStringSync())) {
        final uri = match[1]!;
        expect(uri, isNot(startsWith('package:flutter')), reason: path);
        if (uri.startsWith('package:mona/')) {
          follow(uri.replaceFirst('package:mona/', 'lib/'));
        } else if (!uri.contains(':')) {
          follow(File(path).parent.uri.resolve(uri).toFilePath());
        }
      }
    }

    follow('tool/facts/check.dart');
    expect(seen, contains('lib/data/model/fact.dart'));
  });
}
