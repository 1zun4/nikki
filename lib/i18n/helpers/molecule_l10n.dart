// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:decimal/decimal.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/i18n/helpers/ester_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/compound_store.dart';

extension MoleculeL10n on Molecule {
  String get localizedName => _KnownMoleculeDisplayNames.resolve(this);

  String localizedNameWithEster(Ester? ester) {
    if (ester == null) {
      return localizedName;
    }
    final compound = _compoundMedicationDisplayName(this, ester);
    return compound ?? '$localizedName ${ester.localizedName}';
  }

  String localizedUnit(DosingBasis basis) => switch (basis) {
        DosingBasis.mass => localizedUnitString(massUnit),
        DosingBasis.releaseRate => localizedUnitString(rateUnit ?? massUnit),
      };
}

/// @agent gemini-4-neon
extension DoseUnitL10n on DoseUnit {
  String get localizedName => localizedUnitString(symbol);
}

/// @agent gemini-4-neon
extension IuFormL10n on IuForm {
  String get localizedName => switch (this) {
        IuForm.vitaminD => t.iuFormVitaminD,
        IuForm.vitaminARetinol => t.iuFormVitaminARetinol,
        IuForm.vitaminADietaryBetaCarotene => t.iuFormVitaminADietary,
        IuForm.vitaminENatural => t.iuFormVitaminENatural,
        IuForm.vitaminESynthetic => t.iuFormVitaminESynthetic,
      };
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
extension MoleculeAmountL10n on Molecule {
  DoseUnit storedDoseUnit({Compound? compound}) {
    final c = compound ?? activeCompoundFor(this);
    if (c != null) return c.storedUnit;
    final parsed = DoseUnit.fromSymbol(massUnit);
    return parsed == null || !parsed.isStoredUnit ? DoseUnit.mg : parsed;
  }

  DoseUnit displayDoseUnit({Compound? compound}) {
    final c = compound ?? activeCompoundFor(this);
    if (c != null) return c.displayUnit;
    return DoseUnit.fromSymbol(massUnit) ?? DoseUnit.mg;
  }

  IuForm? displayIuForm({Compound? compound}) {
    final c = compound ?? activeCompoundFor(this);
    if (c?.iuForm != null) return c!.iuForm;
    final forms = iuFormsFor(normalizedName);
    return forms.length == 1 ? forms.single : null;
  }

  String localizedDisplayUnit(
    DosingBasis basis, {
    DoseUnit? unit,
    IuForm? iuForm,
    Compound? compound,
  }) {
    if (basis == DosingBasis.releaseRate) return localizedUnit(basis);
    final stored = storedDoseUnit(compound: compound);
    final effectiveUnit = unit ?? displayDoseUnit(compound: compound);
    final effectiveForm = iuForm ?? displayIuForm(compound: compound);
    if (effectiveUnit == DoseUnit.iu &&
        stored == DoseUnit.mg &&
        effectiveForm == null) {
      return stored.localizedName;
    }
    return effectiveUnit.localizedName;
  }

  Decimal toDisplayAmount(
    Decimal storedAmount,
    DosingBasis basis, {
    DoseUnit? unit,
    IuForm? iuForm,
    Compound? compound,
  }) {
    if (basis == DosingBasis.releaseRate) return storedAmount;
    final stored = storedDoseUnit(compound: compound);
    final effectiveUnit = unit ?? displayDoseUnit(compound: compound);
    final effectiveForm = iuForm ?? displayIuForm(compound: compound);
    if (effectiveUnit == DoseUnit.iu &&
        stored == DoseUnit.mg &&
        effectiveForm == null) {
      return storedAmount;
    }
    return fromStoredDose(
      storedAmount,
      stored: stored,
      to: effectiveUnit,
      iuForm: effectiveForm,
    );
  }

  Decimal toStoredAmount(
    Decimal enteredAmount,
    DosingBasis basis, {
    DoseUnit? unit,
    IuForm? iuForm,
    Compound? compound,
  }) {
    if (basis == DosingBasis.releaseRate) return enteredAmount;
    final stored = storedDoseUnit(compound: compound);
    final effectiveUnit = unit ?? displayDoseUnit(compound: compound);
    final effectiveForm = iuForm ?? displayIuForm(compound: compound);
    return toStoredDose(
      enteredAmount,
      from: effectiveUnit,
      stored: stored,
      iuForm: effectiveForm,
    );
  }

  String localizedAmountNumber(
    Decimal storedAmount,
    DosingBasis basis, {
    DoseUnit? unit,
    IuForm? iuForm,
    Compound? compound,
  }) =>
      '${toDisplayAmount(storedAmount, basis, unit: unit, iuForm: iuForm, compound: compound)}';

  String localizedAmount(
    Decimal storedAmount,
    DosingBasis basis, {
    DoseUnit? unit,
    IuForm? iuForm,
    Compound? compound,
  }) {
    final number = localizedAmountNumber(
      storedAmount,
      basis,
      unit: unit,
      iuForm: iuForm,
      compound: compound,
    );
    final unitText = localizedDisplayUnit(
      basis,
      unit: unit,
      iuForm: iuForm,
      compound: compound,
    );
    return '$number $unitText';
  }
}

/// @agent gemini-4-neon
String localizedUnitString(String unit) {
  switch (unit) {
    case 'mg':
      return t.unitMilligram;
    case 'µg':
      return t.unitMicrogram;
    case 'IU':
      return t.unitIu;
    case 'pieces':
      return t.unitPieces;
    case 'µg/day':
      return t.unitMicrogramPerDay;
    default:
      return unit;
  }
}

String? _compoundMedicationDisplayName(Molecule molecule, Ester ester) {
  if (molecule == KnownMolecules.estradiol) {
    switch (ester.name) {
      case 'enanthate':
        return t.medicationEstradiolEnanthate;
      case 'valerate':
        return t.medicationEstradiolValerate;
      case 'cypionate':
        return t.medicationEstradiolCypionate;
      case 'undecylate':
        return t.medicationEstradiolUndecylate;
      case 'benzoate':
        return t.medicationEstradiolBenzoate;
      case 'cypionate suspension':
        return t.medicationEstradiolCypionateSuspension;
      default:
        return null;
    }
  }

  if (molecule == KnownMolecules.testosterone) {
    switch (ester.name) {
      case 'enanthate':
        return t.medicationTestosteroneEnanthate;
      case 'valerate':
        return t.medicationTestosteroneValerate;
      case 'cypionate':
        return t.medicationTestosteroneCypionate;
      case 'undecylate':
        return t.medicationTestosteroneUndecylate;
      case 'benzoate':
        return t.medicationTestosteroneBenzoate;
      case 'cypionate suspension':
        return t.medicationTestosteroneCypionateSuspension;
      default:
        return null;
    }
  }

  return null;
}

/// @agent gemini-4-neon
abstract final class _KnownMoleculeDisplayNames {
  static final Map<String, String Function()> _labelsByNormalizedName = {
    KnownMolecules.estradiol.normalizedName: () => t.estradiol,
    KnownMolecules.progesterone.normalizedName: () => t.progesterone,
    KnownMolecules.testosterone.normalizedName: () => t.testosterone,
    KnownMolecules.nandrolone.normalizedName: () => t.nandrolone,
    KnownMolecules.dihydrotestosterone.normalizedName: () =>
        t.dihydrotestosterone,
    KnownMolecules.spironolactone.normalizedName: () => t.spironolactone,
    KnownMolecules.cyproteroneAcetate.normalizedName: () =>
        t.cyproteroneAcetate,
    KnownMolecules.leuprorelinAcetate.normalizedName: () =>
        t.leuprorelinAcetate,
    KnownMolecules.bicalutamide.normalizedName: () => t.bicalutamide,
    KnownMolecules.decapeptyl.normalizedName: () => t.decapeptyl,
    KnownMolecules.raloxifene.normalizedName: () => t.raloxifene,
    KnownMolecules.tamoxifen.normalizedName: () => t.tamoxifen,
    KnownMolecules.finasteride.normalizedName: () => t.finasteride,
    KnownMolecules.dutasteride.normalizedName: () => t.dutasteride,
    KnownMolecules.minoxidil.normalizedName: () => t.minoxidil,
    KnownMolecules.pioglitazone.normalizedName: () => t.pioglitazone,
    'vitamin d3': () => t.compoundVitaminD3,
    'vitamin a': () => t.compoundVitaminA,
    'beta-carotene': () => t.compoundBetaCarotene,
    'vitamin b1': () => t.compoundVitaminB1,
    'vitamin b2': () => t.compoundVitaminB2,
    'vitamin b3': () => t.compoundVitaminB3,
    'biotin': () => t.compoundBiotin,
    'folate': () => t.compoundFolate,
    'vitamin b12': () => t.compoundVitaminB12,
    'vitamin c': () => t.compoundVitaminC,
    'vitamin e': () => t.compoundVitaminE,
    'vitamin k1': () => t.compoundVitaminK1,
    'vitamin k2': () => t.compoundVitaminK2,
    'iron': () => t.compoundIron,
    'calcium': () => t.compoundCalcium,
    'magnesium': () => t.compoundMagnesium,
    'zinc': () => t.compoundZinc,
    'selenium': () => t.compoundSelenium,
    'potassium': () => t.compoundPotassium,
    'omega-3': () => t.compoundOmega3,
    'multivitamin': () => t.compoundMultivitamin,
    'isotretinoin': () => t.compoundIsotretinoin,
    'warfarin': () => t.compoundWarfarin,
    'metformin': () => t.compoundMetformin,
    'levothyroxine': () => t.compoundLevothyroxine,
    'ciprofloxacin': () => t.compoundCiprofloxacin,
    'doxycycline': () => t.compoundDoxycycline,
  };

  static String resolve(Molecule molecule) {
    final labelBuilder = _labelsByNormalizedName[molecule.normalizedName];
    if (labelBuilder != null) {
      return labelBuilder();
    }
    final n = molecule.name;
    return n[0].toUpperCase() + n.substring(1);
  }
}
