import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/i18n/helpers/supply_item_l10n.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
typedef Medicine = (Molecule, AdministrationRoute, Ester?, DosingBasis);

/// @agent claude-opus-5-6
class StockNotice {
  final Stocked part;
  final bool isLow;
  final Date? runsOutOn;
  final int? dosesLeft;

  const StockNotice(
    this.part, {
    this.isLow = false,
    this.runsOutOn,
    this.dosesLeft,
  });

  Date? get dueOn => part.dueOn;

  bool isSoon(Date? date, StockLimits limits) => switch (limits.daysBefore) {
        final days? when date != null =>
          !date.subtract(Duration(days: days)).isAfterToday,
        _ => false,
      };

  String get runOutKey => [
        'runsOut',
        if (part.medicine
            case (
              final molecule,
              final route,
              final ester,
              final basis,
            )) ...[
          molecule.normalizedName,
          route.name,
          ester?.name,
          basis.name,
        ],
        if (part.owner case final owner?) owner,
      ].join('/');

  Map<String, Date> get reminders => {
        if (runsOutOn case final date?) runOutKey: date,
        if (dueOn case final date?)
          'due/${part.holder == FileHolder.bottle}/${part.name}/$date': date,
      };

  bool isUrgent(StockLimits limits) =>
      isLow || isSoon(runsOutOn, limits) || isSoon(dueOn, limits);
}

/// @agent claude-opus-5-6
extension StockNotices on Iterable<StockNotice> {
  StockNotice? ofItem(int id) => firstWhereOrNull(
      (it) => it.part.holder == FileHolder.supplyItem && it.part.id == id);
}

/// @agent claude-opus-5-6
List<StockNotice> stockNotices(
  Iterable<Stocked> stock,
  Iterable<DoseHistory> histories,
  StockLimits limits, {
  Map<int, Iterable<DoseHistory>> others = const {},
}) {
  final usable = [
    for (final part in stock)
      if (part.isUsable) part,
  ];
  final medicines = <Medicine, List<(Stocked, Decimal)>>{};
  for (final part in usable) {
    if ((part.medicine, part.amount) case (final medicine?, final left)
        when left > Decimal.zero) {
      medicines.putIfAbsent(medicine, () => []).add((part, left));
    }
  }
  final schedules = {
    for (final MapEntry(key: person, value: histories) in {
      yourself: histories,
      ...others,
    }.entries)
      person: histories.groupListsBy((it) => it._medicine),
  };
  final runsOut = <Stocked, Date>{};
  final dosesLeft = <Stocked, int>{};
  for (final MapEntry(key: medicine, value: parts) in medicines.entries) {
    final left = <int?, Decimal>{};
    for (final (part, amount) in parts) {
      left[part.owner] = (left[part.owner] ?? Decimal.zero) + amount;
    }
    final users = {
      for (final MapEntry(key: person, value: byMedicine) in schedules.entries)
        if (byMedicine[medicine] case final histories?
            when left.containsKey(null) || left.containsKey(person))
          person: histories,
    };
    final inOrder = parts.sortedBy((it) => _order(it.$1.stage));
    final (:dates, :doses) = _plannedUse(left, inOrder, users);
    dosesLeft.addAll(doses);
    for (final MapEntry(key: person, value: date) in dates.entries) {
      final first =
          inOrder.map((it) => it.$1).firstWhere((it) => it.isFor(person));
      if (!(runsOut[first]?.isBefore(date) ?? false)) runsOut[first] = date;
    }
  }
  return [
    for (final part in usable)
      if (StockNotice(
        part,
        isLow: part.stage == VialStage.inUse && _isLow(part, limits),
        runsOutOn: runsOut[part],
        dosesLeft: dosesLeft[part],
      )
          case final notice
          when notice.isLow ||
              notice.runsOutOn != null ||
              notice.dosesLeft != null ||
              notice.dueOn != null)
        notice,
  ];
}

num _order(VialStage stage) => switch (stage) {
      VialStage.inUse => 0,
      VialStage.reserve => 1,
      _ => 2,
    };

/// @agent claude-opus-5-6
extension Contained on Stocked {
  Medicine? get medicine => switch (this) {
        StockedItem(item: final MedicationSupplyItem item) => (
            item.molecule,
            item.administrationRoute,
            item.ester,
            item.dosingBasis,
          ),
        StockedPowder(
          vial: Vial(
            :final molecule?,
            :final administrationRoute?,
            :final ester
          )
        ) =>
          (molecule, administrationRoute, ester, DosingBasis.mass),
        _ => null,
      };

  Decimal get amount => switch (this) {
        StockedItem(item: final MedicationSupplyItem item) =>
          item.remainingDose,
        StockedPowder(vial: Vial(:final amount?)) => amount,
        _ => Decimal.zero,
      };
}

/// @agent claude-opus-5-6
extension ScheduledMedicine on MedicationSchedule {
  Medicine get medicine => (molecule, administrationRoute, ester, dosingBasis);
}

/// @agent claude-opus-5-6
extension SupplyUse on Regimen {
  bool uses(Stocked part) =>
      !isOver &&
      status != RegimenStatus.ended &&
      !state.reminderOnly &&
      part.medicine == schedule.medicine;
}

bool _isLow(Stocked part, StockLimits limits) => switch (part) {
      StockedItem(item: final ConsumableSupplyItem item) =>
        limits.pieces != null && item.amount <= limits.pieces!,
      StockedItem(item: final MedicationSupplyItem item)
          when item.remainingDose <= Decimal.zero =>
        false,
      StockedItem(item: final MedicationSupplyItem item)
          when isQuantifiable(item.administrationRoute, item.deliveryForm) =>
        limits.pieces != null &&
            item.getAmount(item.remainingDose) <=
                Decimal.fromInt(limits.pieces!),
      StockedItem(item: final MedicationSupplyItem item) =>
        limits.vialPercent != null &&
            item.remainingDose * Decimal.fromInt(100) <=
                item.totalDose * Decimal.fromInt(limits.vialPercent!),
      StockedBottle(:final left) => limits.bottleMilliliters != null &&
          left <= Rational.fromInt(limits.bottleMilliliters!),
      _ => false,
    };

/// @agent claude-opus-5-6
({Map<int, Date> dates, Map<Stocked, int> doses}) _plannedUse(
  Map<int?, Decimal> left,
  List<(Stocked, Decimal)> parts,
  Map<int, List<DoseHistory>> histories,
) {
  const month = Duration(days: 28);
  final dates = <int, Date>{};
  final inParts = {for (final (part, amount) in parts) part: amount};
  final taken = {for (final (part, _) in parts) part: 0};
  final usedUp = <Stocked>{};
  final amounts = {
    for (final MapEntry(key: person, value: histories) in histories.entries)
      person: {
        for (final history in histories)
          if (history._amountAsNeeded case final amount?) amount,
      },
  };
  final asNeeded = {
    for (final MapEntry(key: person, :value) in amounts.entries)
      if (value.isNotEmpty) person,
  };
  final today = Date.today();
  final horizon = today.add(const Duration(days: 365));
  for (var from = today;
      from.isBefore(horizon) &&
          (dates.length < histories.length || usedUp.length < parts.length);
      from = from.add(month)) {
    final doses = [
      for (final MapEntry(key: person, value: histories) in histories.entries)
        for (final history in histories)
          for (final dose in history
              .between(from, from.add(month - const Duration(days: 1)))
              .where(
                (it) => it.isPlannedDose && !it.isAnswered,
              ))
            (person, dose),
    ].sortedBy((it) => it.$2.dateTime);
    for (final (person, dose) in doses) {
      if (dose.due.dose > Decimal.zero) {
        amounts[person]!.add(dose.due.dose);
        for (final (part, _) in parts) {
          if (usedUp.contains(part) || !part.isFor(person)) continue;
          if (inParts[part]! < dose.due.dose) {
            usedUp.add(part);
            continue;
          }
          inParts[part] = inParts[part]! - dose.due.dose;
          taken[part] = taken[part]! + 1;
          break;
        }
      }
      if (dates.containsKey(person)) continue;
      final own = left[person] ?? Decimal.zero;
      final shared = left[null] ?? Decimal.zero;
      final amount = dose.due.dose;
      if (own + shared < amount) {
        dates[person] = dose.date;
        continue;
      }
      final fromOwn = own < amount ? own : amount;
      left[person] = own - fromOwn;
      left[null] = shared - (amount - fromOwn);
    }
  }
  return (
    dates: dates,
    doses: {
      for (final (part, amount) in parts)
        if ({
          for (final MapEntry(key: person, :value) in amounts.entries)
            if (part.isFor(person)) ...value,
        }
            case final drawn when drawn.isNotEmpty)
          if (drawn.length == 1)
            part: (amount / drawn.single).floor().toInt()
          else if (usedUp.contains(part) && !asNeeded.any(part.isFor))
            part: taken[part]!,
    },
  );
}

/// @agent claude-opus-5-6
extension on DoseHistory {
  Medicine get _medicine => regimen.schedule.medicine;

  Decimal? get _amountAsNeeded => regimen.isRunning &&
          regimen.schedule.scheduling is AsNeededSchedule &&
          regimen.currentRule.dose > Decimal.zero &&
          !regimen.state.reminderOnly
      ? regimen.currentRule.dose
      : null;
}
