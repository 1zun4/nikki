// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileCopyrightText: 2026 Hexyliae
// SPDX-FileContributor: minipps
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/distribution.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/units_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/notification_service.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/update_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/settings/application_sites_page.dart';
import 'package:mona/ui/views/home/settings/compounds/compounds_page.dart';
import 'package:mona/ui/views/home/settings/data/data_management.dart';
import 'package:mona/ui/views/home/settings/facts_page.dart';
import 'package:mona/ui/views/home/settings/language_page.dart';
import 'package:mona/ui/views/home/settings/linked_apps/linked_apps_page.dart';
import 'package:mona/ui/views/home/settings/schedules/schedules_page.dart';
import 'package:mona/ui/views/home/settings/secret_settings_page.dart';
import 'package:mona/ui/views/home/settings/stock_limits_page.dart';
import 'package:mona/ui/views/home/settings/theme_page.dart';
import 'package:mona/ui/views/home/settings/time_on_hrt_page.dart';
import 'package:mona/ui/views/home/settings/units_page.dart';
import 'package:mona/ui/views/household/household_page.dart';
import 'package:mona/ui/views/symptoms/symptoms_page.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

const _reportBugUrl = 'https://github.com/1zun4/nikki/issues/new';
const _translateUrl = 'https://hosted.weblate.org/engage/mona/';
const _donateUrl = 'https://ko-fi.com/deliacheminot';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class _SettingsPageState extends State<SettingsPage>
    with WidgetsBindingObserver {
  bool _permissionGranted = true;
  bool _exactAlarmsGranted = true;
  late PreferencesService _preferencesService;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _preferencesService =
        Provider.of<PreferencesService>(context, listen: false);
    _checkPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermission();
    }
  }

  Future<void> _checkPermission() async {
    final granted = await NotificationService().hasPermission();
    final exactAlarmsGranted =
        await NotificationService().canScheduleExactAlarms();
    setState(() {
      _permissionGranted = granted;
      _exactAlarmsGranted = exactAlarmsGranted;
    });
  }

  Future<void> _toggleNotifications(bool value) async {
    if (value == true) {
      await NotificationService().requestNotificationPermission();
    }

    await _preferencesService.setNotificationsEnabled(value);
    await _checkPermission();
  }

  Future<void> _toggleAutoCheckUpdates(bool value) async {
    await _preferencesService.setAutoCheckUpdatesEnabled(value);
  }

  Future<void> _openUrl(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: contentInset, vertical: 8.0),
      child: Text(title),
    );
  }

  /// @agent claude-opus-5-6
  String _weekStartName(BuildContext context, int? weekday) => weekday == null
      ? t.weekStartByLanguage
      : Date(year: 2026, month: 6, day: weekday)
          .format(DateFormat.EEEE(context.intlLanguageTag));

  /// @agent claude-opus-5-6
  Future<void> _pickWeekStart(
    BuildContext context,
    PreferencesService preferences,
  ) =>
      showDialog<void>(
        context: context,
        builder: (dialog) => SimpleDialog(
          title: Text(t.weekStart),
          children: [
            for (final weekday in [
              null,
              DateTime.monday,
              DateTime.saturday,
              DateTime.sunday,
            ])
              ListTile(
                key: ValueKey('weekStart_$weekday'),
                title: Text(_weekStartName(context, weekday)),
                trailing: weekday == preferences.weekStart
                    ? const Icon(Symbols.check_rounded)
                    : null,
                onTap: () {
                  preferences.setWeekStart(weekday);
                  Navigator.of(dialog).pop();
                },
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final medicationScheduleProvider =
        context.watch<MedicationScheduleProvider>();
    final preferencesService = context.watch<PreferencesService>();

    if (medicationScheduleProvider.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(t.settingsTitle)),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.settingsTitle)),
      body: ListView(
        padding: pagePadding +
            EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        children: [
          _sectionHeader(t.schedulesAndNotifications),
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            children: [
              TappableListTile(
                key: const ValueKey('settingsSchedulesTile'),
                title: t.schedules,
                subtitle: medicationScheduleProvider.schedules.isEmpty
                    ? t.noSchedules
                    : t.schedulesCreated(
                        count: medicationScheduleProvider.schedules.length),
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (context) => SchedulesPage(),
                  ));
                },
              ),
              SwitchTile(
                title: t.enableNotifications,
                subtitle: t.enableNotificationsDescription,
                value: preferencesService.notificationsEnabled,
                onChanged: _toggleNotifications,
              ),
              if (preferencesService.notificationsEnabled &&
                  !_permissionGranted)
                TappableListTile(
                  leading: const Icon(Symbols.info_rounded),
                  title: t.notificationsDisabledTitle,
                  subtitle: t.clickToOpenSettings,
                  trailing: const Icon(Symbols.chevron_right_rounded),
                  onTap: () async {
                    await openAppSettings();
                  },
                ),
              if (preferencesService.notificationsEnabled &&
                  _permissionGranted &&
                  !_exactAlarmsGranted)
                TappableListTile(
                  leading: const Icon(Symbols.info_rounded),
                  title: t.exactRemindersDisabled,
                  subtitle: t.remindersDelayed,
                  trailing: const Icon(Symbols.chevron_right_rounded),
                  onTap: () async {
                    await openAppSettings();
                  },
                ),
            ],
          ),
          SizedBox(height: borderPadding),
          _sectionHeader(t.medicalSettings),
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            children: [
              TappableListTile(
                key: const ValueKey('settingsInjectionSitesTile'),
                title: t.applicationSites,
                subtitle: t.applicationSitesDescription,
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (context) => const ApplicationSitesPage()));
                },
              ),
              TappableListTile(
                title: t.units,
                subtitle:
                    '${preferencesService.estradiolUnit.localizedName} · ${preferencesService.testosteroneUnit.localizedName} · ${preferencesService.weightUnit.localizedName} · ${preferencesService.lengthUnit.localizedName}',
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (context) => UnitsPage()));
                },
              ),
              TappableListTile(
                key: const ValueKey('settingsStockLimitsTile'),
                title: t.stockLimits,
                subtitle: t.stockLimitsDescription,
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (context) => const StockLimitsPage()));
                },
              ),
              if (preferencesService.person == yourself)
                TappableListTile(
                  key: const ValueKey('settingsLinkedAppsTile'),
                  title: t.linkedApps,
                  subtitle: t.linkedAppsDescription,
                  trailing: const Icon(Symbols.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (context) => const LinkedAppsPage()));
                  },
                ),
              if (context.watchOrNull<Household>() != null)
                TappableListTile(
                  key: const ValueKey('settingsHouseholdTile'),
                  title: t.household,
                  subtitle: t.householdDescription,
                  trailing: const Icon(Symbols.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (context) => const HouseholdPage()));
                  },
                ),
              TappableListTile(
                key: const ValueKey('settingsStartOfDayTile'),
                title: t.startOfDay,
                subtitle: t.startOfDayDescription(
                  time: preferencesService.logicalDayStart.format(context),
                ),
                trailing: const Icon(Symbols.access_time_rounded),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: preferencesService.logicalDayStart,
                  );
                  if (picked != null) {
                    await preferencesService.setLogicalDayStart(picked);
                  }
                },
              ),
              TappableListTile(
                key: const ValueKey('settingsWeekStartTile'),
                title: t.weekStart,
                subtitle: _weekStartName(context, preferencesService.weekStart),
                trailing: const Icon(Symbols.calendar_view_week_rounded),
                onTap: () => _pickWeekStart(context, preferencesService),
              ),
              SwitchTile(
                title: t.LevelsCalibration,
                subtitle: t.LevelsCalibrationDescription,
                value: preferencesService.calibrationEnabled,
                onChanged: (value) =>
                    preferencesService.setCalibrationEnabled(value),
              ),
              TappableListTile(
                key: const ValueKey('settingsCompoundsTile'),
                title: t.compounds,
                subtitle: t.compoundsDescription,
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (context) => const CompoundsPage()));
                },
              ),
              TappableListTile(
                key: const ValueKey('settingsFactsTile'),
                title: t.facts,
                subtitle: t.factsDescription,
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (context) => const FactsPage()));
                },
              ),
            ],
          ),
          SizedBox(height: borderPadding),
          _sectionHeader(t.general),
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            children: [
              TappableListTile(
                title: t.language,
                subtitle: preferencesService.savedLanguageTag == null
                    ? t.languageFollowDevice
                    : (LanguagePage.nativeNameOf(
                            preferencesService.savedLanguageTag!) ??
                        preferencesService.savedLanguageTag!),
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (context) => LanguagePage()),
                  );
                },
              ),
              TappableListTile(
                title: t.theme,
                subtitle: t.themeCustomizeColors,
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (context) => const ThemePage()),
                  );
                },
              ),
              TappableListTile(
                key: const ValueKey('settingsSymptomsTile'),
                title: t.symptoms,
                subtitle: t.asksForSymptoms,
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (context) => const SymptomsPage()),
                  );
                },
              ),
              TappableListTile(
                title: t.HrtCounter,
                subtitle: t.HrtCounterDescription,
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (context) => const TimeOnHrtPage()),
                  );
                },
              ),
              SwitchTile(
                key: const ValueKey('settingsNightSkySwitch'),
                title: t.showsNightSky,
                subtitle: t.showsNightSkyHint,
                value: preferencesService.showsNightSky,
                onChanged: preferencesService.setShowsNightSky,
              ),
            ],
          ),
          if (isSelfUpdating) ...[
            SizedBox(height: borderPadding),
            _sectionHeader(t.updates),
            M3ESegmentedColumn(
              padding: EdgeInsets.zero,
              children: [
                SwitchTile(
                  title: t.autoUpdate,
                  subtitle: t.autoUpdateDescription,
                  value: preferencesService.autoCheckUpdatesEnabled,
                  onChanged: _toggleAutoCheckUpdates,
                ),
                TappableListTile(
                  title: t.checkForUpdates,
                  subtitle: t.checkForUpdatesDescription,
                  trailing: const Icon(Symbols.update_rounded),
                  onTap: () => UpdateService().checkForUpdates(context),
                ),
              ],
            ),
          ],
          SizedBox(height: borderPadding),
          _sectionHeader(t.dataManagement),
          const DataManagement(),
          SizedBox(height: borderPadding),
          _sectionHeader(t.getInvolved),
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            children: [
              TappableListTile(
                title: t.reportBug,
                subtitle: t.reportBugDescription,
                trailing: const Icon(Symbols.bug_report_rounded),
                onTap: () => _openUrl(_reportBugUrl),
              ),
              TappableListTile(
                title: t.translateApp,
                subtitle: t.translateAppDescription,
                trailing: const Icon(Symbols.translate_rounded),
                onTap: () => _openUrl(_translateUrl),
              ),
              TappableListTile(
                title: t.donate,
                subtitle: t.donateDescription,
                trailing: const Icon(Symbols.favorite_rounded),
                onTap: () => _openUrl(_donateUrl),
              ),
            ],
          ),
          const SizedBox(height: 32),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox.shrink();
              final info = snapshot.data!;
              return Center(
                child: GestureDetector(
                  onLongPress: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (context) => const SecretSettingsPage(),
                    ));
                  },
                  child: Text(
                    t.appVersion(version: info.version),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
