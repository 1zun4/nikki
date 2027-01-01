import 'package:flutter/material.dart';
import 'package:mona/data/providers/intake_time_provider.dart';
import 'package:mona/data/providers/personal_diary.dart';
import 'package:mona/data/providers/today_provider.dart';

/// @agent claude-opus-5-6
class DiariesBuilder extends StatefulWidget {
  final List<PersonalDiary> diaries;
  final WidgetBuilder builder;

  const DiariesBuilder({
    super.key,
    required this.diaries,
    required this.builder,
  });

  @override
  State<DiariesBuilder> createState() => _DiariesBuilderState();
}

/// @agent claude-opus-5-6
class _DiariesBuilderState extends State<DiariesBuilder> {
  final Map<PersonalDiary, List<ChangeNotifier>> _clocks = {};

  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(DiariesBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    _follow();
  }

  void _follow() {
    for (final gone
        in _clocks.keys.toSet().difference(widget.diaries.toSet())) {
      _stop(_clocks.remove(gone)!);
    }
    for (final diary in widget.diaries) {
      _clocks[diary] ??= [
        IntakeTimeProvider(diary.schedules),
        TodayProvider(
          dayStart: diary.preferences,
          inOwnDay: diary.preferences.inOwnDay,
        ),
      ];
    }
  }

  void _stop(List<ChangeNotifier> clocks) {
    for (final clock in clocks) {
      clock.dispose();
    }
  }

  @override
  void dispose() {
    _clocks.values.forEach(_stop);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([
          for (final diary in widget.diaries) ...[
            diary.changes,
            diary.preferences,
            ...?_clocks[diary],
          ],
        ]),
        builder: (context, _) => widget.builder(context),
      );
}
