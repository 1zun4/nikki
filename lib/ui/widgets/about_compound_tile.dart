import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/extensions/narrow_screen.dart';
import 'package:mona/ui/views/library/compound_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
class AboutCompoundTile extends StatelessWidget {
  final Molecule molecule;

  const AboutCompoundTile(this.molecule, {super.key});

  @override
  Widget build(BuildContext context) => TappableListTile(
        leading: const Icon(Symbols.menu_book_rounded),
        title: t.aboutCompound(name: molecule.localizedName),
        trailing:
            context.isNarrow ? null : const Icon(Symbols.chevron_right_rounded),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CompoundPage(molecule: molecule),
          ),
        ),
      );
}
