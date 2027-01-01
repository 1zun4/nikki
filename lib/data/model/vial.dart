import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/util/fractions.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
enum VialStage { powder, reserve, inUse, empty, discarded }

/// @agent claude-opus-5-6
enum SyringeSize {
  units30('0.3', 30),
  units50('0.5', 50),
  units100('1', 100),
  ml3('3', null);

  const SyringeSize(this._volume, this.units);

  final String _volume;
  final int? units;

  Rational get volume => Rational.parse(_volume);
}

/// @agent claude-opus-5-6
enum Measure {
  milliliters,
  doses,
  clicks,
  sprays,
  pieces;

  bool get isWhole => switch (this) {
        doses || clicks || sprays => true,
        milliliters || pieces => false,
      };
}

/// @agent claude-opus-5-6
enum PenKind { volume, doses, clicks }

/// @agent claude-opus-5-6
class Vial {
  final int id;
  final int? supplyItemId;
  final VialStage stage;
  final String? name;
  final Molecule? molecule;
  final AdministrationRoute? administrationRoute;
  final Ester? ester;
  final Decimal? amount;
  final List<CompoundPart> parts;
  final Rational? startStrength;
  final bool keepsStrengths;
  final DateTime? mixedOn;
  final Date? openedOn;
  final Date? expiresOn;
  final String? brand;
  final String? lot;
  final String? pharmacy;
  final SyringeSize? syringe;
  final int? batchId;
  final Date? discardOn;
  final PenKind? pen;
  final Rational? sprayVolume;
  final String? note;

  const Vial({
    required this.id,
    this.supplyItemId,
    required this.stage,
    this.name,
    this.molecule,
    this.administrationRoute,
    this.ester,
    this.amount,
    this.parts = const [],
    this.startStrength,
    this.keepsStrengths = false,
    this.mixedOn,
    this.openedOn,
    this.expiresOn,
    this.brand,
    this.lot,
    this.pharmacy,
    this.syringe,
    this.batchId,
    this.discardOn,
    this.pen,
    this.sprayVolume,
    this.note,
  });

  factory Vial.fromMap(Map<String, Object?> map) => Vial(
        id: map['id'] as int,
        supplyItemId: map['supplyItemId'] as int?,
        stage: VialStage.values.byName(map['stage'] as String),
        name: map['name'] as String?,
        molecule: switch (map['molecule']) {
          final String raw => MoleculeMapper.fromMap(jsonDecode(raw)),
          _ => null,
        },
        administrationRoute: switch (map['administrationRoute']) {
          final String raw => AdministrationRouteMapper.fromValue(raw),
          _ => null,
        },
        ester: switch (map['ester']) {
          final String raw => EsterMapper.fromValue(raw),
          _ => null,
        },
        amount: switch (map['amount']) {
          final String raw => Decimal.parse(raw),
          _ => null,
        },
        parts: [
          for (final part in jsonDecode(map['parts'] as String) as List)
            CompoundPart.fromMap(Map<String, Object?>.from(part as Map)),
        ],
        startStrength: (map['startStrength'] as String?)?.toFraction,
        keepsStrengths: map['keepsStrengths'] == 1,
        mixedOn: _time(map['mixedOn']),
        openedOn: (map['openedOn'] as String?)?.toDate,
        expiresOn: (map['expiresOn'] as String?)?.toDate,
        brand: map['brand'] as String?,
        lot: map['lot'] as String?,
        pharmacy: map['pharmacy'] as String?,
        syringe: switch (map['syringe']) {
          final String raw => SyringeSize.values.byName(raw),
          _ => null,
        },
        batchId: map['batchId'] as int?,
        discardOn: (map['discardOn'] as String?)?.toDate,
        pen: switch (map['pen']) {
          final String raw => PenKind.values.byName(raw),
          _ => null,
        },
        sprayVolume: (map['sprayVolume'] as String?)?.toFraction,
        note: map['note'] as String?,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'supplyItemId': supplyItemId,
        'stage': stage.name,
        'name': name,
        'molecule': switch (molecule) {
          final it? => jsonEncode(it.toMap()),
          null => null,
        },
        'administrationRoute': administrationRoute?.toValue(),
        'ester': ester?.toValue(),
        'amount': amount?.toString(),
        'parts': jsonEncode([for (final part in parts) part.toMap()]),
        'startStrength': startStrength?.toString(),
        'keepsStrengths': keepsStrengths ? 1 : 0,
        'mixedOn': mixedOn?.toUtc().toIso8601String(),
        'openedOn': openedOn?.toString(),
        'expiresOn': expiresOn?.toString(),
        'brand': brand,
        'lot': lot,
        'pharmacy': pharmacy,
        'syringe': syringe?.name,
        'batchId': batchId,
        'discardOn': discardOn?.toString(),
        'pen': pen?.name,
        'sprayVolume': sprayVolume?.toString(),
        'note': note,
      };

  Vial withColumns(Map<String, Object?> columns) =>
      Vial.fromMap({...toMap(), ...columns});

  Vial withStartStrength(Rational? strength, {bool? keepsStrengths}) =>
      Vial.fromMap({
        ...toMap(),
        'startStrength': strength?.toString(),
        if (keepsStrengths != null) 'keepsStrengths': keepsStrengths ? 1 : 0,
      });

  Vial get another => withColumns({
        'id': 0,
        'supplyItemId': null,
        'batchId': null,
        'lot': null,
        'note': null,
        'mixedOn': null,
        'openedOn': null,
        'expiresOn': null,
        'discardOn': null,
        'keepsStrengths': 0,
      });

  List<(CompoundPart, Rational)> partsIn(Rational amount) {
    final total = parts.fold(
        Rational.zero, (sum, part) => sum + part.amount.toRational());
    return [
      for (final part in parts)
        (part, part.amount.toRational() * amount / total),
    ];
  }
}

/// @agent claude-opus-5-6
class MixingLiquid {
  final int id;
  final Decimal volume;
  final String? brand;
  final String? lot;
  final Date? openedOn;
  final Date? discardOn;
  final Date? expiresOn;
  final int? batchId;
  final VialStage stage;
  final String? note;

  const MixingLiquid({
    required this.id,
    required this.volume,
    this.brand,
    this.lot,
    this.openedOn,
    this.discardOn,
    this.expiresOn,
    this.batchId,
    this.stage = VialStage.inUse,
    this.note,
  });

  factory MixingLiquid.fromMap(Map<String, Object?> map) => MixingLiquid(
        id: map['id'] as int,
        volume: Decimal.parse(map['volume'] as String),
        brand: map['brand'] as String?,
        lot: map['lot'] as String?,
        openedOn: (map['openedOn'] as String?)?.toDate,
        discardOn: (map['discardOn'] as String?)?.toDate,
        expiresOn: (map['expiresOn'] as String?)?.toDate,
        batchId: map['batchId'] as int?,
        stage: VialStage.values.byName(map['stage'] as String),
        note: map['note'] as String?,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'volume': '$volume',
        'brand': brand,
        'lot': lot,
        'openedOn': openedOn?.toString(),
        'discardOn': discardOn?.toString(),
        'expiresOn': expiresOn?.toString(),
        'batchId': batchId,
        'stage': stage.name,
        'note': note,
      };

  MixingLiquid withColumns(Map<String, Object?> columns) =>
      MixingLiquid.fromMap({...toMap(), ...columns});
}

/// @agent claude-opus-5-6
class VialLiquid {
  final int id;
  final int vialId;
  final int? bottleId;
  final Rational volume;
  final DateTime time;
  final String? note;

  const VialLiquid({
    required this.id,
    required this.vialId,
    this.bottleId,
    required this.volume,
    required this.time,
    this.note,
  });

  factory VialLiquid.fromMap(Map<String, Object?> map) => VialLiquid(
        id: map['id'] as int,
        vialId: map['vialId'] as int,
        bottleId: map['bottleId'] as int?,
        volume: (map['volume'] as String).toFraction,
        time: _time(map['time'])!,
        note: map['note'] as String?,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'vialId': vialId,
        'bottleId': bottleId,
        'volume': '$volume',
        'time': time.toUtc().toIso8601String(),
        'note': note,
      };
}

/// @agent claude-opus-5-6
enum AdjustmentReason { spilled, counted, other }

/// @agent claude-opus-5-6
class SupplyAdjustment {
  static const _reasonsWithoutTime = {'edited', 'import'};

  final int id;
  final int supplyItemId;
  final Decimal change;
  final String reason;
  final DateTime dateTime;
  final String? note;

  const SupplyAdjustment({
    required this.id,
    required this.supplyItemId,
    required this.change,
    required this.reason,
    required this.dateTime,
    this.note,
  });

  factory SupplyAdjustment.fromMap(Map<String, Object?> map) =>
      SupplyAdjustment(
        id: map['id'] as int,
        supplyItemId: map['supplyItemId'] as int,
        change: Decimal.parse(map['change'] as String),
        reason: map['reason'] as String,
        dateTime: _time(map['dateTime'])!,
        note: map['note'] as String?,
      );

  DateTime? get time => _reasonsWithoutTime.contains(reason) ? null : dateTime;

  Map<String, Object?> toMap() => {
        'id': id,
        'supplyItemId': supplyItemId,
        'change': '$change',
        'reason': reason,
        'dateTime': dateTime.toUtc().toIso8601String(),
        'note': note,
      };
}

/// @agent claude-opus-5-6
class IntakeSupply {
  final int id;
  final int intakeId;
  final int? supplyItemId;
  final Decimal amount;
  final Decimal? strength;
  final Measure measure;

  const IntakeSupply({
    required this.id,
    required this.intakeId,
    required this.supplyItemId,
    required this.amount,
    this.strength,
    this.measure = Measure.milliliters,
  });

  factory IntakeSupply.fromMap(Map<String, Object?> map) => IntakeSupply(
        id: map['id'] as int,
        intakeId: map['intakeId'] as int,
        supplyItemId: map['supplyItemId'] as int?,
        amount: Decimal.parse(map['amount'] as String),
        strength: switch (map['strength']) {
          final String raw => Decimal.parse(raw),
          _ => null,
        },
        measure: switch (map['measure']) {
          final String raw => Measure.values.byName(raw),
          _ => Measure.milliliters,
        },
      );

  bool get isMain => id == intakeId;

  Rational? get volume => switch (strength) {
        final it? when it > Decimal.zero =>
          amount.toRational() / it.toRational(),
        _ => null,
      };

  Map<String, Object?> toMap() => {
        'id': id,
        'intakeId': intakeId,
        'supplyItemId': supplyItemId,
        'amount': '$amount',
        'strength': strength?.toString(),
        'measure': measure == Measure.milliliters ? null : measure.name,
      };
}

DateTime? _time(Object? raw) =>
    raw is String ? DateTime.parse(raw).toUtc() : null;
