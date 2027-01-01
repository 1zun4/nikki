import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/levels/compound_curve_page/diary_curves.dart';
import 'package:mona/ui/views/levels/half_life_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';

/// @agent claude-opus-5-6
class MissingHalfLivesPage extends StatefulWidget {
  const MissingHalfLivesPage({super.key});

  @override
  State<MissingHalfLivesPage> createState() => _MissingHalfLivesPageState();
}

/// @agent claude-opus-5-6
class _MissingHalfLivesPageState extends State<MissingHalfLivesPage>
    with DiaryCurves {
  @override
  Widget build(BuildContext context) {
    final known = {
      for (final curve in curves)
        if (curve.halfLife != null) curve.key.compound,
    };
    final missing = {
      for (final curve in curves)
        if (curve.halfLife == null)
          (curve.key.compound, curve.ester): (
            curve: curve,
            title: known.contains(curve.key.compound)
                ? titleOf(curve)
                : curve.molecule.localizedNameWithEster(curve.ester),
          ),
    }.values.sortedBy((it) => it.title.toLowerCase());
    return Scaffold(
      appBar: AppBar(title: FittedTitle(t.halfLifeMissingTitle)),
      body: ListView(
        padding: pagePadding.copyWith(
          bottom: 24 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(contentInset),
            child: Text(
                missing.isEmpty ? t.halfLifeNoneMissing : t.halfLifeMissingHow),
          ),
          if (missing.isNotEmpty)
            M3ESegmentedColumn(
              padding: EdgeInsets.zero,
              children: [
                for (final (:curve, :title) in missing)
                  TappableListTile(
                    key: ValueKey([
                      'missing',
                      curve.key.compound,
                      if (curve.ester case final ester?) ester.name,
                    ].join('_')),
                    title: title,
                    subtitle:
                        curve.lacksInjectionType ? t.halfLifeLacksType : null,
                    trailing: const Icon(Symbols.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => HalfLifePage(
                          molecule: curve.molecule,
                          ester: curve.ester,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
