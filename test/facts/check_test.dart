import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mona/data/model/fact.dart';

import '../../tool/facts/check.dart';

/// @agent claude-opus-5-6
void main() {
  late List<http.Request> requests;
  late Map<String, http.Response Function()> answers;

  http.Response recorded(String file, {int status = 200}) =>
      http.Response.bytes(File('test/facts/$file').readAsBytesSync(), status);

  setUp(() {
    requests = [];
    answers = {
      'eutils.ncbi.nlm.nih.gov': () => recorded('pubmed.xml'),
      'api.fda.gov': () => recorded('zepbound.json'),
    };
  });

  Future<FactCheck> check(List<FactSource> sources) async {
    final client = MockClient((request) async {
      requests.add(request);
      return answers[request.url.host]!();
    });
    final check = FactCheck(client, pause: Duration.zero);
    await check.run([
      Fact(
          id: 'fact',
          text: LocalizedText(en: 'Text', de: 'Text'),
          sources: sources),
    ]);
    return check;
  }

  FactSource paper(
    String pmid,
    String quote, {
    String? doi,
    QuoteCheck checkedBy = QuoteCheck.pubMed,
  }) =>
      FactSource(
        kind: SourceKind.study,
        who: LocalizedText(en: '34 women', de: '34 Frauen'),
        pmid: pmid,
        doi: doi,
        quote: quote,
        checkedBy: checkedBy,
        checkedOn: DateTime(2026, 12, 31),
      );

  FactSource label(String quote) => FactSource(
        kind: SourceKind.medicineLabel,
        name: 'Label',
        setId: '487cd7e7-434c-4925-99fa-aa80b1cc776b',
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
          doi: '10.1002/ajh.26987'),
      label('has the potential to impact the absorption'),
    ]);

    expect(result.found, hasLength(2));
    expect(result.problems, isEmpty);
    expect(result.warnings, isEmpty);
  });

  test('a quote that is gone is a problem', () async {
    final result = await check([
      paper('37357807', 'coffee decreased FIA by 54% […] by 45%'),
      label('has no impact on the absorption'),
    ]);

    expect(result.found, isEmpty);
    expect(result.problems, [
      'fact: PubMed 37357807 does not say "by 45%"',
      contains('does not say "has no impact on the absorption"'),
    ]);
  });

  test('a quote in another order is a problem', () async {
    final result = await check([
      paper('37357807', 'decreased FIA by 66% […] decreased FIA by 54%'),
    ]);

    expect(result.problems.single, endsWith('say "decreased FIA by 54%"'));
  });

  test('a retracted paper is a problem, whoever checked the quote', () async {
    const quote = 'Elevated serum 25(OH)D levels are associated with a '
        'reduced likelihood of death in gout patients.';

    final result = await check([
      paper('40057967', quote),
      paper('40057967', 'Full text', checkedBy: QuoteCheck.hand),
    ]);

    expect(result.problems, [
      'fact: PubMed 40057967 was retracted',
      'fact: PubMed 40057967 was retracted',
    ]);
  });

  test('a paper that PubMed does not know is a problem', () async {
    final result = await check([paper('1', 'Any')]);

    expect(result.problems, ['fact: PubMed 1 is not in PubMed']);
  });

  test('a doi of another paper is a problem', () async {
    final result = await check([
      paper('37357807', 'coffee decreased FIA', doi: '10.1000/other'),
    ]);

    expect(result.problems.single, endsWith('has the doi 10.1002/ajh.26987'));
  });

  test('a homeopathic label is a problem', () async {
    answers['api.fda.gov'] = () => recorded('homeopathic.json');

    final result =
        await check([label('For the temporary relief of symptoms including:')]);

    expect(result.problems.single, endsWith('has no approval number'));
  });

  test('a label that openFDA does not know is a problem', () async {
    answers['api.fda.gov'] = () => http.Response(
        '{"error":{"code":"NOT_FOUND","message":"No matches found!"}}', 404);

    final result = await check([label('Any')]);

    expect(result.problems.single, endsWith('is not in openFDA'));
  });

  test('services that are down only leave warnings', () async {
    answers = {
      'eutils.ncbi.nlm.nih.gov': () => http.Response('<html>Error', 200),
      'api.fda.gov': () => http.Response('', 503),
    };

    final result = await check([paper('37357807', 'Any'), label('Any')]);

    expect(result.problems, isEmpty);
    expect(result.found, isEmpty);
    expect(result.warnings, [
      startsWith('eutils.ncbi.nlm.nih.gov did not answer'),
      startsWith('api.fda.gov did not answer'),
    ]);
  });

  test('asks again when a service fails once', () async {
    answers['eutils.ncbi.nlm.nih.gov'] = () =>
        requests.length == 1 ? http.Response('', 502) : recorded('pubmed.xml');

    final result = await check([paper('37357807', 'coffee decreased FIA')]);

    expect(result.found, hasLength(1));
    expect(result.warnings, isEmpty);
  });

  test('lists what was checked by hand with its date', () async {
    final result = await check([
      paper('37357807', 'Full text', checkedBy: QuoteCheck.hand),
    ]);

    expect(result.byHand, ['2026-12-31 fact: PubMed 37357807']);
    expect(result.problems, isEmpty);
  });

  test('asks once for all papers and says nothing about who asks', () async {
    await check([
      paper('37357807', 'coffee'),
      paper('37357807', 'water'),
      paper('40057967', 'gout'),
    ]);

    expect(requests.single.url.queryParameters, {
      'db': 'pubmed',
      'retmode': 'xml',
      'id': '37357807,40057967',
    });
    expect(requests.single.headers, isEmpty);
  });
}
