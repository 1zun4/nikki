import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/course.dart';
import 'package:mona/data/providers/course_provider.dart';
import 'package:mona/i18n/helpers/fact_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/narrow_screen.dart';
import 'package:mona/ui/views/course/lesson_page.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class CoursePage extends StatelessWidget {
  const CoursePage({super.key});

  @override
  Widget build(BuildContext context) {
    final course = context.watch<CourseProvider>().course;
    final preferences = context.watch<PreferencesService>();
    final done = preferences.doneLessons;
    final last = course?.lessonById(preferences.lastLesson);
    final next =
        course?.whereToContinue(done: done, last: preferences.lastLesson);
    return Scaffold(
      appBar: AppBar(title: Text(t.course)),
      body: MainPageWrapper(
        isLoading: course == null,
        isEmpty: false,
        emptyMessage: '',
        child: SingleChildScrollView(
          padding: pagePadding.copyWith(
            bottom: 24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (next != null)
                TitledCard(
                  children: [
                    TappableListTile(
                      key: const ValueKey('courseContinue'),
                      leading: const Icon(Symbols.play_arrow_rounded),
                      title: last == null && done.isEmpty
                          ? t.courseStart
                          : t.courseContinue,
                      fitsTitle: true,
                      subtitle: next.title.localized,
                      trailing: context.isNarrow
                          ? null
                          : const Icon(Symbols.chevron_right_rounded),
                      onTap: () => openLesson(context, next),
                    ),
                  ],
                ),
              for (final module in course?.modules ?? const <CourseModule>[])
                TitledCard(
                  title: module.title.localized,
                  children: [
                    for (final lesson in module.lessons)
                      _LessonTile(lesson, isDone: done.contains(lesson.id)),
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
class _LessonTile extends StatelessWidget {
  final Lesson lesson;
  final bool isDone;

  const _LessonTile(this.lesson, {required this.isDone});

  @override
  Widget build(BuildContext context) => TappableListTile(
        key: ValueKey('lesson_${lesson.id}'),
        leading: isDone
            ? Icon(
                Symbols.check_circle_rounded,
                fill: 1,
                color: Theme.of(context).colorScheme.primary,
              )
            : const Icon(Symbols.radio_button_unchecked_rounded),
        title: lesson.title.localized,
        fitsTitle: true,
        subtitle: [
          t.factCount(count: lesson.facts.length),
          if (isDone) t.lessonDone,
        ].join(' • '),
        onTap: () => openLesson(context, lesson),
      );
}
