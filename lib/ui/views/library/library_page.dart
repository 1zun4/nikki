import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/course.dart';
import 'package:mona/data/providers/course_provider.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/compound_facts_l10n.dart';
import 'package:mona/i18n/helpers/fact_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/narrow_screen.dart';
import 'package:mona/ui/views/course/course_page.dart';
import 'package:mona/ui/views/home/settings/facts_page.dart';
import 'package:mona/ui/views/library/compound_group_page.dart';
import 'package:mona/ui/views/library/compound_tile.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

/// @agent claude-opus-5-6
class _LibraryPageState extends State<LibraryPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim();
    return Scaffold(
      appBar: AppBar(title: Text(t.library)),
      body: Column(
        children: [
          Padding(
            padding: pagePadding,
            child: FormTextField(
              fieldKey: const ValueKey('librarySearch'),
              controller: _search,
              inputType: TextInputType.text,
              onChanged: () => setState(() {}),
              label: t.librarySearch,
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: t.clear,
                      icon: const Icon(Symbols.close_rounded),
                      onPressed: () => setState(_search.clear),
                    ),
            ),
          ),
          Expanded(
            child: MainPageWrapper(
              isLoading: context.watch<FactProvider>().isLoading,
              isEmpty: false,
              emptyMessage: '',
              child: CustomScrollView(
                key: ValueKey(query.isEmpty),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  ...query.isEmpty ? _start(context) : _found(context, query),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 24 + MediaQuery.viewPaddingOf(context).bottom,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _start(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    final inDiary = _inDiary(context);
    final own = [
      for (final compound in _sorted(preferences.ownCompounds))
        if (!inDiary.contains(compound)) compound,
    ];
    return [
      ..._section(t.libraryInDiary, inDiary),
      ..._section(t.libraryOwn, own),
      SliverPadding(
        padding: pagePadding,
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (context.watchOrNull<CourseProvider>()?.course
                  case final course?)
                _courseCard(course, preferences),
              TitledCard(
                title: t.libraryTopics,
                children: [
                  for (final MapEntry(key: group, value: keys)
                      in CompoundCatalogue.groups.entries)
                    TappableListTile(
                      key: ValueKey('group_${group.name}'),
                      title: group.localizedName,
                      fitsTitle: true,
                      subtitle: '${[
                        for (final key in keys.take(3))
                          if (preferences.compoundByKey(key)
                              case final compound?)
                            compound.localizedName,
                      ].join(', ')}\u00A0…',
                      trailing: context.isNarrow
                          ? null
                          : const Icon(Symbols.chevron_right_rounded),
                      onTap: () => _open(CompoundGroupPage(group: group)),
                    ),
                ],
              ),
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(contentInset, 0, contentInset, 8),
                child: Text(t.libraryTopicsHint),
              ),
              TitledCard(
                children: [
                  TappableListTile(
                    key: const ValueKey('libraryFacts'),
                    leading: const Icon(Symbols.fact_check_rounded),
                    title: t.facts,
                    subtitle: t.factsDescription,
                    trailing: context.isNarrow
                        ? null
                        : const Icon(Symbols.chevron_right_rounded),
                    onTap: () => _open(const FactsPage()),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _courseCard(Course course, PreferencesService preferences) {
    final last = preferences.lastLesson;
    final next = last == null
        ? null
        : course.whereToContinue(done: preferences.doneLessons, last: last);
    return TitledCard(
      children: [
        TappableListTile(
          key: const ValueKey('libraryCourse'),
          leading: const Icon(Symbols.school_rounded),
          title: t.course,
          subtitle: next == null
              ? t.courseDescription
              : '${t.courseContinue}: ${next.title.localized}',
          trailing: context.isNarrow
              ? null
              : const Icon(Symbols.chevron_right_rounded),
          onTap: () => _open(const CoursePage()),
        ),
      ],
    );
  }

  List<Widget> _found(BuildContext context, String query) {
    final matches = {
      for (final compound in context.watch<PreferencesService>().allCompounds)
        if (compound.matchOf(query) case final match?) compound: match,
    };
    final found = _sorted(matches.keys)
        .sorted((a, b) => matches[a]!.index.compareTo(matches[b]!.index));
    return [
      if (found.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(contentInset * 2),
            child: Text(t.libraryNoMatch, textAlign: TextAlign.center),
          ),
        ),
      ..._section(null, found.whereNot((it) => it.isCustom).toList()),
      ..._section(t.libraryOwn, found.where((it) => it.isCustom).toList()),
      SliverPadding(
        padding: pagePadding,
        sliver: SliverToBoxAdapter(
          child: TitledCard(
            children: [
              TappableListTile(
                key: const ValueKey('librarySearchFacts'),
                leading: const Icon(Symbols.fact_check_rounded),
                title: t.librarySearchFacts(query: query),
                trailing: context.isNarrow
                    ? null
                    : const Icon(Symbols.chevron_right_rounded),
                onTap: () => _open(FactsPage(query: query)),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _section(String? title, List<Compound> compounds) => [
        if (compounds.isNotEmpty) ...[
          if (title != null)
            SliverPadding(
              padding: pagePadding,
              sliver: SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      contentInset, 8, contentInset, 0),
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ),
              ),
            ),
          SliverM3ESegmentedList(
            margin: pagePadding.copyWith(top: 8, bottom: 8),
            padding: EdgeInsets.zero,
            itemCount: compounds.length,
            itemBuilder: (context, index) => CompoundTile(
              compounds[index],
              key: ValueKey('compound_${compounds[index].key}'),
            ),
          ),
        ],
      ];

  List<Compound> _inDiary(BuildContext context) {
    context.watch<ScheduleStateProvider>();
    final preferences = context.watch<PreferencesService>();
    return [
      ...{
        for (final schedule
            in context.watch<MedicationScheduleProvider>().schedules)
          if (!context.regimenOf(schedule).isFinished)
            schedule.molecule.normalizedName:
                preferences.compoundOf(schedule.molecule),
        for (final molecule in context
            .watch<SupplyItemProvider>()
            .stock
            .where((it) => it.hasSomethingLeft)
            .map((it) => it.molecule)
            .nonNulls)
          molecule.normalizedName: preferences.compoundOf(molecule),
      }.values,
    ];
  }

  List<Compound> _sorted(Iterable<Compound> compounds) =>
      compounds.sortedBy((it) => it.localizedName.toLowerCase());
}
