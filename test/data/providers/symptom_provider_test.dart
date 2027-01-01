import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/symptom_check.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';

import '../../diary.dart';

Date _june(int day) => Date(year: 2026, month: 6, day: day);

SymptomCheck _check({
  bool feltFine = false,
  int lastDay = 9,
  int person = yourself,
}) =>
    SymptomCheck(
      person: person,
      firstDay: _june(2),
      lastDay: _june(lastDay),
      feltFine: feltFine,
    );

/// @agent claude-opus-5-6
void main() {
  const sam = 7;
  late Database db;
  late PreferencesService preferences;
  late SymptomProvider symptoms;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = await AppDatabase.getInstance().database;
    preferences = await PreferencesService.init();
    await db.insert('nikki_people', {'id': sam, 'name': 'Sam'});
    symptoms = SymptomProvider(db: db);
    await symptoms.fetchSymptoms();
  });

  test('everybody sees and answers for themselves', () async {
    await symptoms.add(Symptom(id: 1, name: 'nausea', days: [_june(3)]));
    await symptoms.answerFeltFine(_check(feltFine: true));
    await preferences.setAsksForSymptoms(false);

    preferences = preferences.select(sam);
    symptoms = SymptomProvider(person: sam);
    await symptoms.fetchSymptoms();
    expect(symptoms.isEmpty, isTrue);
    expect(symptoms.questionOn(_june(10), firstDose: _june(1)), isNotNull);
    expect(preferences.asksForSymptoms, isTrue);

    await symptoms.add(Symptom(id: 2, name: 'itching', days: [_june(3)]));
    await symptoms.answerFeltFine(_check(feltFine: true, person: sam));
    expect(symptoms.symptoms.map((it) => it.id), [2]);
    expect(symptoms.checks, hasLength(1));
    await symptoms.update(Symptom(id: 2, name: 'headache', days: [_june(4)]));
    expect(symptoms.symptoms.single.name, 'headache');

    preferences = preferences.select(yourself);
    symptoms = SymptomProvider(person: yourself);
    await symptoms.fetchSymptoms();
    expect(symptoms.symptoms.map((it) => it.id), [1]);
    expect(symptoms.checks, hasLength(1));
    expect(symptoms.questionOn(_june(10), firstDose: _june(1)), isNull);
    expect(await db.query('nikki_symptom_checks'), hasLength(2));

    await db.delete('nikki_symptoms');
    await db.delete('nikki_symptom_checks');
    expect(await db.query('nikki_owners'), isEmpty);
  });

  test('two symptoms can answer one question', () async {
    final check = _check();
    for (final id in [1, 2]) {
      await symptoms.add(
        Symptom(id: id, name: 'nausea', days: [_june(3)], checkId: check.id),
        check: check,
      );
    }

    expect(symptoms.checks, hasLength(1));
    expect(symptoms.symptoms.map((it) => it.checkId), [check.id, check.id]);
  });

  test('a symptom that cannot be written leaves the question open', () async {
    await symptoms.add(Symptom(id: 1, name: 'nausea', days: [_june(3)]));
    final check = _check();

    await expectLater(
      symptoms.add(
        Symptom(id: 1, name: 'itching', days: [_june(3)], checkId: check.id),
        check: check,
      ),
      throwsA(isA<DatabaseException>()),
    );

    await symptoms.fetchSymptoms();
    expect(symptoms.checks, isEmpty);
    expect(symptoms.symptoms.single.name, 'nausea');
  });

  test('the answer stays without its symptom, the symptom without its answer',
      () async {
    final check = _check();
    final symptom =
        Symptom(id: 1, name: 'nausea', days: [_june(3)], checkId: check.id);
    await symptoms.add(symptom, check: check);
    await symptoms.delete(symptom);
    expect(symptoms.symptoms, isEmpty);
    expect(symptoms.questionOn(_june(10), firstDose: _june(1)), isNull);

    await symptoms.add(symptom);
    await symptoms.deleteCheck(symptoms.checks.single);
    expect(symptoms.symptoms.single.checkId, isNull);
    expect(symptoms.questionOn(_june(10), firstDose: _june(1)), isNotNull);
  });

  test('a deleted answer brings back the question of the answer before',
      () async {
    for (final day in [9, 16]) {
      await symptoms.answerFeltFine(_check(feltFine: true, lastDay: day));
    }
    expect(symptoms.questionOn(_june(17)), isNull);

    await symptoms.deleteCheck(symptoms.checks.first);

    expect(symptoms.questionOn(_june(17)),
        (firstDay: _june(9), lastDay: _june(17)));
    await symptoms.deleteCheck(symptoms.checks.single);
    expect(symptoms.questionOn(_june(17)), isNull);
    expect(symptoms.questionOn(_june(17), firstDose: _june(1)),
        (firstDay: _june(10), lastDay: _june(17)));
  });

  test('a suspected compound is in use', () async {
    expect(await preferences.isCompoundInUse('vitamin c'), isFalse);
    await symptoms
        .add(Symptom(name: 'nausea', days: [_june(3)], compound: 'vitamin c'));
    expect(await preferences.isCompoundInUse('Vitamin C'), isTrue);
  });

  test('an import brings symptoms with their answers, once', () async {
    List<IncomingRow> rows({required String note}) => [
          IncomingRow(
            table: 'nikki_symptom_checks',
            key: 'c1',
            values: {..._check().toMap()}..remove('id'),
          ),
          IncomingRow(
            table: 'nikki_symptoms',
            key: 's1',
            values: {
              ...Symptom(
                name: 'Cold hands',
                days: [_june(3), _june(4)],
                note: note,
                enteredAt: DateTime.utc(2026, 6, 9),
              ).toMap(),
              'checkId': const RowLink('nikki_symptom_checks', 'c1'),
            }..remove('id'),
          ),
        ];

    preferences = preferences.select(sam);
    symptoms = SymptomProvider(person: sam);
    final incoming = rows(note: 'mornings');
    await (await Merge.prepare(db, 'other', incoming, person: sam))
        .apply({}, preferences);
    await symptoms.fetchSymptoms();
    expect(symptoms.symptoms.single.days, [_june(3), _june(4)]);
    expect(symptoms.symptoms.single.checkId, symptoms.checks.single.id);

    final again = await Merge.prepare(db, 'other', incoming, person: sam);
    expect(again.rows.map((it) => it.state),
        [MergeState.present, MergeState.present]);

    incoming[1] = rows(note: 'evenings')[1];
    final changed = await Merge.prepare(db, 'other', incoming, person: sam);
    expect(changed.rows.last.differences, ['note']);

    preferences = preferences.select(yourself);
    symptoms = SymptomProvider(person: yourself);
    await symptoms.fetchSymptoms();
    expect(symptoms.isEmpty, isTrue);
  });
}
