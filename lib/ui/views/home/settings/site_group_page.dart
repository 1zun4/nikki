import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/site_group.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/settings/application_sites_page.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class SiteGroupPage extends StatefulWidget {
  final SiteGroup? group;

  const SiteGroupPage({super.key, this.group});

  @override
  State<SiteGroupPage> createState() => _SiteGroupPageState();
}

/// @agent claude-opus-5-6
class _SiteGroupPageState extends State<SiteGroupPage> {
  late final _nameController =
      TextEditingController(text: widget.group?.name ?? '');
  late List<Placement> _sites = widget.group?.sites ?? const [];
  bool _isSaving = false;

  String get _name => _nameController.text.trim();

  SiteGroup get _group =>
      SiteGroup(id: widget.group?.id, name: _name, sites: _sites);

  bool _isTaken(List<SiteGroup> groups) => groups.any((it) =>
      it.id != widget.group?.id &&
      it.name.toLowerCase() == _name.toLowerCase());

  void _toggle(Placement site) => setState(() => _sites = _sites.contains(site)
      ? [
          for (final it in _sites)
            if (it != site) it,
        ]
      : [..._sites, site]);

  Future<void> _addSite() async {
    final site = await context.addApplicationSite();
    if (site != null && mounted && !_sites.contains(site)) _toggle(site);
  }

  Future<void> _store(
      Future<void> Function(ScheduleStateProvider states) change,
      [SiteGroup? result]) async {
    if (_isSaving) return;
    _isSaving = true;
    try {
      await change(context.read<ScheduleStateProvider>());
    } catch (_) {
      _isSaving = false;
      rethrow;
    }
    if (mounted) Navigator.of(context).pop(result);
  }

  Future<void> _save() async {
    final group = _group;
    await _store((states) => states.saveSiteGroup(group), group);
  }

  Future<void> _delete(SiteGroup group) async {
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: group.name,
      content: t.siteGroupDeleteHint,
    );
    if (confirmed == true && mounted) {
      await _store((states) => states.deleteSiteGroup(group));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final placements = context.watch<PreferencesService>().placementsList;
    final isTaken = _isTaken(context.watch<ScheduleStateProvider>().siteGroups);
    final hasSites = _sites.any(placements.contains);

    return ModelForm(
      title: widget.group == null ? t.newSiteGroup : t.editSiteGroup,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('siteGroupSave'),
      deleteButtonKey: const ValueKey('siteGroupDelete'),
      isFormValid: _name.isNotEmpty && !isTaken && hasSites,
      saveChanges: _save,
      onDelete: switch (widget.group) {
        final group? => () => _delete(group),
        null => null,
      },
      fields: [
        FormTextField(
          controller: _nameController,
          label: t.name,
          fieldKey: const ValueKey('siteGroupName'),
          onChanged: () => setState(() {}),
          inputType: TextInputType.text,
          errorText:
              isTaken ? t.siteGroupTaken : requiredString(_nameController.text),
        ),
        FormInfoText(infoText: t.siteGroupsHint),
        if (placements.isNotEmpty)
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(vertical: 8),
            children: [
              for (final site in placements)
                Material(
                  type: MaterialType.transparency,
                  child: CheckboxListTile(
                    contentPadding: const EdgeInsets.only(left: 16, right: 4),
                    horizontalTitleGap: 4,
                    title: Text(site.localizedName),
                    value: _sites.contains(site),
                    onChanged: (_) => _toggle(site),
                  ),
                ),
            ],
          ),
        if (!hasSites) FormInfoText(infoText: t.siteGroupNoSite),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            key: const ValueKey('addSiteToGroup'),
            onPressed: _addSite,
            icon: const Icon(Symbols.add_rounded),
            label: Text(t.addApplicationSite),
          ),
        ),
      ],
    );
  }
}
