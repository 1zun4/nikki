// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Robin Hirst "RobinHirst11"
// SPDX-FileContributor: Lesley Caramella "vani11agirl"
// SPDX-FileContributor: minipps
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:async';
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:dynamic_system_colors/dynamic_system_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:mona/controllers/notification_planner.dart';
import 'package:mona/controllers/notification_scheduler.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/intake_slot.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/personal_diary.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/fallback_localizations.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/i18n/locale_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/home_widget_service.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:mona/theme/app_theme_controller.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:mona/ui/views/home/take_together.dart';
import 'package:mona/ui/views/household/people_stack.dart';
import 'package:mona/ui/views/supplies/stocked_page.dart';
import 'package:provider/provider.dart';

const bool _forceDefaultColors = bool.fromEnvironment(
    'SCREENSHOT_DEFAULT_COLORS'); // avoid dynamic colors when generating store screenshots

/// @agent gemini-4-neon
class MonaApp extends StatefulWidget {
  const MonaApp({super.key});

  @override
  State<MonaApp> createState() => _MonaAppState();
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class _MonaAppState extends State<MonaApp> with WidgetsBindingObserver {
  final GlobalKey<PeopleStackState> _peopleKey = GlobalKey<PeopleStackState>();
  NotificationPayload? _pendingLaunchTap;
  late Household _household;
  late PreferencesService _preferencesService;
  late LocaleProvider _localeProvider;
  late ReminderNotesState _reminderNotesState;
  late NotificationScheduler _notificationScheduler;
  final Map<PersonalDiary, VoidCallback> _detach = {};
  List<Person> _lastPeople = const [];
  final HomeWidgetService _homeWidgetService = HomeWidgetService();
  ReceivePort? _reminderNotePort;
  bool _initialized = false;
  bool _initialLoadComplete = false;
  bool _drainingNotes = false;
  bool _drainAgain = false;
  final List<(PersonalDiary, ReminderNeedsForm)> _questions = [];
  Future<void>? _asking;
  Object? _lastPreferences;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _registerReminderPort();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await NotificationService().initialize(onTap: _handleNotificationTap);
      if (!mounted) return;
      _household = context.read<Household>();
      _preferencesService = _household.yours.preferences;
      _localeProvider = context.read<LocaleProvider>();
      _reminderNotesState = context.read<ReminderNotesState>();
      _notificationScheduler = NotificationScheduler(
        _preferencesService,
        () => [for (final diary in _household.diaries) _remindersOf(diary)],
        stockNotices: _household.supplyNotices,
      );
      _lastPreferences = _plannedWith;
      _initialized = true;

      _attachDiaries();
      _household.addListener(_onHouseholdChanged);
      _preferencesService.addListener(_onPreferencesChanged);
      _localeProvider.addListener(_regenerateNotifications);
      _localeProvider.addListener(_regenerateHomeWidget);
      _preferencesService.addListener(_regenerateHomeWidget);
      _regenerateHomeWidget();

      _pendingLaunchTap = await NotificationService().getAppLaunchTap();
      await _onDataReady();
    });
  }

  PersonReminders _remindersOf(PersonalDiary diary) => PersonReminders(
        NotificationPlanner(
          diary.intakes,
          diary.schedules,
          diary.states.regimenOf,
        ),
        diary.preferences,
        states: diary.states,
        drawOf: diary.manager.drawOf,
        name: _household.hasOthers
            ? _household.personOf(diary.person)?.localizedName
            : null,
      );

  void _registerReminderPort() {
    final port = ReceivePort();
    IsolateNameServer.removePortNameMapping(reminderNotePortName);
    IsolateNameServer.registerPortWithName(port.sendPort, reminderNotePortName);
    port.listen((_) => _drainPendingNotes());
    _reminderNotePort = port;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    IsolateNameServer.removePortNameMapping(reminderNotePortName);
    _reminderNotePort?.close();
    if (_initialized) {
      _reminderNotesState.registerReloadHandler(null);
      for (final detach in _detach.values) {
        detach();
      }
      _household.removeListener(_onHouseholdChanged);
      _preferencesService.removeListener(_onPreferencesChanged);
      _localeProvider.removeListener(_regenerateNotifications);
      _localeProvider.removeListener(_regenerateHomeWidget);
      _preferencesService.removeListener(_regenerateHomeWidget);
    }
    super.dispose();
  }

  void _attachDiaries() {
    final diaries = _household.diaries;
    for (final diary in _detach.keys.toList()) {
      if (!diaries.contains(diary)) _detach.remove(diary)!();
    }
    for (final diary in diaries) {
      _detach.putIfAbsent(diary, () {
        void prune() => _prune(diary);
        diary.schedules.addListener(prune);
        diary.changes.addListener(_regenerateNotifications);
        diary.preferences.addListener(_onPreferencesChanged);
        if (diary == _household.yours) {
          diary.intakes.addListener(_regenerateHomeWidget);
        }
        return () {
          diary.schedules.removeListener(prune);
          diary.changes.removeListener(_regenerateNotifications);
          diary.preferences.removeListener(_onPreferencesChanged);
          diary.intakes.removeListener(_regenerateHomeWidget);
        };
      });
    }
  }

  void _onHouseholdChanged() {
    if (!_initialized || !mounted) return;
    if (identical(_lastPeople, _household.people)) return;
    _lastPeople = _household.people;
    _attachDiaries();
    _lastPreferences = _plannedWith;
    _regenerateNotifications();
  }

  void _prune(PersonalDiary diary) {
    if (diary.schedules.isLoading) return;
    diary.states.pruneMissing({
      for (final schedule in diary.schedules.schedules) schedule.id,
    });
  }

  Object get _plannedWith => (
        _preferencesService.notificationsEnabled,
        _preferencesService.stockLimits,
        [
          for (final diary in _household.diaries)
            diary.preferences.logicalDayStartMinutesRaw,
        ].join('/'),
      );

  void _onPreferencesChanged() {
    if (!_initialized || !mounted) return;
    if (_plannedWith == _lastPreferences) return;
    _lastPreferences = _plannedWith;
    _regenerateNotifications();
  }

  void _regenerateNotifications() {
    if (!_initialized || !_initialLoadComplete || !mounted) return;

    final locale = context.read<LocaleProvider>().locale;
    _notificationScheduler.regenerateAll(locale.intlLanguageTag);
  }

  void _regenerateHomeWidget() {
    if (!_initialized || !mounted) return;

    _preferencesService.inOwnDay(
      () => _homeWidgetService.sync(
        _household.yours.intakes,
        _localeProvider,
        hrtStartDate: _preferencesService.hrtStartDate,
      ),
    );
  }

  Future<void> _onDataReady() async {
    await _household.settled();
    if (!mounted) return;
    _initialLoadComplete = true;
    _reminderNotesState.registerReloadHandler(_drainPendingNotes);

    await _drainPendingNotes();
    await _asking;
    if (!mounted) return;
    _routeLaunchTap();
    _regenerateNotifications();
  }

  Future<void> _drainPendingNotes() async {
    if (!_initialized || !_initialLoadComplete || !mounted) return;
    if (_reminderNotesState.isHeld) return;
    if (_drainingNotes) {
      _drainAgain = true;
      return;
    }
    _drainingNotes = true;
    try {
      const store = SharedPreferencesNoteStore();
      do {
        _drainAgain = false;
        for (final diary in _household.diaries) {
          await _household.settled();
          if (!mounted) return;
          final result = await diary.preferences.inOwnDay(
            () => drainReminderNotes(
              scheduleProvider: diary.schedules,
              intakeManager: diary.manager,
              scheduleStateProvider: diary.states,
              store: store,
              except: {for (final (_, item) in _questions) item.noteKey},
            ),
          );
          if (!mounted) return;
          if (result.loggedCount > 0) {
            _regenerateNotifications();
            _regenerateHomeWidget();
          }
          _questions.addAll([
            for (final item in result.needsForm) (diary, item),
          ]);
        }
      } while (_drainAgain && mounted);
    } finally {
      _drainingNotes = false;
      if (mounted) _reminderNotesState.markReady();
    }
    _asking ??= _ask().whenComplete(() => _asking = null);
  }

  Future<void> _ask() async {
    while (_questions.isNotEmpty && mounted) {
      final (diary, item) = _questions.first;
      try {
        final isAnswered = await _openFor(
          diary,
          (context) => TakeMedicationPage(
            item.schedule,
            scheduledTime: item.time,
            scheduledDate: item.date,
            takenDateTime: item.tappedAtUtc,
            existingIntakeNotice: _noticeAbout(item.existingIntake, context),
          ),
        );
        if (mounted && isAnswered) {
          await const SharedPreferencesNoteStore().remove(item.noteKey);
        }
      } finally {
        _questions.removeAt(0);
      }
    }
  }

  String? _noticeAbout(MedicationIntake? existing, BuildContext context) =>
      existing == null
          ? null
          : t.existingIntakeNotice(
              time: TimeOfDay.fromDateTime(
                existing.takenLocalDateTime ?? clock.now(),
              ).format(context),
            );

  Future<bool> _openFor(
    PersonalDiary diary,
    WidgetBuilder page, {
    bool isDialog = false,
  }) async {
    if (!_household.diaries.contains(diary)) return false;
    final before = _household.shown.person;
    final navigator = await _peopleKey.currentState?.open(diary.person);
    if (navigator == null || !navigator.mounted) return false;
    final gone = Completer<void>();
    void check() {
      if (!_household.diaries.contains(diary) && !gone.isCompleted) {
        gone.complete();
      }
    }

    _household.addListener(check);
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
      _household.removeListener(check);
    }
    if (mounted && _household.shown == diary) _household.show(before);
    return !gone.isCompleted;
  }

  void _routeLaunchTap() {
    final tap = _pendingLaunchTap;
    if (tap == null || !_initialized || !_initialLoadComplete || !mounted) {
      return;
    }

    _pendingLaunchTap = null;
    _handleNotificationTap(tap);
  }

  void _handleNotificationTap(NotificationPayload payload) {
    if (!_initialized || !mounted) return;

    final notificationId = payload.notificationId;
    if (notificationId != null) NotificationService().cancel(notificationId);

    if (payload.stockId case final id?) {
      final diary = _household.diaryOfSupply(id);
      final page =
          diary?.supplies.stock.firstWhereOrNull((it) => it.id == id)?.page;
      if (page != null) _openFor(diary!, page);
      return;
    }

    final diary = _household.diaryOfSchedule(payload.scheduleId!);
    if (diary == null) return;
    if (payload.together.isNotEmpty) {
      final slots = diary.preferences.inOwnDay(() => _openSlots(diary, [
            (
              scheduleId: payload.scheduleId!,
              date: payload.scheduledDate,
              time: payload.slotTime,
            ),
            ...payload.together,
          ]));
      if (slots.length > 1) {
        _openFor(diary, (_) => TakeTogetherDialog(slots), isDialog: true);
        return;
      }
      if (slots.isEmpty) return;
      _openDose(
        diary,
        slots.single.schedule,
        slots.single.date,
        slots.single.time,
      );
      return;
    }
    final schedule = diary.schedules.getScheduleById(payload.scheduleId!);
    if (schedule == null) return;

    final date = payload.scheduledDate ?? payload.scheduledTime.toDate;
    final time = schedule.scheduling.hasSlots
        ? (payload.slotTime ?? TimeOfDay.fromDateTime(payload.scheduledTime))
        : null;
    _openDose(diary, schedule, date, time);
  }

  List<IntakeSlot> _openSlots(PersonalDiary diary, List<RemindedDose> doses) =>
      [
        for (final (:scheduleId, :date, :time) in doses)
          if (diary.schedules.getScheduleById(scheduleId) case final schedule?
              when !diary.manager.isSlotLogged(schedule, date!, time))
            IntakeSlot(
              schedule: schedule,
              status: ScheduleStatus.today,
              date: date,
              time: time,
              dose: diary.states
                  .regimenOf(schedule)
                  .doseOn(date, time: time)
                  .dose,
            ),
      ];

  void _openDose(
    PersonalDiary diary,
    MedicationSchedule schedule,
    Date date,
    TimeOfDay? time,
  ) {
    final existing = diary.preferences.inOwnDay(
      () => diary.manager.isSlotLogged(schedule, date, time)
          ? (isLogged: true, unslotted: null)
          : (
              isLogged: false,
              unslotted:
                  diary.manager.existingUnslottedIntakeOn(schedule, date),
            ),
    );
    if (existing.isLogged) return;

    _openFor(
      diary,
      (context) => TakeMedicationPage(
        schedule,
        scheduledTime: time,
        scheduledDate: date,
        existingIntakeNotice: _noticeAbout(existing.unslotted, context),
      ),
    );
  }

  @override
  Future<bool> didPopRoute() async =>
      await _peopleKey.currentState
          ?.navigatorOf(context.read<Household>().shown.person)
          ?.maybePop() ??
      false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _regenerateNotifications();
      _drainPendingNotes();
    } else if (state == AppLifecycleState.paused) {
      _regenerateHomeWidget();
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppThemeProvider>();
    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final themes = context.read<AppThemeProvider>().buildThemeData(
              systemLight: _forceDefaultColors ? null : lightDynamic,
              systemDark: _forceDefaultColors ? null : darkDynamic,
            );
        return MaterialApp(
          title: 'Nikki',
          locale: context.watch<LocaleProvider>().locale,
          supportedLocales: context.watch<LocaleProvider>().supportedLocales,
          localizationsDelegates: const [
            FallbackMaterialLocalizationsDelegate(),
            FallbackCupertinoLocalizationsDelegate(),
            FallbackWidgetsLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: themes.theme,
          darkTheme: themes.darkTheme,
          themeMode: ThemeMode.system,
          builder: (context, _) => withMaterialUiTheme(
            scheme: Theme.of(context).colorScheme,
            child: PeopleStack(key: _peopleKey),
          ),
        );
      },
    );
  }
}
