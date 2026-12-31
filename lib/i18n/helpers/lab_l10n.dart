import 'package:collection/collection.dart';
import 'package:mona/data/model/lab_marker.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/i18n/helpers/half_life_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

const _noBreak = '\u00A0';

final _notInName = RegExp(r'[^\p{L}\p{N}]', unicode: true);
final _beside = RegExp('17(beta|β|b)|e2|gesamt|total');
final _oneSeparator = RegExp(r'^\s*[1-9]\d{0,2}([.,])\d{3}\s*$');
final _severalSeparators = RegExp(r'^\s*\d+[.,](\d+[.,])+\d+\s*$');

/// @agent claude-opus-5-6
extension LabMarkerL10n on LabMarker {
  String get localizedName => nameIn(t);

  String get shortName => localizedName.split(' (').first;

  Iterable<String> get names => {
        nameIn(t),
        nameIn(AppLocale.en.buildSync()),
        nameIn(AppLocale.de.buildSync()),
      };

  String nameIn(Translations texts) => switch (this) {
        LabMarker.lh => texts.labMarkerLh,
        LabMarker.fsh => texts.labMarkerFsh,
        LabMarker.prolactin => texts.labMarkerProlactin,
        LabMarker.progesterone => texts.labMarkerProgesterone,
        LabMarker.estrone => texts.labMarkerEstrone,
        LabMarker.shbg => texts.labMarkerShbg,
        LabMarker.freeTestosterone => texts.labMarkerFreeTestosterone,
        LabMarker.dihydrotestosterone => texts.labMarkerDihydrotestosterone,
        LabMarker.dheaSulfate => texts.labMarkerDheaSulfate,
        LabMarker.igf1 => texts.labMarkerIgf1,
        LabMarker.cortisol => texts.labMarkerCortisol,
        LabMarker.insulin => texts.labMarkerInsulin,
        LabMarker.tsh => texts.labMarkerTsh,
        LabMarker.freeT3 => texts.labMarkerFreeT3,
        LabMarker.freeT4 => texts.labMarkerFreeT4,
        LabMarker.hba1c => texts.labMarkerHba1c,
        LabMarker.glucose => texts.labMarkerGlucose,
        LabMarker.totalCholesterol => texts.labMarkerTotalCholesterol,
        LabMarker.ldlCholesterol => texts.labMarkerLdlCholesterol,
        LabMarker.hdlCholesterol => texts.labMarkerHdlCholesterol,
        LabMarker.triglycerides => texts.labMarkerTriglycerides,
        LabMarker.lipoproteinA => texts.labMarkerLipoproteinA,
        LabMarker.apolipoproteinB => texts.labMarkerApolipoproteinB,
        LabMarker.alt => texts.labMarkerAlt,
        LabMarker.ast => texts.labMarkerAst,
        LabMarker.ggt => texts.labMarkerGgt,
        LabMarker.alkalinePhosphatase => texts.labMarkerAlkalinePhosphatase,
        LabMarker.lipase => texts.labMarkerLipase,
        LabMarker.creatineKinase => texts.labMarkerCreatineKinase,
        LabMarker.bilirubin => texts.labMarkerBilirubin,
        LabMarker.albumin => texts.labMarkerAlbumin,
        LabMarker.creatinine => texts.labMarkerCreatinine,
        LabMarker.cystatinC => texts.labMarkerCystatinC,
        LabMarker.egfr => texts.labMarkerEgfr,
        LabMarker.urea => texts.labMarkerUrea,
        LabMarker.uricAcid => texts.labMarkerUricAcid,
        LabMarker.sodium => texts.labMarkerSodium,
        LabMarker.potassium => texts.labMarkerPotassium,
        LabMarker.calcium => texts.labMarkerCalcium,
        LabMarker.magnesium => texts.labMarkerMagnesium,
        LabMarker.phosphate => texts.labMarkerPhosphate,
        LabMarker.haemoglobin => texts.labMarkerHaemoglobin,
        LabMarker.haematocrit => texts.labMarkerHaematocrit,
        LabMarker.redCells => texts.labMarkerRedCells,
        LabMarker.mcv => texts.labMarkerMcv,
        LabMarker.whiteCells => texts.labMarkerWhiteCells,
        LabMarker.platelets => texts.labMarkerPlatelets,
        LabMarker.ferritin => texts.labMarkerFerritin,
        LabMarker.iron => texts.labMarkerIron,
        LabMarker.transferrinSaturation => texts.labMarkerTransferrinSaturation,
        LabMarker.vitaminD => texts.labMarkerVitaminD,
        LabMarker.parathyroidHormone => texts.labMarkerParathyroidHormone,
        LabMarker.vitaminB12 => texts.labMarkerVitaminB12,
        LabMarker.holotranscobalamin => texts.labMarkerHolotranscobalamin,
        LabMarker.folate => texts.labMarkerFolate,
        LabMarker.zinc => texts.labMarkerZinc,
        LabMarker.crp => texts.labMarkerCrp,
        LabMarker.psa => texts.labMarkerPsa,
      };
}

/// @agent claude-opus-5-6
extension LabBoundL10n on LabBound {
  String get localizedName => switch (this) {
        LabBound.exact => t.labExact,
        LabBound.below => t.labBelow,
        LabBound.above => t.labAbove,
      };
}

/// @agent claude-opus-5-6
extension LabResultL10n on LabResult {
  String get localizedMarker => knownMarker?.localizedName ?? marker;

  String get shortMarker => knownMarker?.shortName ?? marker;

  String get localizedNumber => value.replaceAll('.', decimalSeparator);

  String get localizedNumberWithBound => bound == LabBound.exact
      ? localizedNumber
      : '${bound.symbol}$_noBreak$localizedNumber';

  String get localizedValue =>
      [localizedNumberWithBound, if (unit.isNotEmpty) unit].join(_noBreak);
}

/// @agent claude-opus-5-6
String? labValueError(String typed) {
  if (typed.trim().isEmpty) return null;
  final separator = _oneSeparator.firstMatch(typed)?[1];
  final isUnclear = separator != null &&
      const {'.', ','}.contains(decimalSeparator) &&
      separator != decimalSeparator;
  if (isUnclear || _severalSeparators.hasMatch(typed)) {
    return t.labThousands(separator: decimalSeparator);
  }
  return LabResult.valueFrom(typed) == null ? t.labOnlyNumber : null;
}

/// @agent claude-opus-5-6
Set<String> get _monasHormones => {
      t.estradiol,
      t.testosterone,
      'estradiol',
      'oestradiol',
      'östradiol',
      'testosterone',
      'testosteron',
    }.map(_letters).toSet();

/// @agent claude-opus-5-6
bool isMonasHormone(String typed) {
  final name = _letters(typed);
  return name == 'e2' ||
      _monasHormones.contains(name) ||
      _monasHormones.contains(name.replaceAll(_beside, ''));
}

/// @agent claude-opus-5-6
bool startsMonasHormone(String typed) {
  final start = _letters(typed);
  return start.length > 2 && _monasHormones.any((it) => it.startsWith(start));
}

/// @agent claude-opus-5-6
String labMarkerFrom(String typed) {
  final text = _comparable(typed);
  return LabMarker.values
          .firstWhereOrNull((marker) => {
                marker.name,
                for (final name in marker.names) ...[
                  name,
                  if (marker != LabMarker.lipoproteinA)
                    ...name.split(RegExp('[(),]')),
                ],
              }.map(_comparable).contains(text))
          ?.name ??
      typed.trim();
}

String _comparable(String text) =>
    LabResult.markerKeyOf(text).replaceAll('μ', 'µ');

String _letters(String text) => text.toLowerCase().replaceAll(_notInName, '');
