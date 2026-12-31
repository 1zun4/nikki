// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/placement_manager.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/settings/application_site_page.dart';
import 'package:mona/ui/views/home/settings/site_group_page.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/twelve_sites_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
extension AddApplicationSite on BuildContext {
  Future<Placement?> addApplicationSite() async {
    final placements = PlacementManager(read(), read(), read());
    final placement = await showDialog<Placement>(
      context: this,
      builder: (context) => const _AddSiteDialog(),
    );
    if (placement != null) await placements.add(placement);
    return placement;
  }
}

/// @agent claude-opus-5-6
class ApplicationSitesPage extends StatelessWidget {
  const ApplicationSitesPage({super.key});

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  void _openSite(BuildContext context, Placement site) =>
      _open(context, ApplicationSitePage(placement: site));

  Widget _siteTile(Placement site, MedicationIntake? last,
          {VoidCallback? onTap}) =>
      TappableListTile(
        title: site.localizedName,
        subtitle: last.localizedLastUseLabel,
        trailing: const Icon(Symbols.chevron_right_rounded),
        onTap: onTap,
      );

  Widget _title(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(
            contentInset, borderPadding, contentInset, 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(text, style: Theme.of(context).textTheme.titleSmall),
        ),
      );

  List<Widget> _groups(BuildContext context, List<Placement> sites) {
    final groups = context.watch<ScheduleStateProvider>().siteGroups;
    return [
      _title(context, t.siteGroups),
      M3ESegmentedColumn(
        padding: EdgeInsets.zero,
        children: [
          ListTile(subtitle: Text(t.siteGroupsHint)),
          for (final group in groups)
            TappableListTile(
              title: group.name,
              subtitle: switch (group.sitesIn(sites)) {
                [] => t.siteRotationAll,
                final own => own.localizedNames,
              },
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () => _open(context, SiteGroupPage(group: group)),
            ),
        ],
      ),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          key: const ValueKey('newSiteGroup'),
          onPressed: () => _open(context, const SiteGroupPage()),
          icon: const Icon(Symbols.add_rounded),
          label: Text(t.newSiteGroup),
        ),
      ),
    ];
  }

  Future<void> _reorderSites(
      PreferencesService preferencesService, int oldIndex, int newIndex) async {
    final sites = List<Placement>.from(preferencesService.placementsList);
    if (newIndex > oldIndex) newIndex -= 1;
    final moved = sites.removeAt(oldIndex);
    sites.insert(newIndex, moved);
    await preferencesService.setPlacementsList(sites);
  }

  Widget _addSiteButton(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        key: const ValueKey('addApplicationSiteTile'),
        onPressed: context.addApplicationSite,
        icon: const Icon(Symbols.add_rounded),
        label: Text(t.addApplicationSite),
      ),
    );
  }

  Widget _scopeToggleCard(
      BuildContext context, PreferencesService preferencesService) {
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      children: [
        SwitchTile(
          key: const ValueKey('placementScopeToggle'),
          title: t.placementSuggestionPerScheduleTitle,
          subtitle: t.placementSuggestionPerScheduleDescription,
          value: preferencesService.placementSuggestionPerSchedule,
          onChanged: (value) =>
              preferencesService.setPlacementSuggestionPerSchedule(value),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final preferencesService = context.watch<PreferencesService>();
    final sites = preferencesService.placementsList;
    final lastIntakes = context
        .watch<MedicationIntakeProvider>()
        .takenIntakesSortedDesc
        .lastByPlacement;
    final earlier =
        PlacementManager(context.read(), preferencesService, context.read())
            .earlierPlacements;

    final more = Column(
      children: [
        if (earlier.isNotEmpty) ...[
          _title(context, t.sitesEarlier),
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            children: [
              for (final site in earlier)
                _siteTile(site, lastIntakes[site],
                    onTap: () => _openSite(context, site)),
            ],
          ),
        ],
        ..._groups(context, sites),
        SizedBox(height: borderPadding),
        _scopeToggleCard(context, preferencesService),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: Text(t.applicationSites)),
      body: SingleChildScrollView(
        padding: pagePadding,
        child: Column(
          children: [
            SizedBox(height: borderPadding),
            Align(
              alignment: Alignment.topLeft,
              child: Text(
                t.applicationSitesInstructions,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            SizedBox(height: borderPadding),
            if (!preferencesService.hasOwnPlacements)
              M3ESegmentedColumn(
                padding: EdgeInsets.zero,
                margin: const EdgeInsets.only(bottom: borderPadding),
                children: const [TwelveSitesTile()],
              ),
            if (sites.isEmpty) ...[
              M3ESegmentedColumn(
                padding: EdgeInsets.zero,
                children: [
                  ListTile(
                    title: Text(t.noApplicationSitesYet),
                    subtitle: Text(t.addSiteToGetStarted),
                  ),
                ],
              ),
              _addSiteButton(context),
              more,
            ] else
              Column(
                verticalDirection: VerticalDirection.up,
                children: [
                  more,
                  M3EReorderableSegmentedList(
                    margin: EdgeInsets.zero,
                    padding: EdgeInsets.zero,
                    listPadding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    keyBuilder: (index) => ValueKey(sites[index]),
                    onTap: (index) => _openSite(context, sites[index]),
                    onReorder: (oldIndex, newIndex) =>
                        _reorderSites(preferencesService, oldIndex, newIndex),
                    footer: _addSiteButton(context),
                    children: [
                      for (final site in sites)
                        _siteTile(site, lastIntakes[site]),
                    ],
                  ),
                ],
              ),
            SizedBox(height: borderPadding),
          ],
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _AddSiteDialog extends StatefulWidget {
  const _AddSiteDialog();

  @override
  State<_AddSiteDialog> createState() => _AddSiteDialogState();
}

/// @agent claude-opus-5-6
class _AddSiteDialogState extends State<_AddSiteDialog> {
  late final _placements = context.read<PreferencesService>().placementsList;
  late final _earlier =
      PlacementManager(context.read(), context.read(), context.read())
          .earlierPlacements;
  final _customController = TextEditingController();

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  bool get _isTaken => _placements.called(_customController.text) != null;

  void _submit() {
    final custom = _customController.text.trim();
    if (_isTaken) return;
    Navigator.of(context).pop(custom.isEmpty
        ? null
        : _earlier.called(custom) ?? placementNamed(custom));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(t.addApplicationSite),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final preset in PlacementPreset.values)
                    if (_placements.called(preset.localizedName) == null)
                      ListTile(
                        key: ValueKey('presetSite_${preset.name}'),
                        title: Text(preset.localizedName),
                        onTap: () =>
                            Navigator.of(context).pop(PresetPlacement(preset)),
                      ),
                ],
              ),
            ),
            const Divider(),
            TextField(
              key: const ValueKey('customSiteField'),
              controller: _customController,
              decoration: InputDecoration(
                labelText: t.name,
                errorText: _isTaken ? t.siteTaken : null,
                errorMaxLines: 4,
                suffixIcon: IconButton(
                  key: const ValueKey('confirmAddSite'),
                  tooltip: t.add,
                  icon: const Icon(Symbols.add_rounded),
                  onPressed: _isTaken ? null : _submit,
                ),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submit(),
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
