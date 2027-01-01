import 'package:flutter/widgets.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/night_sky.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
extension Diary on BuildContext {
  Future<void> reloadDiary({Future<void> Function()? after}) async {
    final notes = readOrNull<ReminderNotesState>();
    final household = readOrNull<Household>();
    final supplies = read<SupplyItemProvider>();
    final bloodTests = read<BloodTestProvider>();
    final schedules = read<MedicationScheduleProvider>();
    final states = readOrNull<ScheduleStateProvider>();
    final measurements = read<MeasurementProvider>();
    final meals = read<MealProvider>();
    final intakes = read<MedicationIntakeProvider>();
    final symptoms = readOrNull<SymptomProvider>();
    final photos = readOrNull<PhotoProvider>();
    notes?.hold();
    try {
      await after?.call();
      await Future.wait([
        if (household != null)
          household.reload()
        else ...[
          supplies.fetchItems(),
          bloodTests.fetchBloodTests(),
          schedules.fetchSchedules(),
          if (states != null) states.fetchStates(),
          intakes.fetchIntakes(),
          if (symptoms != null) symptoms.fetchSymptoms(),
          measurements.fetchMeasurements(),
          meals.fetchMeals(),
          if (photos != null) photos.fetchPhotos(),
        ],
      ]);
    } finally {
      await notes?.release();
    }
  }

  Regimen regimenOf(MedicationSchedule schedule) => regimens(schedule);

  Regimen Function(MedicationSchedule schedule) get regimens =>
      readOrNull<ScheduleStateProvider>()?.regimenOf ?? Regimen.new;

  DoseHistory historyOf(MedicationSchedule schedule) => DoseHistory(
        regimenOf(schedule),
        read<MedicationIntakeProvider>()
            .getTakenIntakesDescForSchedule(schedule.id),
      );

  List<StockNotice> supplyNotices() {
    final supplies = read<SupplyItemProvider>();
    if (readOrNull<Household>() case final household?) {
      return [
        for (final notice in household.supplyNotices())
          if (supplies.partOf(notice.part.holder, notice.part.id)
              case final part?)
            StockNotice(
              part,
              isLow: notice.isLow,
              runsOutOn: notice.runsOutOn,
              dosesLeft: notice.dosesLeft,
            ),
      ];
    }
    return stockNotices(
      supplies.stock,
      [
        for (final schedule
            in readOrNull<MedicationScheduleProvider>()?.schedules ??
                const <MedicationSchedule>[])
          historyOf(schedule),
      ],
      readOrNull<PreferencesService>()?.stockLimits ?? const StockLimits(),
    );
  }

  List<StockNotice> watchSupplyNotices() {
    watchOrNull<Household>();
    watchOrNull<MedicationScheduleProvider>();
    watchOrNull<ScheduleStateProvider>();
    watchOrNull<MedicationIntakeProvider>();
    watchOrNull<PreferencesService>();
    watchOrNull<TodayProvider>();
    return watchOrNull<SupplyItemProvider>() == null
        ? const []
        : supplyNotices();
  }

  String? nameOfOtherTaking(int intakeId) {
    final supplies = readOrNull<SupplyItemProvider>();
    if (supplies == null) return null;
    final person = supplies.personTaking(intakeId);
    if (person == supplies.repository.person) return null;
    return readOrNull<Household>()?.personOf(person)?.localizedName;
  }

  int? get personShown => readOrNull<Household>()?.hasOthers ?? false
      ? read<SupplyItemProvider>().repository.person
      : null;

  NightSky watchNightSky() {
    watch<TodayProvider>();
    watch<PreferencesService>();
    watchOrNull<ScheduleStateProvider>();
    final schedules = watch<MedicationScheduleProvider>().schedules;
    final ids = {for (final schedule in schedules) schedule.id};
    return NightSky.of(
      schedules.map(historyOf),
      withoutSchedule: watch<MedicationIntakeProvider>()
          .takenIntakesSortedDesc
          .where((it) => !ids.contains(it.scheduleId)),
    );
  }

  T? watchOrNull<T>() {
    try {
      return Provider.of<T>(this);
    } on ProviderNotFoundException {
      return null;
    }
  }

  T? readOrNull<T>() {
    try {
      return Provider.of<T>(this, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }
}
