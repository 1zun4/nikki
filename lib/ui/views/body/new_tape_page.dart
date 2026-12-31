import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_date_field.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
class NewTapePage extends StatefulWidget {
  final Date? initialDate;
  final List<Measurement>? existingRows;
  final bool singleEntry;

  const NewTapePage({
    super.key,
    this.initialDate,
    this.existingRows,
    this.singleEntry = false,
  });

  @override
  State<NewTapePage> createState() => _NewTapePageState();
}

/// @agent gemini-4-neon
class _TapeFieldEntry {
  final MeasurementKind kind;
  final Measurement? original;
  final TextEditingController controller;
  bool edited = false;

  _TapeFieldEntry({
    required this.kind,
    required this.original,
    required this.controller,
  });
}

/// @agent gemini-4-neon
class _NewTapePageState extends State<NewTapePage> {
  late Date _date;
  late final LengthUnit _lengthUnit;
  late final List<_TapeFieldEntry> _entries;

  bool get _isEditing =>
      widget.existingRows != null && widget.existingRows!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final now = clock.now();
    _date = widget.initialDate ??
        Date(year: now.year, month: now.month, day: now.day);
    _lengthUnit = context.read<PreferencesService>().lengthUnit;

    final existing = widget.existingRows ?? const <Measurement>[];
    if (widget.singleEntry && existing.isNotEmpty) {
      final m = existing.first;
      _entries = [
        _TapeFieldEntry(
          kind: m.kind,
          original: m,
          controller: TextEditingController(
            text: _formatInput(m.lengthIn(_lengthUnit)),
          ),
        ),
      ];
    } else {
      final byKind = <MeasurementKind, List<Measurement>>{};
      for (final m in existing) {
        (byKind[m.kind] ??= []).add(m);
      }
      _entries = [
        for (final kind in MeasurementKind.tapeKinds)
          if (byKind[kind] case final list? when list.isNotEmpty)
            for (final m in list)
              _TapeFieldEntry(
                kind: kind,
                original: m,
                controller: TextEditingController(
                  text: _formatInput(m.lengthIn(_lengthUnit)),
                ),
              )
          else
            _TapeFieldEntry(
              kind: kind,
              original: null,
              controller: TextEditingController(),
            ),
      ];
    }
  }

  @override
  void dispose() {
    for (final e in _entries) {
      e.controller.dispose();
    }
    super.dispose();
  }

  String _formatInput(double value) {
    final rounded = (value * 100).round() / 100;
    if ((rounded - rounded.roundToDouble()).abs() < 1e-9) {
      return rounded.round().toString();
    }
    if (((rounded * 10) - (rounded * 10).roundToDouble()).abs() < 1e-9) {
      return rounded.toStringAsFixed(1);
    }
    return rounded.toString();
  }

  String? _error(_TapeFieldEntry entry) =>
      strictlyPositiveDecimal(entry.controller.text);

  bool get _hasAny => _entries.any((e) => e.controller.text.trim().isNotEmpty);

  bool get _isValid =>
      _hasAny && _entries.every((entry) => _error(entry) == null);

  DateTime _withDate(DateTime time, Date date) => DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
        time.second,
        time.millisecond,
        time.microsecond,
      );

  Future<void> _save() async {
    final provider = context.read<MeasurementProvider>();
    final dateChanged = _isEditing && widget.initialDate != _date;
    final defaultTime = DateTime(_date.year, _date.month, _date.day, 12, 0);

    final toInsert = <Measurement>[];
    final toUpdate = <Measurement>[];
    final toDelete = <int>[];

    for (final entry in _entries) {
      final original = entry.original;
      final trimmed = entry.controller.text.trim();
      if (original != null) {
        if (!entry.edited) {
          if (dateChanged) {
            toUpdate.add(
              original.copyWith(time: _withDate(original.time, _date)),
            );
          }
        } else if (trimmed.isEmpty) {
          toDelete.add(original.id);
        } else {
          final parsed = trimmed.toDecimalOrNull?.toDouble();
          if (parsed == null || parsed <= 0) continue;
          final nextTime =
              dateChanged ? _withDate(original.time, _date) : original.time;
          toUpdate.add(original.copyWith(
            time: nextTime,
            value: parsed,
            unit: _lengthUnit.symbol,
          ));
        }
      } else if (trimmed.isNotEmpty) {
        final parsed = trimmed.toDecimalOrNull?.toDouble();
        if (parsed == null || parsed <= 0) continue;
        toInsert.add(Measurement(
          time: defaultTime,
          kind: entry.kind,
          value: parsed,
          unit: _lengthUnit.symbol,
        ));
      }
    }

    await provider.saveChanges(
      insert: toInsert,
      update: toUpdate,
      deleteIds: toDelete,
    );
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    if (!_isEditing) return;
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.bodyDeleteMeasurement,
      content: t.bodyDeleteMeasurementConfirm,
    );
    if (confirmed != true || !mounted) return;
    await context.read<MeasurementProvider>().saveChanges(
      deleteIds: [for (final m in widget.existingRows!) m.id],
    );
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final suffix = _lengthUnit.localizedName;
    final locale = context.intlLanguageTag;
    final timeFormat = MediaQuery.of(context).alwaysUse24HourFormat
        ? DateFormat.Hm(locale)
        : DateFormat.jm(locale);

    final kindCounts = <MeasurementKind, int>{};
    for (final e in _entries) {
      kindCounts[e.kind] = (kindCounts[e.kind] ?? 0) + 1;
    }

    final title = widget.singleEntry && _isEditing
        ? widget.existingRows!.first.kind.localizedName
        : (_isEditing ? t.bodyEditTape : t.bodyAddTape);

    return ModelForm(
      title: title,
      avatar: Symbols.straighten_rounded,
      submitButtonLabel: _isEditing ? t.save : t.add,
      submitButtonKey: const ValueKey('saveTapeButton'),
      deleteButtonKey: const ValueKey('deleteTapeButton'),
      onDelete: _isEditing ? _delete : null,
      isFormValid: _isValid,
      saveChanges: _save,
      fields: [
        FormDateField(
          date: _date,
          label: t.date,
          onChanged: (d) => setState(() => _date = d),
        ),
        for (var i = 0; i < _entries.length; i++) ...[
          () {
            final entry = _entries[i];
            final duplicate = (kindCounts[entry.kind] ?? 0) > 1;
            final baseLabel = '${entry.kind.localizedName} ($suffix)';
            final label = duplicate && entry.original != null
                ? '$baseLabel · ${timeFormat.format(entry.original!.time)}'
                : baseLabel;
            final isLastOfKind =
                i == _entries.length - 1 || _entries[i + 1].kind != entry.kind;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FormTextField(
                  fieldKey: duplicate && entry.original != null
                      ? ValueKey(
                          'tapeField_${entry.kind.dbName}_${entry.original!.id}',
                        )
                      : ValueKey('tapeField_${entry.kind.dbName}'),
                  controller: entry.controller,
                  inputType:
                      const TextInputType.numberWithOptions(decimal: true),
                  regexFormatter: RegexPatterns.floatNumber,
                  onChanged: () {
                    entry.edited = true;
                    setState(() {});
                  },
                  label: label,
                  suffixText: suffix,
                  errorText: _error(entry),
                ),
                if (isLastOfKind)
                  if (entry.kind.landmarkHint case final hint?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: FormInfoText(infoText: ' $hint'),
                    ),
              ],
            );
          }(),
        ],
      ],
    );
  }
}
