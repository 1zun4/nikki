import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/levels/overview_page/diary_tracks.dart';
import 'package:mona/ui/views/levels/overview_page/track.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:mona/ui/widgets/schedule_dot.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class OverviewRowsPage extends StatelessWidget {
  final List<Track> tracks;

  const OverviewRowsPage(this.tracks, {super.key});

  @override
  Widget build(BuildContext context) {
    final preferences = context.read<PreferencesService>();
    final rows = context.select((PreferencesService p) => p.overviewRows);
    final shown = shownTracks(tracks, rows);

    void write(List<Track> shown) => preferences
        .setOverviewRows(rowsWith(shown, tracks: tracks, before: rows));

    void move(int from, int to) {
      final moved = [...shown];
      moved.insert(to, moved.removeAt(from));
      write(moved);
    }

    final hidden = _Hidden(
      tracks: [
        for (final track in tracks)
          if (!shown.contains(track)) track,
      ],
      onSuggest: rows == null ? null : () => preferences.setOverviewRows(null),
      onShow: (track) => write([...shown, track]),
    );

    return LiquidGlassBottomClamp(
      child: Scaffold(
        appBar: AppBar(title: FittedTitle(t.overviewRows)),
        body: SafeArea(
          child: shown.isEmpty
              ? ListView(
                  padding: pagePadding.copyWith(bottom: 24),
                  children: [
                    _Heading(t.overviewShown),
                    Padding(
                      padding: const EdgeInsets.all(contentInset),
                      child: Text(t.overviewNoRows),
                    ),
                    hidden,
                  ],
                )
              : M3EReorderableSegmentedList(
                  margin: EdgeInsets.zero,
                  padding: EdgeInsets.zero,
                  listPadding: pagePadding.copyWith(bottom: 24),
                  keyBuilder: (index) => ValueKey('shown_${shown[index].key}'),
                  onReorder: (from, to) => move(from, to > from ? to - 1 : to),
                  header: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Heading(t.overviewShown),
                      if (shown.length > 1)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                              contentInset, 0, contentInset, 8),
                          child: Text(
                            t.overviewOrderHint,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
                  footer: hidden,
                  children: [
                    for (final (index, track) in shown.indexed)
                      _KeptAlive(
                        child: _RowTile(
                          track: track,
                          icon: Symbols.remove_rounded,
                          tooltip: t.hideRow(name: track.title),
                          onPressed: () => write([...shown]..removeAt(index)),
                          leading: const Icon(Symbols.drag_handle_rounded),
                          actions: {
                            if (index > 0)
                              CustomSemanticsAction(label: t.moveUp): () =>
                                  move(index, index - 1),
                            if (index < shown.length - 1)
                              CustomSemanticsAction(label: t.moveDown): () =>
                                  move(index, index + 1),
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

/// @agent claude-opus-5-6
class _Hidden extends StatelessWidget {
  final List<Track> tracks;
  final VoidCallback? onSuggest;
  final ValueChanged<Track> onShow;

  const _Hidden({
    required this.tracks,
    required this.onSuggest,
    required this.onShow,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (onSuggest != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextButton.icon(
                key: const ValueKey('overviewSuggestion'),
                icon: const Icon(Symbols.undo_rounded),
                label: Text(t.overviewSuggestion),
                onPressed: onSuggest,
              ),
            ),
          for (final group in TrackGroup.values)
            if ([
              for (final track in tracks)
                if (track.group == group) track,
            ]
                case final hidden when hidden.isNotEmpty)
              TitledCard(
                title: group.localizedName,
                children: [
                  for (final track in hidden)
                    _RowTile(
                      track: track,
                      icon: Symbols.add_rounded,
                      tooltip: t.showRow(name: track.title),
                      onPressed: () => onShow(track),
                    ),
                ],
              ),
        ],
      );
}

/// @agent claude-opus-5-6
class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(contentInset, 8, contentInset, 8),
        child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleSmall),
        ),
      );
}

/// @agent claude-opus-5-6
class _KeptAlive extends StatefulWidget {
  final Widget child;

  const _KeptAlive({required this.child});

  @override
  State<_KeptAlive> createState() => _KeptAliveState();
}

/// @agent claude-opus-5-6
class _KeptAliveState extends State<_KeptAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// @agent claude-opus-5-6
class _RowTile extends StatelessWidget {
  final Track track;
  final Widget? leading;
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Map<CustomSemanticsAction, VoidCallback> actions;

  const _RowTile({
    required this.track,
    this.leading,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.actions = const {},
  });

  @override
  Widget build(BuildContext context) => Semantics(
        customSemanticsActions: actions.isEmpty ? null : actions,
        child: Material(
          type: MaterialType.transparency,
          child: ListTile(
            leading: leading,
            title: DottedText(
              colors: track.colors,
              child: FittingText(track.name),
            ),
            subtitle: track.unit.isEmpty ? null : Text(track.unit),
            trailing: IconButton(
              key: ValueKey('row_${track.key}'),
              tooltip: tooltip,
              icon: Icon(icon),
              onPressed: onPressed,
            ),
          ),
        ),
      );
}

/// @agent claude-opus-5-6
extension on TrackGroup {
  String get localizedName => switch (this) {
        TrackGroup.curves => t.curvesAndHormones,
        TrackGroup.doses => t.doses,
        TrackGroup.body => t.bodyValuesTable,
        TrackGroup.dayValues => t.dayValues,
        TrackGroup.food => t.bodyFood,
        TrackGroup.symptoms => t.symptoms,
        TrackGroup.labValues => t.labOtherValues,
      };
}
