import 'package:decimal/decimal.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/molecule.dart';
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
        (part) =>
            '${part.displayAmount} ${localizedUnitString(part.displayUnitSymbol, count: part.displayAmount)} '
            '${Molecule(name: part.compound, massUnit: part.rawUnit).localizedName}',
      )
      .join(', ');

  String? get pickerSubtitle {
    if (parts.isNotEmpty) return partsSummary;
    return localizedDisplaySynonym;
  }
}

/// @agent gemini-4-neon
extension MoleculeAmountL10n on Molecule {
  bool get isConvertibleMass => massUnit == 'mg';

  DoseUnit? displayDoseUnit({Compound? compound}) {
    if (!isConvertibleMass) return null;
    final c = compound ?? activeCompoundFor(this);
    if (c != null) return c.effectiveDisplayUnit;
    return DoseUnit.mg;
  }

  String localizedDisplayUnit(
    DosingBasis basis, {
    DoseUnit? unit,
    Compound? compound,
    Decimal? count,
  }) {
    if (basis == DosingBasis.releaseRate) return localizedUnit(basis);
    if (!isConvertibleMass) {
      return localizedUnitString(massUnit, count: count);
    }
    final effective =
        _safeDisplayUnit(unit ?? displayDoseUnit(compound: compound));
    return localizedUnitString(effective.symbol, count: count);
  }

  Decimal toDisplayAmount(
    Decimal storedAmount,
    DosingBasis basis, {
    DoseUnit? unit,
    Compound? compound,
  }) {
    if (basis == DosingBasis.releaseRate || !isConvertibleMass) {
      return storedAmount;
    }
    final effective =
        _safeDisplayUnit(unit ?? displayDoseUnit(compound: compound));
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
    Compound? compound,
  }) {
    if (basis == DosingBasis.releaseRate || !isConvertibleMass) {
      return enteredAmount;
    }
    final effective =
        _safeDisplayUnit(unit ?? displayDoseUnit(compound: compound));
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
    Compound? compound,
  }) =>
      '${toDisplayAmount(storedAmount, basis, unit: unit, compound: compound)}';

  String localizedAmount(
    Decimal storedAmount,
    DosingBasis basis, {
    DoseUnit? unit,
    Compound? compound,
  }) {
    final display = toDisplayAmount(
      storedAmount,
      basis,
      unit: unit,
      compound: compound,
    );
    final unitText = localizedDisplayUnit(
      basis,
      unit: unit,
      compound: compound,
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
String? compoundDisplayName(Molecule molecule) {
  final key = molecule.normalizedName;
  final known = _catalogueDisplayNames[key];
  if (known != null) return known();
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

final Map<String, String Function()> _catalogueDisplayNames = {
  'vitamin d3': () => t.compoundVitaminD3,
  'vitamin a': () => t.compoundVitaminA,
  'beta-carotene': () => t.compoundBetaCarotene,
  'vitamin b1': () => t.compoundVitaminB1,
  'vitamin b2': () => t.compoundVitaminB2,
  'vitamin b3': () => t.compoundVitaminB3,
  'vitamin b6': () => t.compoundVitaminB6,
  'biotin': () => t.compoundBiotin,
  'folate': () => t.compoundFolate,
  'vitamin b12': () => t.compoundVitaminB12,
  'pantothenic acid': () => t.compoundPantothenicAcid,
  'vitamin c': () => t.compoundVitaminC,
  'vitamin e': () => t.compoundVitaminE,
  'vitamin k1': () => t.compoundVitaminK1,
  'vitamin k2': () => t.compoundVitaminK2,
  'iron': () => t.compoundIron,
  'calcium': () => t.compoundCalcium,
  'magnesium': () => t.compoundMagnesium,
  'zinc': () => t.compoundZinc,
  'copper': () => t.compoundCopper,
  'selenium': () => t.compoundSelenium,
  'potassium': () => t.compoundPotassium,
  'chloride': () => t.compoundChloride,
  'phosphorus': () => t.compoundPhosphorus,
  'manganese': () => t.compoundManganese,
  'fluoride': () => t.compoundFluoride,
  'chromium': () => t.compoundChromium,
  'molybdenum': () => t.compoundMolybdenum,
  'iodine': () => t.compoundIodine,
  'omega-3': () => t.compoundOmega3,
  'multivitamin': () => t.compoundMultivitamin,
  'isotretinoin': () => t.compoundIsotretinoin,
  'warfarin': () => t.compoundWarfarin,
  'metformin': () => t.compoundMetformin,
  'levothyroxine': () => t.compoundLevothyroxine,
  'ciprofloxacin': () => t.compoundCiprofloxacin,
  'doxycycline': () => t.compoundDoxycycline,
};
