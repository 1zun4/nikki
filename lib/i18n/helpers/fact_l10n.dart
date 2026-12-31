import 'package:mona/data/model/fact.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension LocalizedTextL10n on LocalizedText {
  String get localized =>
      LocaleSettings.currentLocale == AppLocale.de ? de : en;
}

/// @agent claude-opus-5-6
extension FactSourceL10n on FactSource {
  String get localizedKind => switch (kind) {
        SourceKind.study => t.sourceStudy(who: who!.localized),
        SourceKind.review when who != null =>
          t.sourceReviewOf(who: who!.localized),
        SourceKind.review => t.sourceReview,
        SourceKind.medicineLabel => t.sourceMedicineLabel(name: name!),
        SourceKind.guideline => t.sourceGuideline(name: name!),
        SourceKind.report => t.sourceReport(name: name!),
        SourceKind.communityModel => t.sourceCommunityModel(name: name!),
      };
}

/// @agent gemini-4-neon
extension FactLabelL10n on Fact {
  String localizedLabel({FactTopic? topic}) =>
      _factLabels[id]?.call() ?? topic?.title.localized ?? id;
}

final Map<String, String Function()> _factLabels = {
  'vitamin_d3_fat_peak': () => t.factLabelVitaminD3FatPeak,
  'vitamin_d3_fat_25_oh_d': () => t.factLabelVitaminD3Fat25OhD,
  'vitamin_d3_units': () => t.factLabelVitaminD3Units,
  'vitamin_a_units': () => t.factLabelVitaminAUnits,
  'beta_carotene_fat': () => t.factLabelBetaCaroteneFat,
  'vitamin_a_isotretinoin': () => t.factLabelVitaminAIsotretinoin,
  'vitamin_b1_dose_limit': () => t.factLabelVitaminB1DoseLimit,
  'vitamin_b2_dose_limit': () => t.factLabelVitaminB2DoseLimit,
  'vitamin_b3_flushing': () => t.factLabelVitaminB3Flushing,
  'vitamin_b12_dose_limit': () => t.factLabelVitaminB12DoseLimit,
  'vitamin_b12_metformin': () => t.factLabelVitaminB12Metformin,
  'biotin_lab_tests': () => t.factLabelBiotinLabTests,
  'biotin_estradiol_testosterone': () => t.factLabelBiotinEstradiolTestosterone,
  'folate_empty_stomach': () => t.factLabelFolateEmptyStomach,
  'vitamin_c_dose_limit': () => t.factLabelVitaminCDoseLimit,
  'vitamin_e_units': () => t.factLabelVitaminEUnits,
  'vitamin_e_fat': () => t.factLabelVitaminEFat,
  'vitamin_k_fat': () => t.factLabelVitaminKFat,
  'vitamin_k_warfarin': () => t.factLabelVitaminKWarfarin,
  'iron_coffee': () => t.factLabelIronCoffee,
  'iron_tea_timing': () => t.factLabelIronTeaTiming,
  'iron_multivitamin_meal': () => t.factLabelIronMultivitaminMeal,
  'iron_calcium_supplement': () => t.factLabelIronCalciumSupplement,
  'iron_calcium_daily': () => t.factLabelIronCalciumDaily,
  'iron_alternate_day': () => t.factLabelIronAlternateDay,
  'iron_vitamin_c': () => t.factLabelIronVitaminC,
  'calcium_dose_limit': () => t.factLabelCalciumDoseLimit,
  'calcium_carbonate_citrate_meal': () =>
      t.factLabelCalciumCarbonateCitrateMeal,
  'calcium_magnesium': () => t.factLabelCalciumMagnesium,
  'magnesium_split_doses': () => t.factLabelMagnesiumSplitDoses,
  'magnesium_meal': () => t.factLabelMagnesiumMeal,
  'zinc_milk': () => t.factLabelZincMilk,
  'zinc_iron': () => t.factLabelZincIron,
  'zinc_copper': () => t.factLabelZincCopper,
  'selenium_selenite_vitamin_c': () => t.factLabelSeleniumSeleniteVitaminC,
  'potassium_spironolactone': () => t.factLabelPotassiumSpironolactone,
  'potassium_meal': () => t.factLabelPotassiumMeal,
  'omega_3_fat_form': () => t.factLabelOmega3FatForm,
  'omega_3_bleeding': () => t.factLabelOmega3Bleeding,
  'multivitamin_meal_b12_folate': () => t.factLabelMultivitaminMealB12Folate,
  'levothyroxine_iron': () => t.factLabelLevothyroxineIron,
  'levothyroxine_calcium': () => t.factLabelLevothyroxineCalcium,
  'levothyroxine_magnesium': () => t.factLabelLevothyroxineMagnesium,
  'antibiotics_minerals': () => t.factLabelAntibioticsMinerals,
  'antibiotics_iron_multivitamin': () => t.factLabelAntibioticsIronMultivitamin,
  'tirzepatide_oral_medicines': () => t.factLabelTirzepatideOralMedicines,
  'tirzepatide_half_life': () => t.factLabelTirzepatideHalfLife,
  'igf1_oral_estrogen': () => t.factLabelIgf1OralEstrogen,
  'igf1_trans_women': () => t.factLabelIgf1TransWomen,
  'igf1_patches': () => t.factLabelIgf1Patches,
};
