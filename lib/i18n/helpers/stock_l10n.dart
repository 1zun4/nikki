import 'package:intl/intl.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/i18n/helpers/supply_item_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension StockedL10n on Stocked {
  String get localizedName => switch (this) {
        StockedItem(:final item) => item.name,
        StockedPowder(:final vial) => vial.name ?? t.vial,
        StockedBottle(:final bottle) => bottle.brand ?? t.mixingLiquid,
      };

  String get localizedLeft => switch (this) {
        StockedItem(:final item) => item.localizedSummary,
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

  List<String> localizedReasons(StockLimits limits, String locale) => [
        if (isLow) t.lowStock,
        if (isSoon(runsOutOn, limits)) localizedRunOut(locale)!,
        if (isSoon(dueOn, limits)) part.localizedDue(locale)!,
      ];
}
