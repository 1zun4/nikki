import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/calculator/elimination.dart';
import 'package:mona/data/model/half_life.dart';
import 'package:mona/i18n/helpers/half_life_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/levels/amount_chart.dart';
import 'package:mona/ui/views/levels/half_life_field.dart';
import 'package:mona/ui/widgets/forms/dismiss_keyboard_single_child_scroll_view.dart';
import 'package:mona/ui/widgets/titled_card.dart';

/// @agent claude-opus-5-6
class HalfLifeCalculatorPage extends StatefulWidget {
  const HalfLifeCalculatorPage({super.key});

  @override
  State<HalfLifeCalculatorPage> createState() => _HalfLifeCalculatorPageState();
}

/// @agent claude-opus-5-6
class _HalfLifeCalculatorPageState extends State<HalfLifeCalculatorPage> {
  static const _mostShown = 1000;

  final _halfLife = HoursController();
  final _interval = HoursController();

  @override
  void dispose() {
    _halfLife.dispose();
    _interval.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  RepeatedDose? get _repeated => switch ((_halfLife.hours, _interval.hours)) {
        (final halfLife?, final interval?) => RepeatedDose(
            halfLifeHours: halfLife.toDouble(),
            intervalHours: interval.toDouble(),
          ),
        _ => null,
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: FittedTitle(t.halfLifeCalculator)),
        body: SafeArea(
          child: DismissKeyboardSingleChildScrollView(
            padding: pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HoursField(
                  controller: _halfLife,
                  label: t.halfLife,
                  name: 'calculatorHalfLife',
                  onChanged: _refresh,
                ),
                HoursField(
                  controller: _interval,
                  label: t.halfLifeInterval,
                  name: 'calculatorInterval',
                  onChanged: _refresh,
                ),
                if (_repeated case final repeated?)
                  if (repeated.canBeDrawn)
                    ..._result(repeated)
                  else
                    ProblemText(t.halfLifeTooFar),
                Padding(
                  padding: const EdgeInsets.all(contentInset),
                  child: Text([
                    t.halfLifeArithmetic(
                      count: RepeatedDose.countedHalfLives,
                      percent:
                          localizedPercent(RepeatedDose.shareOfLevelReached),
                    ),
                    t.curveOnlyArithmetic,
                    t.calculatorArithmetic,
                  ].join('\n\n')),
                ),
              ],
            ),
          ),
        ),
      );

  List<Widget> _result(RepeatedDose repeated) {
    String timesDose(double amount) =>
        t.halfLifeTimesDose(amount: localizedNumber(amount));
    final curve = repeated.curve;
    final isInDays = curve.last.hours >= 2 * TimeUnit.days.inHours;
    final unit = isInDays ? TimeUnit.days : TimeUnit.hours;
    return [
      const SizedBox(height: 16),
      Text(t.halfLifeDrawn, style: Theme.of(context).textTheme.labelMedium),
      const SizedBox(height: 4),
      SizedBox(
        height: 220,
        child: AmountChart(
          lines: [
            AmountLine.single([
              for (final point in curve)
                FlSpot(point.hours / unit.inHours, point.amount),
            ]),
          ],
          maxX: curve.last.hours / unit.inHours,
          dateOf: (x) => '${localizedNumber(x)} ${unit.nameFor(x)}',
          momentOf: (x) => localizedHours(x * unit.inHours),
          amountOf: (_, amount) => timesDose(amount),
          semanticsLabel: '${t.halfLifeDrawing}. '
              '${t.halfLifeHighest}: ${timesDose(repeated.highest)}. '
              '${t.halfLifeLowest}: ${timesDose(repeated.lowest)}.',
        ),
      ),
      const SizedBox(height: 8),
      Text(t.halfLifeDrawing, style: Theme.of(context).textTheme.bodySmall),
      _ResultCard(values: [
        (
          t.halfLifeLeftAtNext,
          localizedShare(repeated.shareLeftAtNext, repeated.shareLeftAtNext),
        ),
        (
          t.halfLifeNearlyLevel,
          localizedHours(repeated.hoursUntilNearlyLevel),
        ),
      ]),
      _ResultCard(title: t.halfLifeOnceLevel, values: [
        (t.halfLifeHighest, timesDose(repeated.highest)),
        (t.halfLifeLowest, timesDose(repeated.lowest)),
        (
          t.halfLifeHighestToLowest,
          repeated.highestToLowest > _mostShown
              ? t.halfLifeRatioAbove(number: localizedNumber(_mostShown))
              : t.halfLifeRatio(
                  number: localizedNumber(repeated.highestToLowest)),
        ),
      ]),
    ];
  }
}

/// @agent claude-opus-5-6
class _ResultCard extends StatelessWidget {
  final String? title;
  final List<(String, String)> values;

  const _ResultCard({this.title, required this.values});

  @override
  Widget build(BuildContext context) => TitledCard(
        title: title,
        children: [
          for (final (label, value) in values)
            Padding(
              padding: const EdgeInsets.all(contentInset),
              child: LargeValue(label: label, value: value),
            ),
        ],
      );
}
