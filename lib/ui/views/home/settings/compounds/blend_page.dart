import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/i18n/helpers/compound_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/supplies/blend_parts.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/ids.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class BlendPage extends StatefulWidget {
  final Compound? compound;
  final String? initialName;
  final List<CompoundPart> initialParts;

  const BlendPage({
    super.key,
    this.compound,
    this.initialName,
    this.initialParts = const [],
  });

  @override
  State<BlendPage> createState() => _BlendPageState();
}

/// @agent claude-opus-5-6
class _BlendPageState extends State<BlendPage> {
  late final _name = TextEditingController(
      text: widget.compound?.name ?? widget.initialName ?? '');
  late final _notes = TextEditingController(text: widget.compound?.notes ?? '');
  late List<CompoundPart> _parts = [
    ...widget.compound?.parts ?? widget.initialParts,
  ];
  late bool _isInUse = widget.compound != null;

  bool get _isOwn => widget.compound?.isCustom ?? true;

  @override
  void initState() {
    super.initState();
    if (widget.compound case final compound?) _readUse(compound.key);
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _readUse(String key) async {
    final isInUse =
        await context.read<PreferencesService>().isCompoundInUse(key);
    if (mounted) setState(() => _isInUse = isInUse);
  }

  String? _nameError(PreferencesService preferences) {
    final name = _name.text.trim();
    if (name.isEmpty) return t.requiredField;
    final existing = preferences.compoundByName(name);
    return existing != null && existing.key != widget.compound?.key
        ? t.compoundDuplicate
        : null;
  }

  VialProblem? get _problem =>
      blendTotal(_parts).problem ??
      (_isInUse && _parts.first.rawUnit != widget.compound?.rawUnit
          ? VialProblem.differentUnits
          : null);

  Future<void> _save(PreferencesService preferences) async {
    final existing = widget.compound;
    final name = _name.text.trim();
    final notes = _notes.text.trim();
    final unit = _parts.first.rawUnit;
    final displayUnits = {for (final part in _parts) part.displayUnit};
    final blend = Compound(
      id: existing?.id ?? randomId(),
      name: name,
      key: existing?.key,
      moleculeName: existing?.moleculeName,
      synonyms: existing?.synonyms ?? const [],
      rawUnit: unit,
      displayUnit: existing?.displayUnit ??
          (displayUnits.length == 1 ? displayUnits.single : null),
      parts: List.unmodifiable(_parts),
      halfLifeHours: existing?.halfLifeHours,
      notes: notes.isEmpty ? null : notes,
      rateUnit: existing?.rateUnit,
      category: existing?.category ?? CompoundCategory.custom,
    );
    await preferences.saveCompound(blend);
    if (mounted) Navigator.of(context).pop(blend);
  }

  Future<void> _delete(PreferencesService preferences) async {
    final compound = widget.compound!;
    final isConfirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deleteCompound(name: compound.name),
    );
    if (isConfirmed != true || !mounted) return;
    await preferences.removeCustomMolecule(compound.key);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    final theme = Theme.of(context);
    final problem = _problem;
    return ModelForm(
      title: widget.compound == null
          ? t.newBlend
          : _isOwn
              ? t.editBlend
              : widget.compound!.localizedName,
      avatar: Symbols.group_work_rounded,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('blendSave'),
      deleteButtonKey: const ValueKey('blendDelete'),
      isFormValid: (!_isOwn || _nameError(preferences) == null) &&
          _parts.length >= 2 &&
          problem == null,
      saveChanges: () => _save(preferences),
      onDelete: widget.compound != null && _isOwn && !_isInUse
          ? () => _delete(preferences)
          : null,
      fields: [
        if (_isOwn)
          FormTextField(
            controller: _name,
            label: t.name,
            fieldKey: const ValueKey('blendName'),
            inputType: TextInputType.text,
            errorText: _name.text.isEmpty ? null : _nameError(preferences),
            onChanged: () => setState(() {}),
          ),
        BlendParts(
          parts: _parts,
          isFixed: !_isOwn,
          excludes: {
            if (widget.compound case final compound?) compound.key,
          },
          onChanged: (parts) => setState(() => _parts = parts),
          problem: _parts.isEmpty ? null : problem,
        ),
        for (final hint in [
          if (_parts.length < 2) t.blendNeedsTwo,
          if (widget.compound != null) t.blendKeepsVials,
          if (_isInUse && _isOwn) t.compoundInUse,
        ])
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: contentInset,
              vertical: 8,
            ),
            child: Text(
              hint,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        if (_isOwn)
          FormTextField(
            controller: _notes,
            label: t.notes,
            fieldKey: const ValueKey('blendNotes'),
            inputType: TextInputType.multiline,
            multiline: true,
            onChanged: () => setState(() {}),
          ),
      ],
    );
  }
}
