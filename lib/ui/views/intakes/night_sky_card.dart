import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/extensions/narrow_screen.dart';
import 'package:mona/ui/views/intakes/night_sky_page.dart';
import 'package:mona/ui/views/intakes/recap_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
class NightSkyCard extends StatelessWidget {
  const NightSkyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final trailing =
        context.isNarrow ? null : const Icon(Symbols.chevron_right_rounded);
    return M3ESegmentedColumn(
      color: Theme.of(context).colorScheme.surface,
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      children: [
        TappableListTile(
          key: const ValueKey('openNightSky'),
          leading: const Icon(Symbols.nights_stay_rounded),
          title: t.nightSky,
          subtitle: t.nightSkyHint,
          trailing: trailing,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const NightSkyPage()),
          ),
        ),
        TappableListTile(
          key: const ValueKey('openRecap'),
          leading: const Icon(Symbols.menu_book_rounded),
          title: t.recap,
          subtitle: t.recapHint,
          trailing: trailing,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const RecapPage()),
          ),
        ),
      ],
    );
  }
}
