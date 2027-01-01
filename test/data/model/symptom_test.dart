import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/symptom_check.dart';
import 'package:mona/i18n/helpers/symptom_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

Date _day(int month, int day, [int year = 2026]) =>
    Date(year: year, month: month, day: day);

/// @agent claude-opus-5-6
void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
  });

  tearDown(() => LocaleSettings.setLocaleRawSync('en'));

  test('a symptom over several days comes back as it was', () {
    final symptom = Symptom(
      name: 'Cold hands',
      days: [_day(6, 5), _day(6, 3), _day(6, 5), _day(6, 4)],
      beganEarlier: true,
      impact: SymptomImpact.stoppedTheDay,
      note: ' as written ',
      compound: 'vitamin c',
      checkId: 3,
    );

    expect(symptom.days, [_day(6, 3), _day(6, 4), _day(6, 5)]);
    expect(symptom.lastDay, _day(6, 5));
    expect(Symptom.fromMap(symptom.toMap()), symptom);
    expect(Symptom.fromMap({...symptom.toMap(), 'note': null}), isNot(symptom));
  });

  test('a symptom without days stands on the day it was entered', () {
    final symptom = Symptom(
      name: 'nausea',
      days: const [],
      enteredAt: DateTime(2026, 6, 4, 2),
    );

    expect(symptom.lastDay, _day(6, 3));
  });

  test('a word of the list is found in the language of the app', () {
    expect(symptomNameFrom(' nausea '), 'nausea');
    expect(symptomNameFrom('Cold hands '), 'Cold hands');
    LocaleSettings.setLocaleRawSync('de');
    expect(symptomNameFrom('übelkeit'), 'nausea');
    expect(Symptom(name: 'nausea', days: const []).localizedName, 'Übelkeit');
    expect(Symptom(name: 'Cold hands', days: const []).localizedName,
        'Cold hands');
  });

  test('days next to each other are one range, over a clock change too', () {
    withClock(Clock.fixed(DateTime(2026, 4, 1, 12)), () {
      expect(
        [
          _day(12, 31, 2025),
          for (var day = 27; day <= 30; day++) _day(3, day),
          _day(4, 1),
        ].localizedRanges('en'),
        'Dec 31, 2025, Mar 27 – Mar 30, Apr 1',
      );
    });
  });

  group('the weekly question', () {
    (Date, Date)? due(Date today, {Date? lastAnswer, Date? firstDose}) =>
        switch (SymptomCheck.due(
          today: today,
          lastAnswer: lastAnswer,
          firstDose: firstDose,
        )) {
          (:final firstDay, :final lastDay) => (firstDay, lastDay),
          null => null,
        };

    test('comes a week after the last answer and covers that week', () {
      expect(due(_day(1, 8), lastAnswer: _day(1, 2)), isNull);
      expect(due(_day(1, 9), lastAnswer: _day(1, 2)), (_day(1, 2), _day(1, 9)));
    });

    test('answered late, it covers every day since the last answer', () {
      expect(
          due(_day(1, 20), lastAnswer: _day(1, 2)), (_day(1, 2), _day(1, 20)));
      expect(due(_day(1, 26), lastAnswer: _day(1, 20)), isNull);
      expect(due(_day(1, 27), lastAnswer: _day(1, 20)),
          (_day(1, 20), _day(1, 27)));
    });

    test('after a long break it covers four weeks', () {
      expect(
          due(_day(6, 30), lastAnswer: _day(1, 2)), (_day(6, 2), _day(6, 30)));
    });

    test('the first one waits for a week of doses and covers one week', () {
      expect(due(_day(6, 30)), isNull);
      expect(due(_day(6, 30), firstDose: _day(6, 24)), isNull);
      expect(
          due(_day(6, 30), firstDose: _day(1, 1)), (_day(6, 23), _day(6, 30)));
    });

    test('an answer from a later day asks nothing', () {
      expect(due(_day(1, 2), lastAnswer: _day(1, 20)), isNull);
    });

    for (final (name, last, before, after) in [
      (
        'spring',
        _day(3, 25),
        DateTime(2026, 4, 1, 3, 59),
        DateTime(2026, 4, 1, 4)
      ),
      (
        'autumn',
        _day(10, 21),
        DateTime(2026, 10, 28, 3, 59),
        DateTime(2026, 10, 28, 4)
      ),
    ]) {
      test('the week around the clock change in $name has seven days', () {
        (Date, Date)? at(DateTime now) => withClock(
            Clock.fixed(now), () => due(Date.today(), lastAnswer: last));

        expect(at(before), isNull);
        expect(at(after), (last, last.add(const Duration(days: 7))));
      });
    }

    test('one answer per person and day', () {
      SymptomCheck answer(int day) => SymptomCheck(
            person: yourself,
            firstDay: _day(1, 2),
            lastDay: _day(1, day),
            feltFine: true,
          );
      expect(answer(9).id, answer(9).id);
      expect(answer(9).id, isNot(answer(10).id));
    });
  });
}
