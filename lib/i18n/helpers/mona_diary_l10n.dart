import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/mona_diary.dart';

/// @agent claude-opus-5-6
extension UnreadableL10n on Unreadable {
  String get localizedName => switch (this) {
        Unreadable.scheduleRhythm => t.monaLacksScheduleRhythm,
        Unreadable.scheduleRoute => t.monaLacksScheduleRoute,
        Unreadable.scheduleAmount => t.monaLacksScheduleAmount,
        Unreadable.doseRoute => t.monaLacksDoseRoute,
        Unreadable.doseIntravenous => t.monaLacksDoseIntravenous,
        Unreadable.doseAmount => t.monaLacksDoseAmount,
        Unreadable.doseWaste => t.monaLacksDoseWaste,
        Unreadable.supplyRoute => t.monaLacksSupplyRoute,
        Unreadable.supplyMeasure => t.monaLacksSupplyMeasure,
        Unreadable.supplyAmount => t.monaLacksSupplyAmount,
      };
}

/// @agent claude-opus-5-6
extension NikkisPartL10n on NikkisPart {
  String get localizedName => switch (this) {
        NikkisPart.scheduleChanges => t.monaLacksScheduleChanges,
        NikkisPart.scheduleNotes => t.monaLacksScheduleNotes,
        NikkisPart.scheduleColors => t.monaLacksScheduleColors,
        NikkisPart.scheduleDetails => t.monaLacksScheduleDetails,
        NikkisPart.skippedDoses => t.importSkippedDoses,
        NikkisPart.doseDetails => t.importIntakeDetails,
        NikkisPart.furtherVials => t.monaLacksFurtherVials,
        NikkisPart.siteGroups => t.monaLacksSiteGroups,
        NikkisPart.vials => t.importVials,
        NikkisPart.pens => t.monaLacksPens,
        NikkisPart.sprays => t.monaLacksSprays,
        NikkisPart.packs => t.monaLacksPacks,
        NikkisPart.powders => t.monaLacksPowders,
        NikkisPart.liquids => t.importLiquids,
        NikkisPart.batches => t.batches,
        NikkisPart.stockCorrections => t.importSectionVolumeAdjustments,
        NikkisPart.supplyNotes => t.monaLacksSupplyNotes,
        NikkisPart.labValues => t.labOtherValues,
        NikkisPart.symptoms => t.symptoms,
        NikkisPart.symptomChecks => t.symptomChecks,
        NikkisPart.photos => t.progressPhotos,
        NikkisPart.files => t.importFiles,
        NikkisPart.bodyValues => t.monaLacksBodyValues,
        NikkisPart.meals => t.meals,
        NikkisPart.compounds => t.monaLacksCompounds,
        NikkisPart.halfLives => t.monaLacksHalfLives,
      };
}
