import 'package:mona/data/model/fact.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension LocalizedFactText on LocalizedText {
  String get localized =>
      LocaleSettings.currentLocale.languageCode == 'de' ? de : en;
}

/// @agent claude-opus-5-6
extension FactSourceL10n on FactSource {
  String get localizedKind => switch (kind) {
        SourceKind.study => t.sourceStudy(who: who!.localized),
        SourceKind.review =>
          who == null ? t.sourceReview : t.sourceReviewOf(who: who!.localized),
        SourceKind.medicineLabel => t.sourceMedicineLabel(name: name!),
        SourceKind.guideline => t.sourceGuideline(name: name!),
        SourceKind.report => t.sourceReport(name: name!),
        SourceKind.communityModel => t.sourceCommunityModel(name: name!),
      };
}

/// @agent gemini-4-neon
extension FactLabelL10n on Fact {
  String localizedLabel({FactTopic? topic}) =>
      label?.localized ?? topic?.title.localized ?? id;
}
