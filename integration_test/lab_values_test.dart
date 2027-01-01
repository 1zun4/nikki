import 'dart:io';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/ui/views/levels/lab_values/lab_chart.dart';
import 'package:path_provider/path_provider.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';

import 'support/helpers.dart';

const _belowLimit = '<\u00A00.60\u00A0mg/L';
const _editPage = 'Edit blood test';

/// @agent claude-opus-5-6
class _ReportPicker extends FileSelectorPlatform {
  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async {
    final folder = await getTemporaryDirectory();
    final file = File('${folder.path}/report.pdf');
    await file.writeAsString('%PDF-1.4 invented');
    return XFile(file.path);
  }
}

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> tapKey(String key) => this(ValueKey(key)).scrollTo().tap();

  Future<void> type(String key, String text) =>
      this(ValueKey(key)).scrollTo().enterText(text);

  Future<void> openLevels() => this(const ValueKey('navTabLevels')).tap();

  Future<void> openMarker(String marker) => this(ValueKey('labMarker_$marker'))
      .$(Symbols.chevron_right_rounded)
      .scrollTo()
      .tap();

  Future<void> saveValue() async {
    await this(const ValueKey('saveLabResult')).tap();
    await waitUntilGone(this(const ValueKey('saveLabResult')));
  }
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('a report with a value below its limit, and its end', ($) async {
    FileSelectorPlatform.instance = _ReportPicker();
    await $.launchApp();
    await $.openLevels();
    await $(find.byTooltip('Add a blood test')).tap();

    await $.tapKey('addLabResult');
    await $(const ValueKey('labMarkerSearch')).enterText('CRP');
    await $.tapKey('labMarker_crp');
    await $.tapKey('labBound');
    await $.type('labValue', '0.60');
    await $.tapKey('labUnit_mg/L');
    await $.type('labReferenceRange', '< 5.0');
    await $.saveValue();
    await $(find.textContaining(_belowLimit)).waitUntilVisible();

    await $.tapKey('addLabResult');
    await $(const ValueKey('labMarkerSearch')).enterText('Invented marker');
    await $.tapKey('labMarkerByName');
    await $.type('labValue', '12');
    await $.saveValue();
    await $(const ValueKey('labResult_1')).waitUntilVisible();

    await $.tapKey('addLabReport');
    await $(_editPage).waitUntilVisible();
    await $.tapKey('chooseFile');
    await $('report.pdf').scrollTo();
    await $('Save').tap();
    await $.waitUntilGone($(_editPage));

    final db = await AppDatabase.getInstance().database;
    final test = (await db.query('blood_tests')).single;
    expect(test['estradiolLevels'], isNull);
    final rows = await db.query('nikki_lab_results', orderBy: 'position');
    expect(rows.map((row) => (row['marker'], row['bound'], row['value'])), [
      ('crp', 'below', '0.60'),
      ('Invented marker', 'exact', '12'),
    ]);
    expect(rows.map((row) => row['bloodTestId']).toSet(), {test['id']});
    final file = (await db.query('nikki_files')).single;
    expect(file['bloodTestId'], test['id']);

    await $.openMarker('crp');
    await $(const ValueKey('labLegend_below')).waitUntilVisible();
    await $(_belowLimit).tap();
    await $('Delete').tap();
    await $(confirmDeleteButton).tap();
    await $.waitUntilGone($(_editPage));
    await $.goBack();
    await $('Add a blood test or log an estradiol injection to get started')
        .waitUntilVisible();

    expect(await db.query('blood_tests'), isEmpty);
    expect(await db.query('nikki_lab_results'), isEmpty);
    expect(await db.query('nikki_files'), isEmpty);
  });

  patrolTest('each unit has its own chart', ($) async {
    await $.launchApp();
    final bloodTests = $.tester
        .element(find.byIcon(Symbols.settings_rounded))
        .read<BloodTestProvider>();
    for (final (days, value, unit) in [
      (90, '1.2', 'mg/L'),
      (60, '0.9', 'mg/l'),
      (30, '0.12', 'mg/dL'),
    ]) {
      await bloodTests.add(
        BloodTest(
          id: days,
          dateTime: Date.today()
              .subtract(Duration(days: days))
              .toDateTimeAt(const TimeOfDay(hour: 8, minute: 0))
              .toUtc(),
          timeZone: 'Etc/UTC',
        ),
        labResults: [LabResult(marker: 'crp', value: value, unit: unit)],
      );
    }

    await $.openLevels();
    await $.openMarker('crp');
    await $(find.textContaining('Each unit has its own chart.',
            findRichText: true))
        .waitUntilVisible();
    expect(
      $.tester
          .widgetList<LabChart>(find.byType(LabChart, skipOffstage: false))
          .where((chart) => !chart.isSmall)
          .map((chart) => chart.entries.length),
      [1, 2],
    );
  });
}
