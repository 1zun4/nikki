import 'dart:convert';

import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';

const _legacyCustomMoleculesKey = 'custom_molecules';

final Map<String, Compound> _activeCompounds = {};

/// @agent gemini-4-neon
Compound? activeCompoundFor(Molecule molecule) =>
    _activeCompounds[molecule.normalizedName] ??
    CompoundCatalogue.byName(molecule.normalizedName);

/// @agent gemini-4-neon
Compound? activeCompoundByKey(String key) {
  final normalized = key.trim().toLowerCase();
  return _activeCompounds[normalized] ?? CompoundCatalogue.byName(normalized);
}

/// @agent gemini-4-neon
void setActiveCompounds(Iterable<Compound> compounds) {
  _activeCompounds
    ..clear()
    ..addAll({for (final c in compounds) c.key: c});
}

/// @agent gemini-4-neon
bool isCompoundInUse(
  String key, {
  required Iterable<MedicationSchedule> schedules,
  required Iterable<MedicationIntake> intakes,
  required Iterable<MedicationSupplyItem> supplies,
  required Iterable<Compound> compounds,
}) {
  final target = key.trim().toLowerCase();
  if (schedules.any((s) => s.molecule.normalizedName == target)) return true;
  if (intakes.any((i) => i.molecule.normalizedName == target)) return true;
  if (supplies.any((s) => s.molecule.normalizedName == target)) return true;
  for (final compound in compounds) {
    if (compound.key == target) continue;
    if (compound.parts.any((part) => part.normalizedCompound == target)) {
      return true;
    }
  }
  return false;
}

/// @agent gemini-4-neon
class CompoundStore {
  final Database _db;
  final Map<String, Compound> _rows = {};

  CompoundStore(this._db);

  Future<void> load() async {
    final rows = await _db.query('nikki_compounds');
    _rows.clear();
    for (final row in rows) {
      final key = (row['normalizedName'] as String).trim().toLowerCase();
      final catalogue = CompoundCatalogue.byName(key);
      if (catalogue != null) {
        final display = DoseUnit.fromSymbol(row['displayUnit'] as String?);
        _rows[key] = catalogue.rawUnit == 'mg' && display != null
            ? catalogue.copyWith(displayUnit: display)
            : catalogue;
      } else {
        _rows[key] = Compound.fromDbMap(row, category: CompoundCategory.custom);
      }
    }
  }

  Future<void> migrateLegacy(SharedPreferences preferences) async {
    final prefRaw = preferences.getString(_legacyCustomMoleculesKey);
    final prefParsed =
        prefRaw == null ? null : _decodeMoleculesPerItem(prefRaw);
    final settingRows = await _db.query(
      'nikki_settings',
      where: 'key = ?',
      whereArgs: [_legacyCustomMoleculesKey],
    );
    final parsedRows = [
      for (final row in settingRows)
        (
          id: row['id'] as int,
          parsed: _decodeMoleculesPerItem(row['value'] as String),
        ),
    ];

    final allMolecules = <Molecule>[
      if (prefParsed != null) ...prefParsed.molecules,
      for (final entry in parsedRows) ...entry.parsed.molecules,
    ];
    if (allMolecules.isEmpty &&
        (prefParsed == null || !prefParsed.allValid) &&
        parsedRows.every((r) => !r.parsed.allValid)) {
      return;
    }

    var insertedAny = false;
    await _db.transaction((txn) async {
      final existingKeys = {
        ..._rows.keys,
        for (final row in await txn.query(
          'nikki_compounds',
          columns: ['normalizedName'],
        ))
          (row['normalizedName'] as String).trim().toLowerCase(),
      };
      for (final molecule in allMolecules) {
        final key = molecule.normalizedName;
        if (CompoundCatalogue.contains(key)) continue;
        if (!existingKeys.add(key)) continue;
        final compound = Compound.fromMolecule(molecule);
        await txn.insert(
          'nikki_compounds',
          compound.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        insertedAny = true;
      }
      for (final entry in parsedRows) {
        if (!entry.parsed.allValid) continue;
        await txn.delete(
          'nikki_settings',
          where: 'id = ?',
          whereArgs: [entry.id],
        );
      }
    });

    if (prefParsed != null && prefParsed.allValid) {
      await preferences.remove(_legacyCustomMoleculesKey);
    }
    if (insertedAny) await load();
  }

  List<Compound> get ownCompounds => [
        for (final compound in _rows.values)
          if (compound.isCustom) compound
      ];

  List<Compound> get allCompounds {
    final merged = <String, Compound>{
      for (final compound in CompoundCatalogue.all) compound.key: compound,
      for (final entry in _rows.entries) entry.key: entry.value,
    };
    return merged.values.toList();
  }

  Compound? byKey(String key) {
    final normalized = key.trim().toLowerCase();
    return _rows[normalized] ?? CompoundCatalogue.byName(normalized);
  }

  Compound? byDisplayName(String name) {
    final normalized = name.trim().toLowerCase();
    for (final compound in allCompounds) {
      if (compound.key == normalized ||
          compound.name.trim().toLowerCase() == normalized) {
        return compound;
      }
    }
    return null;
  }

  Future<bool> isInUse(String key) async {
    final target = key.trim().toLowerCase();
    for (final compound in allCompounds) {
      if (compound.key == target) continue;
      if (compound.parts.any((part) => part.normalizedCompound == target)) {
        return true;
      }
    }
    for (final table in const [
      'medication_schedules',
      'medication_intakes',
      'supply_items',
    ]) {
      final rows = await _db.query(table, columns: ['molecule']);
      for (final row in rows) {
        final raw = row['molecule'];
        if (raw is! String || raw.isEmpty) continue;
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map && decoded['name'] is String) {
            if ((decoded['name'] as String).trim().toLowerCase() == target) {
              return true;
            }
          }
        } catch (_) {}
      }
    }
    return false;
  }

  Future<void> save(Compound compound) async {
    final key = compound.key;
    final catalogue = CompoundCatalogue.byName(key);
    if (catalogue != null) {
      final updated = catalogue.rawUnit == 'mg' && compound.displayUnit != null
          ? catalogue.copyWith(displayUnit: compound.displayUnit)
          : catalogue;
      await _db.insert(
        'nikki_compounds',
        updated.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      _rows[key] = updated;
      return;
    }

    for (final part in compound.parts) {
      if (part.normalizedCompound == key) {
        throw ArgumentError('A compound cannot contain itself');
      }
      final target = byKey(part.normalizedCompound);
      if (target != null && target.isTablet) {
        throw ArgumentError('A tablet cannot be an ingredient of another');
      }
    }

    final existing = _rows[key];
    final stored = existing == null
        ? compound.copyWith(category: CompoundCategory.custom)
        : compound.copyWith(
            id: existing.id,
            key: existing.key,
            moleculeName: existing.moleculeName,
            category: CompoundCategory.custom,
          );

    await _db.insert(
      'nikki_compounds',
      stored.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _rows[key] = stored;
  }

  Future<void> delete(String key) async {
    final normalized = key.trim().toLowerCase();
    _rows.remove(normalized);
    await _db.delete(
      'nikki_compounds',
      where: 'normalizedName = ?',
      whereArgs: [normalized],
    );
  }

  void batchSaveImported(Batch batch, Iterable<Molecule> molecules) {
    final known = {
      ..._rows.keys,
    };
    for (final molecule in molecules) {
      final key = molecule.normalizedName;
      if (CompoundCatalogue.contains(key)) continue;
      if (!known.add(key)) continue;
      final compound = Compound.fromMolecule(molecule);
      batch.insert(
        'nikki_compounds',
        compound.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  ({List<Molecule> molecules, bool allValid}) _decodeMoleculesPerItem(
    String raw,
  ) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      return (molecules: const [], allValid: false);
    }
    if (decoded is! List) return (molecules: const [], allValid: false);
    final result = <Molecule>[];
    var allValid = true;
    for (final item in decoded) {
      try {
        if (item is! Map) {
          allValid = false;
          continue;
        }
        final map = Map<String, dynamic>.from(item);
        if (map['name'] is! String ||
            (map['name'] as String).trim().isEmpty ||
            map['massUnit'] is! String ||
            (map['massUnit'] as String).trim().isEmpty) {
          allValid = false;
          continue;
        }
        result.add(MoleculeMapper.fromMap(map));
      } catch (_) {
        allValid = false;
      }
    }
    return (molecules: result, allValid: allValid);
  }
}
