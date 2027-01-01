import 'package:intl/intl.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension StockedL10n on Stocked {
  String get localizedName => switch (this) {
        StockedBottle(:final name) => name ?? t.mixingLiquid,
        _ => name ?? t.vial,
      };

  String localizedLeft(SupplyItemProvider supplies) => switch (this) {
        StockedItem(:final item) => supplies.localizedSummaryOf(item),
        StockedPowder(:final vial) => vial.localizedPowder,
        StockedBottle(:final left) => t.leftOf(left: left.localizedVolume),
      };

  String? localizedDue(String locale) => switch (dueOn) {
        final date? =>
          '${isToDiscard ? t.discardOn : date.isBeforeToday ? t.expiredOn : t.expiresOn} '
              '${date.format(DateFormat.yMMMd(locale))}',
        null => null,
      };
}

/// @agent claude-opus-5-6
extension StockNoticeL10n on StockNotice {
  String? localizedRunOut(String locale) => switch (runsOutOn) {
        final date? => t.runsOutOn(date: date.format(DateFormat.yMMMd(locale))),
        null => null,
      };

  String? get localizedDosesLeft => switch (dosesLeft) {
        0 => t.lessThanOneDoseLeft,
        final count? => t.dosesLeft(count: count),
        null => null,
      };

  List<String> localizedReasons(StockLimits limits, String locale) => [
        if (isLow) t.lowStock,
        if (isSoon(runsOutOn, limits)) localizedRunOut(locale)!,
        if (isSoon(dueOn, limits)) part.localizedDue(locale)!,
      ];
}
