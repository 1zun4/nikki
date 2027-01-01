import 'dart:convert';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/peptide_tracker.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../diary.dart';

/// @agent claude-opus-5-6
void main() {
  tzdata.initializeTimeZones();
  initializeDateFormatting();
  final path = Platform.environment['PEPTIDE_TRACKER_EXPORT'];

  test(
    'an own export comes in whole',
    () async {
      final report = <String>[];
      var isWhole = true;
      void check(String what, bool agrees, [String detail = '']) {
        report.add('${agrees ? 'ok   ' : 'FAIL '} $what$detail');
        isWhole &= agrees;
      }

      try {
        SharedPreferences.setMockInitialValues({});
        final db = await AppDatabase.getInstance().database;
        final preferences = await PreferencesService.init();
        final bytes = await File(path!).readAsBytes();
        final file = jsonDecode(utf8.decode(bytes)) as Map<String, Object?>;
        int inFile(String section) => switch (file[section]) {
              final List<Object?> list => list.length,
              _ => 0,
            };
        Future<Incoming> read() async =>
            (await const PeptideTracker().read(bytes, dayStart: 240))!;

        final incoming = await read();
        for (final (:name, :inFile, :read) in incoming.sections) {
          report.add('      $name: $read of $inFile read');
        }
        for (final part in incoming.unusedParts) {
          report.add('      not used: ${part.section}, '
              '${part.field ?? 'whole entries'}, ${part.reason.name}, '
              '${part.count}');
        }
        report.add('      questions: ${incoming.questions.length}');
        final rows = incoming.rows;
        int rowsOf(String table) =>
            rows.where((row) => row.table == table).length;

        final merge = await Merge.prepare(db, 'peptide_tracker', rows);
        await merge.apply({}, preferences);
        Future<int> stored(String table) async =>
            (await db.query(table)).length;

        for (final (section, table) in [
          ('dose_history', 'medication_intakes'),
          ('treatment_plans', 'medication_schedules'),
          ('inventory', 'nikki_vials'),
          ('mixing_liquids', 'nikki_mixing_liquids'),
          ('batches', 'nikki_batches'),
        ]) {
          final count = await stored(table);
          check('$section in Nikki', count == inFile(section),
              ': $count of ${inFile(section)}');
        }
        for (final table in {for (final row in rows) row.table}) {
          if (table == 'nikki_settings' || table == 'nikki_people') continue;
          if (table == 'nikki_intake_supplies') continue;
          check('rows of $table', await stored(table) == rowsOf(table),
              ': ${await stored(table)} of ${rowsOf(table)}');
        }
        check('links are whole',
            (await db.rawQuery('PRAGMA foreign_key_check')).isEmpty);

        final strengths = <int, (Decimal, Decimal)>{};
        for (final row in merge.rows) {
          if (row.table == 'supply_items') {
            final item = (await db.supplies())[row.id] as MedicationSupplyItem;
            strengths[row.id] = (
              Decimal.parse('${row.values['totalDose']}') -
                  Decimal.parse('${row.values['usedDose']}'),
              item.remainingDose,
            );
          }
        }
        check(
            'vials hold what the file says',
            strengths.values.every((it) => it.$1 == it.$2),
            ': ${strengths.values.where((it) => it.$1 == it.$2).length}'
                ' of ${strengths.length}');
        final histories = await readVialHistories(db, strengths.keys.toSet());
        check(
            'vial histories add up',
            strengths.entries
                .every((it) => histories[it.key]!.left == it.value.$2));

        final before = await db.dump();
        final again =
            await Merge.prepare(db, 'peptide_tracker', (await read()).rows);
        check('a second import finds nothing',
            again.rows.every((row) => row.state == MergeState.present));
        for (final row in again.rows) {
          if (row.state == MergeState.present) continue;
          report.add('      ${row.table} ${row.state.name}: '
              '${row.differences.join(', ')}');
        }
        await again.apply({}, preferences);
        check('and changes nothing',
            jsonEncode(before) == jsonEncode(await db.dump()));
      } catch (error, stack) {
        isWhole = false;
        report.add('FAIL  ${error.runtimeType}');
        report.addAll('$stack'
            .split('\n')
            .where((line) => line.contains('package:mona'))
            .take(8));
      }
      for (final line in report) {
        stdout.writeln(line);
      }
      expect(isWhole, isTrue, reason: 'see the lines marked FAIL');
    },
    skip: path == null ? 'PEPTIDE_TRACKER_EXPORT names no file' : null,
  );
}
