import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/placement_manager.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/medication_intake_l10n.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class ApplicationSitePage extends StatefulWidget {
  final Placement placement;

  const ApplicationSitePage({super.key, required this.placement});

  @override
  State<ApplicationSitePage> createState() => _ApplicationSitePageState();
}

/// @agent claude-opus-5-6
class _ApplicationSitePageState extends State<ApplicationSitePage> {
  late Placement _placement = widget.placement;

  PlacementManager get _manager =>
      PlacementManager(context.read(), context.read(), context.read());

  Future<void> _rename() async {
    final manager = _manager;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(
        name: _placement.localizedName,
        others: manager.allPlacements.difference({_placement}),
      ),
    );
    if (name == null || name == _placement.localizedName) return;
    final renamed = placementNamed(name);
    await manager.rename(_placement, renamed);
    if (mounted) setState(() => _placement = renamed);
  }

  Future<void> _delete(bool isUsed) async {
    final manager = _manager;
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.siteDelete,
      content: t.siteDeleteHint,
    );
    if (confirmed != true) return;
    await manager.remove(_placement);
    if (mounted && !isUsed) Navigator.of(context).pop();
  }

  Widget _intakeTile(MedicationIntake intake) {
    final schedule = switch (intake.scheduleId) {
      final id? =>
        context.read<MedicationScheduleProvider>().getScheduleById(id)?.name,
      null => null,
    };
    return TappableListTile(
      leading: Icon(intake.administrationRoute.icon),
      title: DateFormat.yMMMd(context.intlLanguageTag)
          .format(intake.takenLocalDateTime!),
      subtitle: [
        if (schedule != null) schedule,
        intake.localizedSummary,
      ].join('\n'),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => EditIntakePage(intake),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final intakes = context
        .watch<MedicationIntakeProvider>()
        .takenIntakesSortedDesc
        .where((it) => it.placements.contains(_placement))
        .toList();
    final isListed =
        context.watch<PreferencesService>().placementsList.contains(_placement);
    final groups = [
      for (final group in context.watch<ScheduleStateProvider>().siteGroups)
        if (group.sites.contains(_placement)) group.name,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_placement.localizedName),
        actions: [
          IconButton(
            key: const ValueKey('renameSite'),
            tooltip: t.siteRename,
            icon: const Icon(Symbols.edit_rounded),
            onPressed: _rename,
          ),
          if (isListed)
            IconButton(
              key: const ValueKey('deleteSite'),
              tooltip: t.siteDelete,
              icon: const Icon(Symbols.delete_outline_rounded),
              onPressed: () => _delete(intakes.isNotEmpty),
            ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: M3ESegmentedColumn(
                padding: EdgeInsets.zero,
                margin: pagePadding.copyWith(top: 8, bottom: borderPadding),
                children: [
                  TappableListTile(
                    title: _placement.localizedName,
                    subtitle: [
                      intakes.firstOrNull.localizedLastUseLabel,
                      if (intakes.isNotEmpty) t.siteUses(count: intakes.length),
                    ].join(' • '),
                  ),
                  if (isListed && groups.isNotEmpty)
                    TappableListTile(
                      leading: const Icon(Symbols.workspaces_rounded),
                      title: t.siteGroups,
                      subtitle: groups.join(', '),
                    ),
                  if (!isListed)
                    TappableListTile(
                      key: const ValueKey('bringBackSite'),
                      leading: const Icon(Symbols.undo_rounded),
                      title: t.siteBringBack,
                      onTap: () => _manager.add(_placement),
                    ),
                ],
              ),
            ),
            SliverM3ESegmentedList(
              margin: pagePadding,
              padding: EdgeInsets.zero,
              itemCount: intakes.length,
              itemBuilder: (_, index) => _intakeTile(intakes[index]),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: borderPadding)),
          ],
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _RenameDialog extends StatefulWidget {
  final String name;
  final Set<Placement> others;

  const _RenameDialog({required this.name, required this.others});

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

/// @agent claude-opus-5-6
class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.name);

  String get _name => _controller.text.trim();

  bool get _isTaken => widget.others.called(_name) != null;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(t.siteRename),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FormTextField(
            controller: _controller,
            label: t.name,
            fieldKey: const ValueKey('siteName'),
            onChanged: () => setState(() {}),
            inputType: TextInputType.text,
          ),
          Text(
            _isTaken ? t.siteTaken : t.siteRenameHint,
            style: _isTaken
                ? TextStyle(color: Theme.of(context).colorScheme.error)
                : null,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        TextButton(
          key: const ValueKey('confirmRenameSite'),
          onPressed: _name.isEmpty || _isTaken
              ? null
              : () => Navigator.of(context).pop(_name),
          child: Text(t.save),
        ),
      ],
    );
  }
}
