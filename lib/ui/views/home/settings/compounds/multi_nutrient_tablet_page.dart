import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/settings/compounds/compound_picker_page.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/dose_unit_picker.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/util/ids.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
class MultiNutrientTabletPage extends StatefulWidget {
  final Compound? compound;
  final String? initialName;

  const MultiNutrientTabletPage({
    super.key,
    this.compound,
    this.initialName,
  });

  @override
  State<MultiNutrientTabletPage> createState() =>
      _MultiNutrientTabletPageState();
}

/// @agent gemini-4-neon
class _MultiNutrientTabletPageState extends State<MultiNutrientTabletPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  late final List<TextEditingController> _euControllers;
  late final List<FocusNode> _euFocusNodes;
  final FocusNode _notesFocusNode = FocusNode();
  late final List<CompoundPart> _extraParts;
  bool _inUse = true;

  bool get _isEditing => widget.compound != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.compound;
    _nameController =
        TextEditingController(text: existing?.name ?? widget.initialName ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');

    final existingByKey = <String, CompoundPart>{
      for (final part in existing?.parts ?? const <CompoundPart>[])
        part.normalizedCompound: part,
    };
    final euKeys = <String>{
      for (final row in CompoundCatalogue.euAnnexXiiiOrder) row.compoundKey,
    };

    _euControllers = [
      for (final row in CompoundCatalogue.euAnnexXiiiOrder)
        TextEditingController(
          text: _initialEuText(row, existingByKey[row.compoundKey]),
        ),
    ];
    _euFocusNodes = [
      for (var i = 0; i < CompoundCatalogue.euAnnexXiiiOrder.length; i++)
        FocusNode(),
    ];
    _extraParts = [
      for (final part in existing?.parts ?? const <CompoundPart>[])
        if (!euKeys.contains(part.normalizedCompound)) part,
    ];

    if (existing != null) {
      _loadInUse(existing.key);
    } else {
      _inUse = false;
    }
  }

  String _initialEuText(EuLabelNutrient row, CompoundPart? existing) {
    if (existing == null) return '';
    final converted = fromStoredDose(
      existing.amount,
      storedMassUnit: existing.rawUnit,
      to: row.unit,
      compoundKey: row.compoundKey,
    );
    return '$converted';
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
    _notesController.dispose();
    for (final controller in _euControllers) {
      controller.dispose();
    }
    for (final focusNode in _euFocusNodes) {
      focusNode.dispose();
    }
    _notesFocusNode.dispose();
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

  String? _euRowError(int index) {
    final raw = _euControllers[index].text.trim();
    if (raw.isEmpty) return null;
    return requiredStrictlyPositiveDecimal(raw);
  }

  List<CompoundPart> _collectParts() {
    final parts = <CompoundPart>[];
    for (var i = 0; i < CompoundCatalogue.euAnnexXiiiOrder.length; i++) {
      final raw = _euControllers[i].text.trim();
      if (raw.isEmpty) continue;
      final entered = raw.toDecimalOrNull;
      if (entered == null || entered <= Decimal.zero) continue;
      final row = CompoundCatalogue.euAnnexXiiiOrder[i];
      final stored = toStoredDose(
        entered,
        from: row.unit,
        storedMassUnit: 'mg',
        compoundKey: row.compoundKey,
      );
      parts.add(
        CompoundPart(
          compound: row.compoundKey,
          amount: stored,
          rawUnit: 'mg',
          displayUnit: row.unit,
        ),
      );
    }
    parts.addAll(_extraParts);
    return parts;
  }

  bool _isFormValid(PreferencesService preferences) {
    if (_nameError(preferences) != null) return false;
    var hasAnyPart = _extraParts.isNotEmpty;
    for (var i = 0; i < _euControllers.length; i++) {
      final raw = _euControllers[i].text.trim();
      if (raw.isEmpty) continue;
      if (_euRowError(i) != null) return false;
      hasAnyPart = true;
    }
    return hasAnyPart;
  }

  Future<void> _save(PreferencesService preferences) async {
    if (!_isFormValid(preferences)) return;
    final name = _nameController.text.trim();
    final notesText = _notesController.text.trim();
    final existing = widget.compound;
    final compound = Compound(
      id: existing?.id ?? randomId(),
      key: existing?.key ?? name.toLowerCase(),
      moleculeName: existing?.moleculeName ?? name,
      name: name,
      synonyms: existing?.synonyms ?? const [],
      rawUnit: existing?.rawUnit ?? 'pieces',
      displayUnit: existing?.displayUnit ?? DoseUnit.pieces,
      parts: List.unmodifiable(_collectParts()),
      halfLifeHours: existing?.halfLifeHours,
      notes: notesText.isEmpty ? null : notesText,
      rateUnit: existing?.rateUnit,
      category: CompoundCategory.custom,
    );
    await preferences.saveCompound(compound);
    if (!mounted) return;
    Navigator.of(context).pop(compound);
  }

  Future<void> _confirmDelete(PreferencesService preferences) async {
    final existing = widget.compound;
    if (existing == null) return;
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deleteCompound(name: existing.name),
    );
    if (confirmed != true || !mounted) return;
    await preferences.removeCustomMolecule(existing.key);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _addExtraIngredient(PreferencesService preferences) async {
    final exclude = <String>{
      for (final row in CompoundCatalogue.euAnnexXiiiOrder) row.compoundKey,
      for (final part in _extraParts) part.normalizedCompound,
      if (widget.compound != null) widget.compound!.key,
      if (_nameController.text.trim().isNotEmpty)
        _nameController.text.trim().toLowerCase(),
    };
    final picked = await Navigator.of(context).push<Molecule>(
      MaterialPageRoute<Molecule>(
        fullscreenDialog: true,
        builder: (_) => CompoundPickerPage(
          excludeTablets: true,
          excludeKeys: exclude,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    final compound = preferences.compoundFor(picked);
    final part = await showDialog<CompoundPart>(
      context: context,
      builder: (_) => _IngredientAmountDialog(
        molecule: picked,
        initialUnit: compound?.effectiveDisplayUnit ?? DoseUnit.mg,
      ),
    );
    if (part == null || !mounted) return;
    setState(() {
      _extraParts.removeWhere(
        (existing) => existing.normalizedCompound == part.normalizedCompound,
      );
      _extraParts.add(part);
    });
  }

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    final canDelete = _isEditing && !_inUse;

    return ModelForm(
      title: _isEditing ? t.editMultiNutrientTablet : t.newMultiNutrientTablet,
      avatar: Symbols.medication_rounded,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('tabletFormSave'),
      deleteButtonKey: const ValueKey('tabletFormDelete'),
      isFormValid: _isFormValid(preferences),
      saveChanges: () => _save(preferences),
      onDelete: canDelete ? () => _confirmDelete(preferences) : null,
      fields: [
        FormTextField(
          controller: _nameController,
          label: t.name,
          fieldKey: const ValueKey('tabletName'),
          onChanged: () => setState(() {}),
          inputType: TextInputType.text,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _euFocusNodes.first.requestFocus(),
          errorText:
              _nameController.text.isEmpty ? null : _nameError(preferences),
        ),
        FormSpacer(),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            for (var i = 0; i < CompoundCatalogue.euAnnexXiiiOrder.length; i++)
              _EuNutrientFieldRow(
                nutrient: CompoundCatalogue.euAnnexXiiiOrder[i],
                controller: _euControllers[i],
                focusNode: _euFocusNodes[i],
                errorText: _euRowError(i),
                onChanged: () => setState(() {}),
                onSubmitted: () {
                  if (i + 1 < _euFocusNodes.length) {
                    _euFocusNodes[i + 1].requestFocus();
                  } else {
                    _notesFocusNode.requestFocus();
                  }
                },
              ),
          ],
        ),
        if (_extraParts.isNotEmpty) ...[
          FormSpacer(),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: contentInset,
              vertical: 4,
            ),
            child: Text(
              t.extraIngredients,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(vertical: 8),
            children: [
              for (var i = 0; i < _extraParts.length; i++)
                ListTile(
                  title: Text(
                    Molecule(
                      name: _extraParts[i].compound,
                      massUnit: _extraParts[i].rawUnit,
                    ).localizedName,
                  ),
                  subtitle: Text(
                    '${_extraParts[i].displayAmount} '
                    '${localizedUnitString(_extraParts[i].displayUnitSymbol, count: _extraParts[i].displayAmount)}',
                  ),
                  trailing: IconButton(
                    tooltip: t.delete,
                    icon: const Icon(Symbols.close_rounded),
                    onPressed: () => setState(() => _extraParts.removeAt(i)),
                  ),
                ),
            ],
          ),
        ],
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            TappableListTile(
              key: const ValueKey('addExtraIngredient'),
              title: t.addAnotherIngredient,
              leading: const Icon(Symbols.add_rounded),
              onTap: () => _addExtraIngredient(preferences),
            ),
          ],
        ),
        FormSpacer(),
        FormTextField(
          controller: _notesController,
          focusNode: _notesFocusNode,
          label: t.notes,
          fieldKey: const ValueKey('tabletNotes'),
          onChanged: () => setState(() {}),
          inputType: TextInputType.multiline,
          multiline: true,
        ),
        if (_isEditing && _inUse)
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

/// @agent gemini-4-neon
class _EuNutrientFieldRow extends StatelessWidget {
  final EuLabelNutrient nutrient;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? errorText;
  final VoidCallback onChanged;
  final VoidCallback onSubmitted;

  const _EuNutrientFieldRow({
    required this.nutrient,
    required this.controller,
    required this.focusNode,
    required this.errorText,
    required this.onChanged,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final label =
        Molecule(name: nutrient.compoundKey, massUnit: 'mg').localizedName;
    final unitText = nutrient.unit.localizedName;
    final textField = TextField(
      key: ValueKey('euRow_${nutrient.compoundKey}'),
      controller: controller,
      focusNode: focusNode,
      textInputAction: TextInputAction.next,
      onSubmitted: (_) => onSubmitted(),
      onChanged: (_) => onChanged(),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.end,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(RegexPatterns.floatNumber)),
      ],
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        suffixText: unitText,
        errorText: errorText,
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final scaledBody = MediaQuery.textScalerOf(context).scale(14);
        final stacked = constraints.maxWidth < 290 && scaledBody > 20;
        if (stacked) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 6),
                textField,
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(width: 124, child: textField),
            ],
          ),
        );
      },
    );
  }
}

/// @agent gemini-4-neon
class _IngredientAmountDialog extends StatefulWidget {
  final Molecule molecule;
  final DoseUnit initialUnit;

  const _IngredientAmountDialog({
    required this.molecule,
    required this.initialUnit,
  });

  @override
  State<_IngredientAmountDialog> createState() =>
      _IngredientAmountDialogState();
}

/// @agent gemini-4-neon
class _IngredientAmountDialogState extends State<_IngredientAmountDialog> {
  final _amountController = TextEditingController();
  late DoseUnit _unit;

  @override
  void initState() {
    super.initState();
    _unit = widget.initialUnit;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  bool get _canAdd {
    final amount = _amountController.text.toDecimalOrNull;
    return amount != null && amount > Decimal.zero;
  }

  @override
  Widget build(BuildContext context) {
    final molecule = widget.molecule;
    return AlertDialog(
      title: Text(molecule.localizedName),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DoseUnitPicker(
              molecule: molecule,
              dosingBasis: DosingBasis.mass,
              selectedUnit: _unit,
              onUnitChanged: (unit) => setState(() => _unit = unit),
            ),
            FormTextField(
              controller: _amountController,
              label: t.amount,
              fieldKey: const ValueKey('extraIngredientAmount'),
              suffixText: molecule.localizedDisplayUnit(
                DosingBasis.mass,
                unit: _unit,
              ),
              onChanged: () => setState(() {}),
              inputType: const TextInputType.numberWithOptions(decimal: true),
              regexFormatter: RegexPatterns.floatNumber,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        FilledButton(
          key: const ValueKey('confirmExtraIngredient'),
          onPressed: !_canAdd
              ? null
              : () {
                  final entered = _amountController.text.toDecimal;
                  final stored = molecule.toStoredAmount(
                    entered,
                    DosingBasis.mass,
                    unit: _unit,
                  );
                  Navigator.of(context).pop(
                    CompoundPart(
                      compound: molecule.normalizedName,
                      amount: stored,
                      rawUnit: molecule.massUnit,
                      displayUnit: molecule.isConvertibleMass ? _unit : null,
                    ),
                  );
                },
          child: Text(t.add),
        ),
      ],
    );
  }
}
