import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/compound_curves.dart';
import 'package:mona/data/model/half_life.dart';
import 'package:mona/i18n/helpers/half_life_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/levels/amount_chart.dart';
import 'package:mona/ui/views/levels/compound_curve_page/compound_curve_page.dart';
import 'package:mona/ui/views/levels/compound_curve_page/diary_curves.dart';
import 'package:mona/ui/views/levels/compound_curve_page/missing_half_lives_page.dart';
import 'package:mona/ui/widgets/minute_ticker.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/util/fractional_days.dart';

/// @agent claude-opus-5-6
class CompoundCurvesCard extends StatefulWidget {
  const CompoundCurvesCard({super.key});

  @override
  State<CompoundCurvesCard> createState() => _CompoundCurvesCardState();
}

/// @agent claude-opus-5-6
class _CompoundCurvesCardState extends State<CompoundCurvesCard>
    with MinuteTicker, DiaryCurves {
  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    if (curves.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final missing = {
      for (final curve in curves)
        if (curve.halfLife == null) curve.key.compound,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(contentInset, 8, contentInset, 0),
          child: Semantics(
            header: true,
            child: Text(t.curvesTitle, style: theme.textTheme.titleSmall),
          ),
        ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          color: theme.colorScheme.surface,
          children: [
            for (final curve in curves)
              if (curve.halfLife case final halfLife?)
                _CurveTile(
                  key: ValueKey('curve_${curve.key.compound}'),
                  curve: curve,
                  halfLife: halfLife,
                  title: titleOf(curve),
                  onTap: () => _open(CompoundCurvePage(curveKey: curve.key)),
                ),
            if (missing.isNotEmpty)
              TappableListTile(
                key: const ValueKey('missingHalfLives'),
                title: t.halfLifeMissing(count: missing.length),
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () => _open(const MissingHalfLivesPage()),
              ),
          ],
        ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _CurveTile extends StatelessWidget {
  final CompoundCurve curve;
  final HalfLife halfLife;
  final String title;
  final VoidCallback onTap;

  const _CurveTile({
    super.key,
    required this.curve,
    required this.halfLife,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = clock.now();
    final from = now.subtract(const Duration(days: 9));
    final to = now.add(const Duration(days: 5));
    final (low, high) = curve.leftAt(halfLife, now);
    final left = curve.molecule.localizedLeft(low, high);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(contentInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(title, style: theme.textTheme.titleMedium),
                  ),
                  const SizedBox(width: 8),
                  Icon(Symbols.chevron_right_rounded,
                      color: theme.colorScheme.onSurface),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                left,
                style: theme.textTheme.headlineSmall
                    ?.copyWith(color: theme.colorScheme.tertiary),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 72,
                child: AmountChart(
                  lines: curve.linesBetween(halfLife, from, to, samples: 100),
                  maxX: to.difference(from).inFractionalDays,
                  nowX: now.difference(from).inFractionalDays,
                  semanticsLabel: '${t.curveLeftNow}: $left',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                estimateOf(curve, halfLife),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
String estimateOf(CompoundCurve curve, HalfLife halfLife) => [
      curve.source == null
          ? t.curveTyped(halfLife: halfLife.localizedText)
          : t.curveSourced(halfLife: halfLife.localizedText),
      if (curve.timeToPeak case final peak?)
        t.curveRisesTo(peak: peak.localizedText),
      if (curve.source?.disagreeingHalfLife case final other?)
        t.curveOtherSources(halfLife: other.localizedText),
    ].join('\n');
