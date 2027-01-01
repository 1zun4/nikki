import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/personal_diary.dart';
import 'package:mona/ui/views/household/person_bar.dart';
import 'package:mona/ui/views/main_page.dart';
import 'package:provider/provider.dart';

const _withoutBackGesture = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
  },
);

/// @agent claude-opus-5-6
extension PagesOfPeople on BuildContext {
  Future<void> openFor(int? person, WidgetBuilder page) async {
    final navigator = person == null || person == personShown
        ? Navigator.of(this)
        : await findAncestorStateOfType<PeopleStackState>()?.open(person);
    await navigator?.push(MaterialPageRoute<void>(builder: page));
  }
}

/// @agent claude-opus-5-6
class PeopleStack extends StatefulWidget {
  const PeopleStack({super.key});

  @override
  State<PeopleStack> createState() => PeopleStackState();
}

/// @agent claude-opus-5-6
class PeopleStackState extends State<PeopleStack> {
  final Map<int, _Pages> _pages = {};
  late Household _household;

  NavigatorState? navigatorOf(int person) =>
      _pages[person]?.navigator.currentState;

  Future<NavigatorState?> open(int person) async {
    _household.show(person);
    if (navigatorOf(person) == null) {
      await WidgetsBinding.instance.endOfFrame;
    }
    return navigatorOf(person);
  }

  bool isPageOf(int person, NavigatorState navigator) =>
      !_household.showsEverybody &&
      _household.shown.person == person &&
      navigatorOf(person) == navigator;

  ScaffoldMessengerState? get messenger {
    final context = navigatorOf(_household.shown.person)?.context;
    return context == null ? null : ScaffoldMessenger.maybeOf(context);
  }

  Future<bool> openFor(
    int person,
    WidgetBuilder page, {
    bool isDialog = false,
  }) async {
    final diary = _household.diaryOf(person);
    if (diary == null) return false;
    final before = _household.shown.person;
    final wasEverybody = _household.showsEverybody;
    final navigator = await open(person);
    if (navigator == null || !navigator.mounted) return false;
    final gone = Completer<void>();
    void check() {
      if (_household.diaryOf(person) != diary && !gone.isCompleted) {
        gone.complete();
      }
    }

    final household = _household..addListener(check);
    try {
      await Future.any([
        navigator.push(
          isDialog
              ? DialogRoute<void>(context: navigator.context, builder: page)
              : MaterialPageRoute<void>(fullscreenDialog: true, builder: page),
        ),
        gone.future,
      ]);
    } finally {
      household.removeListener(check);
    }
    if (mounted && household.shown == diary && !household.showsEverybody) {
      household.show(before, withEverybody: wasEverybody);
    }
    return !gone.isCompleted;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _household = context.watch<Household>();
    _pages.removeWhere((person, _) => _household.diaryOf(person) == null);
    final shown = _household.shown.person;
    final pages = _pages[shown];
    if (pages == null) {
      _pages[shown] = _Pages();
    } else if (!pages.isShown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && pages.navigator.currentContext != null) {
          pages.canHandlePop.dispatch(context);
        }
      });
    }
    for (final MapEntry(key: person, value: pages) in _pages.entries) {
      pages.isShown = person == shown;
    }
  }

  bool _keepPops(_Pages pages, NavigationNotification notification) {
    pages.canHandlePop = notification;
    return !pages.isShown;
  }

  Widget _pagesOf(PersonalDiary diary, _Pages pages) {
    final theme = Theme.of(context);
    return MultiProvider(
      key: ObjectKey(diary),
      providers: diary.providers,
      child: Theme(
        data: pages.isShown
            ? theme
            : theme.copyWith(pageTransitionsTheme: _withoutBackGesture),
        child: ExcludeFocus(
          excluding: !pages.isShown,
          child: ScaffoldMessenger(
            child: HeroControllerScope(
              controller: pages.heroes,
              child: NotificationListener<NavigationNotification>(
                onNotification: (it) => _keepPops(pages, it),
                child: Navigator(
                  key: pages.navigator,
                  onGenerateRoute: (settings) => MaterialPageRoute<void>(
                    settings: settings,
                    builder: (_) => const MainPage(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final people = _household.diaries;
    return Column(
      children: [
        if (_household.hasOthers)
          PersonBar(
            person: _household.shownPerson,
            isEverybody: _household.showsEverybody,
            onTap: () async {
              final pages = _pages[_household.shown.person];
              final navigator = pages?.navigator.currentState;
              if (navigator == null || pages!.isChoosing) return;
              pages.isChoosing = true;
              final choice = await choosePerson(
                navigator.context,
                people: _household.present,
                selected: _household.shown.person,
                isEverybody: _household.showsEverybody,
              );
              pages.isChoosing = false;
              if (choice case (:final person, :final isEverybody)?) {
                _household.show(person, withEverybody: isEverybody);
              }
            },
          ),
        Expanded(
          key: const ValueKey('pagesOfPeople'),
          child: MediaQuery.removePadding(
            context: context,
            removeTop: _household.hasOthers,
            child: Semantics(
              container: true,
              child: IndexedStack(
                sizing: StackFit.expand,
                index: people.indexOf(_household.shown),
                children: [
                  for (final diary in people)
                    if (_pages[diary.person] case final pages?)
                      KeyedSubtree(
                        key: ValueKey(diary.person),
                        child: _pagesOf(diary, pages),
                      )
                    else
                      SizedBox.shrink(key: ValueKey(diary.person)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _Pages {
  final navigator = GlobalKey<NavigatorState>();
  final heroes = MaterialApp.createMaterialHeroController();
  NavigationNotification canHandlePop =
      const NavigationNotification(canHandlePop: false);
  bool isShown = true;
  bool isChoosing = false;
}
