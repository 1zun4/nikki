import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/molecule.dart';

/// @agent gemini-4-neon
abstract final class CompoundCatalogue {
  static final List<Compound> hormones = [
    for (final molecule in KnownMolecules.all)
      Compound.fromMolecule(molecule, category: CompoundCategory.hormone),
  ];

  static final List<Compound> vitamins = [
    Compound(
      name: 'vitamin d3',
      synonyms: const ['Cholecalciferol', 'Vitamin D', 'D3'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.ug,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'vitamin a',
      synonyms: const ['Retinol'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.ug,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'beta-carotene',
      synonyms: const ['Beta-Carotin', 'β-Carotene', 'Provitamin A'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.ug,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'vitamin b1',
      synonyms: const ['Thiamine', 'Thiamin', 'B1'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'vitamin b2',
      synonyms: const ['Riboflavin', 'B2'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'vitamin b3',
      synonyms: const [
        'Niacin',
        'Nicotinic acid',
        'Nicotinamide',
        'Niacinamide',
        'B3',
      ],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'biotin',
      synonyms: const ['Vitamin B7', 'B7', 'Vitamin H'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.ug,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'folate',
      synonyms: const [
        'Folic acid',
        'Folsäure',
        'Folat',
        'Vitamin B9',
        'B9',
        'Methylfolate',
      ],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.ug,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'vitamin b12',
      synonyms: const [
        'Cobalamin',
        'Cyanocobalamin',
        'Methylcobalamin',
        'Hydroxocobalamin',
        'B12',
      ],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.ug,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'vitamin c',
      synonyms: const ['Ascorbic acid', 'Ascorbinsäure', 'Ascorbate'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'vitamin e',
      synonyms: const [
        'Alpha-tocopherol',
        'RRR-alpha-tocopherol',
        'all-rac-alpha-tocopherol',
      ],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'vitamin k1',
      synonyms: const ['Phylloquinone', 'K1'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.ug,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'vitamin k2',
      synonyms: const ['Menaquinone', 'MK-7', 'MK-4', 'K2'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.ug,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'iron',
      synonyms: const [
        'Eisen',
        'Ferrous sulfate',
        'Ferrous bisglycinate',
        'Ferrous fumarate',
        'Fe',
      ],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'calcium',
      synonyms: const ['Kalzium', 'Calcium carbonate', 'Calcium citrate', 'Ca'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'magnesium',
      synonyms: const [
        'Magnesium citrate',
        'Magnesium glycinate',
        'Magnesium oxide',
        'Mg',
      ],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'zinc',
      synonyms: const [
        'Zink',
        'Zinc picolinate',
        'Zinc gluconate',
        'Zinc citrate',
        'Zn',
      ],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'selenium',
      synonyms: const ['Selen', 'Sodium selenite', 'Selenomethionine', 'Se'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.ug,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'potassium',
      synonyms: const [
        'Kalium',
        'Potassium chloride',
        'Potassium citrate',
        'K',
      ],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'omega-3',
      synonyms: const ['Fish oil', 'Fischöl', 'EPA', 'DHA'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.vitamin,
    ),
    Compound(
      name: 'multivitamin',
      synonyms: const ['A-Z', 'Multivitamins', 'A-Z tablets', 'A-Z Tabletten'],
      storedUnit: DoseUnit.pieces,
      displayUnit: DoseUnit.pieces,
      category: CompoundCategory.vitamin,
    ),
  ];

  static final List<Compound> medicines = [
    Compound(
      name: 'isotretinoin',
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.medicine,
    ),
    Compound(
      name: 'warfarin',
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.medicine,
    ),
    Compound(
      name: 'metformin',
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.medicine,
    ),
    Compound(
      name: 'levothyroxine',
      synonyms: const ['L-Thyroxine', 'L-Thyroxin', 'Levothyroxin', 'T4'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.ug,
      category: CompoundCategory.medicine,
    ),
    Compound(
      name: 'ciprofloxacin',
      synonyms: const ['Cipro'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.medicine,
    ),
    Compound(
      name: 'doxycycline',
      synonyms: const ['Doxycyclin'],
      storedUnit: DoseUnit.mg,
      displayUnit: DoseUnit.mg,
      category: CompoundCategory.medicine,
    ),
  ];

  static final List<Compound> library = [
    _lib('Adamax'),
    _lib('Cerebrolysin'),
    _lib('Cortagen'),
    _lib('Dihexa'),
    _lib('DSIP'),
    _lib('FGL'),
    _lib('N-Acetyl Selank'),
    _lib('N-Acetyl Semax'),
    _lib('P21'),
    _lib('PE-22-28'),
    _lib('Pinealon', ['EDR']),
    _lib('Selank'),
    _lib('Semax'),
    _lib('Semax + Selank'),
    _lib('AHK-Cu'),
    _lib('GHK-Cu'),
    _lib('Glutathione', ['Glutathion', 'GSH']),
    _lib('Melanotan I', ['MT-1', 'Afamelanotide']),
    _lib('Melanotan II', ['MT-2']),
    _lib('SNAP-8'),
    _lib('CJC-1295 (DAC)'),
    _lib('CJC-1295 (no DAC)', ['Modified GRF 1-29', 'Mod GRF 1-29']),
    _lib('CJC-1295 (no DAC) + Ipamorelin'),
    _lib('CJC-1295 (no DAC) + Ipamorelin + Tesamorelin'),
    _lib('GHRP-2', ['Pralmorelin']),
    _lib('GHRP-6'),
    _lib('Hexarelin'),
    _lib('IGF-1 LR3'),
    _lib('Ipamorelin'),
    _lib('MK-677', ['Ibutamoren']),
    _lib('PEG-MGF'),
    _lib('Sermorelin'),
    _lib('Tesamorelin'),
    _lib('Tesamorelin + Ipamorelin'),
    _lib('ARA-290', ['Cibinetide']),
    _lib('BPC-157'),
    _lib('BPC-157 + KPV'),
    _lib('BPC-157 + TB-500', ['Wolverine', 'Wolverine Stack']),
    _lib('Cartalax'),
    _lib('GHK-Cu + BPC-157'),
    _lib('GHK-Cu + KPV'),
    _lib('GLOW'),
    _lib('KLOW'),
    _lib('KPV'),
    _lib('Larazotide'),
    _lib('LL-37'),
    _lib('Pentosan Polysulfate', ['PPS']),
    _lib('TB-500', ['Thymosin Beta-4']),
    _lib('Thymosin Alpha-1', ['Thymalfasin', 'Tα1']),
    _lib('VIP', ['Vasoactive intestinal peptide']),
    _lib('Epithalon', ['Epitalon']),
    _lib('Epithalon + MOTS-c'),
    _lib('FOXO4-DRI'),
    _lib('Humanin'),
    _lib('MOTS-c'),
    _lib('NAD+'),
    _lib('Rapamycin', ['Sirolimus']),
    _lib('SS-31', ['Elamipretide']),
    _lib('5-Amino-1MQ'),
    _lib('AOD-9604'),
    _lib('Cagrilintide'),
    _lib('Cagrilintide + Semaglutide', ['CagriSema']),
    _lib('Dulaglutide', ['Dulaglutid']),
    _lib('Eloralintide'),
    _lib('Liraglutide', ['Liraglutid']),
    _lib('Mazdutide'),
    _lib('Retatrutide'),
    _lib('Retatrutide + Cagrilintide'),
    _lib('Semaglutide', ['Semaglutid']),
    _lib('Survodutide'),
    _lib('Tesofensine'),
    _lib('Tirzepatide', ['Tirzepatid'], 'tirzepatide_half_life'),
    _lib('Tirzepatide + BPC-157'),
    _lib('Gonadorelin', ['GnRH']),
    _lib('Kisspeptin-10'),
    _lib('Oxytocin'),
    _lib('Prostamax'),
    _lib('PT-141', ['Bremelanotide']),
    _lib('PT-141 + Oxytocin'),
  ];

  static final List<Compound> all = [
    ...hormones,
    ...vitamins,
    ...medicines,
    ...library,
  ];

  static final Map<String, Compound> byNormalizedName = {
    for (final compound in all) compound.normalizedName: compound,
  };

  static Compound? byName(String name) =>
      byNormalizedName[name.trim().toLowerCase()];

  static bool contains(String normalizedName) =>
      byNormalizedName.containsKey(normalizedName.trim().toLowerCase());

  static final Set<String> monaMoleculeNames = {
    for (final molecule in KnownMolecules.all) molecule.normalizedName,
  };

  static Compound _lib(
    String name, [
    List<String> synonyms = const [],
    String? halfLifeFactId,
  ]) =>
      Compound(
        name: name,
        synonyms: synonyms,
        storedUnit: DoseUnit.mg,
        displayUnit: DoseUnit.mg,
        halfLifeFactId: halfLifeFactId,
        category: CompoundCategory.library,
      );
}
