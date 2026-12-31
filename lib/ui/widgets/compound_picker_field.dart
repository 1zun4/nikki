import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/settings/compounds/compound_form_page.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
class CompoundPickerField extends StatelessWidget {
  final Molecule? value;
  final ValueChanged<Molecule> onChanged;
  final String label;

  const CompoundPickerField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 6),
      child: InkWell(
        key: const ValueKey('moleculeField'),
        borderRadius: const BorderRadius.all(Radius.circular(24)),
        onTap: () async {
          final picked = await Navigator.of(context).push<Molecule>(
            MaterialPageRoute<Molecule>(
              fullscreenDialog: true,
              builder: (_) => const CompoundPickerPage(),
            ),
          );
          if (picked != null) onChanged(picked);
        },
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(24)),
            ),
            suffixIcon: const Icon(Symbols.arrow_drop_down_rounded),
          ),
          child: Text(
            value?.localizedName ?? '',
            style: theme.textTheme.bodyLarge,
          ),
        ),
      ),
    );
  }
}

/// @agent gemini-4-neon
class CompoundPickerPage extends StatefulWidget {
  const CompoundPickerPage({super.key});

  @override
  State<CompoundPickerPage> createState() => _CompoundPickerPageState();
}

/// @agent gemini-4-neon
class _CompoundPickerPageState extends State<CompoundPickerPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createCompound({String? initialName}) async {
    final created = await Navigator.of(context).push<Compound>(
      MaterialPageRoute<Compound>(
        fullscreenDialog: true,
        builder: (_) => CompoundFormPage(initialName: initialName),
      ),
    );
    if (created != null && mounted) {
      Navigator.of(context).pop(created.toMolecule());
    }
  }

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    final query = _searchController.text.trim();
    final normalizedQuery = query.toLowerCase().replaceAll('μ', 'µ');
    final all = preferences.allCompounds;

    bool matches(Compound compound) {
      if (normalizedQuery.isEmpty) return true;
      final local = compound
          .toMolecule()
          .localizedName
          .toLowerCase()
          .replaceAll('μ', 'µ');
      return local.contains(normalizedQuery) ||
          compound.normalizedName.contains(normalizedQuery) ||
          compound.synonyms
              .any((s) => s.toLowerCase().contains(normalizedQuery));
    }

    final exactMatch = normalizedQuery.isNotEmpty &&
        all.any((c) =>
            c.normalizedName == normalizedQuery ||
            c.toMolecule().localizedName.toLowerCase() == normalizedQuery);

    const categoryOrder = [
      CompoundCategory.hormone,
      CompoundCategory.vitamin,
      CompoundCategory.custom,
      CompoundCategory.medicine,
      CompoundCategory.library,
    ];

    final sections = <Widget>[];
    for (final category in categoryOrder) {
      final items = [
        for (final compound in all)
          if (compound.category == category && matches(compound)) compound,
      ];
      if (items.isEmpty) continue;
      sections.add(
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: contentInset,
            vertical: 8,
          ),
          child: Text(
            category.localizedName,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      );
      sections.add(
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          children: [
            for (final compound in items)
              TappableListTile(
                title: compound.toMolecule().localizedName,
                subtitle: _subtitle(compound),
                onTap: () => Navigator.of(context).pop(compound.toMolecule()),
              ),
          ],
        ),
      );
      sections.add(const SizedBox(height: borderPadding));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(t.chooseCompound),
        actions: [
          IconButton(
            key: const ValueKey('pickerAddCompound'),
            tooltip: t.addCompound,
            icon: const Icon(Symbols.add_rounded),
            onPressed: () => _createCompound(
              initialName: query.isEmpty ? null : query,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: pagePadding,
            child: FormTextField(
              fieldKey: const ValueKey('compoundSearch'),
              controller: _searchController,
              label: t.searchCompounds,
              onChanged: () => setState(() {}),
              inputType: TextInputType.text,
            ),
          ),
          Expanded(
            child: ListView(
              padding: pagePadding +
                  EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                if (query.isNotEmpty && !exactMatch) ...[
                  M3ESegmentedColumn(
                    padding: EdgeInsets.zero,
                    children: [
                      TappableListTile(
                        key: const ValueKey('pickerAddByName'),
                        leading: const Icon(Symbols.add_rounded),
                        title: t.addByName(name: query),
                        onTap: () => _createCompound(initialName: query),
                      ),
                    ],
                  ),
                  const SizedBox(height: borderPadding),
                ],
                ...sections,
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _subtitle(Compound compound) {
    if (compound.parts.isNotEmpty) {
      return compound.parts
          .map(
            (p) =>
                '${p.displayAmount} ${p.displayUnit.localizedName} ${Molecule(name: p.compound, massUnit: p.storedUnit.symbol).localizedName}',
          )
          .join(', ');
    }
    if (compound.synonyms.isNotEmpty) {
      return compound.synonyms.join(', ');
    }
    return null;
  }
}
