import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/time_window.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/levels/chart_time_axis.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_date_buttons.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_range_selector.dart';
import 'package:mona/ui/views/levels/overview_page/diary_tracks.dart';
import 'package:mona/ui/views/levels/overview_page/overview_rows_page.dart';
import 'package:mona/ui/views/levels/overview_page/time_gestures.dart';
import 'package:mona/ui/views/levels/overview_page/time_plot.dart';
import 'package:mona/ui/views/levels/overview_page/track.dart';
import 'package:mona/ui/views/levels/overview_page/track_tile.dart';
import 'package:mona/ui/widgets/after_transition.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

const _daysAhead = 3;

/// @agent claude-opus-5-6
class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) => AfterTransition(
        placeholder: LiquidGlassBottomClamp(
          child: Scaffold(
            appBar: AppBar(title: FittedTitle(t.overviewTitle)),
            body: const Center(child: CircularProgressIndicator()),
          ),
        ),
        builder: (_) => const _Overview(),
      );
}

/// @agent claude-opus-5-6
class _Overview extends StatefulWidget {
  const _Overview();

  @override
  State<_Overview> createState() => _OverviewState();
}

/// @agent claude-opus-5-6
class _OverviewState extends State<_Overview> with DiaryTracks {
  @override
  Widget build(BuildContext context) {
    final tracks = isLoading ? const <Track>[] : watchTracks();
    return LiquidGlassBottomClamp(
      child: Scaffold(
        appBar: AppBar(
          title: FittedTitle(t.overviewTitle),
          actions: [
            if (tracks.isNotEmpty)
              IconButton(
                key: const ValueKey('overviewRows'),
                tooltip: t.overviewRows,
                icon: const Icon(Symbols.tune_rounded),
                onPressed: () => _openRows(context, tracks),
              ),
          ],
        ),
        body: SafeArea(
          child: MainPageWrapper(
            isLoading: isLoading,
            isEmpty: tracks.isEmpty,
            emptyMessage: t.overviewEmpty,
            child: _Timeline(tracks),
          ),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
void _openRows(BuildContext context, List<Track> tracks) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => OverviewRowsPage(tracks)),
    );

/// @agent claude-opus-5-6
class _Timeline extends StatefulWidget {
  final List<Track> tracks;

  const _Timeline(this.tracks);

  @override
  State<_Timeline> createState() => _TimelineState();
}

/// @agent claude-opus-5-6
class _TimelineState extends State<_Timeline> {
  static const _ranges = [
    LevelDuration.twoWeeks,
    LevelDuration.month,
    LevelDuration.threeMonths,
    LevelDuration.year,
  ];

  final _plotKey = GlobalKey();
  final _day = ValueNotifier(Date.today());
  late final ValueNotifier<TimeWindow> _window;
  late final ValueNotifier<TimeWindow> _settled;

  @override
  void initState() {
    super.initState();
    final shown = shownTracks(
      widget.tracks,
      context.read<PreferencesService>().overviewRows,
    );
    final latest = _latest(LevelDuration.month.days.inDays.toDouble());
    final days = [for (final track in shown) ...track.days];
    final isBlank = days.isNotEmpty &&
        days.every((day) => dayX(day) < latest.from || dayX(day) > latest.to);
    final last = days.map(dayX).maxOrNull;
    final start =
        isBlank ? latest.moved(last! + _daysAhead - latest.to) : latest;
    _window = ValueNotifier(start.within(_outer));
    _settled = ValueNotifier(_window.value);
  }

  @override
  void didUpdateWidget(_Timeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    _show(_window.value);
  }

  @override
  void dispose() {
    _window.dispose();
    _settled.dispose();
    _day.dispose();
    super.dispose();
  }

  double get _today => dayX(Date.today());

  TimeWindow _latest(double days) =>
      TimeWindow(_today + 1 + _daysAhead - days, _today + 1 + _daysAhead);

  TimeWindow get _outer {
    final firsts = [
      _today - LevelDuration.month.days.inDays,
      for (final track in widget.tracks)
        if (track.days.firstOrNull case final first?) dayX(first) - 1,
    ];
    return TimeWindow(firsts.reduce(math.min), _today + 8);
  }

  void _show(TimeWindow window) =>
      _settled.value = _window.value = window.within(_outer);

  void _showDays(double days) {
    final shown = _window.value;
    final showsToday = _today >= shown.from && _today < shown.to;
    _show(showsToday
        ? _latest(days)
        : shown.lasting(days, around: (shown.from + shown.to) / 2));
  }

  void _showDate(DateTime date) {
    final shown = _window.value;
    final x = wallClockX(date).floorToDouble();
    _show(DateUtils.isSameDay(date, clock.now())
        ? _latest(shown.days)
        : shown.moved(x + 0.5 - (shown.from + shown.to) / 2));
  }

  @override
  Widget build(BuildContext context) {
    final (rows, shaded) = context.select(
      (PreferencesService p) => (p.overviewRows, p.shadedCompound),
    );
    final tracks = shownTracks(widget.tracks, rows);
    final shadeable = [
      for (final track in widget.tracks)
        if (track is MarkTrack && track.running.isNotEmpty) track,
    ];
    final shadedTrack =
        shadeable.firstWhereOrNull((track) => track.compound == shaded);
    final shading = shadedTrack == null
        ? null
        : (
            name: t.compoundRan(compound: shadedTrack.name),
            ranges: shadedTrack.running,
          );
    final nowX = wallClockX(clock.now());
    final theme = Theme.of(context);

    return Column(
      children: [
        Expanded(
          child: TimeGestures(
            window: _window,
            outer: _outer,
            plotKey: _plotKey,
            onEnd: () => _settled.value = _window.value,
            child: CustomScrollView(
              key: const ValueKey('overviewList'),
              slivers: [
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverList.list(
                    children: [
                      const SizedBox(height: 8),
                      ValueListenableBuilder(
                        valueListenable: _settled,
                        builder: (context, shown, _) => ChartRangeSelector(
                          index: _indexOf(shown),
                          labels: [
                            for (final range in _ranges) range.label,
                            t.overviewAllTime,
                          ],
                          onIndexChanged: (index) => index == _ranges.length
                              ? _show(_outer)
                              : _showDays(
                                  _ranges[index].days.inDays.toDouble()),
                        ),
                      ),
                      if (shadeable.isNotEmpty)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: FilterChip(
                              key: const ValueKey('shadeDays'),
                              avatar:
                                  const Icon(Symbols.ink_highlighter_rounded),
                              showCheckmark: false,
                              selected: shadedTrack != null,
                              label: Text(shadedTrack == null
                                  ? t.shadeDays
                                  : t.shadedCompound(
                                      compound: shadedTrack.name)),
                              onSelected: (_) =>
                                  _chooseShading(shadeable, shadedTrack),
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      FormInfoText(infoText: ' ${t.sameTimeNote}'),
                    ],
                  ),
                ),
                if (tracks.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(contentInset),
                      child: Column(
                        children: [
                          Text(t.overviewNoRows, textAlign: TextAlign.center),
                          const SizedBox(height: 8),
                          FilledButton.tonal(
                            key: const ValueKey('chooseRows'),
                            onPressed: () => _openRows(context, widget.tracks),
                            child: Text(t.overviewRows),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  PinnedHeaderSliver(
                    child: ColoredBox(
                      color: theme.scaffoldBackgroundColor,
                      child: TimeAxis(
                        window: _window,
                        plotKey: _plotKey,
                        nowX: nowX,
                        shading: shading,
                      ),
                    ),
                  ),
                  SliverM3ESegmentedList(
                    margin: pagePadding,
                    padding: EdgeInsets.zero,
                    itemCount: tracks.length,
                    itemBuilder: (context, index) => TrackTile(
                      key: ValueKey('track_${tracks[index].key}'),
                      track: tracks[index],
                      window: _window,
                      settled: _settled,
                      day: _day,
                      nowX: nowX,
                      shading: shading,
                    ),
                  ),
                  SliverPadding(
                    padding: pagePadding,
                    sliver: SliverToBoxAdapter(child: MarkLegend(tracks)),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        ),
        Padding(
          padding:
              const EdgeInsets.fromLTRB(borderPadding, 8, borderPadding, 16),
          child: ValueListenableBuilder(
            valueListenable: _settled,
            builder: (context, shown, _) {
              final middle = dayAt((shown.from + shown.to) / 2);
              return ChartDateButtons(
                index: 0,
                startDate: middle.toDateTime(),
                onStartDateChanged: _showDate,
              );
            },
          ),
        ),
      ],
    );
  }

  int? _indexOf(TimeWindow shown) {
    final index = _ranges
        .indexWhere((range) => (range.days.inDays - shown.days).abs() < 0.5);
    if (index >= 0) return index;
    return shown == _outer ? _ranges.length : null;
  }

  Future<void> _chooseShading(
    List<MarkTrack> shadeable,
    MarkTrack? shaded,
  ) async {
    final preferences = context.read<PreferencesService>();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        ListTile option(String title, String? compound) => ListTile(
              key: ValueKey('shade_$compound'),
              title: Text(title),
              trailing: shaded?.compound == compound
                  ? const Icon(Symbols.check_rounded)
                  : null,
              selected: shaded?.compound == compound,
              onTap: () {
                Navigator.of(sheetContext).pop();
                preferences.setShadedCompound(compound);
              },
            );
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text(t.shadeDays),
                subtitle: Text(t.shadeDaysHint),
              ),
              option(t.shadeNothing, null),
              for (final track in shadeable) option(track.name, track.compound),
            ],
          ),
        );
      },
    );
  }
}
