// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

//
//  ooo        ooooo
//  `88.       .888'
//   888b     d'888   .ooooo.  ooo. .oo.    .oooo.
//   8 Y88. .P  888  d88' `88b `888P"Y88b  `P  )88b
//   8  `888'   888  888   888  888   888   .oP"888
//   8    Y     888  888   888  888   888  d8(  888
//  o8o        o888o `Y8bod8P' o888o o888o `Y888""8o
//

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/course_provider.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/intake_time_provider.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/locale_provider.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:mona/theme/app_theme_controller.dart';
import 'package:provider/provider.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();

  final preferencesService = await PreferencesService.init();
  logicalDayStartMinutes = preferencesService.logicalDayStartMinutesRaw;

  if (Platform.isAndroid) {
    await FileStore.deleteCopies();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
      overlays: [SystemUiOverlay.top],
    ).then((_) {
      SystemChrome.setSystemUIOverlayStyle(
        SystemUiOverlayStyle.dark.copyWith(
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
        ),
      );
    });
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SupplyItemProvider()),
        ChangeNotifierProvider(create: (_) => MedicationIntakeProvider()),
        ChangeNotifierProvider(
            create: (_) =>
                MedicationScheduleProvider(preferences: preferencesService)),
        ChangeNotifierProvider(create: (_) => ScheduleStateProvider()),
        ChangeNotifierProvider(create: (_) => ReminderNotesState()),
        ChangeNotifierProvider(
            create: (context) =>
                IntakeTimeProvider(context.read<MedicationScheduleProvider>())),
        ChangeNotifierProvider(create: (_) => BloodTestProvider()),
        ChangeNotifierProvider(create: (_) => MeasurementProvider()),
        ChangeNotifierProvider(create: (_) => SymptomProvider()),
        ChangeNotifierProvider(create: (_) => MealProvider()),
        ChangeNotifierProvider(create: (_) => PhotoProvider()),
        ChangeNotifierProvider(
            lazy: false,
            create: (context) => LinkedAppProvider(
                onStored: () => Future.wait([
                      context.read<MeasurementProvider>().fetchMeasurements(),
                      context.read<MealProvider>().fetchMeals(),
                    ]))),
        ChangeNotifierProvider(create: (_) => FactProvider()),
        ChangeNotifierProvider(create: (_) => CourseProvider()),
        ChangeNotifierProvider(
            create: (_) => TodayProvider(dayStart: preferencesService)),
        ChangeNotifierProvider.value(value: preferencesService),
        ChangeNotifierProvider(
            create: (_) => AppThemeProvider(preferencesService)),
        ChangeNotifierProvider(
            create: (_) => LocaleProvider(preferencesService)),
        ChangeNotifierProvider(
            lazy: false,
            create: (_) => DailyBackup(BackupService(preferencesService))),
      ],
      child: const MonaApp(),
    ),
  );
}

//     .----.   @   @
//    / .-"-.`.  \v/
//    | | '\ \ \_/ )
//  ,-\ `-.' /.'  /
// '---`----'----'
