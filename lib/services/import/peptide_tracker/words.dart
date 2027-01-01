import 'package:decimal/decimal.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/util/fractions.dart';

const _weekdays = ['mo', 'tu', 'we', 'th', 'fr', 'sa', 'su'];
const _pieces = {
  'capsule',
  'capsules',
  'tablet',
  'tablets',
  'pill',
  'pills',
  'piece',
  'pieces',
  'click',
  'clicks',
  'spray',
  'sprays',
};

/// @agent claude-opus-5-6
int? weekdayFrom(String word) {
  if (word.length < 2) return null;
  final index = _weekdays.indexOf(word.substring(0, 2).toLowerCase());
  return index < 0 ? null : index + 1;
}

/// @agent claude-opus-5-6
(AdministrationRoute, InjectionType?)? routeFrom(String word) {
  final words = word.toLowerCase();
  bool has(String part) => words.contains(part);
  if (has('intranasal') || has('nasal')) {
    return (AdministrationRoute.intranasal, null);
  }
  if (has('subcut') || has('sub-q') || has('subq')) {
    return (AdministrationRoute.injection, InjectionType.subcutaneous);
  }
  if (has('intramuscular')) {
    return (AdministrationRoute.injection, InjectionType.intramuscular);
  }
  if (has('intravenous')) {
    return (AdministrationRoute.injection, InjectionType.intravenous);
  }
  if (has('inject')) return (AdministrationRoute.injection, null);
  if (has('sublingual')) return (AdministrationRoute.sublingual, null);
  if (has('oral') || has('capsule') || has('tablet')) {
    return (AdministrationRoute.oral, null);
  }
  if (has('patch')) return (AdministrationRoute.patch, null);
  if (has('topical') || has('cream') || has('gel')) {
    return (AdministrationRoute.gel, null);
  }
  if (has('suppositor')) return (AdministrationRoute.suppository, null);
  return null;
}

/// @agent claude-opus-5-6
({Molecule molecule, Ester? ester}) compoundFrom(String name, String massUnit) {
  final known = CompoundCatalogue.byName(name);
  if (known == null) {
    final words = name.trim().toLowerCase();
    for (final ester in Ester.values) {
      if (ester == Ester.cypionateSuspension) continue;
      for (final hormone in [
        KnownMolecules.testosterone,
        KnownMolecules.estradiol,
      ]) {
        if (massUnit == hormone.massUnit &&
            words == '${hormone.name} ${ester.name}') {
          return (molecule: hormone, ester: ester);
        }
      }
    }
  }
  return (
    molecule: switch (known) {
      final compound? when compound.rawUnit == massUnit =>
        compound.toMolecule(),
      final compound? =>
        Molecule(name: compound.moleculeName, massUnit: massUnit),
      null => Molecule(name: name.trim(), massUnit: massUnit),
    },
    ester: null,
  );
}

/// @agent claude-opus-5-6
(Decimal, String) storedAmount(Decimal amount, String unit, String compound) {
  final word = unit.trim();
  if (_pieces.contains(word.toLowerCase())) return (amount, 'pieces');
  return switch (word.toLowerCase()) {
    'mg' => (amount, 'mg'),
    'mcg' || 'ug' || 'µg' || 'μg' => (amount.shift(-3), 'mg'),
    'g' => (amount.shift(3), 'mg'),
    'iu' when supportsVitaminDIu(compound.trim().toLowerCase()) => (
        toStoredDose(
          amount,
          from: DoseUnit.iu,
          storedMassUnit: 'mg',
          compoundKey: compound.trim().toLowerCase(),
        ),
        'mg',
      ),
    'iu' => (amount, 'IU'),
    _ => (amount, word),
  };
}

/// @agent claude-opus-5-6
bool isPieces(String unit) => _pieces.contains(unit.trim().toLowerCase());

/// @agent claude-opus-5-6
Placement placementFrom(String site) => switch (site.toLowerCase()) {
      'left thigh' => const PresetPlacement(PlacementPreset.leftThigh),
      'right thigh' => const PresetPlacement(PlacementPreset.rightThigh),
      'left arm' => const PresetPlacement(PlacementPreset.leftArm),
      'right arm' => const PresetPlacement(PlacementPreset.rightArm),
      'left buttock' => const PresetPlacement(PlacementPreset.leftButtock),
      'right buttock' => const PresetPlacement(PlacementPreset.rightButtock),
      'left abdomen' => const PresetPlacement(PlacementPreset.leftAbdomen),
      'right abdomen' => const PresetPlacement(PlacementPreset.rightAbdomen),
      _ => CustomPlacement(site),
    };

/// @agent claude-opus-5-6
SyringeSize? syringeFrom(Decimal volume) {
  for (final size in SyringeSize.values) {
    if (size.volume.stored == volume) return size;
  }
  return null;
}
