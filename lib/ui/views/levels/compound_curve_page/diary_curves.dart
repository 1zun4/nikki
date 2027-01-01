import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/widgets.dart';
import 'package:mona/controllers/compound_curves.dart';
import 'package:mona/data/model/calculator/elimination.dart';
import 'package:mona/data/model/half_life.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/helpers/administration_route_l10n.dart';
import 'package:mona/i18n/helpers/half_life_l10n.dart';
import 'package:mona/i18n/helpers/injection_type_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/levels/amount_chart.dart';
import 'package:mona/util/fractional_days.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
mixin DiaryCurves<T extends StatefulWidget> on State<T> {
  List<CompoundCurve> curves = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.watchOrNull<TodayProvider>();
    curves = compoundCurves(
      intakes: context.watch<MedicationIntakeProvider>().intakes,
      supplies: context.watch<SupplyItemProvider>(),
      schedules: context.watch<MedicationScheduleProvider>().schedules,
      regimenOf: context.watchOrNull<ScheduleStateProvider>()?.regimenOf ??
          Regimen.new,
      compoundFor: context.watch<PreferencesService>().compoundFor,
      facts: context.watchOrNull<FactProvider>()?.allFacts ?? const [],
    );
  }

  CompoundCurve? curveOf(CurveKey key) =>
      curves.firstWhereOrNull((curve) => curve.key == key);

  String titleOf(CompoundCurve curve) => curves.titleOf(curve);
}

/// @agent claude-opus-5-6
extension CurveTitles on List<CompoundCurve> {
  String titleOf(CompoundCurve curve) {
    final name = curve.molecule.localizedNameWithEster(curve.ester);
    final same = where((it) =>
        it.key.compound == curve.key.compound && it.ester == curve.ester);
    final details = [
      if (same.any((it) =>
          it.route != curve.route || it.injectionType != curve.injectionType))
        curve.injectionType?.localizedName ?? curve.route.localizedName,
      if (same.any((it) => it.key.unit != curve.key.unit))
        curve.molecule.localizedUnitOfLeft,
    ];
    return details.isEmpty ? name : '$name (${details.join(', ')})';
  }
}

/// @agent claude-opus-5-6
extension DrawnCurve on CompoundCurve {
  Elimination over(double hours, List<AmountAt> doses) =>
      Elimination(hours, doses, timeToPeakHours: timeToPeakHours);

  (double, double) leftAt(HalfLife halfLife, DateTime now) => (
        over(halfLife.shortestHours, taken).leftAt(now),
        over(halfLife.longestHours, taken).leftAt(now),
      );

  List<AmountLine> linesBetween(
    HalfLife halfLife,
    DateTime from,
    DateTime to, {
    required int samples,
  }) {
    final now = clock.now();
    final doses = dosesFrom(now);
    final end = now.add(const Duration(days: plannedDays));
    final last = to.isAfter(end) ? end : to;
    AmountLine line(DateTime start, DateTime stop, {bool isDashed = false}) {
      List<FlSpot> spots(double hours) => [
            for (final point
                in over(hours, doses).between(start, stop, samples: samples))
              FlSpot(
                point.time.difference(from).inFractionalDays,
                point.amount * molecule.shownPerStored,
              ),
          ];
      return AmountLine(
        low: halfLife.isRange ? spots(halfLife.shortestHours) : const [],
        high: spots(halfLife.longestHours),
        isDashed: isDashed,
      );
    }

    return [
      if (from.isBefore(now)) line(from, to.isAfter(now) ? now : to),
      if (last.isAfter(now) && last.isAfter(from))
        line(from.isAfter(now) ? from : now, last, isDashed: true),
    ];
  }
}
