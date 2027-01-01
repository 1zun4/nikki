import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/night_sky.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/dose_history_l10n.dart';
import 'package:mona/i18n/helpers/night_sky_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/narrow_screen.dart';
import 'package:mona/ui/views/intakes/month_sky.dart';

/// @agent claude-opus-5-6
class NightSkyPage extends StatelessWidget {
  const NightSkyPage({super.key});

  @override
  Widget build(BuildContext context) => _Sky(context.watchNightSky());
}

class _Sky extends StatefulWidget {
  final NightSky sky;

  const _Sky(this.sky);

  @override
  State<_Sky> createState() => _SkyState();
}

class _SkyState extends State<_Sky> {
  Date? _selected;

  Date _monthOf(Date date) => Date(year: date.year, month: date.month);

  @override
  Widget build(BuildContext context) {
    final stars = widget.sky.stars;
    final colors = SkyColors.of(Theme.of(context).colorScheme);
    final byMonth = stars.groupListsBy((it) => _monthOf(it.date));
    final newest = _monthOf(Date.today());
    final oldest = stars.isEmpty ? newest : _monthOf(stars.first.date);
    final months =
        (newest.year - oldest.year) * 12 + newest.month - oldest.month + 1;
    final selected = stars.firstWhereOrNull((it) => it.date == _selected);

    final isWide = MediaQuery.orientationOf(context) == Orientation.landscape;

    return Scaffold(
      appBar: AppBar(title: Text(t.nightSky)),
      body: Flex(
        direction: isWide ? Axis.horizontal : Axis.vertical,
        children: [
          Expanded(
            flex: 3,
            child: ColoredBox(
              color: colors.night,
              child: SafeArea(
                top: false,
                bottom: false,
                right: !isWide || stars.isEmpty,
                child: stars.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(contentInset),
                          child: Text(
                            t.nightSkyEmpty,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(color: colors.text),
                          ),
                        ),
                      )
                    : ListView.builder(
                        key: const ValueKey('nightSky'),
                        padding: pagePadding,
                        itemCount: months,
                        itemBuilder: (context, index) {
                          final month = newest.addMonths(-index);
                          return _Month(
                            month: month,
                            stars: byMonth[month] ?? const [],
                            selected: selected?.date,
                            color: colors.text,
                            onSelected: (star) =>
                                setState(() => _selected = star.date),
                          );
                        },
                      ),
              ),
            ),
          ),
          if (stars.isNotEmpty)
            Flexible(
              flex: isWide ? 2 : 0,
              child: SafeArea(
                top: false,
                left: !isWide,
                child: SingleChildScrollView(
                  child: Semantics(
                    liveRegion: true,
                    child: M3ESegmentedColumn(
                      padding: EdgeInsets.zero,
                      margin: const EdgeInsets.all(borderPadding),
                      children: [
                        ListTile(
                          key: const ValueKey('selectedStar'),
                          leading: context.isNarrow
                              ? null
                              : Icon(selected == null
                                  ? Symbols.touch_app_rounded
                                  : Symbols.star_rounded),
                          title: Text(selected == null
                              ? t.nightSkyTap
                              : context.doseDate(selected.date)),
                          subtitle: selected == null
                              ? null
                              : Text(selected.localizedRun),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Month extends StatelessWidget {
  final Date month;
  final List<Star> stars;
  final Date? selected;
  final Color color;
  final ValueChanged<Star> onSelected;

  const _Month({
    required this.month,
    required this.stars,
    required this.selected,
    required this.color,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final name = month.format(DateFormat.yMMMM(context.intlLanguageTag));
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: borderPadding),
            child: Semantics(
              header: true,
              child: Text(
                name,
                semanticsLabel: stars.isEmpty
                    ? name
                    : t.starsInMonth(count: stars.length, month: name),
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: color),
              ),
            ),
          ),
          MonthSky(
            key: ValueKey('sky_${month.year}_${month.month}'),
            stars: stars,
            selected: stars.any((it) => it.date == selected) ? selected : null,
            labelOf: (star) =>
                '${context.doseDate(star.date)}, ${star.localizedRun}',
            onSelected: onSelected,
          ),
        ],
      ),
    );
  }
}
