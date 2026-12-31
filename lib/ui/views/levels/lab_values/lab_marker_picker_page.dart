import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/lab_marker.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/i18n/helpers/lab_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

typedef _Choice = ({String marker, String name, String searchText});

/// @agent claude-opus-5-6
class LabMarkerPickerPage extends StatefulWidget {
  const LabMarkerPickerPage({super.key});

  @override
  State<LabMarkerPickerPage> createState() => _LabMarkerPickerPageState();
}

/// @agent claude-opus-5-6
class _LabMarkerPickerPageState extends State<LabMarkerPickerPage> {
  final _search = TextEditingController();
  late final List<_Choice> _inDiary;
  late final List<_Choice> _others;

  @override
  void initState() {
    super.initState();
    final diary = context.read<BloodTestProvider>().labEntriesSortedDesc;
    _Choice known(LabMarker marker) => (
          marker: marker.name,
          name: marker.localizedName,
          searchText: LabResult.markerKeyOf(marker.names.join('\n')),
        );
    _inDiary = [
      for (final MapEntry(:key, value: entries) in diary.entries)
        switch (LabMarker.named(key)) {
          final marker? => known(marker),
          null => (
              marker: entries.first.result.marker,
              name: entries.first.result.marker,
              searchText: key,
            ),
        },
    ];
    _others = [
      for (final marker in LabMarker.values)
        if (!diary.containsKey(marker.name)) known(marker),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final typed = _search.text.trim();
    final query = LabResult.markerKeyOf(typed);
    final typedKey = LabResult.markerKeyOf(labMarkerFrom(typed));
    final isListed = [..._inDiary, ..._others]
        .any((it) => LabResult.markerKeyOf(it.marker) == typedKey);

    return Scaffold(
      appBar: AppBar(title: Text(t.labChooseMarker)),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: pagePadding,
              child: FormTextField(
                fieldKey: const ValueKey('labMarkerSearch'),
                controller: _search,
                label: t.labSearch,
                onChanged: () => setState(() {}),
                inputType: TextInputType.text,
              ),
            ),
            Expanded(
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  if (isMonasHormone(typed) || startsMonasHormone(typed))
                    SliverPadding(
                      padding: pagePadding,
                      sliver: SliverToBoxAdapter(
                        child: FormInfoText(infoText: ' ${t.labOwnField}'),
                      ),
                    ),
                  if (query.isNotEmpty && !isListed && !isMonasHormone(typed))
                    ..._section(null, [
                      TappableListTile(
                        key: const ValueKey('labMarkerByName'),
                        leading: const Icon(Symbols.add_rounded),
                        title: t.addByName(name: typed),
                        fitsTitle: true,
                        onTap: () => Navigator.of(context).pop(typed),
                      ),
                    ]),
                  for (final (title, choices) in [
                    (t.labInDiary, _inDiary),
                    (t.labAllMarkers, _others),
                  ])
                    ..._section(title, [
                      for (final choice in choices)
                        if (choice.searchText.contains(query) ||
                            choice.marker == labMarkerFrom(typed))
                          TappableListTile(
                            key: ValueKey('labMarker_${choice.marker}'),
                            title: choice.name,
                            fitsTitle: true,
                            onTap: () =>
                                Navigator.of(context).pop(choice.marker),
                          ),
                    ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _section(String? title, List<Widget> tiles) => [
        if (tiles.isNotEmpty) ...[
          if (title != null)
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: borderPadding + contentInset,
                vertical: 8,
              ),
              sliver: SliverToBoxAdapter(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ),
            ),
          SliverM3ESegmentedList(
            margin: pagePadding,
            padding: EdgeInsets.zero,
            itemCount: tiles.length,
            itemBuilder: (_, index) => tiles[index],
          ),
          const SliverToBoxAdapter(child: SizedBox(height: borderPadding)),
        ],
      ];
}
