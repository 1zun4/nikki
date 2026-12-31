import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/compound_store.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/collapsible_facts_card.dart';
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
class CompoundFormPage extends StatefulWidget {
  final Compound? compound;
  final String? initialName;

  const CompoundFormPage({super.key, this.compound, this.initialName});

  @override
  State<CompoundFormPage> createState() => _CompoundFormPageState();
}

/// @agent gemini-4-neon
class _CompoundFormPageState extends State<CompoundFormPage> {
  late TextEditingController _nameController;
  late TextEditingController _synonymsController;
  late TextEditingController _halfLifeController;
  late TextEditingController _notesController;
  late DoseUnit _storedUnit;
  late DoseUnit _displayUnit;
  IuForm? _iuForm;
  late List<CompoundPart> _parts;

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
    _storedUnit = existing?.storedUnit ?? DoseUnit.mg;
    _displayUnit = existing?.displayUnit ?? _storedUnit;
    _iuForm = existing?.iuForm;
    _parts = [...?existing?.parts];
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
    final normalized = text.toLowerCase();
    final original = widget.compound?.normalizedName;
    if (normalized != original && preferences.compoundByName(text) != null) {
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
    final compound = Compound(
      id: widget.compound?.id ?? randomId(),
      name: name,
      synonyms: synonyms,
      storedUnit: _storedUnit,
      displayUnit: _storedUnit == DoseUnit.mg ? _displayUnit : _storedUnit,
      iuForm: _storedUnit == DoseUnit.mg && _displayUnit == DoseUnit.iu
          ? _iuForm
          : null,
      parts: List.unmodifiable(_parts),
      halfLifeHours: halfLife,
      halfLifeFactId: widget.compound?.halfLifeFactId,
      notes: notesText.isEmpty ? null : notesText,
      rateUnit: widget.compound?.rateUnit,
      category: widget.compound?.category ?? CompoundCategory.custom,
    );
    await preferences.saveCompound(
      compound,
      previousNormalizedName: widget.compound?.normalizedName,
    );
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
    await preferences.removeCustomMolecule(compound.normalizedName);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _addPart(PreferencesService preferences) async {
    final part = await showDialog<CompoundPart>(
      context: context,
      builder: (context) => _AddPartDialog(
        compounds: preferences.allCompounds
            .where((c) =>
                c.normalizedName != _nameController.text.trim().toLowerCase())
            .toList(),
      ),
    );
    if (part == null || !mounted) return;
    setState(() {
      _parts.removeWhere(
        (existing) => existing.normalizedCompound == part.normalizedCompound,
      );
      _parts.add(part);
    });
  }

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    final schedules = context.watch<MedicationScheduleProvider>().schedules;
    final intakes = context.watch<MedicationIntakeProvider>().intakes;
    final supplies = context.watch<SupplyItemProvider>().medicationItems;
    final factProvider = context.watchOrNull<FactProvider>();
    final halfLifeFact = widget.compound?.halfLifeFactId == null
        ? null
        : factProvider?.factById(widget.compound!.halfLifeFactId!);

    final inUse = widget.compound != null &&
        isCompoundInUse(
          widget.compound!.normalizedName,
          schedules: schedules,
          intakes: intakes,
          supplies: supplies,
          compounds: preferences.allCompounds,
        );
    final canDelete =
        _isEditing && (widget.compound?.isCustom ?? false) && !inUse;

    final storedUnits = const [DoseUnit.mg, DoseUnit.iu, DoseUnit.pieces];
    final storedIndex = storedUnits.indexOf(_storedUnit);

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
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: M3EToggleButtonGroup(
            key: const ValueKey('compoundStoredUnitPicker'),
            type: M3EButtonGroupType.connected,
            selectedIndex: storedIndex < 0 ? 0 : storedIndex,
            onSelectedIndexChanged: (index) {
              if (index == null) return;
              final next = storedUnits[index];
              setState(() {
                _storedUnit = next;
                _displayUnit = next;
                _iuForm = null;
              });
            },
            actions: [
              for (final unit in storedUnits)
                M3EToggleButtonGroupAction(
                  label: Text(
                    unit.localizedName,
                    key: ValueKey('compoundUnit_${unit.name}'),
                  ),
                ),
            ],
          ),
        ),
        if (_storedUnit == DoseUnit.mg)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: M3EToggleButtonGroup(
                type: M3EButtonGroupType.connected,
                selectedIndex: _displayUnit == DoseUnit.ug ? 1 : 0,
                onSelectedIndexChanged: (index) {
                  if (index == null) return;
                  setState(() {
                    _displayUnit = index == 1 ? DoseUnit.ug : DoseUnit.mg;
                  });
                },
                actions: [
                  M3EToggleButtonGroupAction(
                    label: Text(DoseUnit.mg.localizedName),
                  ),
                  M3EToggleButtonGroupAction(
                    label: Text(DoseUnit.ug.localizedName),
                  ),
                ],
              ),
            ),
          ),
        FormSpacer(),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: contentInset,
            vertical: 4,
          ),
          child: Text(
            t.compoundParts,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            for (var i = 0; i < _parts.length; i++)
              ListTile(
                title: Text(
                  Molecule(
                    name: _parts[i].compound,
                    massUnit: _parts[i].storedUnit.symbol,
                  ).localizedName,
                ),
                subtitle: Text(
                  '${_parts[i].displayAmount} ${_parts[i].displayUnit.localizedName}',
                ),
                trailing: IconButton(
                  icon: const Icon(Symbols.close_rounded),
                  onPressed: () => setState(() => _parts.removeAt(i)),
                ),
              ),
            TappableListTile(
              key: const ValueKey('addCompoundPart'),
              title: t.addPart,
              leading: const Icon(Symbols.add_rounded),
              onTap: () => _addPart(preferences),
            ),
          ],
        ),
        FormSpacer(),
        FormTextField(
          controller: _halfLifeController,
          label: t.halfLife,
          fieldKey: const ValueKey('compoundHalfLife'),
          suffixText: t.unitHours,
          errorText: _halfLifeError,
          onChanged: () => setState(() {}),
          inputType: const TextInputType.numberWithOptions(decimal: true),
          regexFormatter: RegexPatterns.floatNumber,
        ),
        if (halfLifeFact != null) CollapsibleFactsCard(facts: [halfLifeFact]),
        FormTextField(
          controller: _notesController,
          label: t.notes,
          fieldKey: const ValueKey('compoundNotes'),
          onChanged: () => setState(() {}),
          inputType: TextInputType.multiline,
          multiline: true,
        ),
        if (inUse && (widget.compound?.isCustom ?? false))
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
class _AddPartDialog extends StatefulWidget {
  final List<Compound> compounds;

  const _AddPartDialog({required this.compounds});

  @override
  State<_AddPartDialog> createState() => _AddPartDialogState();
}

/// @agent gemini-4-neon
class _AddPartDialogState extends State<_AddPartDialog> {
  final _searchController = TextEditingController();
  final _amountController = TextEditingController();
  Compound? _selected;
  DoseUnit _unit = DoseUnit.mg;
  IuForm? _iuForm;

  @override
  void dispose() {
    _searchController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  bool get _canAdd {
    final selected = _selected;
    if (selected == null) return false;
    final amount = _amountController.text.toDecimalOrNull;
    if (amount == null || amount <= Decimal.zero) return false;
    if (_unit == DoseUnit.iu &&
        selected.storedUnit == DoseUnit.mg &&
        _iuForm == null) {
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.compounds
        .where((c) {
          if (query.isEmpty) return true;
          final local = c.toMolecule().localizedName.toLowerCase();
          return local.contains(query) ||
              c.normalizedName.contains(query) ||
              c.synonyms.any((s) => s.toLowerCase().contains(query));
        })
        .take(25)
        .toList();

    return AlertDialog(
      title: Text(t.addPart),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_selected == null) ...[
                TextField(
                  key: const ValueKey('partSearch'),
                  controller: _searchController,
                  decoration: InputDecoration(
                    labelText: t.searchCompounds,
                    prefixIcon: const Icon(Symbols.search_rounded),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final compound = filtered[index];
                      return ListTile(
                        dense: true,
                        title: Text(compound.toMolecule().localizedName),
                        onTap: () => setState(() {
                          _selected = compound;
                          _unit = compound.displayUnit;
                          final forms = iuFormsFor(compound.normalizedName);
                          _iuForm = compound.iuForm ??
                              (forms.length == 1 ? forms.single : null);
                        }),
                      );
                    },
                  ),
                ),
              ] else ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_selected!.toMolecule().localizedName),
                  trailing: IconButton(
                    icon: const Icon(Symbols.close_rounded),
                    onPressed: () => setState(() => _selected = null),
                  ),
                ),
                FormTextField(
                  controller: _amountController,
                  label: t.amount,
                  fieldKey: const ValueKey('partAmount'),
                  suffixText: _unit.localizedName,
                  onChanged: () => setState(() {}),
                  inputType:
                      const TextInputType.numberWithOptions(decimal: true),
                  regexFormatter: RegexPatterns.floatNumber,
                ),
                DoseUnitPicker(
                  molecule: _selected!.toMolecule(),
                  dosingBasis: DosingBasis.mass,
                  selectedUnit: _unit,
                  selectedIuForm: _iuForm,
                  onUnitChanged: (unit) => setState(() => _unit = unit),
                  onIuFormChanged: (form) => setState(() => _iuForm = form),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        FilledButton(
          key: const ValueKey('confirmAddPart'),
          onPressed: !_canAdd
              ? null
              : () {
                  final selected = _selected!;
                  final entered = _amountController.text.toDecimal;
                  final storedAmount = toStoredDose(
                    entered,
                    from: _unit,
                    stored: selected.storedUnit,
                    iuForm: _iuForm,
                  );
                  Navigator.of(context).pop(
                    CompoundPart(
                      compound: selected.name,
                      amount: storedAmount,
                      storedUnit: selected.storedUnit,
                      displayUnit: _unit,
                      iuForm: _unit == DoseUnit.iu ? _iuForm : null,
                    ),
                  );
                },
          child: Text(t.add),
        ),
      ],
    );
  }
}
