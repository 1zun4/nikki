import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/ids.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';

const _compoundUnits = [
  DoseUnit.mg,
  DoseUnit.ug,
  DoseUnit.iu,
  DoseUnit.pieces,
];

/// @agent gemini-4-neon
class CompoundFormPage extends StatefulWidget {
  final Compound? compound;
  final String? initialName;

  const CompoundFormPage({super.key, this.compound, this.initialName});

  @override
  State<CompoundFormPage> createState() => _CompoundFormPageState();
}

/// @agent gemini-4-neon
class _CompoundFormPageState extends State<CompoundFormPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _synonymsController;
  late final TextEditingController _halfLifeController;
  late final TextEditingController _notesController;
  late String _rawUnit;
  late DoseUnit _selectedUnit;
  bool _inUse = true;

  bool get _isEditing => widget.compound != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.compound;
    _nameController =
        TextEditingController(text: existing?.name ?? widget.initialName ?? '');
    _synonymsController =
        TextEditingController(text: existing?.synonyms.join(', ') ?? '');
    _halfLifeController =
        TextEditingController(text: existing?.halfLifeHours?.toString() ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _rawUnit = existing?.rawUnit ?? 'mg';
    _selectedUnit = existing?.effectiveDisplayUnit ??
        DoseUnit.fromSymbol(_rawUnit) ??
        DoseUnit.mg;
    if (existing != null) {
      _loadInUse(existing.key);
    } else {
      _inUse = false;
    }
  }

  Future<void> _loadInUse(String key) async {
    final preferences = context.read<PreferencesService>();
    final used = await preferences.isCompoundInUse(key);
    if (!mounted) return;
    setState(() => _inUse = used);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _synonymsController.dispose();
    _halfLifeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _nameError(PreferencesService preferences) {
    final text = _nameController.text.trim();
    if (text.isEmpty) return t.requiredField;
    final existing = preferences.compoundByName(text);
    if (existing != null && existing.key != widget.compound?.key) {
      return t.compoundDuplicate;
    }
    return null;
  }

  String? get _halfLifeError {
    final raw = _halfLifeController.text.trim();
    if (raw.isEmpty) return null;
    return requiredStrictlyPositiveDecimal(raw);
  }

  bool _isFormValid(PreferencesService preferences) =>
      _nameError(preferences) == null && _halfLifeError == null;

  Future<void> _save(PreferencesService preferences) async {
    if (!_isFormValid(preferences)) return;
    final name = _nameController.text.trim();
    final synonyms = [
      for (final raw in _synonymsController.text.split(','))
        if (raw.trim().isNotEmpty) raw.trim(),
    ];
    final halfLifeText = _halfLifeController.text.trim();
    final halfLife = halfLifeText.isEmpty ? null : halfLifeText.toDecimalOrNull;
    final notesText = _notesController.text.trim();
    final existing = widget.compound;
    final rawUnit = _isEditing && _inUse
        ? existing!.rawUnit
        : switch (_selectedUnit) {
            DoseUnit.mg || DoseUnit.ug => 'mg',
            DoseUnit.iu => 'IU',
            DoseUnit.pieces => 'pieces',
          };
    final displayUnit = _isEditing && _inUse
        ? existing!.displayUnit
        : rawUnit == 'mg'
            ? _selectedUnit
            : null;
    final compound = Compound(
      id: existing?.id ?? randomId(),
      key: existing?.key ?? name.toLowerCase(),
      moleculeName: existing?.moleculeName ?? name,
      name: name,
      synonyms: synonyms,
      rawUnit: rawUnit,
      displayUnit: displayUnit,
      parts: existing?.parts ?? const [],
      halfLifeHours: halfLife,
      notes: notesText.isEmpty ? null : notesText,
      rateUnit: existing?.rateUnit,
      category: existing?.category ?? CompoundCategory.custom,
    );
    await preferences.saveCompound(compound);
    if (!mounted) return;
    Navigator.of(context).pop(compound);
  }

  Future<void> _confirmDelete(PreferencesService preferences) async {
    final compound = widget.compound;
    if (compound == null) return;
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deleteCompound(name: compound.name),
    );
    if (confirmed != true || !mounted) return;
    await preferences.removeCustomMolecule(compound.key);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    final isCustom = widget.compound?.isCustom ?? true;
    final canDelete = _isEditing && isCustom && !_inUse;
    final unitLocked = _isEditing && _inUse;
    final knownUnit = DoseUnit.fromSymbol(_rawUnit) != null;
    final selectedIndex = _compoundUnits.indexOf(_selectedUnit);

    return ModelForm(
      title: _isEditing ? t.editCompound : t.newCompound,
      avatar: Symbols.science_rounded,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('compoundFormSave'),
      deleteButtonKey: const ValueKey('compoundFormDelete'),
      isFormValid: _isFormValid(preferences),
      saveChanges: () => _save(preferences),
      onDelete: canDelete ? () => _confirmDelete(preferences) : null,
      fields: [
        FormTextField(
          controller: _nameController,
          label: t.name,
          fieldKey: const ValueKey('compoundName'),
          onChanged: () => setState(() {}),
          inputType: TextInputType.text,
          errorText:
              _nameController.text.isEmpty ? null : _nameError(preferences),
        ),
        FormTextField(
          controller: _synonymsController,
          label: '${t.compoundSynonyms} (${t.compoundSynonymsHint})',
          fieldKey: const ValueKey('compoundSynonyms'),
          onChanged: () => setState(() {}),
          inputType: TextInputType.text,
        ),
        FormSpacer(),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: contentInset,
            vertical: 4,
          ),
          child: Text(
            t.compoundUnit,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        if (knownUnit)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: M3EToggleButtonGroup(
              key: const ValueKey('compoundUnitPicker'),
              type: M3EButtonGroupType.connected,
              size: M3EButtonSize.md,
              selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
              onSelectedIndexChanged: unitLocked
                  ? null
                  : (index) {
                      if (index == null) return;
                      setState(() => _selectedUnit = _compoundUnits[index]);
                    },
              actions: [
                for (final unit in _compoundUnits)
                  M3EToggleButtonGroupAction(
                    label: Text(
                      unit.localizedName,
                      key: ValueKey('compoundUnit_${unit.name}'),
                    ),
                  ),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: contentInset,
              vertical: 8,
            ),
            child: Text(
              localizedUnitString(_rawUnit),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        FormSpacer(),
        FormTextField(
          controller: _halfLifeController,
          label: t.halfLife,
          fieldKey: const ValueKey('compoundHalfLife'),
          suffixText: t.unitHours,
          helperText: t.halfLifeForEverybody,
          errorText: _halfLifeError,
          onChanged: () => setState(() {}),
          inputType: const TextInputType.numberWithOptions(decimal: true),
          regexFormatter: RegexPatterns.floatNumber,
        ),
        FormTextField(
          controller: _notesController,
          label: t.notes,
          fieldKey: const ValueKey('compoundNotes'),
          onChanged: () => setState(() {}),
          inputType: TextInputType.multiline,
          multiline: true,
        ),
        if (_isEditing && _inUse && isCustom)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: contentInset,
              vertical: 8,
            ),
            child: Text(
              t.compoundInUse,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
      ],
    );
  }
}
