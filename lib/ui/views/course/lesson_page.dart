import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/course.dart';
import 'package:mona/data/providers/course_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/helpers/course_l10n.dart';
import 'package:mona/i18n/helpers/fact_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/narrow_screen.dart';
import 'package:mona/ui/views/course/course_place_page.dart';
import 'package:mona/ui/widgets/about_compound_tile.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
Future<void> openLesson(
  BuildContext context,
  Lesson lesson, {
  bool replacesPage = false,
}) {
  context.read<PreferencesService>().setLastLesson(lesson.id);
  final route = MaterialPageRoute<void>(builder: (_) => LessonPage(lesson));
  final navigator = Navigator.of(context);
  return replacesPage
      ? navigator.pushReplacement(route)
      : navigator.push(route);
}

/// @agent claude-opus-5-6
class LessonPage extends StatelessWidget {
  final Lesson lesson;

  const LessonPage(this.lesson, {super.key});

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    final isDone = preferences.doneLessons.contains(lesson.id);
    final next = context.watch<CourseProvider>().course?.after(lesson);
    final text = lesson.text;
    return Scaffold(
      appBar: AppBar(title: FittedTitle(lesson.title.localized)),
      body: MainPageWrapper(
        isLoading: context.watch<FactProvider>().isLoading,
        isEmpty: false,
        emptyMessage: '',
        child: SingleChildScrollView(
          padding: pagePadding.copyWith(
            bottom: 24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (text != null && !text.isEmpty)
                Padding(
                  key: const ValueKey('lessonText'),
                  padding: const EdgeInsets.all(contentInset),
                  child: Text(text.localized),
                ),
              for (final section in lesson.sections) _SectionCard(section),
              const SizedBox(height: 8),
              if (isDone)
                OutlinedButton.icon(
                  key: const ValueKey('lessonMarkOpen'),
                  icon: const Icon(Symbols.undo_rounded),
                  label: Text(t.lessonMarkOpen),
                  onPressed: () =>
                      preferences.setLessonDone(lesson.id, isDone: false),
                )
              else
                FilledButton.icon(
                  key: const ValueKey('lessonMarkDone'),
                  icon: const Icon(Symbols.check_rounded),
                  label: Text(t.lessonMarkDone),
                  onPressed: () =>
                      preferences.setLessonDone(lesson.id, isDone: true),
                ),
              if (next != null)
                TitledCard(
                  children: [
                    TappableListTile(
                      key: const ValueKey('lessonNext'),
                      title: t.lessonNext,
                      fitsTitle: true,
                      subtitle: next.title.localized,
                      trailing: const Icon(Symbols.arrow_forward_rounded),
                      onTap: () =>
                          openLesson(context, next, replacesPage: true),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _SectionCard extends StatelessWidget {
  final LessonSection section;

  const _SectionCard(this.section);

  @override
  Widget build(BuildContext context) {
    final facts = context.watch<FactProvider>();
    final person = context.read<PreferencesService>().person;
    final compound = switch (section.compound) {
      final key? => context.watch<PreferencesService>().compoundByKey(key),
      null => null,
    };
    return TitledCard(
      title: section.question?.localized,
      children: [
        for (final id in section.facts)
          if (facts.factById(id) case final fact?) FactTile(fact),
        if (section.example case final example?) _ExampleView(example),
        if (compound != null) AboutCompoundTile(compound.toMolecule()),
        if (section.place case final place? when place.isFor(person))
          TappableListTile(
            key: ValueKey('place_${place.name}'),
            leading: Icon(place.icon),
            title: place.localizedName,
            fitsTitle: true,
            trailing: context.isNarrow
                ? null
                : const Icon(Symbols.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => place.page),
            ),
          ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _ExampleView extends StatelessWidget {
  final CourseExample example;

  const _ExampleView(this.example);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(contentInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(
                Symbols.calculate_rounded,
                size: 20,
                color: theme.colorScheme.tertiary,
              ),
              Expanded(
                child: Text(
                  t.courseExample,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(color: theme.colorScheme.tertiary),
                ),
              ),
            ],
          ),
          for (final (:label, :value) in example.localizedValues)
            LargeValue(label: label, value: value),
        ],
      ),
    );
  }
}
