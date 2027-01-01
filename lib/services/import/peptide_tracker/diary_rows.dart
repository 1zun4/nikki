import 'dart:convert';
import 'dart:math' show max;

import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:intl/intl.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/model/supply_batch.dart';
import 'package:mona/data/model/symptom_check.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/import/peptide_tracker/entries.dart';
import 'package:mona/services/import/peptide_tracker/labels.dart';
import 'package:mona/services/import/peptide_tracker/matching.dart';
import 'package:mona/services/import/peptide_tracker/rules.dart';
import 'package:mona/services/import/peptide_tracker/times.dart';
import 'package:mona/services/import/peptide_tracker/words.dart';
import 'package:mona/services/import/source.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/util/fractions.dart';
import 'package:rational/rational.dart';

const _knownVersion = '9';
const _me = 'me';
const _asPerson = 'add';
const _leaveOut = 'leaveOut';
const _noVial = '';
const _myself = {'me', 'you', 'myself', 'self', 'i'};
const _everybody = {'anyone', 'anybody', 'everyone', 'everybody', 'shared'};
const _readSections = {
  'metadata',
  'account',
  'treatment_plans',
  'treatment_plan_changes',
  'planned_dose_history',
  'dose_history',
  'inventory',
  'low_inventory_thresholds',
  'mixing_liquids',
  'batches',
  'injection_locations',
  'symptom_checks',
};
const _entryTimes = ['added', 'last_updated'];
const _usedNames = ['first_name', 'last_name', 'username'];

/// @agent claude-opus-5-6
typedef _Key = ({String key, int twin});

/// @agent claude-opus-5-6
class _Plan {
  final ExportEntry entry;
  final _Key key;
  final String name;
  final String compound;
  final String person;
  final Date from;
  final Date? until;
  final MedicationSchedule schedule;
  final InjectionType? injectionType;
  final List<RuleFrom> rules;
  final List<
      ({
        ExportMoment moment,
        RegimenStatus status,
        String? reason,
        String? symptoms
      })> changes;

  const _Plan({
    required this.entry,
    required this.key,
    required this.name,
    required this.compound,
    required this.person,
    required this.from,
    required this.until,
    required this.schedule,
    required this.injectionType,
    required this.rules,
    required this.changes,
  });

  RowLink get link => RowLink('medication_schedules', '${key.key}#${key.twin}');
}

/// @agent claude-opus-5-6
class _Planned {
  final _Plan plan;
  final ExportMoment moment;
  final Decimal amount;
  final DoseState? state;
  final String? reason;

  const _Planned(this.plan, this.moment, this.amount, this.state, this.reason);
}

/// @agent claude-opus-5-6
class _Dose {
  final ExportEntry entry;
  final _Key key;
  final ExportMoment moment;
  final String person;
  final String compound;
  final MedicationIntake intake;
  final ExportEntry? details;
  final _Plan? plan;
  _Planned? planned;
  _Bottle? vial;
  ({_Bottle vial, Decimal amount})? second;

  _Dose({
    required this.entry,
    required this.key,
    required this.moment,
    required this.person,
    required this.compound,
    required this.intake,
    required this.details,
    required this.plan,
  });
}

/// @agent claude-opus-5-6
class _Bottle {
  final ExportEntry entry;
  final _Key key;
  final String name;
  final String? label;
  final String compound;
  final String? person;
  final Molecule molecule;
  final Ester? ester;
  final Decimal total;
  final Rational volume;
  final Decimal? remaining;
  final Date? from;

  const _Bottle({
    required this.entry,
    required this.key,
    required this.name,
    required this.label,
    required this.compound,
    required this.person,
    required this.molecule,
    required this.ester,
    required this.total,
    required this.volume,
    required this.remaining,
    required this.from,
  });

  RowLink get link => RowLink('supply_items', '${key.key}#${key.twin}');

  Rational get strength => total.toRational() / volume;

  String get mark => [key.key, label, from, total, volume].join('|');
}

/// @agent claude-opus-5-6
class DiaryRows {
  final Map<String, Object?> _file;
  final ExportEntry _metadata;
  final int _dayStart;
  final Map<String, String> _answers;
  final _rows = <IncomingRow>[];
  final _unused = UnusedFields();
  final _questions = <SourceQuestion>[];
  final _notices = <String>[];
  final _sections = <SourceSection>[];
  final _people = <String, String>{};
  late final ExportEntry _account;
  late final ExportTimes _times;
  late final Date _exportedOn;
  var _steps = 0;

  DiaryRows(
    this._file,
    this._metadata, {
    required int dayStart,
    required Map<String, String> answers,
  })  : _dayStart = dayStart,
        _answers = answers;

  Future<Incoming> read() async {
    _account = switch (_file['account']) {
      final Map<String, Object?> values => ExportEntry('account', values),
      null => ExportEntry('account', const {}),
      _ =>
        throw FormatException(t.backupDamaged(error: sectionLabel('account'))),
    };
    _times = ExportTimes(_account.text('timezone'), dayStart: _dayStart);
    final exported = _times.moment(_metadata.text('exported_at'));
    _exportedOn = exported?.day ?? Date.today();
    final version = _metadata.text('format_version');
    if (version != _knownVersion) _notices.add(t.importNewerExport);

    final plans = entriesIn(_file, 'treatment_plans');
    final changes = entriesIn(_file, 'treatment_plan_changes');
    final planned = entriesIn(_file, 'planned_dose_history');
    final doses = entriesIn(_file, 'dose_history');
    final supplies = entriesIn(_file, 'inventory');
    final bottles = entriesIn(_file, 'mixing_liquids');
    final batches = entriesIn(_file, 'batches');
    final sites = entriesIn(_file, 'injection_locations');
    final limits = entriesIn(_file, 'low_inventory_thresholds');
    final checks = entriesIn(_file, 'symptom_checks');

    _askForPeople([
      for (final list in [plans, changes, planned, doses, sites])
        for (final entry in list) entry.text('for'),
      for (final list in [supplies, bottles])
        for (final entry in list)
          if (!_isShared(entry)) entry.text('used_for'),
    ]);
    _readAccount();

    _count('batches', batches, _readBatches(batches));
    _count('mixing_liquids', bottles, _readBottles(bottles));
    final vials = <_Bottle>[];
    final vialsRead = _readVials(supplies, vials);

    final read = await _readPlans(plans, changes, planned);
    _count('treatment_plans', plans, read.plans.length);
    _count('treatment_plan_changes', changes, read.changes);
    final given = await _readDoses(doses, read.plans);
    final plannedRead = _pair(read.planned, given);
    _count('planned_dose_history', planned, plannedRead + read.upcoming);
    _count('dose_history', doses, given.length);
    _matchVials(given, vials);
    _count('inventory', supplies, vialsRead);
    for (final vial in vials) {
      _addVial(vial, given);
    }
    for (final plan in read.plans) {
      _addPlan(plan, given);
    }
    _addSkipped(read.planned);
    final plansWithHistory = {for (final it in read.planned) it.plan};
    for (final dose in given) {
      _addDose(dose, hasPlannedHistory: plansWithHistory.contains(dose.plan));
      await _breathe();
    }
    _count('injection_locations', sites, _readSites(sites));
    _count('low_inventory_thresholds', limits, _readLimits(limits));
    _count('symptom_checks', checks, _readChecks(checks));
    _listUnused([
      _metadata,
      _account,
      ...plans,
      ...changes,
      ...planned,
      ...doses,
      ...supplies,
      ...bottles,
      ...batches,
      ...sites,
      ...limits,
      ...checks,
    ]);
    if (_account.text('email') case final email?) {
      _notices.add(t.importFromAccount(email: email));
    }
    if ([supplies, bottles, batches].every((list) => list.isEmpty)) {
      _notices.add(t.importNoSupplies);
    }
    if (_times.otherZones.isNotEmpty) {
      _notices.add(t.importOtherZone(
        other: _times.otherZones.join(', '),
        zone: _times.location.name,
      ));
    }
    if (vials.isNotEmpty) _notices.add(t.importStockAsInFile);
    _notices.add(t.importEntryTimesUnused);

    return Incoming(
      rows: _rows,
      appVersion: null,
      savedAt: exported?.utc,
      sections: _sections,
      unusedParts: _unused.parts,
      questions: _questions,
      notices: _notices,
    );
  }

  Future<void> _breathe() async {
    if (++_steps % 250 == 0) await Future<void>.delayed(Duration.zero);
  }

  void _count(String section, List<ExportEntry> entries, int read) {
    if (entries.isEmpty) return;
    _sections
        .add((name: sectionLabel(section), inFile: entries.length, read: read));
  }

  void _add(
    String table,
    _Key key,
    Map<String, Object?> values, {
    String? part,
    RowLink? describes,
    String? person,
    bool isKept = false,
  }) {
    _rows.add(IncomingRow(
      table: table,
      key: key.key,
      twin: key.twin,
      part: part,
      describes: describes,
      owner: person == null ? null : _ownerOf(person),
      isKept: isKept,
      values: values,
    ));
  }

  List<(ExportEntry, _Key)> _keyed(
    String section,
    List<ExportEntry> entries, {
    Iterable<String> withoutTime = const [],
  }) {
    final groups = entries.groupListsBy((entry) => [
          section,
          if (entry.text('added') case final raw?)
            _times.moment(raw)?.utc.toIso8601String() ?? raw
          else
            for (final field in withoutTime)
              entry.text(field)?.toLowerCase() ?? '',
        ].join('|'));
    return [
      for (final MapEntry(key: key, value: group) in groups.entries)
        for (final (index, entry)
            in group.sortedBy((entry) => entry.content).indexed)
          (entry, (key: key, twin: index + 1)),
    ]..sort((a, b) {
        final byKey = a.$2.key.compareTo(b.$2.key);
        return byKey != 0 ? byKey : a.$2.twin.compareTo(b.$2.twin);
      });
  }

  T? _parsed<T>(ExportEntry entry, String field, T? Function(String raw) parse,
      {UnusedReason reason = UnusedReason.unreadable}) {
    final raw = entry.text(field);
    if (raw == null) return null;
    final value = parse(raw);
    if (value == null) _unused.add(entry.section, field, reason);
    return value;
  }

  ExportMoment? _moment(ExportEntry entry, String field) =>
      _parsed(entry, field, _times.moment);

  Date? _date(ExportEntry entry, String field) =>
      _parsed(entry, field, _times.date);

  Decimal? _number(ExportEntry entry, String field) =>
      _parsed(entry, field, decimalFrom);

  Decimal? _positive(ExportEntry entry, String field) =>
      _parsed(entry, field, (raw) {
        final number = decimalFrom(raw);
        return number == null || number <= Decimal.zero ? null : number;
      });

  (Decimal, String)? _amount(ExportEntry? entry, String compound) {
    if (entry == null) return null;
    final amount = _positive(entry, 'amount');
    final unit = entry.text('unit');
    if (amount == null || unit == null) return null;
    return storedAmount(amount, unit, compound);
  }

  void _askForPeople(List<String?> names) {
    final first = _account.text('first_name')?.toLowerCase();
    final last = _account.text('last_name')?.toLowerCase();
    final mine = {
      ..._myself,
      if (first != null) first,
      if (first != null && last != null) '$first $last',
      if (_account.text('username')?.toLowerCase() case final name?) name,
    };
    final others = <String, String>{};
    for (final name in names.nonNulls) {
      if (!mine.contains(name.toLowerCase())) {
        others.putIfAbsent(name.toLowerCase(), () => name);
      }
    }
    for (final key in others.keys.sorted()) {
      final name = others[key]!;
      final id = 'person/$key';
      final answer = switch (_answers[id]) {
        final given? when const {_me, _asPerson, _leaveOut}.contains(given) =>
          given,
        _ => _asPerson,
      };
      _people[key] = answer;
      _questions.add(SourceQuestion(
        id: id,
        title: t.importWhoIs(name: name),
        options: [
          (value: _me, label: t.importWhoMe),
          (value: _asPerson, label: t.importWhoAdd),
          (value: _leaveOut, label: t.importWhoLeaveOut),
        ],
        answer: answer,
      ));
      if (answer == _asPerson) {
        _rows.add(IncomingRow(
          table: 'nikki_people',
          key: key,
          values: {'name': name},
        ));
      }
    }
  }

  String _personIn(ExportEntry entry, [String field = 'for']) {
    final name = entry.text(field)?.toLowerCase();
    return _people.containsKey(name) && _people[name] != _me ? name! : _me;
  }

  bool _isShared(ExportEntry entry) =>
      _everybody.contains(entry.text('used_for')?.toLowerCase() ?? 'anyone');

  bool _isLeftOut(ExportEntry entry, [String field = 'for']) {
    if (_people[_personIn(entry, field)] != _leaveOut) return false;
    _unused.add(entry.section, null, UnusedReason.leftOut);
    entry.markAllRead();
    return true;
  }

  String? _keeperOf(ExportEntry entry) =>
      _isShared(entry) ? null : _personIn(entry, 'used_for');

  RowLink? _ownerOf(String person) =>
      person == _me ? null : RowLink('nikki_people', person);

  void _setting(String key, String value, {String person = _me}) {
    _rows.add(IncomingRow(
      table: 'nikki_settings',
      key: '$person/$key',
      values: {
        if (_ownerOf(person) case final link?) 'person': link,
        if (key == PreferencesService.stockLimitsKey) 'person': yourself,
        'key': key,
        'value': value,
      },
    ));
  }

  void _readAccount() {
    _account.markRead(_usedNames);
    final isMetric = _parsed(
      _account,
      'measurement_system',
      (raw) => switch (raw.toLowerCase()) {
        final word when word.contains('metric') => true,
        final word when word.contains('imperial') || word.contains('us') =>
          false,
        _ => null,
      },
      reason: UnusedReason.unknownWord,
    );
    final settings = PreferencesService.settingsToImport(
      weekStart: _parsed(_account, 'calendar_week_starts_on', weekdayFrom,
          reason: UnusedReason.unknownWord),
      weightUnit: switch (isMetric) {
        true => WeightUnit.kg,
        false => WeightUnit.lb,
        null => null,
      },
      lengthUnit: switch (isMetric) {
        true => LengthUnit.cm,
        false => LengthUnit.inch,
        null => null,
      },
      heightCm: _bodyValue(
        'height',
        label: t.bodyHeight,
        parse: heightFrom,
        units: [
          for (final unit in LengthUnit.values)
            (symbol: unit.symbol, convert: unit.toCm),
        ],
        isMetric: isMetric,
      ),
      goalWeightKg: _bodyValue(
        'goal_weight',
        label: t.bodyGoalWeight,
        parse: weightFrom,
        units: [
          for (final unit in WeightUnit.values)
            (symbol: unit.symbol, convert: unit.toKg),
        ],
        isMetric: isMetric,
      ),
    );
    for (final MapEntry(:key, :value) in settings.entries) {
      _setting(key, value);
    }
  }

  double? _bodyValue(
    String field, {
    required String label,
    required double? Function(String raw) parse,
    required List<({String symbol, double Function(double value) convert})>
        units,
    required bool? isMetric,
  }) {
    final raw = _account.text(field);
    if (raw == null) return null;
    final number = bareNumber(raw);
    if (number == null) return _parsed(_account, field, parse);
    if (number <= 0) {
      _unused.add(_account.section, field, UnusedReason.unreadable);
      return null;
    }
    final id = 'unit/$field';
    final given = _answers[id];
    final answer = given == _leaveOut || units.any((it) => it.symbol == given)
        ? given!
        : switch (isMetric) {
            true => units.first.symbol,
            false => units.last.symbol,
            null => _leaveOut,
          };
    _questions.add(SourceQuestion(
      id: id,
      title: t.importWhichUnit(what: label, value: raw),
      options: [
        for (final unit in units)
          (value: unit.symbol, label: '$raw ${unit.symbol}'),
        (value: _leaveOut, label: t.importWhoLeaveOut),
      ],
      answer: answer,
    ));
    final unit = units.firstWhereOrNull((it) => it.symbol == answer);
    if (unit == null) {
      _unused.add(_account.section, field, UnusedReason.leftOut);
    }
    return unit?.convert(number);
  }

  final Map<(String, String), List<RowLink>> _batchesByTime = {};
  final Map<String, List<RowLink>> _bottlesByLabel = {};

  RowLink? _batchOf(ExportEntry entry, String content) {
    final moment = _moment(entry, 'batch_added');
    if (moment == null) return null;
    final links =
        _batchesByTime[(moment.utc.toIso8601String(), content.toLowerCase())];
    if (links?.length == 1) return links!.single;
    _unused.add(entry.section, 'batch_added', UnusedReason.unclear);
    return null;
  }

  int _readBatches(List<ExportEntry> entries) {
    var read = 0;
    for (final (entry, key)
        in _keyed('batch', entries, withoutTime: ['kind', 'compound'])) {
      final content = entry.text('compound') ?? entry.text('kind') ?? '';
      final name = [
        entry.text('brand'),
        entry.text('product_name') ?? content,
        entry.text('batch'),
        entry.text('lot'),
      ].nonNulls.where((word) => word.isNotEmpty).join(' ');
      if (name.isEmpty) {
        _unused.add(entry.section, 'name', UnusedReason.unreadable);
        continue;
      }
      read++;
      final values = SupplyBatch(
        id: 0,
        name: name,
        note: entry.text('notes'),
      ).toMap()
        ..remove('id')
        ..remove('boughtOn');
      _add('nikki_batches', key, values);
      if (_times.moment(entry.text('added')) case final added?) {
        for (final word
            in {entry.text('compound'), entry.text('kind')}.nonNulls) {
          (_batchesByTime[(
            added.utc.toIso8601String(),
            word.toLowerCase(),
          )] ??= [])
              .add(RowLink('nikki_batches', '${key.key}#${key.twin}'));
        }
      }
    }
    return read;
  }

  int _readBottles(List<ExportEntry> entries) {
    var read = 0;
    for (final (entry, key)
        in _keyed('liquid', entries, withoutTime: ['kind', 'label'])) {
      if (_isLeftOut(entry, 'used_for')) continue;
      final volume = _positive(entry, 'volume_ml');
      if (volume == null) {
        entry.markAllRead();
        continue;
      }
      read++;
      final kind = entry.text('kind');
      final label = entry.text('label');
      final brand = entry.text('brand');
      final openedOn = _date(entry, 'opened');
      final stage = _stageIn(entry, isOpened: openedOn != null);
      final link = RowLink('nikki_mixing_liquids', '${key.key}#${key.twin}');
      final batch = _batchOf(entry, kind ?? '');
      final keeper = _keeperOf(entry);
      _add(
          'nikki_mixing_liquids',
          key,
          {
            ...MixingLiquid(
              id: 0,
              volume: volume,
              brand: _joined([label, brand], separator: ', ') ?? kind,
              lot: entry.text('lot'),
              openedOn: openedOn,
              discardOn: _date(entry, 'discard_after'),
              expiresOn: _date(entry, 'printed_expiration'),
              stage: stage,
              note: entry.text('notes'),
            ).toMap()
              ..remove('id'),
            'batchId': batch,
          },
          person: keeper,
          isKept: keeper != null);
      if (label != null) {
        (_bottlesByLabel[label.toLowerCase()] ??= []).add(link);
      }
    }
    return read;
  }

  VialStage _stageIn(ExportEntry entry, {required bool isOpened}) {
    final word = entry.text('status')?.toLowerCase() ?? '';
    bool has(String part) => word.contains(part);
    if (has('discard') || has('expired')) return VialStage.discarded;
    if (has('empty') || has('finished') || has('used') && !has('unused')) {
      return VialStage.empty;
    }
    if (!const {
      'active',
      'mixed',
      'in use',
      'opened',
      'unopened',
      'unused',
      '',
    }.contains(word)) {
      _unused.add(entry.section, 'status', UnusedReason.unknownWord);
    }
    return isOpened ? VialStage.inUse : VialStage.reserve;
  }

  int _readVials(List<ExportEntry> entries, List<_Bottle> vials) {
    var read = 0;
    for (final (entry, key)
        in _keyed('vial', entries, withoutTime: ['compound', 'label'])) {
      if (_isLeftOut(entry, 'used_for')) continue;
      final compound = entry.text('compound');
      if (compound == null || entry.text('kind')?.toLowerCase() != 'vial') {
        _unused.add(entry.section, null, UnusedReason.unknownShape);
        entry.markAllRead();
        continue;
      }
      final powder = _amount(entry.entry('powder'), compound);
      if (powder == null) {
        _unused.add(entry.section, 'powder', UnusedReason.unreadable);
        entry.markAllRead();
        continue;
      }
      final (total, unit) = powder;
      final (:molecule, :ester) = compoundFrom(compound, unit);
      final label = entry.text('label');
      final isPowder =
          entry.text('status')?.toLowerCase().contains('powder') ?? false;
      final volume =
          isPowder ? null : _positive(entry, 'mixing_liquid_volume_ml');
      if (!isPowder && volume == null) {
        _unused.add(
            entry.section, 'mixing_liquid_volume_ml', UnusedReason.unreadable);
        entry.markAllRead();
        continue;
      }
      read++;
      final keeper = _keeperOf(entry);
      if (isPowder) {
        _add(
            'nikki_vials',
            key,
            {
              ..._vialValues(entry, compound, total, unit,
                  stage: VialStage.powder),
              'name': label ?? compound,
              'molecule': jsonEncode(molecule.toMap()),
              'administrationRoute': AdministrationRoute.injection.toValue(),
              'ester': ester?.toValue(),
              'amount': '$total',
            },
            person: keeper,
            isKept: keeper != null);
        continue;
      }
      vials.add(_Bottle(
        entry: entry,
        key: key,
        name: label ?? compound,
        label: label,
        compound: compound,
        person: keeper,
        molecule: molecule,
        ester: ester,
        total: total,
        volume: volume!.toRational(),
        remaining: _number(entry, 'remaining_volume_ml'),
        from: _date(entry, 'mixed') ?? _date(entry, 'opened'),
      ));
    }
    return read;
  }

  Map<String, Object?> _vialValues(
    ExportEntry entry,
    String compound,
    Decimal total,
    String unit, {
    required VialStage stage,
    DateTime? mixedOn,
    Rational? startStrength,
  }) {
    final syringe = _parsed(
        entry,
        'syringe_size_ml',
        (raw) => switch (decimalFrom(raw)) {
              final volume? => syringeFrom(volume),
              null => null,
            });
    return {
      ...Vial(
        id: 0,
        stage: stage,
        parts: _partsIn(entry, compound, total, unit),
        startStrength: startStrength,
        mixedOn: mixedOn,
        openedOn: _date(entry, 'opened'),
        expiresOn: _date(entry, 'expires'),
        brand: entry.text('brand'),
        lot: entry.text('lot'),
        pharmacy: entry.text('pharmacy'),
        syringe: syringe,
        note: entry.text('notes'),
      ).toMap()
        ..removeWhere((column, _) => const {
              'id',
              'keepsStrengths',
              'discardOn',
              'pen',
              'sprayVolume',
            }.contains(column)),
      'batchId': _batchOf(entry, compound),
    };
  }

  List<CompoundPart> _partsIn(
      ExportEntry entry, String compound, Decimal total, String unit) {
    final parts = <CompoundPart>[];
    for (final component in entry.entries('components')) {
      final name = component.text('compound');
      final amount = name == null ? null : _amount(component, name);
      if (name == null || amount == null || amount.$2 != unit) {
        _unused.add(entry.section, 'components', UnusedReason.unclear);
        return const [];
      }
      parts.add(CompoundPart(
        compound: compoundFrom(name, unit).molecule.name,
        amount: amount.$1,
        rawUnit: unit,
      ));
    }
    if (parts.length < 2) {
      if (parts.isNotEmpty &&
          parts.single.normalizedCompound !=
              compoundFrom(compound, unit).molecule.normalizedName) {
        _unused.add(entry.section, 'components', UnusedReason.unclear);
      }
      return const [];
    }
    final sum = parts.fold(Decimal.zero, (sum, part) => sum + part.amount);
    if (sum != total) {
      _unused.add(entry.section, 'components', UnusedReason.unclear);
      return const [];
    }
    return parts;
  }

  void _addVial(_Bottle vial, List<_Dose> doses) {
    final entry = vial.entry;
    final mixedOn = switch (_times.date(entry.text('mixed'))) {
      final date? => _times.noonOf(date),
      null => null,
    };
    final Decimal left;
    if (vial.remaining case final remaining?) {
      left = (remaining.toRational() * vial.strength).stored;
    } else {
      left = vial.total -
          doses.fold(Decimal.zero, (sum, dose) => sum + _drawnBy(dose, vial));
      _unused.add(
          entry.section, 'remaining_volume_ml', UnusedReason.unanswered);
    }
    final stage = _stageIn(entry, isOpened: true);
    _add(
        'supply_items',
        vial.key,
        {
          ...MedicationSupplyItem(
            id: 0,
            name: vial.name,
            totalDose: vial.total,
            usedDose: vial.total - left.clamp(Decimal.zero, vial.total),
            dosePerUnit: vial.strength.stored,
            molecule: vial.molecule,
            administrationRoute: AdministrationRoute.injection,
            ester: vial.ester,
            dosingBasis: DosingBasis.mass,
          ).toMap()
            ..remove('id'),
        },
        person: vial.person,
        isKept: vial.person != null);
    _add(
      'nikki_vials',
      vial.key,
      {
        ..._vialValues(
          entry,
          vial.compound,
          vial.total,
          vial.molecule.massUnit,
          stage: stage,
          mixedOn: mixedOn,
          startStrength: mixedOn == null ? vial.strength : null,
        ),
        'supplyItemId': vial.link,
      },
      describes: vial.link,
    );
    final label = entry.text('mixing_liquid_label');
    final bottles = _bottlesByLabel[label?.toLowerCase()] ?? const [];
    if (label != null && (bottles.length != 1 || mixedOn == null)) {
      _unused.add(entry.section, 'mixing_liquid_label', UnusedReason.unclear);
    }
    if (mixedOn == null) return;
    _add(
      'nikki_vial_liquids',
      vial.key,
      {
        'vialId': RowLink('nikki_vials', '${vial.key.key}#${vial.key.twin}'),
        'bottleId': bottles.length == 1 ? bottles.single : null,
        'volume': '${vial.volume}',
        'time': mixedOn.toIso8601String(),
      },
      part: 'mixing',
    );
  }

  Decimal _drawnBy(_Dose dose, _Bottle vial) {
    final second = dose.second;
    if (identical(second?.vial, vial)) return second!.amount;
    if (!identical(dose.vial, vial)) return Decimal.zero;
    return dose.intake.takenDose - (second?.amount ?? Decimal.zero);
  }

  Future<
      ({
        List<_Plan> plans,
        int changes,
        List<_Planned> planned,
        int upcoming,
      })> _readPlans(
    List<ExportEntry> entries,
    List<ExportEntry> changes,
    List<ExportEntry> planned,
  ) async {
    final drafts = <_Draft>[];
    for (final (entry, key)
        in _keyed('plan', entries, withoutTime: ['compound', 'name', 'for'])) {
      if (_isLeftOut(entry)) continue;
      final draft = _draftOf(entry, key);
      if (draft == null) {
        _unused.add(entry.section, null, UnusedReason.unreadable);
        entry.markAllRead();
        continue;
      }
      drafts.add(draft);
    }

    var changesRead = 0;
    for (final entry in changes) {
      if (_isLeftOut(entry)) continue;
      final moment = _moment(entry, 'changed');
      final status = _status(entry, 'to');
      final before = _status(entry, 'from');
      if (moment == null || status == null) {
        entry.markAllRead();
        continue;
      }
      final draft = _draftFor(drafts, entry, moment.day);
      if (draft == null) {
        _unused.add(entry.section, 'treatment_plan', UnusedReason.unclear);
        entry.markAllRead();
        continue;
      }
      changesRead++;
      if (status == RegimenStatus.active &&
          (before == null || before == RegimenStatus.active) &&
          draft.changes.isEmpty) {
        entry.text('reason');
        continue;
      }
      draft.changes.add((
        moment: moment,
        status: status,
        reason: _joined([entry.text('reason'), entry.text('reason_text')]),
        symptoms: _joined(entry.texts('symptoms_named'), separator: ', '),
      ));
    }

    final expected = <(_Draft, ExportMoment, Decimal, DoseState?, String?)>[];
    var upcoming = 0;
    for (final entry in planned) {
      await _breathe();
      if (_isLeftOut(entry)) continue;
      final moment = _moment(entry, 'scheduled_for');
      final status = entry.text('status')?.toLowerCase() ?? '';
      final draft =
          moment == null ? null : _draftFor(drafts, entry, moment.day);
      if (moment == null || draft == null) {
        if (moment != null) {
          _unused.add(entry.section, 'treatment_plan', UnusedReason.unclear);
        }
        entry.markAllRead();
        continue;
      }
      final dose = _amount(entry.entry('dose'), draft.compound);
      final reason =
          _joined([entry.text('skip_reason'), entry.text('skip_reason_text')]);
      final state = switch (status) {
        'taken' || 'logged' => DoseState.taken,
        'skipped' => DoseState.skipped,
        'missed' => DoseState.missed,
        'upcoming' || 'planned' || 'scheduled' || 'pending' => null,
        _ => DoseState.open,
      };
      if (state == DoseState.open) {
        _unused.add(entry.section, 'status', UnusedReason.unknownWord);
        continue;
      }
      if (state == null) upcoming++;
      expected.add((draft, moment, dose?.$1 ?? Decimal.zero, state, reason));
    }

    final plans = <_Draft, _Plan>{};
    for (final draft in drafts) {
      plans[draft] = _planOf(draft, [
        for (final it in expected)
          if (identical(it.$1, draft)) (it.$2, it.$3, it.$4),
      ]);
    }
    return (
      plans: [...plans.values],
      changes: changesRead,
      planned: [
        for (final (draft, moment, amount, state, reason) in expected)
          _Planned(plans[draft]!, moment, amount, state, reason),
      ],
      upcoming: upcoming,
    );
  }

  String? _joined(List<String?> words, {String separator = ': '}) {
    final found = words.nonNulls.toList();
    return found.isEmpty ? null : found.join(separator);
  }

  RegimenStatus? _status(ExportEntry entry, String field) => _parsed(
        entry,
        field,
        (raw) => switch (raw.toLowerCase()) {
          'active' || 'resumed' => RegimenStatus.active,
          'paused' => RegimenStatus.paused,
          'ended' => RegimenStatus.ended,
          _ => null,
        },
        reason: UnusedReason.unknownWord,
      );

  T? _oneOf<T>(
    Iterable<T> plans,
    Date date, {
    required Date Function(T plan) from,
    required Date? Function(T plan) until,
  }) {
    final found = plans.toList();
    if (found.length < 2) return found.firstOrNull;
    final running = [
      for (final plan in found)
        if (!from(plan).isAfter(date) &&
            !(until(plan)?.isBefore(date) ?? false))
          plan,
    ];
    return running.length == 1 ? running.single : null;
  }

  _Draft? _draftFor(List<_Draft> drafts, ExportEntry entry, Date date) {
    final name = entry.text('treatment_plan')?.toLowerCase();
    final compound = entry.text('compound')?.toLowerCase();
    final person = _personIn(entry);
    return _oneOf(
      drafts.where((it) =>
          it.name.toLowerCase() == name &&
          it.compound.toLowerCase() == compound &&
          it.person == person),
      date,
      from: (it) => it.from,
      until: (it) => it.until,
    );
  }

  _Draft? _draftOf(ExportEntry entry, _Key key) {
    final compound = entry.text('compound') ?? entry.text('name');
    if (compound == null) return null;
    final name = entry.text('name') ?? compound;
    final added = _times.moment(entry.text('added'));
    final updated = _times.moment(entry.text('last_updated'));
    final word = entry.text('delivery_method');
    final route = word == null ? null : routeFrom(word);
    if (word != null && route == null) {
      _unused.add(entry.section, 'delivery_method', UnusedReason.unknownWord);
    }
    final drawUnit = entry.text('draw_unit');
    String? unit;
    (Decimal, String?)? first;
    (Decimal?, String?) doseIn(ExportEntry? dose) {
      if (dose == null) return (null, null);
      final amount = _amount(dose, compound);
      final draw = dose.text('draw_amount');
      if (amount == null) return (null, null);
      if (unit != null && unit != amount.$2) {
        _unused.add(entry.section, 'unit', UnusedReason.unclear);
        return (null, null);
      }
      unit = amount.$2;
      final read = (
        amount.$1,
        draw == null ? null : [draw, drawUnit].nonNulls.join(' '),
      );
      first ??= read;
      return read;
    }

    final hasUnknownParts = entry.has('washouts');
    if (hasUnknownParts) {
      _unused.add(entry.section, 'washouts', UnusedReason.unknownShape);
      entry.markRead(['washouts']);
    }
    var isReadable = !hasUnknownParts;
    final periods = <DosingPeriod>[];
    for (final schedule in entry.entries('dosing_schedules')) {
      final period = _periodIn(schedule, doseIn, added?.day ?? _exportedOn);
      if (period == null) {
        isReadable = false;
      } else {
        periods.add(period);
      }
    }
    final asNeeded = entry.entry('dose_when_needed');
    final (neededDose, neededDraw) = doseIn(asNeeded);
    if (asNeeded != null && asNeeded.has('steps')) {
      _unused.add(entry.section, 'steps', UnusedReason.unknownShape);
      asNeeded.markRead(['steps']);
    }
    if (periods.isNotEmpty && neededDose != null) {
      _unused.add(entry.section, 'dose_when_needed', UnusedReason.noPlace);
    }

    final starts = [
      for (final period in periods) period.starts,
      if (added != null) added.day,
    ].sortedBy((date) => date.value);
    final start = periods.isEmpty
        ? starts.firstOrNull ?? _exportedOn
        : periods.map((it) => it.starts).sortedBy((it) => it.value).first;
    final needed = asNeededRule(start,
        dose: neededDose ?? first?.$1, draw: neededDraw ?? first?.$2);

    var rules = [(from: start, rule: needed)];
    if (periods.isNotEmpty || !isReadable) {
      final known = isReadable
          ? rulesOf(
              periods,
              _times,
              today: _exportedOn,
              onOddNight: (night, {required isMissing}) {
                final date = night.add(const Duration(days: 1)).format(
                    DateFormat.yMMMd(LocaleSettings.currentLocale.languageTag));
                _notices.add(isMissing
                    ? t.importNightMissing(name: name, date: date)
                    : t.importNightTooMany(name: name, date: date));
              },
            )
          : null;
      if (known == null || known.isEmpty) {
        _notices.add(t.importRhythmUnknown(name: name));
      } else {
        rules = _withoutFuture(known, entry, name);
      }
    }

    final (:molecule, :ester) = compoundFrom(compound, unit ?? 'mg');
    final status = _status(entry, 'status');
    final paused = entry.text('paused');
    final pausedAt = _times.moment(paused) ??
        switch (_times.date(paused)) {
          final date? => _times.at(_times.noonOf(date)),
          null => null,
        };
    return _Draft(
      entry: entry,
      key: key,
      name: name,
      compound: compound,
      person: _personIn(entry),
      molecule: unit == null ? _usualMolecule(compound, molecule) : molecule,
      ester: ester,
      route: route?.$1 ?? AdministrationRoute.other,
      injectionType: route?.$2,
      from: starts.firstOrNull ?? _exportedOn,
      until: status == RegimenStatus.ended ? updated?.day : null,
      status: entry.has('paused') && status != RegimenStatus.ended
          ? RegimenStatus.paused
          : status ?? RegimenStatus.active,
      stoppedAt: pausedAt ?? updated ?? _times.at(_times.noonOf(_exportedOn)),
      rules: rules,
    );
  }

  Molecule _usualMolecule(String compound, Molecule fallback) {
    final iu = compoundFrom(compound, 'IU').molecule;
    return iu.rateUnit == null && iu.name != compound.trim() ? iu : fallback;
  }

  List<RuleFrom> _withoutFuture(
      List<RuleFrom> rules, ExportEntry entry, String name) {
    final index = rules.lastIndexWhere((it) => !it.from.isAfter(_exportedOn));
    if (index == rules.length - 1) return rules;
    final current = index < 0 ? 0 : index;
    final coming = rules.sublist(current);
    if (coming.length == 1) return rules;
    final titration = titrationOf(coming);
    if (titration != null) {
      return [
        ...rules.take(current),
        (from: coming.first.from, rule: titration),
      ];
    }
    _unused.add(entry.section, 'starts', UnusedReason.noPlace,
        count: coming.length - 1);
    return rules.sublist(0, current + 1);
  }

  DosingPeriod? _periodIn(
    ExportEntry entry,
    (Decimal?, String?) Function(ExportEntry? dose) doseIn,
    Date fallback,
  ) {
    final starts = _date(entry, 'starts') ?? fallback;
    final ends = _date(entry, 'ends');
    final dose = entry.entry('dose');
    final (amount, draw) = doseIn(dose);
    if (dose != null && dose.has('steps')) {
      _unused.add(entry.section, 'steps', UnusedReason.unknownShape);
      dose.markRead(['steps']);
      return null;
    }
    final pattern = entry.text('dosing_pattern')?.toLowerCase() ?? '';
    int? count(String field) => _parsed(
        entry,
        field,
        (raw) => switch (int.tryParse(raw)) {
              final count? when count >= 0 && count <= maxIntervalDays => count,
              _ => null,
            });
    final daysOn = count('days_on');
    final daysOff = count('days_off');
    final interval = count('repeat_every_days');
    final weekdays = entry.texts('weekdays').map(weekdayFrom).toSet();
    final counted = _date(entry, 'counting_from');
    final times = [
      for (final raw in entry.texts('dose_times')) _times.time(raw),
    ];
    if (times.contains(null)) {
      _unused.add(entry.section, 'dose_times', UnusedReason.unreadable);
      return null;
    }
    if (weekdays.contains(null)) {
      _unused.add(entry.section, 'weekdays', UnusedReason.unknownWord);
      return null;
    }
    final DosingRhythm? rhythm = switch ((daysOn, daysOff, interval)) {
      (final on?, final off?, _) when on > 0 && off >= 0 => (
          weekdays: const {},
          daysOn: on,
          daysOff: off,
        ),
      (null, null, final days?) when days > 0 => (
          weekdays: const {},
          daysOn: 1,
          daysOff: days - 1,
        ),
      (null, null, null) when weekdays.isNotEmpty => (
          weekdays: weekdays.nonNulls.toSet(),
          daysOn: 0,
          daysOff: 0,
        ),
      (null, null, null)
          when pattern.contains('daily') || pattern.contains('every') =>
        (
          weekdays: const {1, 2, 3, 4, 5, 6, 7},
          daysOn: 0,
          daysOff: 0,
        ),
      _ => null,
    };
    if (rhythm == null) {
      _unused.add(entry.section, 'dosing_pattern', UnusedReason.unknownWord);
      return null;
    }
    return DosingPeriod(
      starts: starts,
      ends: ends,
      countsFrom: counted ?? starts,
      rhythm: rhythm,
      times: times.nonNulls.toSet().toList(),
      dose: amount,
      draw: draw,
    );
  }

  _Plan _planOf(
    _Draft draft,
    List<(ExportMoment, Decimal, DoseState?)> expected,
  ) {
    final changes =
        draft.changes.sortedBy((change) => change.moment.utc).toList();
    if ((changes.lastOrNull?.status ?? RegimenStatus.active) != draft.status) {
      final last = changes.lastOrNull?.moment.utc;
      final at = last != null && last.isAfter(draft.stoppedAt.utc)
          ? _times.at(last)
          : draft.stoppedAt;
      changes.add(
          (moment: at, status: draft.status, reason: null, symptoms: null));
      if (!draft.entry.has('paused')) {
        _unused.add('treatment_plan_changes', 'changed', UnusedReason.unclear);
      }
    }
    bool isStopped(Date date) {
      final status = changes
              .lastWhereOrNull((it) => !it.moment.day.isAfter(date))
              ?.status ??
          RegimenStatus.active;
      return status != RegimenStatus.active ||
          changes.any((it) => it.moment.day == date);
    }

    final planned = <Date, List<PlannedDose>>{};
    for (final (moment, amount, _) in expected) {
      (planned[moment.day] ??= []).add((time: moment.time, dose: amount));
    }
    final rules = pastRules(
      draft.rules,
      planned,
      isStopped: isStopped,
      today: _exportedOn,
      isComplete: expected
          .any((it) => it.$3 == DoseState.skipped || it.$3 == DoseState.missed),
    );
    final current = rules.last.rule;
    return _Plan(
      entry: draft.entry,
      key: draft.key,
      name: draft.name,
      compound: draft.compound,
      person: draft.person,
      from: draft.from,
      until: draft.until,
      rules: rules,
      changes: changes,
      injectionType: draft.injectionType,
      schedule: MedicationSchedule(
        id: 0,
        name: draft.name,
        dose: current.dose,
        startDate: current.startDate,
        scheduling: current.scheduling,
        molecule: draft.molecule,
        administrationRoute: draft.route,
        ester: draft.ester,
        dosingBasis: DosingBasis.mass,
      ),
    );
  }

  void _addPlan(_Plan plan, List<_Dose> given) {
    final injectionType = plan.injectionType ??
        maxBy(
          given.where((it) =>
              identical(it.plan, plan) &&
              it.intake.administrationRoute ==
                  plan.schedule.administrationRoute &&
              it.intake.injectionType != null),
          (it) => it.moment.utc,
        )?.intake.injectionType;
    _add('medication_schedules', plan.key, plan.schedule.toMap()..remove('id'),
        person: plan.person);
    final current = plan.rules.last.rule;
    _add(
      'nikki_schedule_states',
      plan.key,
      ScheduleState(
        scheduleId: 0,
        endDate: current.endDate,
        reminderOnly: current.reminderOnly,
        draw: current.draw,
        note: plan.entry.text('notes'),
        injectionType: injectionType,
        color: plan.entry.color('color'),
      ).toMap()
        ..remove('id')
        ..remove('mealTiming')
        ..remove('siteGroup')
        ..removeWhere((column, value) =>
            (column == 'injectionType' || column == 'color') && value == null),
      describes: plan.link,
    );

    final events = [
      for (final change in plan.changes)
        (
          at: change.moment.utc,
          date: change.moment.day,
          status: change.status,
          rule: null,
          reason: change.reason,
          symptoms: change.symptoms,
        ),
      for (final (:from, :rule) in plan.rules.skip(1))
        (
          at: _times.startOf(from),
          date: from,
          status: null,
          rule: rule,
          reason: null,
          symptoms: null,
        ),
    ].sortedByCompare((it) => it.at, (a, b) => a.compareTo(b));
    var status = RegimenStatus.active;
    var rule = plan.rules.first.rule;
    DateTime? last;
    final parts = <String>{};
    for (final event in events) {
      status = event.status ?? status;
      final at = last != null && !event.at.isAfter(last)
          ? last.add(const Duration(milliseconds: 1))
          : event.at;
      last = at;
      var part = event.rule == null
          ? 'status/${event.at.toIso8601String()}'
          : 'rule/${event.date}';
      while (!parts.add(part)) {
        part = '$part+';
      }
      _add(
        'nikki_schedule_changes',
        plan.key,
        {
          'scheduleId': plan.link,
          'dateTime': at.toIso8601String(),
          'date': '${event.date}',
          'status': status.name,
          'startDate': '${rule.startDate}',
          'endDate': rule.endDate?.toString(),
          'dose': '${rule.dose}',
          'draw': rule.draw,
          'reminderOnly': rule.reminderOnly ? 1 : 0,
          'scheduling': jsonEncode(rule.scheduling.toMap()),
          'reason': event.reason,
          'symptoms': event.symptoms,
        },
        part: part,
      );
      rule = event.rule ?? rule;
    }
  }

  void _addSkipped(List<_Planned> planned) {
    final seen = <(RowLink, Date, TimeOfDay)>{};
    for (final it in planned) {
      final state = it.state;
      if (state != DoseState.skipped && state != DoseState.missed) continue;
      if (!seen.add((it.plan.link, it.moment.day, it.moment.time))) {
        _unused.add('planned_dose_history', null, UnusedReason.doubled);
        continue;
      }
      final skipped = SkippedDose(
        scheduleId: 0,
        date: it.moment.day,
        time: it.moment.time,
        state: state!,
        reason: it.reason,
      ).toMap()
        ..remove('id');
      _add(
        'nikki_skipped_doses',
        it.plan.key,
        {...skipped, 'scheduleId': it.plan.link},
        part: 'dose/${skipped['date']}/${skipped['time']}',
      );
    }
  }

  Future<List<_Dose>> _readDoses(
      List<ExportEntry> entries, List<_Plan> plans) async {
    final byName = plans.groupListsBy((plan) => (
          plan.name.toLowerCase(),
          plan.compound.toLowerCase(),
          plan.person,
        ));
    final doses = <_Dose>[];
    for (final (entry, key)
        in _keyed('dose', entries, withoutTime: ['compound', 'for', 'taken'])) {
      await _breathe();
      if (_isLeftOut(entry)) continue;
      final moment = _moment(entry, 'taken');
      final name = entry.text('treatment_plan');
      final compound = entry.text('compound') ?? name;
      if (moment == null || compound == null) {
        _unused.add(entry.section, null, UnusedReason.unreadable);
        entry.markAllRead();
        continue;
      }
      final person = _personIn(entry);
      final plan = _oneOf(
        byName[(name?.toLowerCase(), compound.toLowerCase(), person)] ??
            const <_Plan>[],
        moment.day,
        from: (it) => it.from,
        until: (it) => it.until,
      );
      if (name != null && plan == null) {
        _unused.add(entry.section, 'treatment_plan', UnusedReason.unclear);
      }
      final details = entry.entry('dose');
      final hasAmount = details?.has('amount') ?? false;
      final amount = _amount(details, compound);
      if (hasAmount && amount == null) {
        _unused.add(entry.section, 'dose', UnusedReason.unreadable);
        entry.markAllRead();
        continue;
      }
      final word = details?.text('delivery_method');
      final route = word == null ? null : routeFrom(word);
      if (word != null && route == null) {
        _unused.add(entry.section, 'delivery_method', UnusedReason.unknownWord);
      }
      final (:molecule, :ester) = amount == null && plan != null
          ? (molecule: plan.schedule.molecule, ester: plan.schedule.ester)
          : compoundFrom(compound, amount?.$2 ?? 'mg');
      final site = entry.text('injection_location');
      doses.add(_Dose(
        entry: entry,
        key: key,
        moment: moment,
        person: person,
        compound: compound,
        details: details,
        plan: plan,
        intake: MedicationIntake(
          id: 0,
          takenDose: amount?.$1 ?? Decimal.zero,
          takenDateTime: moment.utc,
          takenTimeZone: _times.location.name,
          molecule: molecule,
          ester: ester,
          administrationRoute: route?.$1 ??
              plan?.schedule.administrationRoute ??
              AdministrationRoute.other,
          injectionType: route == null ? plan?.injectionType : route.$2,
          notes: entry.text('notes'),
          placements: [if (site != null) placementFrom(site)],
          dosingBasis: DosingBasis.mass,
        ),
      ));
    }
    return doses;
  }

  int _pair(List<_Planned> planned, List<_Dose> doses) {
    var read = 0;
    final byPlan = planned
        .where((it) => it.state == DoseState.taken)
        .groupListsBy((it) => it.plan);
    final dosesByPlan = doses.groupListsBy((it) => it.plan);
    for (final MapEntry(key: plan, value: expected) in byPlan.entries) {
      final given = dosesByPlan[plan] ?? const <_Dose>[];
      final pairs = pairByTime(
        [for (final it in expected) (time: it.moment.utc, amount: it.amount)],
        [
          for (final it in given)
            (time: it.moment.utc, amount: it.intake.takenDose),
        ],
      );
      for (final MapEntry(key: index, value: dose) in pairs.entries) {
        given[dose].planned = expected[index];
      }
      read += pairs.length;
      if (pairs.length < expected.length) {
        _unused.add('planned_dose_history', null, UnusedReason.noDose,
            count: expected.length - pairs.length);
      }
    }
    return read +
        planned
            .where((it) =>
                it.state == DoseState.skipped || it.state == DoseState.missed)
            .length;
  }

  void _matchVials(List<_Dose> doses, List<_Bottle> vials) {
    final open = <String, (List<_Dose>, List<_Bottle>)>{};
    for (final dose in doses) {
      final kind = dose.entry.text('inventory_kind')?.toLowerCase();
      final label = dose.entry.text('inventory_label')?.toLowerCase();
      final details = dose.details;
      final drawn = details == null ? null : _number(details, 'draw_volume_ml');
      final secondLabel = details?.text('second_vial_label')?.toLowerCase();
      final secondDrawn = details == null
          ? null
          : _number(details, 'second_vial_draw_volume_ml');
      if (kind == null && label == null) continue;
      if (kind != null && kind != 'vial') {
        _unused.add(
            dose.entry.section, 'inventory_kind', UnusedReason.unknownShape);
        continue;
      }
      final usable = [
        for (final vial in vials)
          if (_canBeFrom(dose, vial)) vial,
      ];
      final ownDrawn = secondDrawn == null ? drawn : null;
      final candidates = [
        for (final vial in usable)
          if ((label == null || vial.label?.toLowerCase() == label) &&
              (ownDrawn == null ||
                  _fits(ownDrawn, dose.intake.takenDose, vial)))
            vial,
      ];
      final used = candidates
          .where((vial) => vial.remaining?.toRational() != vial.volume)
          .toList();
      final likely = used.isEmpty ? candidates : used;
      if (likely.length == 1) {
        dose.vial = likely.single;
      } else if (likely.isEmpty) {
        _unused.add(
            dose.entry.section, 'inventory_label', UnusedReason.unclear);
      } else {
        final id = [
          'vial',
          ...[for (final vial in likely) _markOf(vial, vials)].sorted(),
        ].join('/');
        open.putIfAbsent(id, () => ([], likely)).$1.add(dose);
      }
      if (secondDrawn != null && secondDrawn > Decimal.zero) {
        _seconds.add((dose, secondLabel, secondDrawn, usable));
      }
    }
    var asked = 0;
    for (final MapEntry(key: id, value: (waiting, candidates))
        in open.entries.sortedBy<num>((it) => -it.value.$1.length)) {
      if (!_answers.containsKey(id) && ++asked > 5) {
        _unused.add('dose_history', 'inventory_label', UnusedReason.unclear,
            count: waiting.length);
        continue;
      }
      final chosen = candidates
          .firstWhereOrNull((it) => _markOf(it, vials) == _answers[id]);
      for (final dose in waiting) {
        dose.vial = chosen;
      }
      if (chosen == null) {
        _unused.add('dose_history', 'inventory_label', UnusedReason.unclear,
            count: waiting.length);
      }
      _askForVial(id, waiting, vials, candidates, chosen);
    }
    for (final (dose, label, drawn, usable) in _seconds) {
      final others = [
        for (final vial in usable)
          if (!identical(vial, dose.vial) &&
              (label == null || vial.label?.toLowerCase() == label))
            vial,
      ];
      final amount = others.length == 1
          ? (drawn.toRational() * others.single.strength).stored
          : null;
      if (dose.vial == null ||
          amount == null ||
          amount >= dose.intake.takenDose) {
        _unused.add(
            dose.entry.section, 'second_vial_label', UnusedReason.unclear);
        continue;
      }
      dose.second = (vial: others.single, amount: amount);
    }
  }

  final List<(_Dose, String?, Decimal, List<_Bottle>)> _seconds = [];

  bool _canBeFrom(_Dose dose, _Bottle vial) =>
      vial.compound.toLowerCase() == dose.compound.toLowerCase() &&
      vial.molecule.massUnit == dose.intake.molecule.massUnit &&
      (vial.person == null || vial.person == dose.person) &&
      !(vial.from?.isAfter(_times.calendarDayOf(dose.moment)) ?? false);

  bool _fits(Decimal drawn, Decimal amount, _Bottle vial) {
    if (drawn <= Decimal.zero) return true;
    final strength = vial.strength.toDouble();
    final apart = (drawn.toDouble() * strength - amount.toDouble()).abs();
    final rounding = drawn.scale > 2 ? 0 : 0.005 * strength;
    return apart <= max(amount.toDouble() * 0.06, rounding) + 1e-9;
  }

  String _markOf(_Bottle vial, List<_Bottle> vials) {
    final alike = vials.where((it) => it.mark == vial.mark).toList();
    return alike.length == 1
        ? vial.mark
        : '${vial.mark}#${alike.indexOf(vial) + 1}';
  }

  void _askForVial(
    String id,
    List<_Dose> doses,
    List<_Bottle> vials,
    List<_Bottle> candidates,
    _Bottle? chosen,
  ) {
    final format = DateFormat.yMMMd(LocaleSettings.currentLocale.languageTag);
    final days = doses.map((it) => it.moment.day).sortedBy((it) => it.value);
    _questions.add(SourceQuestion(
      id: id,
      title: t.importWhichVial(compound: candidates.first.compound),
      hint: t.importWhichVialHint(
        count: doses.length,
        days: {days.first.format(format), days.last.format(format)}.join(' – '),
      ),
      options: [
        for (final vial in candidates)
          (
            value: _markOf(vial, vials),
            label: [
              vial.from == null
                  ? vial.name
                  : t.importVialMixedOn(
                      name: vial.name, date: vial.from!.format(format)),
              if (vial.remaining case final left?)
                t.importVialLeft(amount: left.toRational().localizedVolume),
            ].join(', '),
          ),
        (value: _noVial, label: t.importVialUnknown),
      ],
      answer: chosen == null ? _noVial : _markOf(chosen, vials),
    ));
  }

  void _addDose(_Dose dose, {required bool hasPlannedHistory}) {
    final link =
        RowLink('medication_intakes', '${dose.key.key}#${dose.key.twin}');
    final planned = dose.planned;
    _add(
      'medication_intakes',
      dose.key,
      {
        ...dose.intake
            .copyWith(
              scheduledDate: planned?.moment.day,
              scheduledTime: planned?.moment.time,
            )
            .toMap()
          ..remove('id'),
        'scheduleId': dose.plan?.link,
        'medicationSupplyItemId': dose.vial?.link,
      },
      person: dose.person,
    );
    final syringe = switch (dose.details) {
      final details? => _parsed(
          details,
          'syringe_size_ml',
          (raw) => switch (decimalFrom(raw)) {
                final volume? => syringeFrom(volume),
                null => null,
              }),
      null => null,
    };
    final isExtra = hasPlannedHistory && planned == null;
    if (syringe != null || isExtra) {
      _add(
        'nikki_intake_details',
        dose.key,
        {
          'extraDoseCounts': isExtra ? 0 : null,
          'syringe': syringe?.name,
        },
        describes: link,
      );
    }
    if (dose.second case (:final vial, :final amount)?) {
      _add(
        'nikki_intake_supplies',
        dose.key,
        {
          'intakeId': link,
          'supplyItemId': vial.link,
          'amount': '$amount',
        },
        part: 'second',
      );
    }
  }

  int _readSites(List<ExportEntry> entries) {
    var read = 0;
    final sites = <String, Set<Placement>>{};
    final shared = <String, String>{};
    final named = <String>{};
    for (final entry
        in entries.sortedBy((it) => '${it.text('name')}'.toLowerCase())) {
      if (_isLeftOut(entry)) continue;
      final name = entry.text('name');
      entry.markRead(['last_used']);
      if (name == null) {
        _unused.add(entry.section, 'name', UnusedReason.unreadable);
        continue;
      }
      read++;
      (sites[_personIn(entry)] ??= {}).add(placementFrom(name));
      final person = entry.text('for');
      if (!named.add('${person?.toLowerCase()}/${name.toLowerCase()}') &&
          person != null) {
        shared.putIfAbsent(person.toLowerCase(), () => person);
      }
    }
    for (final name in shared.values) {
      _notices.add(t.importTwoPeople(name: name));
    }
    for (final MapEntry(key: person, value: places) in sites.entries) {
      _setting(PreferencesService.placementsListKey, placementsToJson(places),
          person: person);
    }
    return read;
  }

  int _readLimits(List<ExportEntry> entries) {
    var read = 0;
    final limits = <String, int>{};
    for (final entry in entries.sortedByCompare(
      (entry) => (
        entry.has('customized') ? 0 : 1,
        '${entry.text('container')}/${entry.text('unit')}',
      ),
      (a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2),
    )) {
      entry.markRead(['customized']);
      final container = entry.text('container')?.toLowerCase() ?? '';
      final unit = entry.text('unit')?.toLowerCase() ?? '';
      final key = switch (unit) {
        '%' => container.contains('liquid') || container.contains('water')
            ? null
            : 'vialPercent',
        'ml' => 'bottleMilliliters',
        _ when isPieces(unit) => 'pieces',
        _ => null,
      };
      final amount = _parsed(
        entry,
        'amount',
        (raw) => switch (decimalFrom(raw)) {
          final it? when it.isInteger && it >= Decimal.zero =>
            it.toBigInt().toInt(),
          _ => null,
        },
      );
      if (amount == null) continue;
      if (key == null || limits.containsKey(key) && limits[key] != amount) {
        _unused.add(entry.section, 'container', UnusedReason.noPlace);
        continue;
      }
      read++;
      limits[key] = amount;
    }
    if (limits.isNotEmpty) {
      for (final MapEntry(:key, :value)
          in PreferencesService.settingsToImport(stockLimits: limits).entries) {
        _setting(key, value);
      }
    }
    return read;
  }

  int _readChecks(List<ExportEntry> entries) {
    var read = 0;
    final days = <Date>{};
    for (final entry in entries
        .sortedBy((entry) => '${entry.text('answered')}${entry.content}')) {
      if (!entry.has('answered') && !entry.has('answer')) {
        _unused.add(entry.section, null, UnusedReason.unanswered);
        entry.markAllRead();
        continue;
      }
      final answered = _moment(entry, 'answered');
      final from = _date(entry, 'week_from');
      final to = _date(entry, 'week_to');
      if (answered == null || from == null || to == null || !days.add(to)) {
        _unused.add(entry.section, null, UnusedReason.unclear);
        entry.markAllRead();
        continue;
      }
      if (entry.text('answer')?.toLowerCase() != 'felt fine') {
        _unused.add(entry.section, 'answer', UnusedReason.unknownWord);
        entry.markAllRead();
        continue;
      }
      read++;
      entry
        ..markRead(['options_offered', 'asked'])
        ..text('kind');
      _rows.add(IncomingRow(
        table: 'nikki_symptom_checks',
        key: 'check/$from/$to',
        values: SymptomCheck(
          id: 0,
          firstDay: from,
          lastDay: to,
          feltFine: true,
          answeredAt: answered.utc,
          person: yourself,
        ).toMap()
          ..remove('id'),
      ));
    }
    return read;
  }

  void _listUnused(List<ExportEntry> entries) {
    for (final entry in entries) {
      entry.markRead(_entryTimes);
      for (final field in entry.unreadFields) {
        _unused.add(
          entry.section,
          field,
          isKnownField(field)
              ? UnusedReason.noPlace
              : UnusedReason.unknownShape,
        );
      }
    }
    for (final MapEntry(key: section, :value) in _file.entries) {
      if (_readSections.contains(section) || !isFilled(value)) continue;
      switch (value) {
        case final Map<String, Object?> values:
          final entry = ExportEntry(section, values)..markRead(_entryTimes);
          final responses = entry.entry('responses');
          final fields = [...entry.unreadFields, ...?responses?.unreadFields];
          for (final field in fields.toSet()) {
            _unused.add(section, field, UnusedReason.noPlace);
          }
        case final List<Object?> list:
          _unused.add(
            section,
            null,
            section == 'reminders'
                ? UnusedReason.noPlace
                : UnusedReason.unknownShape,
            count: list.length,
          );
        default:
          _unused.add(section, null, UnusedReason.unknownShape);
      }
    }
  }
}

/// @agent claude-opus-5-6
class _Draft {
  final ExportEntry entry;
  final _Key key;
  final String name;
  final String compound;
  final String person;
  final Molecule molecule;
  final Ester? ester;
  final AdministrationRoute route;
  final InjectionType? injectionType;
  final Date from;
  final Date? until;
  final RegimenStatus status;
  final ExportMoment stoppedAt;
  final List<RuleFrom> rules;
  final changes = <({
    ExportMoment moment,
    RegimenStatus status,
    String? reason,
    String? symptoms,
  })>[];

  _Draft({
    required this.entry,
    required this.key,
    required this.name,
    required this.compound,
    required this.person,
    required this.molecule,
    required this.ester,
    required this.route,
    required this.injectionType,
    required this.from,
    required this.until,
    required this.status,
    required this.stoppedAt,
    required this.rules,
  });
}
