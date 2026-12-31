import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/number_input_dialog.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/util/validators.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
class CountEntryTile extends StatelessWidget {
  final VialContents contents;
  final ValueChanged<Decimal> onEntered;

  const CountEntryTile({
    super.key,
    required this.contents,
    required this.onEntered,
  });

  bool get _isInMilliliters => contents.measure == Measure.milliliters;

  String get _unit => _isInMilliliters
      ? t.enterInsteadUnits
      : contents.measure.localizedUnit(2);

  Future<void> _openDialog(BuildContext context) async {
    final entered = await showDialog<Decimal>(
      context: context,
      builder: (_) => NumberInputDialog(
        title: t.enterInstead(unit: _unit),
        suffix: _unit,
        initialValue: null,
        validator: requiredStrictlyPositiveDecimal,
      ),
    );
    if (entered == null) return;
    final count = entered.toRational();
    final amount = contents.amountIn(
      _isInMilliliters ? count / unitsIn(Rational.one) : count,
    );
    if (amount != null && amount > Decimal.zero) onEntered(amount);
  }

  @override
  Widget build(BuildContext context) => TappableListTile(
        key: const ValueKey('enterCount'),
        leading: const Icon(Symbols.dialpad_rounded),
        title: t.enterInstead(unit: _unit),
        onTap: () => _openDialog(context),
      );
}
