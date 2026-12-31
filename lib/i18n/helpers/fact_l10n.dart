import 'package:mona/data/model/fact.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension LocalizedTextL10n on LocalizedText {
  String get localized =>
      LocaleSettings.currentLocale == AppLocale.de ? de : en;
}

/// @agent claude-opus-5-6
extension FactSourceL10n on FactSource {
  String get localizedKind => switch (kind) {
        SourceKind.study => t.sourceStudy(who: who!.localized),
        SourceKind.review when who != null =>
          t.sourceReviewOf(who: who!.localized),
        SourceKind.review => t.sourceReview,
        SourceKind.medicineLabel => t.sourceMedicineLabel(name: name!),
        SourceKind.guideline => t.sourceGuideline(name: name!),
        SourceKind.report => t.sourceReport(name: name!),
        SourceKind.communityModel => t.sourceCommunityModel(name: name!),
      };
}
