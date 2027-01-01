import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/compound_curves.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/half_life.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/half_life_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/chart.dart';
import 'package:mona/ui/views/levels/amount_chart.dart';
import 'package:mona/ui/views/levels/compound_curve_page/compound_curves_card.dart';
import 'package:mona/ui/views/levels/compound_curve_page/diary_curves.dart';
import 'package:mona/ui/views/levels/half_life_calculator_page.dart';
import 'package:mona/ui/views/levels/half_life_page.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_date_buttons.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_range_selector.dart';
import 'package:mona/ui/widgets/about_compound_tile.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:mona/ui/widgets/minute_ticker.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:mona/util/fractional_days.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class CompoundCurvePage extends StatefulWidget {
  final CurveKey curveKey;

  const CompoundCurvePage({super.key, required this.curveKey});

  @override
  State<CompoundCurvePage> createState() => _CompoundCurvePageState();
}

/// @agent claude-opus-5-6
class _CompoundCurvePageState extends State<CompoundCurvePage>
    with MinuteTicker, DiaryCurves {
  LevelDuration _duration = LevelDuration.twoWeeks;
  DateTime _targetDate = clock.now().subtract(const Duration(days: 2));

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  void _drag(DragUpdateDetails details, double width) {
    if (width <= 0) return;
    final shift = _duration.days * ((details.primaryDelta ?? 0) / width);
    setState(() => _targetDate = _targetDate.subtract(shift));
  }

  List<Fact> _otherFactsOf(CompoundCurve curve) => [
        for (final fact in context.read<FactProvider>().allFacts)
          if (fact.aspect == FactAspect.halfLife &&
              fact.halfLife == null &&
              fact.timeToPeak == null &&
              fact.compounds.contains(curve.key.compound))
            fact,
      ];

  void _showSource(CompoundCurve curve) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (curve.source case final source?)
                  FactTile(source)
                else
                  Padding(
                    padding: const EdgeInsets.all(contentInset),
                    child: Text(t.curveTypedBy),
                  ),
                if (curve.peakSource case final peak?) FactTile(peak),
                for (final fact in _otherFactsOf(curve)) FactTile(fact),
                Padding(
                  padding: const EdgeInsets.all(contentInset),
                  child: Text(curve.timeToPeak == null
                      ? t.curveOnlyArithmetic
                      : t.curveRisingArithmetic),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final curve = curveOf(widget.curveKey);
    final halfLife = curve?.halfLife;
    return LiquidGlassBottomClamp(
      child: Scaffold(
        appBar: AppBar(
          title: curve == null ? null : FittedTitle(titleOf(curve)),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: pagePadding.copyWith(top: 8, bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (curve == null)
                  Text(t.curveGone)
                else ...[
                  if (halfLife == null)
                    Padding(
                      padding: const EdgeInsets.all(contentInset),
                      child: Text([
                        t.halfLifeMissingHow,
                        if (curve.lacksInjectionType) t.halfLifeLacksType,
                      ].join('\n\n')),
                    )
                  else
                    ..._chart(curve, halfLife),
                  M3ESegmentedColumn(
                    padding: EdgeInsets.zero,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      AboutCompoundTile(curve.molecule),
                      TappableListTile(
                        key: const ValueKey('typeHalfLife'),
                        title: t.halfLifeType,
                        trailing: const Icon(Symbols.chevron_right_rounded),
                        onTap: () => _open(HalfLifePage(
                          molecule: curve.molecule,
                          ester: curve.ester,
                        )),
                      ),
                      TappableListTile(
                        key: const ValueKey('openHalfLifeCalculator'),
                        title: t.halfLifeCalculator,
                        trailing: const Icon(Symbols.chevron_right_rounded),
                        onTap: () => _open(const HalfLifeCalculatorPage()),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(contentInset),
                    child: Text(
                      [
                        if (halfLife?.isRange ?? false) t.curveBand,
                        if (curve.planned.isNotEmpty) t.curveNoonDoses,
                        if (curve.timeToPeak == null)
                          t.curveOnlyArithmetic
                        else
                          t.curveRisingArithmetic,
                        t.curvePatches,
                      ].join('\n\n'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _chart(CompoundCurve curve, HalfLife halfLife) {
    final color = Theme.of(context).colorScheme.primary;
    final locale = context.intlLanguageTag;
    final now = clock.now();
    final days = _duration.days.inDays;
    final from = _targetDate.subtract(Duration(days: days ~/ 2));
    final to = _targetDate.add(Duration(days: (days - 1) ~/ 2));
    final lines = curve.linesBetween(halfLife, from, to, samples: 300);
    final hasPlanned = curve
        .dosesFrom(now)
        .any((dose) => dose.time.isAfter(now) && !dose.time.isAfter(to));
    final (low, high) = curve.leftAt(halfLife, now);
    final left = curve.molecule.localizedLeft(low, high);
    final last = curve.lastDoseAt(now);
    final shown = curve.molecule.shownPerStored;
    String format(double x, DateFormat format) =>
        format.format(from.add(durationFromDays(x)).toLocal());

    return [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: ChartRangeSelector(
          index: _duration.index,
          onIndexChanged: (index) =>
              setState(() => _duration = LevelDuration.values[index]),
        ),
      ),
      const SizedBox(height: 16),
      Text(
        '${t.curveLeft} (${curve.molecule.localizedUnitOfLeft})',
        style: Theme.of(context).textTheme.labelMedium,
      ),
      const SizedBox(height: 4),
      LayoutBuilder(
        builder: (context, constraints) => GestureDetector(
          key: const ValueKey('compoundCurve'),
          onHorizontalDragUpdate: (details) =>
              _drag(details, constraints.maxWidth),
          child: SizedBox(
            height: 260,
            child: AmountChart(
              lines: lines,
              maxX: to.difference(from).inFractionalDays,
              nowX: now.isBefore(from) || now.isAfter(to)
                  ? null
                  : now.difference(from).inFractionalDays,
              dateOf: (x) => format(
                x,
                _duration == LevelDuration.year
                    ? DateFormat.yMMM(locale)
                    : DateFormat.MMMd(locale),
              ),
              momentOf: (x) => format(x, DateFormat.yMMMd(locale).add_Hm()),
              amountOf: (low, high) =>
                  curve.molecule.localizedLeft(low / shown, high / shown),
              semanticsLabel: '${titleOf(curve)}. ${t.curveLeftNow}: $left',
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      BodyChartLegend(
        items: [
          (label: t.curveLogged, color: color, style: ChartLineStyle.solid),
          if (to.isAfter(now))
            (
              label: hasPlanned ? t.curvePlanned : t.curveNoMore,
              color: color,
              style: ChartLineStyle.dashed,
            ),
        ],
      ),
      TextButton.icon(
        key: const ValueKey('curveSource'),
        style: TextButton.styleFrom(
            textStyle: Theme.of(context).textTheme.labelMedium),
        icon: const Icon(Symbols.info_rounded),
        label: Text(estimateOf(curve, halfLife)),
        onPressed: () => _showSource(curve),
      ),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: ChartDateButtons(
          index: _duration.index,
          startDate: _targetDate,
          onStartDateChanged: (date) => setState(() => _targetDate = date),
        ),
      ),
      const SizedBox(height: 8),
      M3ESegmentedColumn(
        padding: const EdgeInsets.all(contentInset),
        margin: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LargeValue(label: t.curveLeftNow, value: left),
              if (last != null) ...[
                const SizedBox(height: 4),
                Text(t.curveShare(
                  percent:
                      localizedShare(low / last.amount, high / last.amount),
                  dose: curve.molecule.localizedDose(last.amount),
                )),
              ],
            ],
          ),
        ],
      ),
    ];
  }
}
