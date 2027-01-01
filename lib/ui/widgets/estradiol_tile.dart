import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/units.dart';
import 'package:mona/i18n/helpers/units_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/extensions/estradiol_unit_precision.dart';
import 'package:mona/ui/views/levels/curve_note.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class EstradiolTile extends StatelessWidget {
  final ({double low, double high}) range;

  final VoidCallback? onTap;

  const EstradiolTile(this.range, {super.key, this.onTap});

  static String textOf(({double low, double high}) range, EstradiolUnit unit) {
    final low = range.low.toStringAsFixed(unit.decimalsToDisplay);
    final high = range.high.toStringAsFixed(unit.decimalsToDisplay);
    return low == high
        ? '$low ${unit.localizedName}'
        : t.estradiolRange(low: low, high: high, unit: unit.localizedName);
  }

  @override
  Widget build(BuildContext context) => TappableListTile(
        key: const ValueKey('estradiolOfDay'),
        leading: const Icon(Symbols.labs_rounded),
        title: '${t.estradiol}: '
            '${textOf(range, context.watch<PreferencesService>().estradiolUnit)}',
        subtitle: t.curveEstimate,
        onTap: onTap ?? () => CurveNote.show(context),
      );
}
