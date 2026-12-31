import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';

import 'support/helpers.dart';

const _question = 'Did you notice anything?';

DateTime _noonDaysAgo(int days) => Date.today()
    .subtract(Duration(days: days))
    .toDateTimeAt(const TimeOfDay(hour: 12, minute: 0));

/// @agent claude-opus-5-6
extension on PatrolIntegrationTester {
  Future<void> tapKey(String key) => this(ValueKey(key)).scrollTo().tap();

  T provider<T>() =>
      tester.element(find.byIcon(Symbols.settings_rounded)).read<T>();

  Future<void> launchWithDoses() async {
    await launchApp();
    await provider<MedicationIntakeProvider>().addAll([
      for (final (id, days) in [(1, 10), (2, 1)])
        MedicationIntake(
          id: id,
          takenDateTime: _noonDaysAgo(days).toUtc(),
          takenTimeZone: 'Etc/UTC',
          takenDose: Decimal.fromInt(100),
          molecule: const Molecule(name: 'vitamin c', massUnit: 'mg'),
          administrationRoute: AdministrationRoute.oral,
          dosingBasis: DosingBasis.mass,
        ),
      MedicationIntake(
        id: 3,
        takenDateTime: _noonDaysAgo(4).toUtc(),
        takenTimeZone: 'Etc/UTC',
        takenDose: Decimal.fromInt(5),
        molecule: KnownMolecules.estradiol,
        ester: Ester.enanthate,
        administrationRoute: AdministrationRoute.injection,
        dosingBasis: DosingBasis.mass,
      ),
    ]);
    await this(_question).waitUntilVisible();
  }
}

/// @agent claude-opus-5-6
void main() {
  patrolTest('answer the question with a symptom and see its days', ($) async {
    final today = Date.today();
    final yesterday = today.subtract(const Duration(days: 1));
    await $.launchWithDoses();

    await $.tapKey('noticedSomething');
    await $.tapKey('word_nausea');
    if (yesterday.month != today.month) await $.tapKey('previousMonth');
    await $.tapKey('pickDay_${yesterday.month}_${yesterday.day}');
    await $.tapKey('beganEarlier');
    await $.tapKey('impact_gotInTheWay');
    await $(const ValueKey('symptomNote')).scrollTo().enterText('Mornings');
    await $(const ValueKey('saveSymptom')).tap();

    await $(ListTile).containing('Nausea').tap();
    await $('Mornings').waitUntilVisible();
    await $(find.textContaining('It says nothing about a cause.',
            findRichText: true))
        .waitUntilVisible();
    await $(const ValueKey('taken_2')).scrollTo();
    await $(const ValueKey('estradiolOfDay')).scrollTo();
    expect($(const ValueKey('taken_1')), findsNothing);

    await $.tapKey('editSymptom');
    await $.tapKey('impact_stoppedTheDay');
    await $(const ValueKey('saveSymptom')).tap();
    await $(find.textContaining('Stopped the day')).waitUntilVisible();
    await $.goBack();
    await $.goBack();
    await $(const ValueKey('openSymptoms')).scrollTo();
    expect($(_question), findsNothing);
    expect($(find.textContaining('Nausea • ')), findsOneWidget);

    final symptoms = $.provider<SymptomProvider>();
    final db = await AppDatabase.getInstance().database;
    final row = (await db.query('nikki_symptoms')).single;
    expect(row['name'], 'nausea');
    expect(row['impact'], 'stoppedTheDay');
    expect(row['beganEarlier'], 1);
    expect(row['note'], 'Mornings');
    expect(
        row['checkId'], (await db.query('nikki_symptom_checks')).single['id']);
    expect(symptoms.symptoms.single.days, [yesterday]);
  });

  patrolTest('feel fine, take it back and switch the question off', ($) async {
    await $.launchWithDoses();
    await $.tapKey('feltFine');
    await $(find.textContaining('Felt fine • ')).scrollTo();
    expect($(_question), findsNothing);

    await $.tapKey('openSymptoms');
    await $(ListTile).containing('Felt fine').tap();
    await $(confirmDeleteButton).tap();
    await $('Symptoms you enter will appear here').waitUntilVisible();
    await $.goBack();
    await $(_question).waitUntilVisible();

    await $.tapKey('openSymptoms');
    await $.tapKey('asksForSymptoms');
    await $.goBack();
    expect($(_question), findsNothing);

    final db = await AppDatabase.getInstance().database;
    expect(await db.query('nikki_symptom_checks'), isEmpty);
  });
}
