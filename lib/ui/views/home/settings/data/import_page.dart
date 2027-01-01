import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/merge_row_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/import/merge.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/import/sources.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

const _bodyTables = {'nikki_measurements', 'nikki_meals'};

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class ImportPage extends StatefulWidget {
  final Uint8List file;

  const ImportPage(this.file, {super.key});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class _ImportPageState extends State<ImportPage> {
  late final PreferencesService _preferences =
      context.read<PreferencesService>();
  late Date? _hrtStart = _preferences.hrtStartDate;
  late TimeOfDay _dayStart = _preferences.logicalDayStart;

  ({Source source, Incoming incoming, Merge merge})? _content;
  _Preview? _preview;
  final Set<MergeRow> _ticked = {};
  String? _error;
  bool _isWriting = false;
  bool _isReading = false;
  final Map<String, String> _answers = {};

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    try {
      final content = await _compare();
      if (mounted) {
        setState(() {
          _content = content;
          _preview = null;
          _isReading = false;
        });
      }
    } on FormatException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError(t.importFailed(error: e));
    }
  }

  void _showError(String error) {
    if (!mounted) return;
    setState(() {
      _content = null;
      _error = error;
    });
  }

  Future<({Source source, Incoming incoming, Merge merge})> _compare() async {
    for (final source in sources) {
      final read = await source.read(widget.file,
          dayStart: _dayStart.hour * 60 + _dayStart.minute,
          answers: {..._preferences.importAnswers(source.id), ..._answers});
      if (read == null) continue;
      final incoming = _preferences.person == yourself
          ? read
          : read.without(
              (it) =>
                  it.table == 'nikki_settings' &&
                  it.owner == null &&
                  const {
                    PreferencesService.heightCmKey,
                    PreferencesService.goalWeightKgKey,
                  }.contains(it.values['key']),
              notice: t.importHeightOnlyYours,
            );
      if (_preferences.person != yourself &&
          incoming.rows.any((it) => _bodyTables.contains(it.table))) {
        throw FormatException(t.importBodyOnlyYours);
      }
      final db = await AppDatabase.getInstance().database;
      return (
        source: source,
        incoming: incoming,
        merge: await Merge.prepare(db, source.id, incoming.rows,
            onlyMissingDays: incoming.onlyMissingDays,
            person: _preferences.person),
      );
    }
    throw FormatException(t.importUnreadable);
  }

  _Preview _previewFor(
    ({Source source, Incoming incoming, Merge merge}) content,
    String localeTag,
  ) {
    final existing = _preview;
    if (existing != null &&
        identical(existing.merge, content.merge) &&
        existing.localeTag == localeTag) {
      return existing;
    }
    final built = _Preview.build(content.merge, content.incoming, localeTag);
    _preview = built;
    return built;
  }

  Future<void> _import() async {
    final messenger = ScaffoldMessenger.of(context);
    final content = _content!;
    final preview = _previewFor(content, context.intlLanguageTag);
    final count = preview.added.length + _ticked.length;
    final hrtChanged = _hrtStart != _preferences.hrtStartDate;
    final dayStartChanged = _dayStart != _preferences.logicalDayStart;
    setState(() {
      _content = null;
      _preview = null;
      _isWriting = true;
    });
    try {
      await context.reloadDiary(
        after: () => content.merge.apply(
          _ticked,
          _preferences,
          hrtStart: _hrtStart,
          updateHrtStart: hrtChanged,
          dayStart: dayStartChanged ? _dayStart : null,
          answers: {
            for (final question in content.incoming.questions)
              question.id: question.answer,
          },
        ),
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            count == 0 ? t.importSettingsSaved : t.importDone(count: count),
          ),
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isWriting = false;
          _error = t.importFailed(error: e);
        });
      }
    }
  }

  Future<void> _pickHrtStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (_hrtStart ?? Date.today()).toDateTime(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() => _hrtStart =
        Date(year: picked.year, month: picked.month, day: picked.day));
  }

  Future<void> _pickDayStart() async {
    final picked =
        await showTimePicker(context: context, initialTime: _dayStart);
    if (picked == null || picked == _dayStart) return;
    setState(() {
      _dayStart = picked;
      _content = null;
      _preview = null;
      _ticked.clear();
    });
    await _read();
  }

  Future<void> _answer(SourceQuestion question) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final option in question.options)
              ListTile(
                title: Text(option.label),
                selected: option.value == question.answer,
                trailing: option.value == question.answer
                    ? const Icon(Symbols.check_rounded)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(option.value),
              ),
          ],
        ),
      ),
    );
    if (picked == null || picked == question.answer || !mounted) return;
    setState(() {
      _answers[question.id] = picked;
      _isReading = true;
      _ticked.clear();
    });
    await _read();
  }

  @override
  Widget build(BuildContext context) {
    final content = _content;
    if (content == null) {
      return PopScope(
        canPop: !_isWriting,
        child: Scaffold(
          appBar: AppBar(
            title: Text(t.importFromApp),
            automaticallyImplyLeading: !_isWriting,
          ),
          body: MainPageWrapper(
            isLoading: _error == null,
            isEmpty: true,
            emptyMessage: _error ?? '',
            child: const SizedBox.shrink(),
          ),
        ),
      );
    }

    final preview = _previewFor(content, context.intlLanguageTag);
    final added = preview.added;
    final changed = preview.changed;
    final unknownParts = content.incoming.unknownParts;
    final skippedLines = content.incoming.skippedLines;
    final asksForSettings = content.source.usesDayStart;
    final hasAnswers = asksForSettings &&
        (_hrtStart != _preferences.hrtStartDate ||
            _dayStart != _preferences.logicalDayStart);
    final isFormValid =
        !_isReading && (added.isNotEmpty || _ticked.isNotEmpty || hasAnswers);
    final Incoming(:sections, :questions, :notices, :unusedParts) =
        content.incoming;
    final (minorParts, mainParts) = (
      unusedParts.where((part) => part.isMinor),
      unusedParts.whereNot((part) => part.isMinor),
    );
    final unusedBySection = mainParts.groupListsBy((part) => part.section);
    final hasAllRow = changed.length > 1;

    return LiquidGlassBottomClamp(
      child: Scaffold(
        appBar: AppBar(title: Text(t.importFromApp)),
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: pagePadding,
                sliver: SliverToBoxAdapter(
                  child: _Section(
                    children: [
                      TappableListTile(
                        leading: const CircleAvatar(
                            child: Icon(Symbols.draft_rounded)),
                        title: [
                          content.source.name,
                          content.incoming.appVersion
                        ].nonNulls.join(' '),
                        subtitle: preview.savedAt == null
                            ? null
                            : t.importSavedAt(date: preview.savedAt!),
                      ),
                      if (added.isEmpty && changed.isEmpty)
                        TappableListTile(
                          leading: const Icon(Symbols.check_rounded),
                          title: t.importNothingNew,
                        ),
                    ],
                  ),
                ),
              ),
              if (questions.isNotEmpty)
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverToBoxAdapter(
                    child: _Section(
                      title: t.importQuestions,
                      children: [
                        for (final question in questions)
                          TappableListTile(
                            key: ValueKey('importQuestion_${question.id}'),
                            title: question.title,
                            subtitle: [question.hint, question.answerLabel]
                                .nonNulls
                                .join('\n'),
                            trailing: const Icon(Symbols.edit_rounded),
                            onTap: _isReading ? null : () => _answer(question),
                          ),
                      ],
                    ),
                  ),
                ),
              if (sections.isNotEmpty)
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverToBoxAdapter(
                    child: _Section(
                      title: t.importInFile,
                      children: [
                        for (final section in sections)
                          TappableListTile(
                            title: section.name,
                            subtitle: section.read == section.inFile
                                ? '${section.inFile}'
                                : t.importSectionRead(
                                    read: section.read,
                                    count: section.inFile,
                                  ),
                          ),
                      ],
                    ),
                  ),
                ),
              if (preview.addedGroups.isNotEmpty)
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverToBoxAdapter(
                    child: _Section(
                      title: t.importNew,
                      children: [
                        for (final group in preview.addedGroups)
                          TappableListTile(
                            leading:
                                MediaQuery.textScalerOf(context).scale(10) > 14
                                    ? null
                                    : Icon(group.icon),
                            title: group.label,
                            subtitle: group.summary,
                            trailing: Text(
                              '${group.count}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              if (changed.isNotEmpty) ...[
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverToBoxAdapter(
                    child: _SectionHeader(
                      title: t.importChanged,
                      hint: t.importChangedHint,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverM3ESegmentedList(
                    padding: EdgeInsets.zero,
                    itemCount: hasAllRow ? changed.length + 1 : changed.length,
                    itemBuilder: (context, index) {
                      if (hasAllRow && index == 0) {
                        return _Tick(
                          title: t.allItemsFilter,
                          tristate: true,
                          value: _ticked.isEmpty
                              ? false
                              : _ticked.length == changed.length
                                  ? true
                                  : null,
                          onChanged: (_) => setState(() =>
                              _ticked.length == changed.length
                                  ? _ticked.clear()
                                  : _ticked.addAll(changed)),
                        );
                      }
                      final row = changed[hasAllRow ? index - 1 : index];
                      final text = preview.textFor(row);
                      return _Tick(
                        key: ValueKey((row.table, row.id)),
                        title: text.title,
                        subtitle: text.change,
                        value: _ticked.contains(row),
                        onChanged: (_) => setState(() {
                          if (!_ticked.remove(row)) _ticked.add(row);
                        }),
                      );
                    },
                  ),
                ),
              ],
              if (asksForSettings)
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverToBoxAdapter(
                    child: _Section(
                      title: t.importMissing,
                      children: [
                        TappableListTile(
                          key: const ValueKey('importHrtStart'),
                          title: t.hrtStartDate,
                          subtitle: switch (_hrtStart) {
                            final date? => date.format(preview.format),
                            null => t.hrtStartDateDefault,
                          },
                          trailing: _hrtStart == null
                              ? const Icon(Symbols.calendar_today_rounded)
                              : IconButton(
                                  key: const ValueKey('importHrtStartClear'),
                                  icon: const Icon(Symbols.close_rounded),
                                  tooltip: t.clear,
                                  onPressed: () =>
                                      setState(() => _hrtStart = null),
                                ),
                          onTap: _pickHrtStart,
                        ),
                        TappableListTile(
                          key: const ValueKey('importDayStart'),
                          title: t.startOfDay,
                          subtitle: t.startOfDayDescription(
                            time: _dayStart.format(context),
                          ),
                          trailing: const Icon(Symbols.access_time_rounded),
                          onTap: _pickDayStart,
                        ),
                      ],
                    ),
                  ),
                ),
              if (notices.isNotEmpty)
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverToBoxAdapter(
                    child: _Section(
                      title: t.importNotices,
                      children: [
                        for (final notice in notices)
                          TappableListTile(
                            leading: const Icon(Symbols.info_rounded),
                            title: notice,
                          ),
                      ],
                    ),
                  ),
                ),
              if (unusedParts.isNotEmpty)
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverToBoxAdapter(
                    child: _Section(
                      title: t.importUnknown,
                      children: [
                        for (final MapEntry(key: section, value: parts)
                            in unusedBySection.entries)
                          TappableListTile(
                            title: section,
                            subtitle: parts.localizedReasons,
                          ),
                        if (minorParts.isNotEmpty)
                          TappableListTile(
                            key: const ValueKey('importMinorParts'),
                            title: t.importNotNeeded,
                            subtitle: minorParts.localizedNames,
                          ),
                      ],
                    ),
                  ),
                ),
              if (unknownParts.isNotEmpty || skippedLines.isNotEmpty)
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverToBoxAdapter(
                    child: _Section(
                      title: t.importUnknown,
                      hint:
                          unknownParts.isNotEmpty ? t.importUnknownHint : null,
                      children: [
                        if (skippedLines.isNotEmpty)
                          TappableListTile(
                            leading: const Icon(Symbols.warning_rounded),
                            title: t.importSkippedLines(
                              count: skippedLines.length,
                              lines: skippedLines.length <= 10
                                  ? skippedLines.join(', ')
                                  : '${skippedLines.take(10).join(', ')}…',
                            ),
                          ),
                        for (final MapEntry(key: name, value: count)
                            in unknownParts.entries)
                          TappableListTile(
                            title: name,
                            trailing: Text('$count'),
                          ),
                      ],
                    ),
                  ),
                ),
              if (preview.present > 0 &&
                  (added.isNotEmpty || changed.isNotEmpty))
                SliverPadding(
                  padding: pagePadding,
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FormSpacer(),
                        FormInfoText(
                          infoText:
                              ' ${t.importPresent(count: preview.present)}',
                        ),
                      ],
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              top: 24,
              left: 24,
              right: 24,
              bottom: 24 + MediaQuery.of(context).viewInsets.bottom,
            ),
            child: M3EButton.icon(
              key: const ValueKey('importConfirm'),
              onPressed: isFormValid ? _import : null,
              icon: const Icon(Symbols.download_rounded),
              label: Text(t.importConfirm),
              style: M3EButtonStyle.filled,
              size: M3EButtonSize.md,
            ),
          ),
        ),
      ),
    );
  }
}

/// @agent gemini-4-neon
class _Preview {
  final Merge merge;
  final String localeTag;
  final DateFormat format;
  final List<MergeRow> added;
  final List<({IconData icon, String label, String summary, int count})>
      addedGroups;
  final List<MergeRow> changed;
  final int present;
  final String? savedAt;
  final Map<MergeRow, ({String title, String change})> _changedText = {};

  _Preview._({
    required this.merge,
    required this.localeTag,
    required this.format,
    required this.added,
    required this.addedGroups,
    required this.changed,
    required this.present,
    required this.savedAt,
  });

  factory _Preview.build(Merge merge, Incoming incoming, String localeTag) {
    final format = DateFormat.yMMMd(localeTag);
    final added = <MergeRow>[];
    final byTable = <String, List<MergeRow>>{};
    final changed = <MergeRow>[];
    var present = merge.alreadyFilled;

    for (final row in merge.rows) {
      if (row.state == MergeState.present) {
        present++;
        continue;
      }
      if (row.followsParent || row.goesWithParent) continue;
      if (row.state == MergeState.added) {
        added.add(row);
        (byTable[row.table] ??= []).add(row);
      } else {
        changed.add(row);
      }
    }

    final addedGroups = [
      for (final spec in mergeTables)
        if (byTable[spec.table] case final rows? when rows.isNotEmpty)
          (
            icon: spec.icon,
            label: spec.label(),
            summary: spec.groupSummary(rows, format),
            count: rows.length,
          ),
    ];

    final savedAt = switch (incoming.savedAt) {
      final date? => format.format(date.toLocal()),
      null => null,
    };

    return _Preview._(
      merge: merge,
      localeTag: localeTag,
      format: format,
      added: added,
      addedGroups: addedGroups,
      changed: changed,
      present: present,
      savedAt: savedAt,
    );
  }

  ({String title, String change}) textFor(MergeRow row) =>
      _changedText.putIfAbsent(
        row,
        () => (title: row.title(format), change: row.localizedChange(format)),
      );
}

/// @agent gemini-4-neon
class _SectionHeader extends StatelessWidget {
  final String? title;
  final String? hint;

  const _SectionHeader({this.title, this.hint});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          const FormSpacer(),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: contentInset, vertical: 8),
            child: Text(title!),
          ),
        ],
        if (hint != null) FormInfoText(infoText: ' $hint'),
      ],
    );
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class _Section extends StatelessWidget {
  final String? title;
  final String? hint;
  final List<Widget> children;

  const _Section({this.title, this.hint, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: title, hint: hint),
        M3ESegmentedColumn(padding: EdgeInsets.zero, children: children),
      ],
    );
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class _Tick extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool? value;
  final bool tristate;
  final ValueChanged<bool?> onChanged;

  const _Tick({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    this.tristate = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: CheckboxListTile(
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        tristate: tristate,
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
