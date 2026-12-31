import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';

/// @agent claude-opus-5-6
extension SymptomWordL10n on SymptomWord {
  String get localizedName => switch (this) {
        SymptomWord.nausea => t.symptomNausea,
        SymptomWord.vomiting => t.symptomVomiting,
        SymptomWord.diarrhea => t.symptomDiarrhea,
        SymptomWord.constipation => t.symptomConstipation,
        SymptomWord.stomachPain => t.symptomStomachPain,
        SymptomWord.bloating => t.symptomBloating,
        SymptomWord.lessAppetite => t.symptomLessAppetite,
        SymptomWord.headache => t.symptomHeadache,
        SymptomWord.dizziness => t.symptomDizziness,
        SymptomWord.tiredness => t.symptomTiredness,
        SymptomWord.poorSleep => t.symptomPoorSleep,
        SymptomWord.hotFlashes => t.symptomHotFlashes,
        SymptomWord.sweating => t.symptomSweating,
        SymptomWord.palpitations => t.symptomPalpitations,
        SymptomWord.moodSwings => t.symptomMoodSwings,
        SymptomWord.lowMood => t.symptomLowMood,
        SymptomWord.anxiety => t.symptomAnxiety,
        SymptomWord.breastTenderness => t.symptomBreastTenderness,
        SymptomWord.jointPain => t.symptomJointPain,
        SymptomWord.muscleCramps => t.symptomMuscleCramps,
        SymptomWord.pimples => t.symptomPimples,
        SymptomWord.itching => t.symptomItching,
        SymptomWord.soreInjectionSite => t.symptomSoreInjectionSite,
        SymptomWord.hairLoss => t.symptomHairLoss,
      };
}

/// @agent claude-opus-5-6
extension SymptomImpactL10n on SymptomImpact {
  String get localizedName => switch (this) {
        SymptomImpact.noticed => t.impactNoticed,
        SymptomImpact.gotInTheWay => t.impactGotInTheWay,
        SymptomImpact.stoppedTheDay => t.impactStoppedTheDay,
      };
}

/// @agent claude-opus-5-6
extension SymptomL10n on Symptom {
  String get localizedName => word?.localizedName ?? name;

  String localizedSummary(String languageTag) => [
        if (impact case final impact?) impact.localizedName,
        if (days.isNotEmpty) days.localizedRanges(languageTag),
        if (beganEarlier) t.beganEarlier,
      ].join(' • ');
}

/// @agent claude-opus-5-6
String symptomNameFrom(String text) {
  final name = text.trim();
  return SymptomWord.values
          .firstWhereOrNull(
              (it) => it.localizedName.toLowerCase() == name.toLowerCase())
          ?.name ??
      name;
}

/// @agent claude-opus-5-6
extension CompoundKeyL10n on PreferencesService {
  String compoundNameOf(String key) =>
      compoundByKey(key)?.toMolecule().localizedName ?? key;
}

/// @agent claude-opus-5-6
extension DaysL10n on List<Date> {
  String localizedRanges(String languageTag) => [
        for (final range in splitBetween((a, b) => b.differenceInDays(a) > 1))
          {range.first, range.last}
              .map((it) => it.localizedShort(languageTag))
              .join(' – '),
      ].join(', ');
}

/// @agent claude-opus-5-6
extension DateL10n on Date {
  String localizedShort(String languageTag) => format(year == Date.today().year
      ? DateFormat.MMMd(languageTag)
      : DateFormat.yMMMd(languageTag));
}

/// @agent claude-opus-5-6
extension PeriodL10n on BuildContext {
  String localizedPeriod(Date first, Date last) => t.fromTo(
        from: first.localizedShort(intlLanguageTag),
        to: last.localizedShort(intlLanguageTag),
      );
}
