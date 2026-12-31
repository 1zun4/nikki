import 'dart:convert';

import 'package:decimal/decimal.dart';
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

  bool get isStoredUnit => this != DoseUnit.ug;

  static DoseUnit? fromSymbol(String? raw) => switch (raw?.trim()) {
        'mg' => DoseUnit.mg,
        'µg' || 'μg' || 'ug' || 'mcg' => DoseUnit.ug,
        'IU' || 'iu' || 'IE' => DoseUnit.iu,
        'pieces' => DoseUnit.pieces,
        _ => null,
      };
}

/// @agent gemini-4-neon
enum IuForm {
  vitaminD('0.000025', 'vitamin_d3_units'),
  vitaminARetinol('0.0003', 'vitamin_a_units'),
  vitaminADietaryBetaCarotene('0.00005', 'vitamin_a_units'),
  vitaminENatural('0.67', 'vitamin_e_units'),
  vitaminESynthetic('0.45', 'vitamin_e_units');

  const IuForm(this._mgPerIuRaw, this.factId);

  final String _mgPerIuRaw;
  final String factId;

  Decimal get mgPerIu => Decimal.parse(_mgPerIuRaw);
}

/// @agent gemini-4-neon
List<IuForm> iuFormsFor(String normalizedName) =>
    switch (normalizedName.trim().toLowerCase()) {
      'vitamin d3' || 'vitamin d2' || 'vitamin d' => const [IuForm.vitaminD],
      'vitamin a' || 'beta-carotene' => const [
          IuForm.vitaminARetinol,
          IuForm.vitaminADietaryBetaCarotene,
        ],
      'vitamin e' => const [
          IuForm.vitaminENatural,
          IuForm.vitaminESynthetic,
        ],
      _ => const [],
    };

final Decimal _thousandDecimal = Decimal.fromInt(1000);

/// @agent gemini-4-neon
Decimal toStoredDose(
  Decimal entered, {
  required DoseUnit from,
  required DoseUnit stored,
  IuForm? iuForm,
}) {
  if (from == stored) return entered;
  if (stored == DoseUnit.mg) {
    return switch (from) {
      DoseUnit.mg => entered,
      DoseUnit.ug =>
        (entered.toRational() / _thousandDecimal.toRational()).toDecimal(),
      DoseUnit.iu => iuForm != null
          ? entered * iuForm.mgPerIu
          : throw ArgumentError('IU conversion requires a sourced form'),
      DoseUnit.pieces => throw ArgumentError('Cannot convert pieces to mg'),
    };
  }
  throw ArgumentError('Cannot convert ${from.symbol} to ${stored.symbol}');
}

/// @agent gemini-4-neon
Decimal fromStoredDose(
  Decimal storedAmount, {
  required DoseUnit stored,
  required DoseUnit to,
  IuForm? iuForm,
}) {
  if (to == stored) return storedAmount;
  if (stored == DoseUnit.mg) {
    return switch (to) {
      DoseUnit.mg => storedAmount,
      DoseUnit.ug => storedAmount * _thousandDecimal,
      DoseUnit.iu => iuForm != null
          ? (storedAmount.toRational() / iuForm.mgPerIu.toRational())
              .toDecimal(scaleOnInfinitePrecision: 4)
          : throw ArgumentError('IU conversion requires a sourced form'),
      DoseUnit.pieces => throw ArgumentError('Cannot convert mg to pieces'),
    };
  }
  throw ArgumentError('Cannot convert ${stored.symbol} to ${to.symbol}');
}

/// @agent gemini-4-neon
enum CompoundCategory { hormone, vitamin, medicine, library, custom }

/// @agent gemini-4-neon
class CompoundPart {
  final String compound;
  final Decimal amount;
  final DoseUnit storedUnit;
  final DoseUnit displayUnit;
  final IuForm? iuForm;

  const CompoundPart({
    required this.compound,
    required this.amount,
    this.storedUnit = DoseUnit.mg,
    DoseUnit? displayUnit,
    this.iuForm,
  }) : displayUnit = displayUnit ?? storedUnit;

  String get normalizedCompound => compound.trim().toLowerCase();

  Decimal get displayAmount => fromStoredDose(
        amount,
        stored: storedUnit,
        to: displayUnit,
        iuForm: iuForm,
      );

  Map<String, Object?> toMap() => {
        'compound': compound,
        'amount': amount.toString(),
        'storedUnit': storedUnit.symbol,
        'displayUnit': displayUnit.symbol,
        if (iuForm != null) 'iuForm': iuForm!.name,
      };

  factory CompoundPart.fromMap(Map<String, Object?> map) {
    final storedUnit =
        DoseUnit.fromSymbol(map['storedUnit'] as String?) ?? DoseUnit.mg;
    final displayUnit =
        DoseUnit.fromSymbol(map['displayUnit'] as String?) ?? storedUnit;
    final iuFormName = map['iuForm'] as String?;
    return CompoundPart(
      compound: map['compound'] as String,
      amount: Decimal.parse(map['amount'] as String),
      storedUnit: storedUnit,
      displayUnit: displayUnit,
      iuForm: iuFormName == null ? null : IuForm.values.byName(iuFormName),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CompoundPart &&
          other.compound == compound &&
          other.amount == amount &&
          other.storedUnit == storedUnit &&
          other.displayUnit == displayUnit &&
          other.iuForm == iuForm;

  @override
  int get hashCode =>
      Object.hash(compound, amount, storedUnit, displayUnit, iuForm);
}

/// @agent gemini-4-neon
class Compound {
  final int id;
  final String name;
  final List<String> synonyms;
  final DoseUnit storedUnit;
  final DoseUnit displayUnit;
  final IuForm? iuForm;
  final List<CompoundPart> parts;
  final Decimal? halfLifeHours;
  final String? halfLifeFactId;
  final String? notes;
  final String? rateUnit;
  final CompoundCategory category;

  Compound({
    int? id,
    required this.name,
    this.synonyms = const [],
    this.storedUnit = DoseUnit.mg,
    DoseUnit? displayUnit,
    this.iuForm,
    this.parts = const [],
    this.halfLifeHours,
    this.halfLifeFactId,
    this.notes,
    this.rateUnit,
    this.category = CompoundCategory.custom,
  })  : id = id ?? idFor('nikki_compounds', name.trim().toLowerCase()),
        displayUnit = displayUnit ?? storedUnit;

  String get normalizedName => name.trim().toLowerCase();

  bool get isCustom => category == CompoundCategory.custom;

  Molecule toMolecule() => Molecule(
        name: name,
        massUnit: storedUnit.symbol,
        rateUnit: rateUnit,
      );

  List<DoseUnit> get selectableDisplayUnits => switch (storedUnit) {
        DoseUnit.mg => [
            DoseUnit.mg,
            DoseUnit.ug,
            if (iuFormsFor(normalizedName).isNotEmpty) DoseUnit.iu,
          ],
        _ => [storedUnit],
      };

  Set<String> get containedCompounds => {
        normalizedName,
        for (final part in parts) part.normalizedCompound,
      };

  Compound copyWith({
    int? id,
    String? name,
    List<String>? synonyms,
    DoseUnit? storedUnit,
    DoseUnit? displayUnit,
    IuForm? iuForm,
    bool clearIuForm = false,
    List<CompoundPart>? parts,
    Decimal? halfLifeHours,
    bool clearHalfLifeHours = false,
    String? halfLifeFactId,
    bool clearHalfLifeFactId = false,
    String? notes,
    bool clearNotes = false,
    String? rateUnit,
    CompoundCategory? category,
  }) =>
      Compound(
        id: id ?? this.id,
        name: name ?? this.name,
        synonyms: synonyms ?? this.synonyms,
        storedUnit: storedUnit ?? this.storedUnit,
        displayUnit: displayUnit ?? this.displayUnit,
        iuForm: clearIuForm ? null : (iuForm ?? this.iuForm),
        parts: parts ?? this.parts,
        halfLifeHours:
            clearHalfLifeHours ? null : (halfLifeHours ?? this.halfLifeHours),
        halfLifeFactId: clearHalfLifeFactId
            ? null
            : (halfLifeFactId ?? this.halfLifeFactId),
        notes: clearNotes ? null : (notes ?? this.notes),
        rateUnit: rateUnit ?? this.rateUnit,
        category: category ?? this.category,
      );

  Map<String, Object?> toDbMap() => {
        'id': id,
        'name': name,
        'normalizedName': normalizedName,
        'synonyms': jsonEncode(synonyms),
        'unit': storedUnit.symbol,
        'displayUnit': displayUnit.symbol,
        'iuForm': iuForm?.name,
        'parts': jsonEncode([for (final part in parts) part.toMap()]),
        'halfLifeHours': halfLifeHours?.toString(),
        'halfLifeFactId': halfLifeFactId,
        'notes': notes,
        'rateUnit': rateUnit,
      };

  factory Compound.fromDbMap(
    Map<String, Object?> map, {
    CompoundCategory category = CompoundCategory.custom,
  }) {
    final storedUnit =
        DoseUnit.fromSymbol(map['unit'] as String?) ?? DoseUnit.mg;
    final displayUnit =
        DoseUnit.fromSymbol(map['displayUnit'] as String?) ?? storedUnit;
    final iuFormName = map['iuForm'] as String?;
    final rawSynonyms = map['synonyms'] as String?;
    final rawParts = map['parts'] as String?;
    final rawHalfLife = map['halfLifeHours'] as String?;
    return Compound(
      id: map['id'] as int,
      name: map['name'] as String,
      synonyms: rawSynonyms == null
          ? const []
          : (jsonDecode(rawSynonyms) as List).cast<String>(),
      storedUnit: storedUnit,
      displayUnit: displayUnit,
      iuForm: iuFormName == null ? null : IuForm.values.byName(iuFormName),
      parts: rawParts == null
          ? const []
          : [
              for (final part in jsonDecode(rawParts) as List)
                CompoundPart.fromMap(Map<String, Object?>.from(part as Map)),
            ],
      halfLifeHours: rawHalfLife == null ? null : Decimal.parse(rawHalfLife),
      halfLifeFactId: map['halfLifeFactId'] as String?,
      notes: map['notes'] as String?,
      rateUnit: map['rateUnit'] as String?,
      category: category,
    );
  }

  factory Compound.fromMolecule(
    Molecule molecule, {
    CompoundCategory category = CompoundCategory.custom,
  }) {
    final parsed = DoseUnit.fromSymbol(molecule.massUnit);
    final stored =
        parsed == null || !parsed.isStoredUnit ? DoseUnit.mg : parsed;
    final display = parsed ?? DoseUnit.mg;
    return Compound(
      name: molecule.name,
      storedUnit: stored,
      displayUnit: display,
      rateUnit: molecule.rateUnit,
      category: category,
    );
  }
}
