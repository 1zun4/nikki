import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/half_life.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/util/ids.dart';

/// @agent gemini-4-neon
enum DoseUnit {
  mg('mg'),
  ug('µg'),
  iu('IU'),
  pieces('pieces');

  const DoseUnit(this.symbol);

  final String symbol;

  String get storedSymbol => this == DoseUnit.ug ? 'mg' : symbol;

  static DoseUnit? fromSymbol(String? raw) => switch (raw?.trim()) {
        'mg' => DoseUnit.mg,
        'µg' || 'μg' || 'ug' || 'mcg' => DoseUnit.ug,
        'IU' || 'iu' || 'IE' => DoseUnit.iu,
        'pieces' => DoseUnit.pieces,
        _ => null,
      };
}

const vitaminDUnitsFactId = 'vitamin_d3_units';

final Decimal vitaminDMgPerIu = Decimal.parse('0.000025');
final Decimal _thousandDecimal = Decimal.fromInt(1000);

/// @agent gemini-4-neon
bool supportsVitaminDIu(String compoundKey) =>
    compoundKey.trim().toLowerCase() == 'vitamin d3';

/// @agent gemini-4-neon
List<DoseUnit> convertibleUnitsFor(String compoundKey, String storedMassUnit) {
  if (storedMassUnit != 'mg') return const [];
  return [
    DoseUnit.mg,
    DoseUnit.ug,
    if (supportsVitaminDIu(compoundKey)) DoseUnit.iu,
  ];
}

/// @agent gemini-4-neon
Decimal toStoredDose(
  Decimal entered, {
  required DoseUnit from,
  required String storedMassUnit,
  required String compoundKey,
}) {
  if (storedMassUnit != 'mg') return entered;
  return switch (from) {
    DoseUnit.mg => entered,
    DoseUnit.ug =>
      (entered.toRational() / _thousandDecimal.toRational()).toDecimal(),
    DoseUnit.iu => supportsVitaminDIu(compoundKey)
        ? entered * vitaminDMgPerIu
        : throw ArgumentError('IU conversion is only supported for vitamin D'),
    DoseUnit.pieces => throw ArgumentError('Cannot convert pieces to mg'),
  };
}

/// @agent gemini-4-neon
Decimal fromStoredDose(
  Decimal storedAmount, {
  required String storedMassUnit,
  required DoseUnit to,
  required String compoundKey,
}) {
  if (storedMassUnit != 'mg') return storedAmount;
  return switch (to) {
    DoseUnit.mg => storedAmount,
    DoseUnit.ug => storedAmount * _thousandDecimal,
    DoseUnit.iu => supportsVitaminDIu(compoundKey)
        ? (storedAmount / vitaminDMgPerIu).toDecimal()
        : storedAmount,
    DoseUnit.pieces => storedAmount,
  };
}

/// @agent gemini-4-neon
enum CompoundCategory { hormone, vitamin, medicine, library, custom }

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class CompoundPart {
  final String compound;
  final Decimal amount;
  final String rawUnit;
  final DoseUnit? displayUnit;

  const CompoundPart({
    required this.compound,
    required this.amount,
    this.rawUnit = 'mg',
    this.displayUnit,
  });

  String get normalizedCompound => compound.trim().toLowerCase();

  bool get hasAmount => amount > Decimal.zero;

  DoseUnit? get effectiveDisplayUnit {
    if (rawUnit != 'mg') return null;
    final unit = displayUnit ?? DoseUnit.mg;
    if (unit == DoseUnit.iu && !supportsVitaminDIu(normalizedCompound)) {
      return DoseUnit.mg;
    }
    if (unit == DoseUnit.pieces) return DoseUnit.mg;
    return unit;
  }

  Decimal get displayAmount {
    final unit = effectiveDisplayUnit;
    if (unit == null) return amount;
    return fromStoredDose(
      amount,
      storedMassUnit: rawUnit,
      to: unit,
      compoundKey: normalizedCompound,
    );
  }

  String get displayUnitSymbol => effectiveDisplayUnit?.symbol ?? rawUnit;

  Map<String, Object?> toMap() => {
        'compound': compound,
        'amount': amount.toString(),
        'storedUnit': rawUnit,
        if (displayUnit != null) 'displayUnit': displayUnit!.symbol,
      };

  factory CompoundPart.fromMap(Map<String, Object?> map) {
    final rawUnit = (map['storedUnit'] as String?)?.trim();
    final unit = (rawUnit == null || rawUnit.isEmpty) ? 'mg' : rawUnit;
    final display = DoseUnit.fromSymbol(map['displayUnit'] as String?);
    return CompoundPart(
      compound: map['compound'] as String,
      amount: Decimal.parse(map['amount'] as String),
      rawUnit: unit,
      displayUnit: unit == 'mg' ? (display ?? DoseUnit.mg) : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CompoundPart &&
          other.compound == compound &&
          other.amount == amount &&
          other.rawUnit == rawUnit &&
          other.displayUnit == displayUnit;

  @override
  int get hashCode => Object.hash(compound, amount, rawUnit, displayUnit);
}

const Set<String> euAnnexXiiiCompoundKeys = {
  'vitamin a',
  'vitamin d3',
  'vitamin e',
  'vitamin k1',
  'vitamin c',
  'vitamin b1',
  'vitamin b2',
  'vitamin b3',
  'vitamin b6',
  'folate',
  'vitamin b12',
  'biotin',
  'pantothenic acid',
  'potassium',
  'chloride',
  'calcium',
  'phosphorus',
  'magnesium',
  'iron',
  'zinc',
  'copper',
  'manganese',
  'fluoride',
  'selenium',
  'chromium',
  'molybdenum',
  'iodine',
};

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class Compound {
  final int id;
  final String name;
  final String key;
  final String moleculeName;
  final List<String> synonyms;
  final String? displaySynonymEn;
  final String? displaySynonymDe;
  final String rawUnit;
  final DoseUnit? displayUnit;
  final List<CompoundPart> parts;
  final Decimal? halfLifeHours;
  final Map<Ester, Decimal> halfLivesOfEsters;
  final String? notes;
  final String? rateUnit;
  final CompoundCategory category;

  Compound({
    int? id,
    required this.name,
    String? key,
    String? moleculeName,
    this.synonyms = const [],
    this.displaySynonymEn,
    this.displaySynonymDe,
    this.rawUnit = 'mg',
    DoseUnit? displayUnit,
    this.parts = const [],
    this.halfLifeHours,
    this.halfLivesOfEsters = const {},
    this.notes,
    this.rateUnit,
    this.category = CompoundCategory.custom,
  })  : key = (key ?? name).trim().toLowerCase(),
        moleculeName = moleculeName ?? name,
        id = id ?? idFor('nikki_compounds', (key ?? name).trim().toLowerCase()),
        displayUnit = rawUnit == 'mg' ? (displayUnit ?? DoseUnit.mg) : null;

  String get normalizedName => key;

  bool get hasEsters => [KnownMolecules.estradiol, KnownMolecules.testosterone]
      .any((it) => it.normalizedName == key);

  bool get isCustom => category == CompoundCategory.custom;

  bool get isTablet => parts.isNotEmpty && rawUnit == DoseUnit.pieces.symbol;

  bool get isBlend => parts.isNotEmpty && !isTablet;

  bool get knowsShares => isBlend && parts.every((part) => part.hasAmount);

  bool lacksSharesOf(List<CompoundPart> typed) =>
      isBlend &&
      !knowsShares &&
      typed.length == parts.length &&
      typed.every((it) =>
          it.hasAmount &&
          parts.any((part) =>
              part.normalizedCompound == it.normalizedCompound &&
              part.rawUnit == it.rawUnit));

  /// @agent claude-opus-5-6
  HalfLife? get typedHalfLife => _halfLifeOf(halfLifeHours);

  /// @agent claude-opus-5-6
  HalfLife? typedHalfLifeOf(Ester ester) =>
      _halfLifeOf(halfLivesOfEsters[ester]);

  /// @agent claude-opus-5-6
  HalfLife? _halfLifeOf(Decimal? typed) => switch (typed?.toDouble()) {
        final hours? when HalfLife.isUsable(hours) => HalfLife(from: hours),
        _ => null,
      };

  bool get countsAsMultivitamin =>
      isTablet &&
      parts
              .map((part) => part.normalizedCompound)
              .toSet()
              .intersection(euAnnexXiiiCompoundKeys)
              .length >=
          2;

  DoseUnit get effectiveDisplayUnit {
    if (rawUnit != 'mg') {
      return DoseUnit.fromSymbol(rawUnit) ?? DoseUnit.mg;
    }
    final unit = displayUnit ?? DoseUnit.mg;
    if (unit == DoseUnit.iu && !supportsVitaminDIu(key)) return DoseUnit.mg;
    if (unit == DoseUnit.pieces) return DoseUnit.mg;
    return unit;
  }

  String get displayUnitSymbol =>
      rawUnit == 'mg' ? effectiveDisplayUnit.symbol : rawUnit;

  Molecule toMolecule() => Molecule(
        name: moleculeName,
        massUnit: rawUnit,
        rateUnit: rateUnit,
      );

  List<DoseUnit> get selectableDisplayUnits =>
      convertibleUnitsFor(key, rawUnit);

  Set<String> get containedCompounds => {
        key,
        for (final part in parts) part.normalizedCompound,
        if (countsAsMultivitamin) 'multivitamin',
      };

  Compound copyWith({
    int? id,
    String? name,
    String? key,
    String? moleculeName,
    List<String>? synonyms,
    String? displaySynonymEn,
    String? displaySynonymDe,
    String? rawUnit,
    DoseUnit? displayUnit,
    List<CompoundPart>? parts,
    Decimal? halfLifeHours,
    bool clearHalfLifeHours = false,
    Map<Ester, Decimal>? halfLivesOfEsters,
    String? notes,
    bool clearNotes = false,
    String? rateUnit,
    CompoundCategory? category,
  }) =>
      Compound(
        id: id ?? this.id,
        name: name ?? this.name,
        key: key ?? this.key,
        moleculeName: moleculeName ?? this.moleculeName,
        synonyms: synonyms ?? this.synonyms,
        displaySynonymEn: displaySynonymEn ?? this.displaySynonymEn,
        displaySynonymDe: displaySynonymDe ?? this.displaySynonymDe,
        rawUnit: rawUnit ?? this.rawUnit,
        displayUnit: displayUnit ?? this.displayUnit,
        parts: parts ?? this.parts,
        halfLifeHours:
            clearHalfLifeHours ? null : (halfLifeHours ?? this.halfLifeHours),
        halfLivesOfEsters: halfLivesOfEsters ?? this.halfLivesOfEsters,
        notes: clearNotes ? null : (notes ?? this.notes),
        rateUnit: rateUnit ?? this.rateUnit,
        category: category ?? this.category,
      );

  Map<String, Object?> toDbMap() => {
        'id': id,
        'name': name,
        'normalizedName': key,
        'moleculeName': moleculeName,
        'synonyms': jsonEncode(synonyms),
        'unit': rawUnit,
        'displayUnit': displayUnit?.symbol,
        'parts': jsonEncode([for (final part in parts) part.toMap()]),
        'halfLifeHours': halfLifeHours?.toString(),
        'halfLivesOfEsters': halfLivesOfEsters.isEmpty
            ? null
            : jsonEncode({
                for (final MapEntry(key: ester, value: hours)
                    in halfLivesOfEsters.entries)
                  ester.toValue(): '$hours',
              }),
        'notes': notes,
        'rateUnit': rateUnit,
      };

  factory Compound.fromDbMap(
    Map<String, Object?> map, {
    CompoundCategory category = CompoundCategory.custom,
  }) {
    final name = map['name'] as String;
    final key = (map['normalizedName'] as String).trim().toLowerCase();
    final moleculeName = (map['moleculeName'] as String?) ?? name;
    final rawUnit = (map['unit'] as String?)?.trim();
    final unit = (rawUnit == null || rawUnit.isEmpty) ? 'mg' : rawUnit;
    final displayUnit = DoseUnit.fromSymbol(map['displayUnit'] as String?);
    final rawSynonyms = map['synonyms'] as String?;
    final rawParts = map['parts'] as String?;
    final rawHalfLife = map['halfLifeHours'] as String?;
    final rawOfEsters = map['halfLivesOfEsters'] as String?;
    return Compound(
      id: map['id'] as int,
      name: name,
      key: key,
      moleculeName: moleculeName,
      synonyms: rawSynonyms == null
          ? const []
          : (jsonDecode(rawSynonyms) as List).cast<String>(),
      rawUnit: unit,
      displayUnit: unit == 'mg' ? (displayUnit ?? DoseUnit.mg) : null,
      parts: rawParts == null
          ? const []
          : [
              for (final part in jsonDecode(rawParts) as List)
                CompoundPart.fromMap(Map<String, Object?>.from(part as Map)),
            ],
      halfLifeHours: rawHalfLife == null ? null : Decimal.parse(rawHalfLife),
      halfLivesOfEsters: rawOfEsters == null
          ? const {}
          : {
              for (final MapEntry(key: ester, value: hours)
                  in (jsonDecode(rawOfEsters) as Map<String, dynamic>).entries)
                EsterMapper.fromValue(ester): Decimal.parse(hours as String),
            },
      notes: map['notes'] as String?,
      rateUnit: map['rateUnit'] as String?,
      category: category,
    );
  }

  factory Compound.fromMolecule(
    Molecule molecule, {
    CompoundCategory category = CompoundCategory.custom,
  }) =>
      Compound(
        name: molecule.name,
        key: molecule.normalizedName,
        moleculeName: molecule.name,
        rawUnit: molecule.massUnit,
        displayUnit: molecule.massUnit == 'mg' ? DoseUnit.mg : null,
        rateUnit: molecule.rateUnit,
        category: category,
      );
}
