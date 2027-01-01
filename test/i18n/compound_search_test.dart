import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/i18n/helpers/compound_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
void main() {
  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  List<String> found(String query) => [
        for (final compound in CompoundCatalogue.all)
          if (compound.matchOf(query) != null) compound.key,
      ];

  for (final language in ['en', 'de']) {
    group('in $language', () {
      setUp(() => LocaleSettings.setLocaleRawSync(language));

      for (final (query, key) in [
        ('BPC 157', 'bpc-157'),
        ('bpc157', 'bpc-157'),
        ('MK677', 'mk-677'),
        ('ibutamoren', 'mk-677'),
        ('PT-141', 'bremelanotide'),
        ('Ozempic', 'semaglutide'),
        ('Semaglutid', 'semaglutide'),
        ('Folsäure', 'folate'),
        ('folsaure', 'folate'),
        ('folic acid', 'folate'),
        ('Eisen', 'iron'),
        ('iron', 'iron'),
        ('Zink', 'zinc'),
        ('Östradiol', 'estradiol'),
        ('Androcur', 'cyproterone acetate'),
        ('Cyproteronacetat', 'cyproterone acetate'),
        ('Wachstumshormon', 'somatropin'),
        ('β-Carotin', 'beta-carotene'),
        ('NAD', 'nad+'),
        ('K2', 'vitamin k2'),
      ]) {
        test('$query finds $key', () => expect(found(query), contains(key)));
      }

      test('a name nobody has finds nothing',
          () => expect(found('moon dust'), isEmpty));
    });
  }

  test('a name that starts with it comes before one that holds it', () {
    final compound = CompoundCatalogue.byName('semaglutide')!;
    expect(compound.matchOf('sema'), NameMatch.start);
    expect(compound.matchOf('weg'), NameMatch.startOfOtherName);
    expect(compound.matchOf('glutid'), NameMatch.inside);
    expect(compound.matchOf('x'), isNull);
  });

  test('a single letter only finds beginnings', () {
    expect(found('z'), contains('zinc'));
    expect(found('z'), isNot(contains('bicalutamide')));
  });

  test('follows the language of the app', () {
    final iron = CompoundCatalogue.byName('iron')!;
    expect(iron.matchOf('eis'), NameMatch.startOfOtherName);
    LocaleSettings.setLocaleRawSync('de');
    expect(iron.matchOf('eis'), NameMatch.start);
  });

  test('an own compound is found by its name and synonyms', () {
    final own = Compound(name: 'Moon dust', synonyms: const ['Lunar mix']);
    expect(own.matchOf('moon'), NameMatch.start);
    expect(own.matchOf('lunar'), NameMatch.startOfOtherName);
    expect(own.isNamed('MOON DUST'), isTrue);
    expect(own.isNamed('moon'), isFalse);
  });
}
