import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/diary_days.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/day_page.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
enum DayFilter {
  food,
  weight,
  tape,
  steps,
  doses;

  String get label => switch (this) {
        food => t.bodyFood,
        weight => t.bodyWeight,
        tape => t.bodyTape,
        steps => t.steps,
        doses => t.doses,
      };

  bool matches(DiaryDay day) => switch (this) {
        food => day.food?.hasFood ?? false,
        weight => day.body?.weightKg != null,
        tape => day.body?.hasTapeValues ?? false,
        steps => day.food?[MeasurementKind.steps] != null,
        doses => day.doses.isNotEmpty,
      };
}

/// @agent claude-opus-5-6
class DaysPage extends StatefulWidget {
  const DaysPage({super.key});

  @override
  State<DaysPage> createState() => _DaysPageState();
}

/// @agent claude-opus-5-6
class _DaysPageState extends State<DaysPage> {
  final _filters = <DayFilter>{};

  String _details(DiaryDay day, WeightUnit unit, String locale) => [
        if (day.body?.weightKg case final kg?) unit.format(kg, locale),
        if (day.food?[MeasurementKind.steps] case final steps?)
          '${t.steps} ${MeasurementKind.steps.formatTotal(steps, locale)}',
        if (day.body?.hasTapeValues ?? false) t.bodyTape,
        if (day.doses.isNotEmpty) t.doseCount(count: day.doses.length),
      ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final locale = context.intlLanguageTag;
    final dateFormat = DateFormat.yMMMEd(locale);
    final unit = context.select((PreferencesService p) => p.weightUnit);
    final days = [
      for (final day in context.watchDiaryDays())
        if (_filters.every((filter) => filter.matches(day))) day,
    ];

    return LiquidGlassBottomClamp(
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        appBar: AppBar(
          title: Text(t.allDays),
          backgroundColor: colorScheme.surfaceContainer,
        ),
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: pagePadding,
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final filter in DayFilter.values)
                            FilterChip(
                              key: ValueKey(filter),
                              label: Text(filter.label),
                              selected: _filters.contains(filter),
                              onSelected: (isOn) => setState(() => isOn
                                  ? _filters.add(filter)
                                  : _filters.remove(filter)),
                            ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          days.isEmpty
                              ? t.noDayMatches
                              : t.daysFound(count: days.length),
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: pagePadding.copyWith(bottom: 24),
                sliver: SliverM3ESegmentedList(
                  padding: EdgeInsets.zero,
                  color: colorScheme.surface,
                  itemCount: days.length,
                  itemBuilder: (context, index) {
                    final day = days[index];
                    final details = _details(day, unit, locale);
                    return TappableListTile(
                      key: ValueKey(day.date.value),
                      title: day.date.format(dateFormat),
                      subtitle: details.isEmpty ? null : details,
                      trailing: day.food?.energyKcal == null
                          ? const Icon(Symbols.chevron_right_rounded)
                          : Text(formatKcal(day.food!.energyKcal!, locale),
                              style: theme.textTheme.titleSmall),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => DayPage(day.date)),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
