import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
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

  const StockNotice(this.part, {this.isLow = false, this.runsOutOn});

  Date? get dueOn => part.dueOn;

  bool isSoon(Date? date, StockLimits limits) => switch (limits.daysBefore) {
        final days? when date != null =>
          !date.subtract(Duration(days: days)).isAfterToday,
        _ => false,
      };

  String get runOutKey => switch (part.medicine) {
        (final molecule, final route, final ester, final basis) =>
          'runsOut/${molecule.normalizedName}/${route.name}/'
              '${ester?.name}/${basis.name}',
        null => 'runsOut',
      };

  Map<String, Date> get reminders => {
        if (runsOutOn case final date?) runOutKey: date,
        if (dueOn case final date?)
          'due/${part.holder == FileHolder.bottle}/${part.name}/$date': date,
      };

  bool isUrgent(StockLimits limits) =>
      isLow || isSoon(runsOutOn, limits) || isSoon(dueOn, limits);
}

/// @agent claude-opus-5-6
List<StockNotice> stockNotices(
  Iterable<Stocked> stock,
  Iterable<DoseHistory> histories,
  StockLimits limits,
) {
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
  final schedules = histories.groupListsBy((it) => it._medicine);
  final runsOut = {
    for (final MapEntry(key: medicine, value: parts) in medicines.entries)
      if (_runOutDate(
        parts.fold(Decimal.zero, (sum, it) => sum + it.$2),
        schedules[medicine] ?? const [],
      )
          case final date?)
        parts.map((it) => it.$1).sortedBy((it) => _order(it.stage)).first: date,
  };
  return [
    for (final part in usable)
      if (StockNotice(
        part,
        isLow: part.stage == VialStage.inUse && _isLow(part, limits),
        runsOutOn: runsOut[part],
      )
          case final notice
          when notice.isLow || notice.runsOutOn != null || notice.dueOn != null)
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

Date? _runOutDate(Decimal left, List<DoseHistory> histories) {
  if (histories.isEmpty) return null;
  const month = Duration(days: 28);
  final today = Date.today();
  final horizon = today.add(const Duration(days: 365));
  for (var from = today; from.isBefore(horizon); from = from.add(month)) {
    final doses = [
      for (final history in histories)
        ...history
            .between(from, from.add(month - const Duration(days: 1)))
            .where((it) => it.isPlannedDose && !it.isAnswered),
    ].sortedBy((it) => it.dateTime);
    for (final dose in doses) {
      left -= dose.due.dose;
      if (left < Decimal.zero) return dose.date;
    }
  }
  return null;
}

/// @agent claude-opus-5-6
extension on DoseHistory {
  Medicine get _medicine => (
        regimen.schedule.molecule,
        regimen.schedule.administrationRoute,
        regimen.schedule.ester,
        regimen.schedule.dosingBasis,
      );
}
