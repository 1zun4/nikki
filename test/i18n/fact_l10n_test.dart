import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/i18n/helpers/fact_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
void main() {
  String label(AppLocale locale, SourceKind kind, {LocalizedText? who}) {
    LocaleSettings.setLocaleSync(locale);
    return FactSource(
      kind: kind,
      who: who,
      name: 'Name',
      pmid: '1',
      euNumber: 'EU/1/22/1685',
      url: 'https://example.org',
      quote: 'Quote',
      checkedBy: QuoteCheck.hand,
      checkedOn: DateTime(2026, 12, 31),
    ).localizedKind;
  }

  tearDown(() => LocaleSettings.setLocaleSync(AppLocale.en));

  final people = LocalizedText(en: '50 adults', de: '50 Erwachsene');
  for (final (kind, who, english, german) in [
    (SourceKind.study, people, 'Study, 50 adults', 'Studie, 50 Erwachsene'),
    (
      SourceKind.review,
      people,
      'Review, 50 adults',
      'Übersichtsarbeit, 50 Erwachsene'
    ),
    (SourceKind.review, null, 'Review', 'Übersichtsarbeit'),
    (
      SourceKind.medicineLabel,
      null,
      'Medicine label, Name',
      'Fachinformation, Name'
    ),
    (SourceKind.guideline, null, 'Guideline, Name', 'Leitlinie, Name'),
    (SourceKind.report, null, 'Report, Name', 'Bericht, Name'),
    (
      SourceKind.communityModel,
      null,
      'Community model, Name',
      'Community-Modell, Name'
    ),
  ]) {
    test('names a source as "$english"', () {
      expect(label(AppLocale.en, kind, who: who), english);
      expect(label(AppLocale.de, kind, who: who), german);
    });
  }

  test('falls back to English where Nikki has no texts', () {
    expect(
        label(AppLocale.fr, SourceKind.study, who: people), 'Study, 50 adults');
  });
}
