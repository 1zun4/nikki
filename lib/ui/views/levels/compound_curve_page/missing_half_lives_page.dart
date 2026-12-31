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
    final molecules = {
      for (final curve in curves)
        if (curve.halfLife == null) curve.key.compound: curve.molecule,
    }.values.sortedBy((it) => it.localizedName.toLowerCase());
    return Scaffold(
      appBar: AppBar(title: Text(t.halfLifeMissingTitle)),
      body: ListView(
        padding: pagePadding.copyWith(
          bottom: 24 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(contentInset),
            child: Text(molecules.isEmpty
                ? t.halfLifeNoneMissing
                : t.halfLifeMissingHow),
          ),
          if (molecules.isNotEmpty)
            M3ESegmentedColumn(
              padding: EdgeInsets.zero,
              children: [
                for (final molecule in molecules)
                  TappableListTile(
                    key: ValueKey('missing_${molecule.normalizedName}'),
                    title: molecule.localizedName,
                    trailing: const Icon(Symbols.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => HalfLifePage(molecule: molecule),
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
