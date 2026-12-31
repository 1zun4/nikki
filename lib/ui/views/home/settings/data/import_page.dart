import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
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
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class ImportPage extends StatefulWidget {
  final Uint8List file;

  const ImportPage(this.file, {super.key});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

/// @agent claude-opus-5-6
class _ImportPageState extends State<ImportPage> {
  late final PreferencesService _preferences =
      context.read<PreferencesService>();
  late Date? _hrtStart = _preferences.hrtStartDate;
  late TimeOfDay _dayStart = _preferences.logicalDayStart;

  ({Source source, Incoming incoming, Merge merge})? _content;
  final Set<MergeRow> _ticked = {};
  String? _error;
  bool _isWriting = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    try {
      final content = await _compare();
      if (mounted) setState(() => _content = content);
    } on FormatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = t.importFailed(error: e));
    }
  }

  Future<({Source source, Incoming incoming, Merge merge})> _compare() async {
    for (final source in sources) {
      final incoming = await source.read(widget.file,
          dayStart: _dayStart.hour * 60 + _dayStart.minute);
      if (incoming == null) continue;
      final db = await AppDatabase.getInstance().database;
      return (
        source: source,
        incoming: incoming,
        merge: await Merge.prepare(db, source.id, incoming.rows),
      );
    }
    throw FormatException(t.importUnreadable);
  }

  Iterable<MergeRow> _rows(MergeState state) =>
      _content!.merge.rows.where((row) => row.state == state);

  Future<void> _import() async {
    final messenger = ScaffoldMessenger.of(context);
    final merge = _content!.merge;
    final count = _rows(MergeState.added).length + _ticked.length;
    setState(() {
      _content = null;
      _isWriting = true;
    });
    try {
      await merge.apply(_ticked, _preferences);
      if (_hrtStart != _preferences.hrtStartDate) {
        await _preferences.setHrtStartDate(_hrtStart);
      }
      if (_dayStart != _preferences.logicalDayStart) {
        await _preferences.setLogicalDayStart(_dayStart);
      }
      if (!mounted) return;
      await context.reloadDiary();
      messenger
          .showSnackBar(SnackBar(content: Text(t.importDone(count: count))));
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
          appBar: AppBar(title: Text(t.importFromApp)),
          body: MainPageWrapper(
            isLoading: _error == null,
            isEmpty: true,
            emptyMessage: _error ?? '',
            child: const SizedBox.shrink(),
          ),
        ),
      );
    }

    final format = DateFormat.yMMMd(context.intlLanguageTag);
    final added = _rows(MergeState.added).toList();
    final changed = [
      ..._rows(MergeState.changed),
      ..._rows(MergeState.deletedHere),
    ];
    final present = _rows(MergeState.present).length;
    final unknownParts = content.incoming.unknownParts;
    final savedAt = content.incoming.savedAt;
    final hasAnswers = _hrtStart != _preferences.hrtStartDate ||
        _dayStart != _preferences.logicalDayStart;

    return ModelForm(
      title: t.importFromApp,
      submitButtonLabel: t.importConfirm,
      submitButtonIcon: Symbols.download_rounded,
      submitButtonKey: const ValueKey('importConfirm'),
      isFormValid: added.isNotEmpty || _ticked.isNotEmpty || hasAnswers,
      saveChanges: _import,
      fields: [
        _Section(
          children: [
            TappableListTile(
              leading: const CircleAvatar(child: Icon(Symbols.draft_rounded)),
              title: [content.source.name, content.incoming.appVersion]
                  .nonNulls
                  .join(' '),
              subtitle: savedAt == null
                  ? null
                  : t.importSavedAt(date: format.format(savedAt)),
            ),
            if (added.isEmpty && changed.isEmpty)
              TappableListTile(
                leading: const Icon(Symbols.check_rounded),
                title: t.importNothingNew,
              ),
          ],
        ),
        if (added.isNotEmpty)
          _Section(
            title: t.importNew,
            children: [
              for (final (:table, :icon, :label) in _tables)
                if (added.where((row) => row.table == table).toList()
                    case final rows when rows.isNotEmpty)
                  TappableListTile(
                    leading: Icon(icon),
                    title: label(),
                    subtitle: _summary(rows, format),
                    trailing: Text('${rows.length}',
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
            ],
          ),
        if (changed.isNotEmpty)
          _Section(
            title: t.importChanged,
            hint: t.importChangedHint,
            children: [
              if (changed.length > 1)
                _Tick(
                  title: t.allItemsFilter,
                  value: _ticked.isEmpty
                      ? false
                      : _ticked.length == changed.length
                          ? true
                          : null,
                  onChanged: (_) => setState(() =>
                      _ticked.length == changed.length
                          ? _ticked.clear()
                          : _ticked.addAll(changed)),
                ),
              for (final row in changed)
                _Tick(
                  key: ValueKey(row.id),
                  title: row.title(format),
                  subtitle: row.localizedChange(format),
                  value: _ticked.contains(row),
                  onChanged: (_) => setState(() {
                    if (!_ticked.remove(row)) _ticked.add(row);
                  }),
                ),
            ],
          ),
        _Section(
          title: t.importMissing,
          children: [
            TappableListTile(
              key: const ValueKey('importHrtStart'),
              title: t.hrtStartDate,
              subtitle: switch (_hrtStart) {
                final date? => date.format(format),
                null => t.hrtStartDateDefault,
              },
              trailing: const Icon(Symbols.calendar_today_rounded),
              onTap: _pickHrtStart,
            ),
            TappableListTile(
              key: const ValueKey('importDayStart'),
              title: t.startOfDay,
              subtitle:
                  t.startOfDayDescription(time: _dayStart.format(context)),
              trailing: const Icon(Symbols.access_time_rounded),
              onTap: _pickDayStart,
            ),
          ],
        ),
        if (unknownParts.isNotEmpty)
          _Section(
            title: t.importUnknown,
            hint: t.importUnknownHint,
            children: [
              for (final MapEntry(key: name, value: count)
                  in unknownParts.entries)
                TappableListTile(title: name, trailing: Text('$count')),
            ],
          ),
        if (present > 0 && (added.isNotEmpty || changed.isNotEmpty)) ...[
          const FormSpacer(),
          FormInfoText(infoText: ' ${t.importPresent(count: present)}'),
        ],
      ],
    );
  }

  String _summary(List<MergeRow> rows, DateFormat format) {
    final date = switch (rows.first.table) {
      'medication_intakes' => 'takenDateTime',
      'blood_tests' => 'dateTime',
      _ => null,
    };
    if (date == null) {
      return rows.map((row) => row.title(format)).join(', ');
    }
    final dates = [
      for (final row in rows) DateTime.parse(row.values[date] as String),
    ]..sort();
    return {
      format.format(dates.first.toLocal()),
      format.format(dates.last.toLocal()),
    }.join(' – ');
  }
}

final _tables = [
  (
    table: 'medication_schedules',
    icon: Symbols.event_repeat_rounded,
    label: () => t.schedules,
  ),
  (
    table: 'medication_intakes',
    icon: Symbols.event_rounded,
    label: () => t.nav_intakes,
  ),
  (
    table: 'supply_items',
    icon: Symbols.medication_rounded,
    label: () => t.nav_supplies,
  ),
  (
    table: 'blood_tests',
    icon: Symbols.lab_profile_rounded,
    label: () => t.bloodTestsTitle,
  ),
];

/// @agent claude-opus-5-6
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
        if (title != null) ...[
          const FormSpacer(),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: contentInset, vertical: 8),
            child: Text(title!),
          ),
        ],
        if (hint != null) FormInfoText(infoText: ' $hint'),
        M3ESegmentedColumn(padding: EdgeInsets.zero, children: children),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _Tick extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool? value;
  final ValueChanged<bool?> onChanged;

  const _Tick({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: CheckboxListTile(
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        tristate: true,
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
