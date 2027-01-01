import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/settings/compounds/blend_page.dart';
import 'package:mona/ui/views/home/settings/compounds/compound_form_page.dart';
import 'package:mona/ui/views/home/settings/compounds/multi_nutrient_tablet_page.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

const _pickerCategoryOrder = [
  CompoundCategory.vitamin,
  CompoundCategory.hormone,
  CompoundCategory.medicine,
  CompoundCategory.library,
  CompoundCategory.custom,
];

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class CompoundPickerPage extends StatefulWidget {
  final bool singleOnly;
  final Set<String> excludeKeys;

  const CompoundPickerPage({
    super.key,
    this.singleOnly = false,
    this.excludeKeys = const {},
  });

  @override
  State<CompoundPickerPage> createState() => _CompoundPickerPageState();
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class _CompoundPickerPageState extends State<CompoundPickerPage> {
  final _searchController = TextEditingController();
  CompoundCategory? _selectedCategory;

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

  Future<void> _createMultiNutrientTablet() async {
    final created = await Navigator.of(context).push<Compound>(
      MaterialPageRoute<Compound>(
        fullscreenDialog: true,
        builder: (_) => const MultiNutrientTabletPage(),
      ),
    );
    if (created != null && mounted) {
      Navigator.of(context).pop(created.toMolecule());
    }
  }

  Future<void> _createBlend(String query) async {
    final created = await Navigator.of(context).push<Compound>(
      MaterialPageRoute<Compound>(
        fullscreenDialog: true,
        builder: (_) => BlendPage(initialName: query),
      ),
    );
    if (created != null && mounted) {
      Navigator.of(context).pop(created.toMolecule());
    }
  }

  bool _matches(Compound compound, String query) {
    if (widget.excludeKeys.contains(compound.key)) return false;
    if (widget.singleOnly &&
        (compound.parts.isNotEmpty || compound.key == 'multivitamin')) {
      return false;
    }
    return compound.matchOf(query) != null;
  }

  void _onPick(Compound compound) {
    if (!widget.singleOnly && compound.key == 'multivitamin') {
      _createMultiNutrientTablet();
      return;
    }
    Navigator.of(context).pop(compound.toMolecule());
  }

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    final query = _searchController.text.trim();
    final all = preferences.allCompounds;

    final exactMatch =
        query.isNotEmpty && all.any((compound) => compound.isNamed(query));

    final activeCategories =
        _selectedCategory != null ? [_selectedCategory!] : _pickerCategoryOrder;

    final slivers = <Widget>[
      const SliverToBoxAdapter(child: SizedBox(height: 8)),
    ];

    final isNew = query.isNotEmpty && !exactMatch;
    if (isNew || !widget.singleOnly && query.isEmpty) {
      slivers.add(
        SliverPadding(
          padding: pagePadding,
          sliver: SliverToBoxAdapter(
            child: M3ESegmentedColumn(
              padding: EdgeInsets.zero,
              children: [
                if (isNew)
                  TappableListTile(
                    key: const ValueKey('pickerAddByName'),
                    leading: const Icon(Symbols.add_rounded),
                    title: t.addByName(name: query),
                    onTap: () => _createCompound(initialName: query),
                  ),
                if (!widget.singleOnly)
                  TappableListTile(
                    key: const ValueKey('pickerAddBlend'),
                    leading: const Icon(Symbols.group_work_rounded),
                    title: t.newBlend,
                    subtitle: t.blendHint,
                    onTap: () => _createBlend(query),
                  ),
              ],
            ),
          ),
        ),
      );
      slivers.add(
          const SliverToBoxAdapter(child: SizedBox(height: borderPadding)));
    }

    for (final category in activeCategories) {
      final items = [
        for (final compound in all)
          if (compound.category == category && _matches(compound, query))
            compound,
      ];
      if (items.isEmpty) continue;
      slivers.add(
        SliverPadding(
          padding: pagePadding,
          sliver: SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: contentInset,
                vertical: 8,
              ),
              child: Text(
                category.localizedName,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ),
        ),
      );
      slivers.add(
        SliverM3ESegmentedList(
          margin: pagePadding,
          padding: EdgeInsets.zero,
          itemCount: items.length,
          itemBuilder: (context, index) {
            final compound = items[index];
            return TappableListTile(
              title: compound.localizedName,
              subtitle: compound.pickerSubtitle,
              onTap: () => _onPick(compound),
            );
          },
        ),
      );
      slivers.add(
        const SliverToBoxAdapter(child: SizedBox(height: borderPadding)),
      );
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
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: pagePadding,
              child: FormTextField(
                fieldKey: const ValueKey('compoundSearch'),
                controller: _searchController,
                label: t.searchCompounds,
                onChanged: () => setState(() {}),
                inputType: TextInputType.text,
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        key: const ValueKey('compoundSearchClear'),
                        tooltip: t.clear,
                        icon: const Icon(Symbols.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: borderPadding,
                vertical: 4,
              ),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: FilterChip(
                      key: const ValueKey('pickerChip_all'),
                      label: Text(t.filterAll),
                      selected: _selectedCategory == null,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = null),
                    ),
                  ),
                  for (final category in _pickerCategoryOrder)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: FilterChip(
                        key: ValueKey('pickerChip_${category.name}'),
                        label: Text(category.localizedName),
                        selected: _selectedCategory == category,
                        onSelected: (selected) => setState(() {
                          _selectedCategory = selected ? category : null;
                        }),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: slivers,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
