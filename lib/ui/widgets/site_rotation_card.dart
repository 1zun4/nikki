import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/site_group.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/settings/site_group_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/twelve_sites_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class SiteRotationCard extends StatelessWidget {
  final AdministrationRoute route;
  final int? siteGroup;
  final ValueChanged<int?> onChanged;

  const SiteRotationCard({
    super.key,
    required this.route,
    required this.siteGroup,
    required this.onChanged,
  });

  Future<void> _choose(BuildContext context) async {
    final navigator = Navigator.of(context);
    final choice = await showDialog<_Choice>(
      context: context,
      builder: (_) => _SiteGroupDialog(selected: siteGroup),
    );
    switch (choice) {
      case _ChosenGroup(:final id):
        onChanged(id);
      case _NewGroup():
        final group = await navigator.push(
          MaterialPageRoute<SiteGroup>(builder: (_) => const SiteGroupPage()),
        );
        if (group != null && context.mounted) onChanged(group.id);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final group =
        context.watch<ScheduleStateProvider>().siteGroupById(siteGroup);
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      children: [
        TappableListTile(
          key: const ValueKey('siteRotationTile'),
          leading: const Icon(Symbols.workspaces_rounded),
          title: t.siteRotation,
          subtitle: group?.name ?? t.siteRotationAll,
          trailing: const Icon(Symbols.chevron_right_rounded),
          onTap: () => _choose(context),
        ),
        if (route == AdministrationRoute.injection &&
            !context.watch<PreferencesService>().hasOwnPlacements)
          const TwelveSitesTile(),
      ],
    );
  }
}

/// @agent claude-opus-5-6
sealed class _Choice {
  const _Choice();
}

/// @agent claude-opus-5-6
class _ChosenGroup extends _Choice {
  final int? id;

  const _ChosenGroup(this.id);
}

/// @agent claude-opus-5-6
class _NewGroup extends _Choice {
  const _NewGroup();
}

/// @agent claude-opus-5-6
class _SiteGroupDialog extends StatelessWidget {
  final int? selected;

  const _SiteGroupDialog({required this.selected});

  @override
  Widget build(BuildContext context) {
    final placements = context.read<PreferencesService>().placementsList;
    return AlertDialog(
      scrollable: true,
      title: Text(t.siteRotation),
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      content: RadioGroup<int?>(
        groupValue: selected,
        onChanged: (id) => Navigator.of(context).pop(_ChosenGroup(id)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<int?>(
              key: const ValueKey('allSites'),
              value: null,
              title: Text(t.siteRotationAll),
            ),
            for (final group
                in context.read<ScheduleStateProvider>().siteGroups)
              RadioListTile<int?>(
                value: group.id,
                title: Text(group.name),
                subtitle: Text(group.sitesIn(placements).localizedNames),
              ),
            ListTile(
              key: const ValueKey('newSiteGroup'),
              leading: const Icon(Symbols.add_rounded),
              title: Text(t.newSiteGroup),
              onTap: () => Navigator.of(context).pop(const _NewGroup()),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
      ],
    );
  }
}
