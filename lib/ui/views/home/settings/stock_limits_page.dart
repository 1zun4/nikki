import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/number_input_dialog.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class StockLimitsPage extends StatelessWidget {
  const StockLimitsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    final limits = preferences.stockLimits;

    Widget tile(
      String key,
      String title,
      int? value,
      String Function(int value) describe,
      StockLimits Function(int? value) change, {
      required IconData icon,
      required String suffix,
      required int max,
    }) =>
        TappableListTile(
          key: ValueKey(key),
          leading: Icon(icon),
          title: title,
          subtitle: value == null ? t.limitOff : describe(value),
          trailing: const Icon(Symbols.edit_rounded),
          onTap: () async {
            final entered = await showDialog<Decimal>(
              context: context,
              builder: (_) => NumberInputDialog(
                title: title,
                suffix: suffix,
                initialValue: value == null ? null : Decimal.fromInt(value),
                allowEmpty: true,
                validator: (text) => text == null ||
                        text.isEmpty ||
                        (int.tryParse(text) ?? max + 1) <= max
                    ? null
                    : t.limitWhole(max: max),
              ),
            );
            if (entered == null) return;
            final limit = entered.toBigInt().toInt();
            await preferences.setStockLimits(change(limit == 0 ? null : limit));
          },
        );

    return Scaffold(
      appBar: AppBar(title: Text(t.stockLimits)),
      body: ListView(
        padding: pagePadding +
            EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: contentInset, vertical: 8),
            child: Text(t.stockLimitsHint),
          ),
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            children: [
              tile(
                'limitVials',
                t.limitVials,
                limits.vialPercent,
                (value) => t.limitVialsValue(value: value),
                (value) => limits.copyWith(vialPercent: () => value),
                icon: Symbols.vaccines_rounded,
                suffix: '%',
                max: 100,
              ),
              tile(
                'limitBottles',
                t.limitBottles,
                limits.bottleMilliliters,
                (value) => t.limitBottlesValue(value: value),
                (value) => limits.copyWith(bottleMilliliters: () => value),
                icon: Symbols.water_drop_rounded,
                suffix: t.milliliters,
                max: 1000,
              ),
              tile(
                'limitPieces',
                t.limitPieces,
                limits.pieces,
                (value) => t.limitPiecesValue(count: value),
                (value) => limits.copyWith(pieces: () => value),
                icon: Symbols.pill_rounded,
                suffix: '',
                max: 1000,
              ),
              tile(
                'limitDays',
                t.limitDays,
                limits.daysBefore,
                (value) => t.limitDaysValue(count: value),
                (value) => limits.copyWith(daysBefore: () => value),
                icon: Symbols.event_rounded,
                suffix: t.days,
                max: 90,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
