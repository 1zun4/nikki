import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/controllers/body_calculator.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/i18n/helpers/linked_app_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/day_values.dart';
import 'package:mona/ui/views/body/food.dart';
import 'package:mona/ui/views/body/linked_app_notice.dart';
import 'package:mona/ui/views/body/overview.dart';
import 'package:mona/ui/views/body/progress.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/views/body/tape.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
class BodyPage extends StatefulWidget {
  const BodyPage({super.key});

  @override
  State<BodyPage> createState() => _BodyPageState();
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class _BodyPageState extends State<BodyPage> {
  int? _chosenSection;

  Future<void> _sync() async {
    final provider = context.read<LinkedAppProvider>();
    await provider.syncAll();
    final problem = [
      for (final link in provider.links)
        if (link.localizedProblem case final problem?) problem,
    ].join('\n');
    if (problem.isEmpty || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(problem)));
  }

  @override
  Widget build(BuildContext context) {
    final (hasLinkedApp, hasProblem) = context.select(
      (LinkedAppProvider p) => (
        p.links.any((link) => link.isSignedIn),
        p.links.any((link) => link.localizedProblem != null),
      ),
    );
    final (isLoading, measurements) = context.select(
      (MeasurementProvider p) => (p.isLoading, p.measurements),
    );
    final isLoadingMeals = context.select((MealProvider p) => p.isLoading);
    final food = context.watchFoodReport();
    final hasTotals = food.days.isNotEmpty;
    final hasBody = measurements.isNotEmpty;
    final section = _chosenSection ??
        (hasBody || !hasTotals
            ? 0
            : food.hasFood
                ? 3
                : 4);
    final (heightCm, goalWeightKg, goalStartKg, weightUnit, lengthUnit, navy) =
        context.select(
      (PreferencesService p) => (
        p.heightCm,
        p.goalWeightKg,
        p.goalStartKg,
        p.weightUnit,
        p.lengthUnit,
        p.navyFormula,
      ),
    );

    final report = cachedBodyReport(
      measurements,
      heightCm: heightCm,
      goalWeightKg: goalWeightKg,
      goalStartKg: goalStartKg,
      weightUnit: weightUnit,
    );

    return MainPageWrapper(
      isLoading: isLoading || isLoadingMeals,
      isEmpty: !hasBody && !hasTotals && !hasLinkedApp && !hasProblem,
      emptyMessage: t.bodyEmpty,
      child: Column(
        children: [
          if (hasBody || hasTotals)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: borderPadding,
                vertical: 8,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: M3EToggleButtonGroup(
                  key: const ValueKey('bodySectionToggle'),
                  type: M3EButtonGroupType.connected,
                  size: M3EButtonSize.xs,
                  selectedIndex: section,
                  onSelectedIndexChanged: (index) {
                    if (index != null) setState(() => _chosenSection = index);
                  },
                  actions: [
                    M3EToggleButtonGroupAction(label: Text(t.bodyOverview)),
                    M3EToggleButtonGroupAction(label: Text(t.bodyTape)),
                    M3EToggleButtonGroupAction(label: Text(t.bodyProgress)),
                    M3EToggleButtonGroupAction(label: Text(t.bodyFood)),
                    M3EToggleButtonGroupAction(label: Text(t.dayValues)),
                  ],
                ),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              notificationPredicate: (notification) =>
                  hasLinkedApp && notification.depth == 0,
              onRefresh: _sync,
              child: SizedBox.expand(
                  child: SingleChildScrollView(
                key: ValueKey('bodySectionScroll_$section'),
                physics:
                    hasLinkedApp ? const AlwaysScrollableScrollPhysics() : null,
                padding: pagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const LinkedAppNotice(),
                    if (section == 3)
                      const BodyFoodSection()
                    else if (section == 4)
                      const BodyValuesSection()
                    else if (!hasBody)
                      Text(t.bodyEmpty, textAlign: TextAlign.center)
                    else
                      switch (section) {
                        0 => BodyOverviewSection(
                            report: report,
                            weightUnit: weightUnit,
                            lengthUnit: lengthUnit,
                            heightCm: heightCm,
                            onOpenTape: () =>
                                setState(() => _chosenSection = 1),
                          ),
                        1 => BodyTapeSection(
                            report: report,
                            measurements: measurements,
                            lengthUnit: lengthUnit,
                            navyFormula: navy,
                            onNavyFormulaChanged: context
                                .read<PreferencesService>()
                                .setNavyFormula,
                          ),
                        _ => BodyProgressSection(
                            report: report,
                            weightUnit: weightUnit,
                          ),
                      },
                  ],
                ),
              )),
            ),
          ),
        ],
      ),
    );
  }
}
