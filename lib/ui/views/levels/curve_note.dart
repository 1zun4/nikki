import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class CurveNote extends StatelessWidget {
  const CurveNote({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final uncertainty =
        context.watch<FactProvider>().factById('estradiol_curve_uncertainty');
    final isCalibrated = context.watch<PreferencesService>().calibrationEnabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: pagePadding,
          child: Text(t.curveEstimate, style: theme.textTheme.titleSmall),
        ),
        if (uncertainty != null) FactTile(uncertainty),
        Padding(
          padding: pagePadding.copyWith(bottom: 16),
          child: Text(
            isCalibrated ? t.curveCalibration : t.curveCalibrationOff,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class CurveLabel extends StatelessWidget {
  const CurveLabel({super.key});

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      style: TextButton.styleFrom(
          textStyle: Theme.of(context).textTheme.labelMedium),
      icon: const Icon(Symbols.info_rounded),
      label: Text(t.curveEstimate),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => const SafeArea(
          child: SingleChildScrollView(child: CurveNote()),
        ),
      ),
    );
  }
}
