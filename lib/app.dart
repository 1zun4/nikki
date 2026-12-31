// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Robin Hirst "RobinHirst11"
// SPDX-FileContributor: Lesley Caramella "vani11agirl"
// SPDX-FileContributor: minipps
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:clock/clock.dart';
import 'package:dynamic_system_colors/dynamic_system_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/controllers/notification_planner.dart';
import 'package:mona/controllers/notification_scheduler.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/fallback_localizations.dart';
import 'package:mona/i18n/locale_provider.dart';
import 'package:mona/services/home_widget_service.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:mona/theme/app_theme_controller.dart';
import 'package:mona/theme/material_ui_theme.dart';
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:provider/provider.dart';
import 'ui/views/main_page.dart';

const bool _forceDefaultColors = bool.fromEnvironment(
    'SCREENSHOT_DEFAULT_COLORS'); // avoid dynamic colors when generating store screenshots

class MonaApp extends StatefulWidget {
  const MonaApp({super.key});

  @override
  State<MonaApp> createState() => _MonaAppState();
}

class _MonaAppState extends State<MonaApp> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  String? _lastTimeZone;
  NotificationPayload? _pendingLaunchTap;
  late MedicationScheduleProvider _medicationScheduleProvider;
  late ScheduleStateProvider _scheduleStateProvider;
  late MedicationIntakeProvider _medicationIntakeProvider;
  late SupplyItemProvider _supplyItemProvider;
  late PreferencesService _preferencesService;
  late LocaleProvider _localeProvider;
  late ReminderNotesState _reminderNotesState;
  late NotificationScheduler _notificationScheduler;
  final HomeWidgetService _homeWidgetService = HomeWidgetService();
  bool _initialized = false;
  bool _drainingNotes = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastTimeZone = clock.now().timeZoneOffset.toString();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await NotificationService().initialize(
        onTap: _handleNotificationTap,
        onJustTaken: _handleNotificationJustTaken,
      );
      if (!mounted) return;
      _medicationScheduleProvider = context.read<MedicationScheduleProvider>();
      _scheduleStateProvider = context.read<ScheduleStateProvider>();
      _medicationIntakeProvider = context.read<MedicationIntakeProvider>();
      _supplyItemProvider = context.read<SupplyItemProvider>();
      _preferencesService = context.read<PreferencesService>();
      _localeProvider = context.read<LocaleProvider>();
      _reminderNotesState = context.read<ReminderNotesState>();
      _notificationScheduler = NotificationScheduler(
        NotificationPlanner(
            _medicationIntakeProvider, _medicationScheduleProvider),
        _preferencesService,
        scheduleStateProvider: _scheduleStateProvider,
      );
      _initialized = true;

      _medicationScheduleProvider.addListener(_regenerateNotifications);
      _scheduleStateProvider.addListener(_regenerateNotifications);
      _medicationIntakeProvider.addListener(_regenerateNotifications);
      _preferencesService.addListener(_regenerateNotifications);
      _regenerateNotifications();

      _medicationIntakeProvider.addListener(_regenerateHomeWidget);
      _localeProvider.addListener(_regenerateHomeWidget);
      _preferencesService.addListener(_regenerateHomeWidget);
      _regenerateHomeWidget();

      _medicationScheduleProvider.addListener(_onDataReady);
      _medicationIntakeProvider.addListener(_onDataReady);
      _supplyItemProvider.addListener(_onDataReady);
      _pendingLaunchTap = await NotificationService().getAppLaunchTap();
      _onDataReady();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_initialized) {
      _medicationScheduleProvider.removeListener(_regenerateNotifications);
      _scheduleStateProvider.removeListener(_regenerateNotifications);
      _medicationIntakeProvider.removeListener(_regenerateNotifications);
      _preferencesService.removeListener(_regenerateNotifications);
      _medicationIntakeProvider.removeListener(_regenerateHomeWidget);
      _localeProvider.removeListener(_regenerateHomeWidget);
      _preferencesService.removeListener(_regenerateHomeWidget);
      _medicationScheduleProvider.removeListener(_onDataReady);
      _medicationIntakeProvider.removeListener(_onDataReady);
      _supplyItemProvider.removeListener(_onDataReady);
    }
    super.dispose();
  }

  void _regenerateNotifications() {
    if (!_initialized || !mounted) return;

    final locale = context.read<LocaleProvider>().locale;
    _notificationScheduler.regenerateAll(locale.intlLanguageTag);
  }

  void _regenerateHomeWidget() {
    if (!_initialized || !mounted) return;

    _homeWidgetService.sync(
      _medicationIntakeProvider,
      _localeProvider,
      hrtStartDate: _preferencesService.hrtStartDate,
    );
  }

  void _onDataReady() {
    if (!_initialized || !mounted) return;
    if (_medicationScheduleProvider.isLoading ||
        _medicationIntakeProvider.isLoading ||
        _supplyItemProvider.isLoading) {
      return;
    }
    _drainPendingNotes();
    _routeLaunchTap();
  }

  Future<void> _drainPendingNotes() async {
    if (!_initialized || !mounted || _drainingNotes) return;
    if (_medicationScheduleProvider.isLoading ||
        _medicationIntakeProvider.isLoading ||
        _supplyItemProvider.isLoading) {
      return;
    }
    _drainingNotes = true;
    try {
      final result = await drainReminderNotes(
        scheduleProvider: _medicationScheduleProvider,
        intakeManager: MedicationIntakeManager(
          _medicationIntakeProvider,
          _supplyItemProvider,
          _preferencesService,
        ),
      );
      if (!mounted) return;
      if (result.loggedCount > 0) {
        _regenerateNotifications();
        _regenerateHomeWidget();
      }
      if (result.needsForm.isNotEmpty) {
        final item = result.needsForm.first;
        _navigatorKey.currentState?.push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => TakeMedicationPage(
              item.schedule,
              scheduledTime: item.time,
              scheduledDate: item.date,
            ),
          ),
        );
      }
    } finally {
      _drainingNotes = false;
      if (mounted) _reminderNotesState.markReady();
    }
  }

  Future<void> _handleNotificationJustTaken(NotificationPayload payload) async {
    if (!_initialized || !mounted) return;
    final notificationId = payload.notificationId;
    if (notificationId != null) NotificationService().cancel(notificationId);

    final schedule =
        _medicationScheduleProvider.getScheduleById(payload.scheduleId);
    if (schedule == null) return;

    final date = payload.scheduledTime.toDate;
    final time = schedule.scheduling is DailySchedule
        ? TimeOfDay.fromDateTime(payload.scheduledTime)
        : null;
    final manager = MedicationIntakeManager(
      _medicationIntakeProvider,
      _supplyItemProvider,
      _preferencesService,
    );
    final result = await manager.quickTake(
      schedule: schedule,
      scheduledDate: date,
      scheduledTime: time,
      takenDateTime: clock.now().toUtc(),
    );
    if (!mounted) return;
    if (result is QuickTakeNeedsForm) {
      _navigatorKey.currentState?.push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => TakeMedicationPage(
            schedule,
            scheduledTime: time,
            scheduledDate: date,
          ),
        ),
      );
    } else if (result is QuickTakeLogged) {
      _regenerateNotifications();
      _regenerateHomeWidget();
    }
  }

  void _routeLaunchTap() {
    final tap = _pendingLaunchTap;
    if (tap == null || !_initialized || !mounted) return;
    if (_medicationScheduleProvider.isLoading ||
        _medicationIntakeProvider.isLoading) {
      return;
    }

    _pendingLaunchTap = null;
    _handleNotificationTap(tap);
  }

  void _handleNotificationTap(NotificationPayload payload) {
    if (!_initialized || !mounted) return;

    final notificationId = payload.notificationId;
    if (notificationId != null) NotificationService().cancel(notificationId);

    final schedule =
        _medicationScheduleProvider.getScheduleById(payload.scheduleId);
    if (schedule == null) return;

    final date = payload.scheduledTime.toDate;
    final time = schedule.scheduling is DailySchedule
        ? TimeOfDay.fromDateTime(payload.scheduledTime)
        : null;
    if (_medicationIntakeProvider
        .getIntakesForSchedulePlannedOn(schedule.id, date)
        .any((intake) => intake.scheduledTime == time)) {
      return;
    }

    _navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => TakeMedicationPage(schedule,
            scheduledTime: time, scheduledDate: date),
      ),
    );
  }

  void _checkTimezoneChange() {
    final currentTimezone = clock.now().timeZoneOffset.toString();
    if (_lastTimeZone != currentTimezone) {
      _lastTimeZone = currentTimezone;
      _regenerateNotifications();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkTimezoneChange();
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
          navigatorKey: _navigatorKey,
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
          builder: (context, child) => withMaterialUiTheme(
            scheme: Theme.of(context).colorScheme,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const MainPage(),
        );
      },
    );
  }
}
