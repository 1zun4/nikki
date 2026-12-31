import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/food_report.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/body/titled_card.dart';

/// @agent claude-opus-5-6
class TrackingCalendar extends StatelessWidget {
  final List<({Date date, TrackedDay state})> days;

  const TrackingCalendar(this.days, {super.key});

  int _count(TrackedDay state) => days.where((it) => it.state == state).length;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final format = DateFormat.yMMMd(context.intlLanguageTag);
    return TitledCard(
      title: t.trackingCalendar,
      subtitle: t.trackedSummary(
        food: _count(TrackedDay.food),
        weight: _count(TrackedDay.weightOnly),
      ),
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (var week = 0; week < days.length ~/ 7; week++)
                Expanded(
                  child: Column(
                    children: [
                      for (final day in days.skip(week * 7).take(7))
                        AspectRatio(
                          aspectRatio: 1,
                          child: _DayMark(day.state),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          children: [
            for (final day in [days.first, days.last])
              Text(day.date.format(format), style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            for (final state in TrackedDay.values)
              if (state.localizedName case final name?)
                Text.rich(
                  TextSpan(
                    children: [
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: SizedBox.square(
                            dimension: 14, child: _DayMark(state)),
                      ),
                      TextSpan(text: '  $name'),
                    ],
                  ),
                  style: theme.textTheme.bodyMedium,
                ),
          ],
        ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _DayMark extends StatelessWidget {
  final TrackedDay state;

  const _DayMark(this.state);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return switch (state) {
      TrackedDay.food => Padding(
          padding: const EdgeInsets.all(1),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colorScheme.primary,
              borderRadius: BorderRadius.circular(2),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      TrackedDay.weightOnly => Padding(
          padding: const EdgeInsets.all(1),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: colorScheme.tertiary, width: 2),
              shape: BoxShape.circle,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      TrackedDay.nothing => FractionallySizedBox(
          widthFactor: 0.35,
          heightFactor: 0.35,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colorScheme.outline,
              shape: BoxShape.circle,
            ),
          ),
        ),
      TrackedDay.future => const SizedBox.expand(),
    };
  }
}
