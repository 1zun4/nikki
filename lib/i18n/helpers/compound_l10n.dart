import 'package:decimal/decimal.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/i18n/helpers/ester_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/compound_store.dart';

/// @agent gemini-4-neon
extension DoseUnitL10n on DoseUnit {
  String get localizedName => localizedUnitString(symbol);

  String localizedForCount(Decimal count) =>
      localizedUnitString(symbol, count: count);
}

/// @agent gemini-4-neon
extension CompoundCategoryL10n on CompoundCategory {
  String get localizedName => switch (this) {
        CompoundCategory.hormone => t.compoundCategoryHormones,
        CompoundCategory.vitamin => t.compoundCategoryVitamins,
        CompoundCategory.medicine => t.compoundCategoryMedicines,
        CompoundCategory.library => t.compoundCategoryLibrary,
        CompoundCategory.custom => t.compoundCategoryCustom,
      };
}

/// @agent gemini-4-neon
extension CompoundL10n on Compound {
  String get localizedName => toMolecule().localizedName;

  String? get localizedDisplaySynonym {
    final isGerman = LocaleSettings.currentLocale.languageCode == 'de';
    final candidate = isGerman ? displaySynonymDe : displaySynonymEn;
    if (candidate != null &&
        candidate.trim().toLowerCase() != localizedName.trim().toLowerCase()) {
      return candidate;
    }
    if (isCustom && synonyms.isNotEmpty) {
      final first = synonyms.first.trim();
      if (first.isNotEmpty &&
          first.toLowerCase() != localizedName.trim().toLowerCase()) {
        return first;
      }
    }
    return null;
  }

  String get partsSummary => parts
      .map(
        (part) => [
          if (part.hasAmount)
            '${part.displayAmount} ${localizedUnitString(part.displayUnitSymbol, count: part.displayAmount)}',
          Molecule(name: part.compound, massUnit: part.rawUnit).localizedName,
        ].join(' '),
      )
      .join(', ');

  String? get pickerSubtitle {
    if (parts.isNotEmpty) return partsSummary;
    return localizedDisplaySynonym;
  }
}

final _searchTerms = Expando<({AppLocale locale, List<List<String>> terms})>();

/// @agent claude-opus-5-6
enum NameMatch { start, startOfOtherName, inside }

/// @agent claude-opus-5-6
extension CompoundSearch on Compound {
  NameMatch? matchOf(String query) {
    final words = _wordsOf(query);
    final wanted = words.join();
    if (wanted.isEmpty && query.trim().isNotEmpty) return null;
    final terms = _terms;
    final [shown, ...others] = [for (final term in terms) term.join()];
    if (shown.startsWith(wanted)) return NameMatch.start;
    if (others.any((it) => it.startsWith(wanted))) {
      return NameMatch.startOfOtherName;
    }
    final isInside = wanted.length > 1 &&
        [shown, ...others].any((it) => it.contains(wanted));
    return isInside || words.length > 1 && _hasAll(words)
        ? NameMatch.inside
        : null;
  }

  bool _hasAll(List<String> words) {
    bool areIn(Iterable<String> names) =>
        words.every((word) => names.any((it) => it.startsWith(word)));
    return _terms.any(areIn) ||
        words.every((word) => word.length > 1) &&
            areIn([
              for (final term in _terms) ...[...term, term.join()],
            ]);
  }

  bool isNamed(String query) {
    final wanted = _wordsOf(query).join();
    return wanted.isEmpty
        ? localizedName.trim() == query.trim()
        : [localizedName, key].any((it) => _wordsOf(it).join() == wanted);
  }

  bool get _hasEsters => [KnownMolecules.estradiol, KnownMolecules.testosterone]
      .any((it) => it.normalizedName == key);

  List<List<String>> get _terms {
    final locale = LocaleSettings.currentLocale;
    final known = _searchTerms[this];
    if (known != null && known.locale == locale) return known.terms;
    final terms = [
      for (final name in [
        localizedName,
        key,
        name,
        for (final locale in [AppLocale.en, AppLocale.de])
          if (compoundDisplayNameInLocale(key, locale) case final name?) name,
        ...synonyms,
        if (_hasEsters)
          for (final ester in Ester.values) ...[
            '$localizedName ${ester.localizedName}',
            '$key ${ester.name}',
          ],
      ])
        _wordsOf(name),
    ];
    _searchTerms[this] = (locale: locale, terms: terms);
    return terms;
  }
}

/// @agent claude-opus-5-6
List<String> _wordsOf(String text) => text
    .toLowerCase()
    .replaceAll('β', 'beta')
    .replaceAll('μ', 'µ')
    .replaceAll('+', ' plus')
    .replaceAll(_marks, '')
    .replaceAll(RegExp('ä|ae'), 'a')
    .replaceAll(RegExp('ö|oe'), 'o')
    .replaceAll(RegExp('ü|ue'), 'u')
    .split(_betweenWords)
    .where((word) => word.isNotEmpty)
    .toList();

final _marks = RegExp(r'\p{M}', unicode: true);
final _betweenWords = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
extension MoleculeAmountL10n on Molecule {
  bool get isConvertibleMass => massUnit == 'mg';

  DoseUnit? displayDoseUnit() => isConvertibleMass
      ? activeCompoundFor(this)?.effectiveDisplayUnit ?? DoseUnit.mg
      : null;

  DoseUnit unitFor({DoseUnit? typed}) => typed != null &&
          convertibleUnitsFor(normalizedName, massUnit).contains(typed)
      ? typed
      : displayDoseUnit() ?? DoseUnit.mg;

  String localizedDisplayUnit(
    DosingBasis basis, {
    DoseUnit? unit,
    Decimal? count,
  }) {
    if (basis == DosingBasis.releaseRate) return localizedUnit(basis);
    if (!isConvertibleMass) {
      return localizedUnitString(massUnit, count: count);
    }
    final effective = _safeDisplayUnit(unit ?? displayDoseUnit());
    return localizedUnitString(effective.symbol, count: count);
  }

  Decimal toDisplayAmount(
    Decimal storedAmount,
    DosingBasis basis, {
    DoseUnit? unit,
  }) {
    if (basis == DosingBasis.releaseRate || !isConvertibleMass) {
      return storedAmount;
    }
    final effective = _safeDisplayUnit(unit ?? displayDoseUnit());
    return fromStoredDose(
      storedAmount,
      storedMassUnit: massUnit,
      to: effective,
      compoundKey: normalizedName,
    );
  }

  Decimal toStoredAmount(
    Decimal enteredAmount,
    DosingBasis basis, {
    DoseUnit? unit,
  }) {
    if (basis == DosingBasis.releaseRate || !isConvertibleMass) {
      return enteredAmount;
    }
    final effective = _safeDisplayUnit(unit ?? displayDoseUnit());
    return toStoredDose(
      enteredAmount,
      from: effective,
      storedMassUnit: massUnit,
      compoundKey: normalizedName,
    );
  }

  String localizedAmountNumber(
    Decimal storedAmount,
    DosingBasis basis, {
    DoseUnit? unit,
  }) =>
      '${toDisplayAmount(storedAmount, basis, unit: unit)}';

  String localizedAmount(
    Decimal storedAmount,
    DosingBasis basis, {
    DoseUnit? unit,
  }) {
    final display = toDisplayAmount(
      storedAmount,
      basis,
      unit: unit,
    );
    final unitText = localizedDisplayUnit(
      basis,
      unit: unit,
      count: display,
    );
    return '$display $unitText';
  }

  DoseUnit _safeDisplayUnit(DoseUnit? candidate) {
    final unit = candidate ?? DoseUnit.mg;
    if (unit == DoseUnit.iu && !supportsVitaminDIu(normalizedName)) {
      return DoseUnit.mg;
    }
    if (unit == DoseUnit.pieces) return DoseUnit.mg;
    return unit;
  }
}

/// @agent gemini-4-neon
String localizedUnitString(String unit, {Decimal? count}) {
  switch (unit) {
    case 'mg':
      return t.unitMilligram;
    case 'µg':
      return t.unitMicrogram;
    case 'IU':
      return t.unitIu;
    case 'pieces':
      final n = count == Decimal.one ? 1 : 2;
      return t.unitPieces(count: n);
    case 'µg/day':
      return t.unitMicrogramPerDay;
    default:
      return unit;
  }
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
String? compoundDisplayName(Molecule molecule) {
  final key = molecule.normalizedName;
  final known = _catalogueNameForTranslations(key, t);
  if (known != null) return known;
  final active = activeCompoundByKey(key);
  if (active != null && active.isCustom) return active.name;
  return null;
}

/// @agent gemini-4-neon
String? compoundDisplayNameInLocale(String key, AppLocale locale) {
  final translations = locale.buildSync();
  return _catalogueNameForTranslations(key.trim().toLowerCase(), translations);
}

/// @agent gemini-4-neon
String? _catalogueNameForTranslations(String key, Translations tr) =>
    switch (key) {
      'vitamin d3' => tr.compoundVitaminD3,
      'vitamin a' => tr.compoundVitaminA,
      'beta-carotene' => tr.compoundBetaCarotene,
      'vitamin b1' => tr.compoundVitaminB1,
      'vitamin b2' => tr.compoundVitaminB2,
      'vitamin b3' => tr.compoundVitaminB3,
      'vitamin b6' => tr.compoundVitaminB6,
      'biotin' => tr.compoundBiotin,
      'folate' => tr.compoundFolate,
      'vitamin b12' => tr.compoundVitaminB12,
      'pantothenic acid' => tr.compoundPantothenicAcid,
      'vitamin c' => tr.compoundVitaminC,
      'vitamin e' => tr.compoundVitaminE,
      'vitamin k1' => tr.compoundVitaminK1,
      'vitamin k2' => tr.compoundVitaminK2,
      'iron' => tr.compoundIron,
      'calcium' => tr.compoundCalcium,
      'magnesium' => tr.compoundMagnesium,
      'zinc' => tr.compoundZinc,
      'copper' => tr.compoundCopper,
      'selenium' => tr.compoundSelenium,
      'potassium' => tr.compoundPotassium,
      'chloride' => tr.compoundChloride,
      'phosphorus' => tr.compoundPhosphorus,
      'manganese' => tr.compoundManganese,
      'fluoride' => tr.compoundFluoride,
      'chromium' => tr.compoundChromium,
      'molybdenum' => tr.compoundMolybdenum,
      'iodine' => tr.compoundIodine,
      'omega-3' => tr.compoundOmega3,
      'multivitamin' => tr.compoundMultivitamin,
      'isotretinoin' => tr.compoundIsotretinoin,
      'warfarin' => tr.compoundWarfarin,
      'metformin' => tr.compoundMetformin,
      'levothyroxine' => tr.compoundLevothyroxine,
      'ciprofloxacin' => tr.compoundCiprofloxacin,
      'doxycycline' => tr.compoundDoxycycline,
      'ethinyl estradiol' => tr.compoundEthinylEstradiol,
      'levonorgestrel' => tr.compoundLevonorgestrel,
      'norgestimate' => tr.compoundNorgestimate,
      'glimepiride' => tr.compoundGlimepiride,
      'glipizide' => tr.compoundGlipizide,
      'gliclazide' => tr.compoundGliclazide,
      'glibenclamide' => tr.compoundGlibenclamide,
      'estradiol' => tr.estradiol,
      'progesterone' => tr.progesterone,
      'testosterone' => tr.testosterone,
      'nandrolone' => tr.nandrolone,
      'dihydrotestosterone' => tr.dihydrotestosterone,
      'spironolactone' => tr.spironolactone,
      'cyproterone acetate' => tr.cyproteroneAcetate,
      'leuprorelin acetate' => tr.leuprorelinAcetate,
      'bicalutamide' => tr.bicalutamide,
      'decapeptyl' => tr.decapeptyl,
      'raloxifene' => tr.raloxifene,
      'tamoxifen' => tr.tamoxifen,
      'finasteride' => tr.finasteride,
      'dutasteride' => tr.dutasteride,
      'minoxidil' => tr.minoxidil,
      'pioglitazone' => tr.pioglitazone,
      _ => null,
    };
