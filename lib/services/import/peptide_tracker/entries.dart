import 'package:decimal/decimal.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/import/peptide_tracker/labels.dart';
import 'package:mona/services/import/source.dart';

const _minorSections = {'account', 'profile_answers', 'reminders'};
const _minorFields = {
  'color',
  'device',
  'by',
  'containers',
  'country_of_origin',
};

/// @agent claude-opus-5-6
bool isFilled(Object? value) => switch (value) {
      null || false => false,
      final String text => text.trim().isNotEmpty,
      final List<Object?> list => list.any(isFilled),
      final Map<Object?, Object?> map => map.values.any(isFilled),
      _ => true,
    };

/// @agent claude-opus-5-6
class ExportEntry {
  final String section;
  final Map<String, Object?> _values;
  final Set<String> _read = {};
  final Map<String, List<ExportEntry>> _children = {};

  ExportEntry(this.section, this._values);

  String get content => '$_values';

  bool has(String field) => isFilled(_values[field]);

  void markRead(Iterable<String> fields) => _read.addAll(fields);

  void markAllRead() {
    _read.addAll(_values.keys);
    _children.clear();
  }

  String? text(String field) {
    final value = _values[field];
    if (value is Map || value is List) return null;
    _read.add(field);
    return isFilled(value) ? '$value'.trim() : null;
  }

  ScheduleColor? color(String field) {
    final color = ScheduleColor.named('${_values[field] ?? ''}');
    if (color != null) _read.add(field);
    return color;
  }

  List<String> texts(String field) {
    final value = _values[field];
    if (value is! List || value.any((it) => it is Map || it is List)) {
      return const [];
    }
    _read.add(field);
    return [
      for (final it in value)
        if (isFilled(it)) '$it'.trim(),
    ];
  }

  ExportEntry? entry(String field) {
    final value = _values[field];
    if (value is! Map<String, Object?>) return null;
    _read.add(field);
    return (_children[field] ??= [ExportEntry(section, value)]).single;
  }

  List<ExportEntry> entries(String field) {
    final value = _values[field];
    if (value is! List || value.any((it) => it is! Map<String, Object?>)) {
      return const [];
    }
    _read.add(field);
    return _children[field] ??= [
      for (final it in value) ExportEntry(section, it as Map<String, Object?>),
    ];
  }

  Iterable<String> get unreadFields sync* {
    for (final MapEntry(key: field, :value) in _values.entries) {
      if (!_read.contains(field) && isFilled(value)) yield field;
    }
    for (final children in _children.values) {
      for (final child in children) {
        yield* child.unreadFields;
      }
    }
  }
}

/// @agent claude-opus-5-6
class UnusedFields {
  final Map<(String, String?, UnusedReason), int> _counts = {};

  void add(String section, String? field, UnusedReason reason,
      {int count = 1}) {
    final key = (section, field, reason);
    _counts[key] = (_counts[key] ?? 0) + count;
  }

  List<UnusedPart> get parts => [
        for (final MapEntry(key: (section, field, reason), value: count)
            in _counts.entries)
          UnusedPart(
            sectionLabel(section),
            field: field == null ? null : fieldLabel(field),
            reason: reason,
            count: count,
            isMinor: reason == UnusedReason.noPlace &&
                    (_minorSections.contains(section) ||
                        _minorFields.contains(field)) ||
                section == 'symptom_checks' &&
                    reason == UnusedReason.unanswered,
          ),
      ];
}

/// @agent claude-opus-5-6
List<ExportEntry> entriesIn(Map<String, Object?> file, String section) =>
    switch (file[section]) {
      null => const [],
      final List<Object?> list => [
          for (final it in list)
            if (it is Map<String, Object?>)
              ExportEntry(section, it)
            else
              throw FormatException(
                  t.backupDamaged(error: sectionLabel(section))),
        ],
      _ => throw FormatException(t.backupDamaged(error: sectionLabel(section))),
    };

final _number = RegExp(r'^[+-]?\d{1,15}([.,]\d{1,30})?(e[+-]?\d{1,2})?$',
    caseSensitive: false);
final _thousands = RegExp(r'^[+-]?[1-9]\d{0,2},\d{3}$');

/// @agent claude-opus-5-6
Decimal? decimalFrom(String? raw) =>
    raw == null || !_number.hasMatch(raw) || _thousands.hasMatch(raw)
        ? null
        : Decimal.tryParse(raw.replaceFirst(',', '.'));
