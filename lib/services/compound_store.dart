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
void setActiveCompoundsForTesting(Iterable<Compound> compounds) {
  _activeCompounds
    ..clear()
    ..addAll({for (final c in compounds) c.normalizedName: c});
}

/// @agent gemini-4-neon
bool isCompoundInUse(
  String normalizedName, {
  required Iterable<MedicationSchedule> schedules,
  required Iterable<MedicationIntake> intakes,
  required Iterable<MedicationSupplyItem> supplies,
  required Iterable<Compound> compounds,
}) {
  final target = normalizedName.trim().toLowerCase();
  if (schedules.any((s) => s.molecule.normalizedName == target)) return true;
  if (intakes.any((i) => i.molecule.normalizedName == target)) return true;
  if (supplies.any((s) => s.molecule.normalizedName == target)) return true;
  for (final compound in compounds) {
    if (compound.normalizedName == target) continue;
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
      final normalized = (row['normalizedName'] as String).trim().toLowerCase();
      final catalogue = CompoundCatalogue.byName(normalized);
      final compound = Compound.fromDbMap(
        row,
        category: catalogue?.category ?? CompoundCategory.custom,
      );
      _rows[normalized] = catalogue == null
          ? compound
          : compound.copyWith(
              synonyms: compound.synonyms.isEmpty
                  ? catalogue.synonyms
                  : compound.synonyms,
              halfLifeFactId:
                  compound.halfLifeFactId ?? catalogue.halfLifeFactId,
            );
    }
    _syncActive();
  }

  Future<void> migrateLegacy(SharedPreferences preferences) async {
    final incoming = <Molecule>[];
    final prefRaw = preferences.getString(_legacyCustomMoleculesKey);
    if (prefRaw != null) {
      incoming.addAll(_decodeMolecules(prefRaw));
    }
    final settingRows = await _db.query(
      'nikki_settings',
      where: 'key = ?',
      whereArgs: [_legacyCustomMoleculesKey],
    );
    for (final row in settingRows) {
      incoming.addAll(_decodeMolecules(row['value'] as String));
    }

    if (incoming.isNotEmpty) {
      final batch = _db.batch();
      for (final molecule in incoming) {
        if (CompoundCatalogue.monaMoleculeNames
            .contains(molecule.normalizedName)) {
          continue;
        }
        if (_rows.containsKey(molecule.normalizedName)) continue;
        final compound = Compound.fromMolecule(
          molecule,
          category:
              CompoundCatalogue.byName(molecule.normalizedName)?.category ??
                  CompoundCategory.custom,
        );
        batch.insert(
          'nikki_compounds',
          compound.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      await batch.commit(noResult: true);
    }

    if (settingRows.isNotEmpty) {
      await _db.delete(
        'nikki_settings',
        where: 'key = ?',
        whereArgs: [_legacyCustomMoleculesKey],
      );
    }
    if (prefRaw != null) {
      await preferences.remove(_legacyCustomMoleculesKey);
    }
    if (incoming.isNotEmpty) await load();
  }

  List<Compound> get ownCompounds => [
        for (final compound in _rows.values)
          if (compound.isCustom) compound
      ];

  List<Compound> get allCompounds {
    final merged = <String, Compound>{
      for (final compound in CompoundCatalogue.all)
        compound.normalizedName: compound,
      for (final entry in _rows.entries) entry.key: entry.value,
    };
    return merged.values.toList();
  }

  Compound? byName(String name) {
    final normalized = name.trim().toLowerCase();
    return _rows[normalized] ?? CompoundCatalogue.byName(normalized);
  }

  Future<void> save(Compound compound, {String? previousNormalizedName}) async {
    final normalized = compound.normalizedName;
    final previous = previousNormalizedName?.trim().toLowerCase();
    if (previous != null && previous != normalized) {
      await _db.delete(
        'nikki_compounds',
        where: 'normalizedName = ?',
        whereArgs: [previous],
      );
      _rows.remove(previous);
    }
    final catalogue = CompoundCatalogue.byName(normalized);
    final stored = compound.copyWith(
      category: catalogue?.category ?? CompoundCategory.custom,
    );
    await _db.insert(
      'nikki_compounds',
      stored.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _rows[normalized] = stored;
    _syncActive();
  }

  Future<void> delete(String name) async {
    final normalized = name.trim().toLowerCase();
    _rows.remove(normalized);
    await _db.delete(
      'nikki_compounds',
      where: 'normalizedName = ?',
      whereArgs: [normalized],
    );
    _syncActive();
  }

  void batchSaveImported(Batch batch, Iterable<Molecule> molecules) {
    final known = {
      ...CompoundCatalogue.monaMoleculeNames,
      ..._rows.keys,
    };
    for (final molecule in molecules) {
      final normalized = molecule.normalizedName;
      if (!known.add(normalized)) continue;
      if (CompoundCatalogue.contains(normalized)) continue;
      final compound = Compound.fromMolecule(molecule);
      batch.insert(
        'nikki_compounds',
        compound.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  void _syncActive() {
    _activeCompounds
      ..clear()
      ..addAll(_rows);
  }

  List<Molecule> _decodeMolecules(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map)
            MoleculeMapper.fromMap(Map<String, dynamic>.from(item)),
      ];
    } catch (_) {
      return const [];
    }
  }
}
