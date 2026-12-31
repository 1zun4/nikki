import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/placement_manager.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class TwelveSitesTile extends StatelessWidget {
  const TwelveSitesTile({super.key});

  Future<void> _pick(BuildContext context) async {
    final placements =
        PlacementManager(context.read(), context.read(), context.read());
    final picked = await showDialog<List<Placement>>(
      context: context,
      builder: (_) => const _TwelveSitesDialog(),
    );
    if (picked != null) await placements.addAll(picked);
  }

  @override
  Widget build(BuildContext context) {
    return TappableListTile(
      key: const ValueKey('twelveSites'),
      leading: const Icon(Symbols.library_add_rounded),
      title: t.sitesTwelve,
      subtitle: t.sitesTwelveHint,
      onTap: () => _pick(context),
    );
  }
}

/// @agent claude-opus-5-6
class _TwelveSitesDialog extends StatefulWidget {
  const _TwelveSitesDialog();

  @override
  State<_TwelveSitesDialog> createState() => _TwelveSitesDialogState();
}

/// @agent claude-opus-5-6
class _TwelveSitesDialogState extends State<_TwelveSitesDialog> {
  final _all = twelvePlacements;
  late final _picked = {..._all};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(t.sitesTwelve),
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final placement in _all)
            CheckboxListTile(
              title: Text(placement.localizedName),
              value: _picked.contains(placement),
              onChanged: (isPicked) => setState(() => isPicked!
                  ? _picked.add(placement)
                  : _picked.remove(placement)),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        TextButton(
          key: const ValueKey('addTwelveSites'),
          onPressed: _picked.isEmpty
              ? null
              : () => Navigator.of(context)
                  .pop(_all.where(_picked.contains).toList()),
          child: Text(t.add),
        ),
      ],
    );
  }
}
