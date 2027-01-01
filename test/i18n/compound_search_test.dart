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
        ('Oestradiol', 'estradiol'),
        ('Estradiolvalerat', 'estradiol'),
        ('testosterone enanthate', 'testosterone'),
        ('Progynova', 'estradiol'),
        ('Folsaeure', 'folate'),
        ('Ascorbinsaeure', 'vitamin c'),
        ('Fischoel', 'omega-3'),
        ('O\u0308stradiol', 'estradiol'),
        ('BPC\u2011157', 'bpc-157'),
        ('Ozempic®', 'semaglutide'),
        ('Semaglutide (Ozempic)', 'semaglutide'),
        ('Vit. D', 'vitamin d3'),
        ('K2 MK7', 'vitamin k2'),
        ('NAD plus', 'nad+'),
        ('Melanotan 2', 'melanotan ii'),
        ('CJC 1295 ohne DAC', 'cjc-1295 no dac'),
        ('CJC no dac', 'cjc-1295 no dac'),
      ]) {
        test('$query finds $key', () => expect(found(query), contains(key)));
      }

      test('a name nobody has finds nothing',
          () => expect(found('moon dust'), isEmpty));
    });
  }

  test('one letter finds only names that start with it', () {
    final compound = CompoundCatalogue.byName('semaglutide')!;
    expect(compound.matchOf('s'), NameMatch.start);
    expect(compound.matchOf('u'), isNull);
    expect(compound.matchOf('ut'), NameMatch.inside);
  });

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

  test('signs alone find nothing', () {
    for (final query in ['-', '®', '()']) {
      expect(found(query), isEmpty, reason: query);
    }
    expect(found(''), hasLength(CompoundCatalogue.all.length));
  });

  test('a single letter counts only in the name it stands in', () {
    expect(found('Vit. D'), ['vitamin d3']);
  });

  test('a name of signs only is no other name of signs only', () {
    final own = Compound(name: '💊');
    expect(own.isNamed('💊'), isTrue);
    expect(own.isNamed('🧪'), isFalse);
  });

  test('an own compound is found by its name and synonyms', () {
    final own = Compound(name: 'Moon dust', synonyms: const ['Lunar mix']);
    expect(own.matchOf('moon'), NameMatch.start);
    expect(own.matchOf('lunar'), NameMatch.startOfOtherName);
    expect(own.isNamed('MOON DUST'), isTrue);
    expect(own.isNamed('moon'), isFalse);
  });
}
