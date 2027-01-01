import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/about_compound_tile.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class CurveNote extends StatelessWidget {
  const CurveNote({super.key});

  static void show(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => const SafeArea(
          child: SingleChildScrollView(child: CurveNote()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final facts = context.watch<FactProvider>();
    final uncertainty = facts.factById('estradiol_curve_uncertainty');
    final values = facts.factById('estradiol_curve_values');
    final isCalibrated = context.watch<PreferencesService>().calibrationEnabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: pagePadding,
          child: Text(t.curveEstimate, style: theme.textTheme.titleSmall),
        ),
        if (uncertainty != null) FactTile(uncertainty),
        if (values != null) FactTile(values),
        Padding(
          padding: pagePadding.copyWith(bottom: 16),
          child: Text(
            isCalibrated ? t.curveCalibration : t.curveCalibrationOff,
            style: theme.textTheme.bodyMedium,
          ),
        ),
        const AboutCompoundTile(KnownMolecules.estradiol),
      ],
    );
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class CurveLabel extends StatelessWidget {
  const CurveLabel({super.key, this.isCompact = false});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    if (isCompact) {
      return IconButton(
        tooltip: t.curveEstimate,
        icon: const Icon(Symbols.info_rounded),
        onPressed: () => CurveNote.show(context),
      );
    }

    return TextButton.icon(
      style: TextButton.styleFrom(
          textStyle: Theme.of(context).textTheme.labelMedium),
      icon: const Icon(Symbols.info_rounded),
      label: Text(t.curveEstimate),
      onPressed: () => CurveNote.show(context),
    );
  }
}
