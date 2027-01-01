import 'dart:convert';

import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/i18n/helpers/compound_l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';

const _legacyCustomMoleculesKey = 'custom_molecules';

final Map<String, Compound> _activeCompounds = {};

/// @agent gemini-4-neon
Compound? activeCompoundFor(Molecule molecule) =>
    _activeCompounds[molecule.normalizedName] ??
    CompoundCatalogue.byName(molecule.normalizedName);

/// @agent claude-opus-5-6
extension CompoundMolecule on Molecule {
  Molecule get inKnownUnit => massUnit == DoseUnit.pieces.symbol
      ? activeCompoundFor(this)?.toMolecule() ?? this
      : this;
}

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
/// @agent claude-opus-5-6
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
        _rows[key] = catalogue.copyWith(
          displayUnit: catalogue.rawUnit == 'mg' ? display : null,
          halfLifeHours: Compound.fromDbMap(row).halfLifeHours,
          halfLivesOfEsters: Compound.fromDbMap(row).halfLivesOfEsters,
          parts: _withAmounts(catalogue, Compound.fromDbMap(row).parts),
        );
      } else {
        _rows[key] = Compound.fromDbMap(row, category: CompoundCategory.custom);
      }
    }
  }

  Future<void> migrateLegacy(SharedPreferences preferences) async {
    final inPreferences = preferences.getString(_legacyCustomMoleculesKey);
    final settings = await _db.query(
      'nikki_settings',
      where: 'key = ?',
      whereArgs: [_legacyCustomMoleculesKey],
    );
    if (inPreferences == null && settings.isEmpty) return;

    final fromPreferences =
        inPreferences == null ? null : _readMolecules(inPreferences);
    await _db.transaction((txn) async {
      final batch = txn.batch();
      batchSaveImported(batch, fromPreferences?.molecules ?? const []);
      for (final row in settings) {
        final read = _readMolecules(row['value'] as String);
        batchSaveImported(batch, read.molecules);
        if (read.unread == null) {
          batch.delete('nikki_settings',
              where: 'id = ?', whereArgs: [row['id']]);
        } else {
          batch.update('nikki_settings', {'value': read.unread},
              where: 'id = ?', whereArgs: [row['id']]);
        }
      }
      await batch.commit(noResult: true);
    });

    if (fromPreferences != null) {
      if (fromPreferences.unread case final unread?) {
        await preferences.setString(_legacyCustomMoleculesKey, unread);
      } else {
        await preferences.remove(_legacyCustomMoleculesKey);
      }
    }
    await load();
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
          compound.name.trim().toLowerCase() == normalized ||
          compound.localizedName.trim().toLowerCase() == normalized) {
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
    final vials = await _db.query('nikki_vials', columns: ['parts']);
    for (final vial in vials) {
      for (final part in jsonDecode(vial['parts'] as String) as List) {
        if (CompoundPart.fromMap(Map<String, Object?>.from(part as Map))
                .normalizedCompound ==
            target) {
          return true;
        }
      }
    }
    for (final table in const [
      'medication_schedules',
      'medication_intakes',
      'supply_items',
      'nikki_vials',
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
    final suspected = await _db.query('nikki_symptoms', columns: ['compound']);
    return suspected.any((it) => it['compound'] == target);
  }

  Future<void> save(Compound compound) async {
    final key = compound.key;
    final catalogue = CompoundCatalogue.byName(key);
    if (catalogue != null) {
      final updated = catalogue.copyWith(
        displayUnit: catalogue.rawUnit == 'mg' ? compound.displayUnit : null,
        halfLifeHours: compound.halfLifeHours,
        halfLivesOfEsters: compound.halfLivesOfEsters,
        parts: _withAmounts(catalogue, compound.parts),
      );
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
      if (target != null && target.parts.isNotEmpty) {
        throw ArgumentError('A tablet or blend cannot be an ingredient');
      }
      if (compound.isBlend && part.rawUnit != compound.rawUnit) {
        throw ArgumentError('A blend has one unit');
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

  List<CompoundPart> _withAmounts(
          Compound catalogue, List<CompoundPart> typed) =>
      [
        for (final part in catalogue.parts)
          typed.firstWhere(
            (it) =>
                it.normalizedCompound == part.normalizedCompound &&
                it.rawUnit == part.rawUnit,
            orElse: () => part,
          ),
      ];

  void batchSaveBlends(
    Batch batch,
    Iterable<({Molecule molecule, List<CompoundPart> parts})> blends,
  ) {
    for (final (:molecule, :parts) in blends) {
      final blend =
          byKey(molecule.normalizedName) ?? Compound.fromMolecule(molecule);
      if (blend.parts.isEmpty
          ? !blend.isCustom || !_canHold(blend, parts)
          : !blend.lacksSharesOf(parts)) {
        continue;
      }
      batch.insert(
        'nikki_compounds',
        blend.copyWith(parts: parts).toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  bool _canHold(Compound blend, List<CompoundPart> parts) =>
      blend.rawUnit != DoseUnit.pieces.symbol &&
      parts.length >= 2 &&
      parts.every((part) =>
          part.hasAmount &&
          part.rawUnit == blend.rawUnit &&
          part.normalizedCompound != blend.key &&
          (byKey(part.normalizedCompound)?.parts.isEmpty ?? true));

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

  ({List<Molecule> molecules, String? unread}) _readMolecules(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      return (molecules: const [], unread: raw);
    }
    if (decoded is! List) return (molecules: const [], unread: raw);
    final molecules = <Molecule>[];
    final unread = <Object?>[];
    for (final item in decoded) {
      try {
        final molecule =
            MoleculeMapper.fromMap(Map<String, dynamic>.from(item as Map));
        if (molecule.name.trim().isEmpty || molecule.massUnit.trim().isEmpty) {
          throw FormatException('no name or unit', item);
        }
        molecules.add(molecule);
      } catch (_) {
        unread.add(item);
      }
    }
    return (
      molecules: molecules,
      unread: unread.isEmpty ? null : jsonEncode(unread),
    );
  }
}
