import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/settings/compounds/blend_page.dart';
import 'package:mona/ui/views/home/settings/compounds/compound_form_page.dart';
import 'package:mona/ui/views/home/settings/compounds/multi_nutrient_tablet_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class CompoundsPage extends StatelessWidget {
  const CompoundsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    final own = preferences.ownCompounds
      ..sort((a, b) => a.normalizedName.compareTo(b.normalizedName));

    return Scaffold(
      appBar: AppBar(title: Text(t.compounds)),
      body: ListView(
        padding: EdgeInsets.only(
          left: borderPadding,
          right: borderPadding,
          top: borderPadding,
          bottom: 88 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            children: [
              TappableListTile(
                key: const ValueKey('addMultiNutrientTablet'),
                leading: const Icon(Symbols.medication_rounded),
                title: t.newMultiNutrientTablet,
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      fullscreenDialog: true,
                      builder: (_) => const MultiNutrientTabletPage(),
                    ),
                  );
                },
              ),
              TappableListTile(
                key: const ValueKey('addBlend'),
                leading: const Icon(Symbols.group_work_rounded),
                title: t.newBlend,
                subtitle: t.blendHint,
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      fullscreenDialog: true,
                      builder: (_) => const BlendPage(),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: borderPadding),
          if (own.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text(t.noOwnCompounds)),
            )
          else
            M3ESegmentedColumn(
              padding: EdgeInsets.zero,
              children: [
                for (final compound in own)
                  TappableListTile(
                    title: compound.localizedName,
                    subtitle: _subtitle(compound),
                    trailing: const Icon(Symbols.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => compound.isBlend
                              ? BlendPage(compound: compound)
                              : compound.isTablet
                                  ? MultiNutrientTabletPage(compound: compound)
                                  : CompoundFormPage(compound: compound),
                        ),
                      );
                    },
                  ),
              ],
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const ValueKey('addCompoundFab'),
        tooltip: t.addCompound,
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => const CompoundFormPage(),
            ),
          );
        },
        child: const Icon(Symbols.add_rounded),
      ),
    );
  }

  String _subtitle(Compound compound) {
    final unit = localizedUnitString(compound.displayUnitSymbol);
    if (compound.parts.isEmpty) return unit;
    return '$unit • ${compound.partsSummary}';
  }
}
