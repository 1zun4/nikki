import 'package:mona/services/linked_apps/answer.dart';

const _nutrients = <String, (String, double)>{
  'energy.energy': ('energy_kcal', 1),
  'nutrient.carb': ('carbs_g', 1),
  'nutrient.protein': ('protein_g', 1),
  'nutrient.fat': ('fat_g', 1),
  'nutrient.saturated': ('saturated_fat_g', 1),
  'nutrient.monounsaturated': ('monounsaturated_fat_g', 1),
  'nutrient.polyunsaturated': ('polyunsaturated_fat_g', 1),
  'nutrient.transfat': ('trans_fat_g', 1),
  'nutrient.cholesterol': ('cholesterol_mg', 1e3),
  'nutrient.dietaryfiber': ('fiber_g', 1),
  'nutrient.sugar': ('sugar_g', 1),
  'nutrient.addedsugar': ('added_sugar_g', 1),
  'nutrient.salt': ('salt_g', 1),
  'nutrient.sodium': ('sodium_mg', 1e3),
  'nutrient.water': ('water_g', 1),
  'nutrient.alcohol': ('alcohol_g', 1),
  'vitamin.a': ('vitamin_a_ug', 1e6),
  'vitamin.b1': ('vitamin_b1_mg', 1e3),
  'vitamin.b2': ('vitamin_b2_mg', 1e3),
  'vitamin.b3': ('vitamin_b3_mg', 1e3),
  'vitamin.b5': ('vitamin_b5_mg', 1e3),
  'vitamin.b6': ('vitamin_b6_mg', 1e3),
  'vitamin.b7': ('vitamin_b7_ug', 1e6),
  'vitamin.b11': ('folate_ug', 1e6),
  'vitamin.b12': ('vitamin_b12_ug', 1e6),
  'vitamin.c': ('vitamin_c_mg', 1e3),
  'vitamin.d': ('vitamin_d_ug', 1e6),
  'vitamin.e': ('vitamin_e_mg', 1e3),
  'vitamin.k': ('vitamin_k_ug', 1e6),
  'mineral.calcium': ('calcium_mg', 1e3),
  'mineral.iron': ('iron_mg', 1e3),
  'mineral.magnesium': ('magnesium_mg', 1e3),
  'mineral.phosphorus': ('phosphorus_mg', 1e3),
  'mineral.potassium': ('potassium_mg', 1e3),
  'mineral.zinc': ('zinc_mg', 1e3),
  'mineral.copper': ('copper_mg', 1e3),
  'mineral.manganese': ('manganese_mg', 1e3),
  'mineral.selenium': ('selenium_ug', 1e6),
  'mineral.iodine': ('iodine_ug', 1e6),
  'mineral.chlorine': ('chlorine_mg', 1e3),
  'mineral.sulfur': ('sulfur_mg', 1e3),
  'mineral.fluoride': ('fluoride_mg', 1e3),
  'mineral.fluorine': ('fluorine_mg', 1e3),
  'mineral.biotin': ('biotin_ug', 1e6),
  'mineral.choline': ('choline_mg', 1e3),
  'mineral.chrome': ('chromium_mg', 1e3),
  'mineral.cobalt': ('cobalt_ug', 1e6),
  'mineral.molybdenum': ('molybdenum_ug', 1e6),
  'mineral.boron': ('boron_mg', 1e3),
  'mineral.silicon': ('silicon_mg', 1e3),
  'mineral.arsenic': ('arsenic_ug', 1e6),
  'mineral.rubidium': ('rubidium_ug', 1e6),
  'mineral.tin': ('tin_mg', 1e3),
  'mineral.vanadium': ('vanadium_ug', 1e6),
};

final nutrientColumns = {
  for (final (column, _) in _nutrients.values) column,
};

/// @agent claude-opus-5-6
Map<String, double> nutrientsIn(Object? raw, Sieve sieve) => {
      if (raw is Map<String, Object?>)
        for (final MapEntry(key: name, value: (column, factor))
            in _nutrients.entries)
          if (sieve.number(raw[name]) case final value?) column: value * factor,
    };

/// @agent claude-opus-5-6
Map<String, double> timesEaten(Map<String, double> nutrients, double amount) =>
    nutrients.map((column, value) => MapEntry(column, rounded(value * amount)));

/// @agent claude-opus-5-6
double rounded(double value) => double.parse(value.toStringAsFixed(4));
