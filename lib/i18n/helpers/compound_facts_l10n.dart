import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/compound_facts.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/helpers/compound_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/compound_store.dart';

/// @agent claude-opus-5-6
extension CompoundGroupL10n on CompoundGroup {
  String get localizedName => switch (this) {
        CompoundGroup.weightAndBloodSugar => t.topicWeightAndBloodSugar,
        CompoundGroup.hormones => t.topicHormones,
        CompoundGroup.hormoneBlockers => t.topicHormoneBlockers,
        CompoundGroup.growthHormoneAndMuscle => t.topicGrowthHormoneAndMuscle,
        CompoundGroup.tissueAndImmuneSystem => t.topicTissueAndImmuneSystem,
        CompoundGroup.skinAndHair => t.topicSkinAndHair,
        CompoundGroup.sexualityAndFertility => t.topicSexualityAndFertility,
        CompoundGroup.brainAndSleep => t.topicBrainAndSleep,
        CompoundGroup.cellsAndAging => t.topicCellsAndAging,
        CompoundGroup.vitamins => t.topicVitamins,
        CompoundGroup.mineralsAndNutrients => t.topicMineralsAndNutrients,
        CompoundGroup.otherMedicines => t.topicOtherMedicines,
      };
}

/// @agent claude-opus-5-6
extension FactAspectL10n on FactAspect {
  String get localizedName => switch (this) {
        FactAspect.status => t.aspectStatus,
        FactAspect.mechanism => t.aspectMechanism,
        FactAspect.studied => t.aspectStudied,
        FactAspect.dose => t.aspectDose,
        FactAspect.taking => t.aspectTaking,
        FactAspect.halfLife => t.halfLife,
        FactAspect.sideEffects => t.aspectSideEffects,
        FactAspect.warnings => t.aspectWarnings,
        FactAspect.storage => t.aspectStorage,
        FactAspect.units => t.aspectUnits,
        FactAspect.labs => t.aspectLabs,
      };
}

/// @agent claude-opus-5-6
extension ScopedFactsL10n on ScopedFacts {
  String? get localizedScope => switch (scope) {
        FactScope.itself => null,
        FactScope.withOthers =>
          t.factsTogetherWith(names: _joinedNames(alongside)),
        FactScope.several => _about(t.factsAboutSeveral),
        FactScope.others => _about(t.factsAbout),
        FactScope.part => [
            t.factsOnPart(names: _joinedNames(parts)),
            if (compounds.length > 1 || !compounds.every(parts.contains))
              _about(compounds.length > 1 ? t.factsAboutSeveral : t.factsAbout)
            else if (alongside.isNotEmpty)
              t.factsTogetherWith(names: _joinedNames(alongside)),
          ].join('\n'),
      };

  String _about(String Function({required Object names}) about) => [
        about(names: _joinedNames(compounds)),
        if (alongside.isNotEmpty)
          t.factsTogetherWith(names: _joinedNames(alongside)),
      ].join('\n');
}

String _joinedNames(Set<String> compounds) {
  final names = {for (final it in compounds) _nameOf(it)}.toList();
  return names.length < 2
      ? names.join()
      : t.namesJoined(
          names: names.take(names.length - 1).join(', '),
          last: names.last,
        );
}

String _nameOf(String compound) {
  if (compound == swallowedAlongsideTag) return t.swallowedMedicines;
  final known = activeCompoundByKey(compound) ??
      CompoundCatalogue.all
          .where((it) =>
              it.synonyms.any((synonym) => synonym.toLowerCase() == compound))
          .firstOrNull;
  return known?.localizedName ?? compound;
}
