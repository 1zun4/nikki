import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/services/preferences_service.dart';

/// @agent claude-opus-5-6
class PlacementManager {
  final MedicationIntakeProvider _intakeProvider;
  final PreferencesService _preferencesService;
  final ScheduleStateProvider _stateProvider;

  const PlacementManager(
    this._intakeProvider,
    this._preferencesService,
    this._stateProvider,
  );

  Set<Placement> get earlierPlacements =>
      _intakeProvider.takenIntakesSortedDesc.lastByPlacement.keys
          .toSet()
          .difference(_preferencesService.placementsList.toSet());

  Set<Placement> get allPlacements =>
      {..._preferencesService.placementsList, ...earlierPlacements};

  Future<void> addAll(Iterable<Placement> placements) {
    final used = _intakeProvider.takenIntakesSortedDesc.lastByPlacement;
    return _preferencesService.addPlacements([
      if (!_preferencesService.hasOwnPlacements)
        ..._preferencesService.placementsList.where(used.containsKey),
      ...placements,
    ]);
  }

  Future<void> remove(Placement placement) =>
      _preferencesService.setPlacementsList([
        for (final it in _preferencesService.placementsList)
          if (it != placement) it,
      ]);

  Future<void> add(Placement placement) =>
      _preferencesService.setPlacementsList(
          {..._preferencesService.placementsList, placement}.toList());

  Future<void> rename(Placement before, Placement after) async {
    final db = await _stateProvider.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final (table, column) in const [
        ('medication_intakes', 'placements'),
        ('nikki_site_groups', 'sites'),
      ]) {
        final rows = await txn.query(
          table,
          columns: ['id', column],
          where: visibleRows(table),
        );
        for (final row in rows) {
          final placements = placementsFromJson(row[column] as String);
          if (!placements.contains(before)) continue;
          batch.update(
            table,
            {column: placementsToJson(placements.renamed(before, after))},
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
      }
      final placements = _preferencesService.placementsList;
      if (placements.contains(before)) {
        _preferencesService.batchSetPlacementsList(
            batch, placements.renamed(before, after));
      }
      await batch.commit(noResult: true);
    });
    await _preferencesService.reload(person: selectedPerson);
    await _intakeProvider.fetchIntakes();
    await _stateProvider.fetchStates();
  }
}
