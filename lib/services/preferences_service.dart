// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileCopyrightText: 2026 Hexyliae
// SPDX-FileContributor: minipps
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/forecast.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/model/units.dart';
import 'package:mona/services/compound_store.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/person_settings.dart';
import 'package:mona/theme/custom_theme_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqlite_api.dart';

class PreferencesService extends ChangeNotifier {
  static const _notificationsEnabledKey = 'notifications_enabled';
  static const _languageTagKey = 'language_tag';
  static const _unitsTagKey = "units"; // TODO: deprecated, remove in future
  static const _estradiolUnitKey = "estradiol_unit";
  static const _testosteroneUnitKey = "testosterone_unit";
  static const _autoCheckUpdatesKey = 'auto_check_updates';
  static const placementsListKey = 'placements_list';
  static const _scheduleOrderKey = 'schedule_order';
  static const _placementSuggestionPerScheduleKey =
      'placement_suggestion_per_schedule';
  static const _hrtCounterEnabledKey = 'intake_counter_enabled';
  static const _hrtStartDateKey = 'hrt_start_date';
  static const _logicalDayStartMinutesKey = 'logical_day_start_minutes';
  static const weekStartKey = 'week_start';
  static const _slimeModeEnabledKey = 'slime_mode_enabled';
  static const _calibrationEnabledKey = 'calibration_enabled';
  static const weightUnitKey = 'weight_unit';
  static const lengthUnitKey = 'length_unit';
  static const heightCmKey = 'height_cm';
  static const goalWeightKgKey = 'goal_weight_kg';
  static const _goalStartKgKey = 'goal_start_kg';
  static const _navyFormulaKey = 'navy_formula';
  static const stockLimitsKey = 'stock_limits';
  static const _forecastPlanKey = 'forecast_plan';
  static const _symptomQuestionKey = 'symptom_question';
  static const _importAnswersKey = 'import_answers';
  static const _photosInBackupsKey = 'photos_in_backups';
  static const _photoScreenshotsKey = 'photo_screenshots';
  static const _nightSkyKey = 'night_sky';
  static const _overviewRowsKey = 'overview_rows';
  static const _shadedCompoundKey = 'shaded_compound';
  static const _doneLessonsKey = 'done_lessons';
  static const _lastLessonKey = 'last_lesson';

  static const bool defaultNotificationsEnabled = false;
  static const EstradiolUnit defaultEstradiolUnit = EstradiolUnit.pg_mL;
  static const TestosteroneUnit defaultTestosteroneUnit =
      TestosteroneUnit.ng_dL;
  static const bool defaultAutoCheckUpdates = false;
  static const bool defaultHrtCounterEnabled = true;
  static const bool defaultCalibrationEnabled = true;
  static const int defaultLogicalDayStartMinutes = 240;
  static const bool defaultSlimeModeEnabled = false;
  static const List<Placement> defaultPlacementsList = [
    PresetPlacement(PlacementPreset.left),
    PresetPlacement(PlacementPreset.right),
  ];
  static const bool defaultPlacementSuggestionPerSchedule = false;

  static const _customThemeEnabledKey = 'custom_theme_enabled';
  static const _customThemeSettingsKey = 'custom_theme_settings';
  static const bool defaultCustomThemeEnabled = false;

  static const _diaryKeys = {
    _estradiolUnitKey,
    _testosteroneUnitKey,
    placementsListKey,
    _scheduleOrderKey,
    _placementSuggestionPerScheduleKey,
    _hrtStartDateKey,
    _logicalDayStartMinutesKey,
    weekStartKey,
    _calibrationEnabledKey,
    weightUnitKey,
    lengthUnitKey,
    heightCmKey,
    goalWeightKgKey,
    _goalStartKgKey,
    _navyFormulaKey,
    stockLimitsKey,
    _forecastPlanKey,
    _symptomQuestionKey,
    _importAnswersKey,
    _photosInBackupsKey,
    _photoScreenshotsKey,
    _nightSkyKey,
    _overviewRowsKey,
    _shadedCompoundKey,
    _doneLessonsKey,
    _lastLessonKey,
  };

  static const _deviceKeys = <String, Type>{
    _notificationsEnabledKey: bool,
    _languageTagKey: String,
    _autoCheckUpdatesKey: bool,
    _hrtCounterEnabledKey: bool,
    _slimeModeEnabledKey: bool,
    _customThemeEnabledKey: bool,
    _customThemeSettingsKey: String,
  };

  late final SharedPreferences _prefs;
  final PersonSettings _settings;
  final CompoundStore _compounds;
  final List<PreferencesService> _household;
  late bool _givesDayStart = person == yourself;

  PreferencesService._(
      this._prefs, this._settings, this._compounds, this._household) {
    _household.add(this);
    setActiveCompounds(_compounds.allCompounds);
  }

  /// @agent claude-opus-5-6
  PreferencesService of(int person) =>
      _household.where((it) => it.person == person).firstOrNull ??
      PreferencesService._(
          _prefs, _settings.of(person), _compounds, _household);

  /// @agent claude-opus-5-6
  int get person => _settings.person;

  /// @agent claude-opus-5-6
  T inOwnDay<T>(T Function() body) =>
      withDayStart(logicalDayStartMinutesRaw, body);

  /// @agent claude-opus-5-6
  void applyDayStart() {
    for (final it in _household) {
      it._givesDayStart = it == this;
    }
    logicalDayStartMinutes = logicalDayStartMinutesRaw;
    notifyListeners();
  }

  /// @agent claude-opus-5-6
  void _notifyEverybody() {
    for (final it in [..._household]) {
      it.notifyListeners();
    }
  }

  @override
  void dispose() {
    _household.remove(this);
    super.dispose();
  }

  /// @agent claude-opus-5-6
  /// @agent gemini-4-neon
  Future<void> reload() async {
    await _settings.load();
    await _compounds.load();
    await _compounds.migrateLegacy(_prefs);
    setActiveCompounds(_compounds.allCompounds);
    logicalDayStartMinutes =
        (_household.where((it) => it._givesDayStart).firstOrNull ?? this)
            .logicalDayStartMinutesRaw;
    _notifyEverybody();
  }

  /// @agent claude-opus-5-6
  /// @agent gemini-4-neon
  Map<String, Object> get deviceSettings => {
        for (final key in _deviceKeys.keys)
          if (_prefs.get(key) case final value?) key: value,
      };

  /// @agent claude-opus-5-6
  /// @agent gemini-4-neon
  Future<void> setDeviceSettings(Map<String, Object?> settings) async {
    for (final MapEntry(key: key, value: type) in _deviceKeys.entries) {
      await switch (settings[key]) {
        final bool value when type == bool => _prefs.setBool(key, value),
        final String value when type == String => _prefs.setString(key, value),
        _ => _prefs.remove(key),
      };
    }
    _notifyEverybody();
  }

  /// @agent claude-opus-5-6
  static Map<String, String> settingsToImport({
    int? weekStart,
    WeightUnit? weightUnit,
    LengthUnit? lengthUnit,
    Map<String, int>? stockLimits,
    double? heightCm,
    double? goalWeightKg,
  }) =>
      {
        if (weekStart != null) weekStartKey: '$weekStart',
        if (weightUnit != null) weightUnitKey: '${weightUnit.index}',
        if (lengthUnit != null) lengthUnitKey: '${lengthUnit.index}',
        if (stockLimits != null) stockLimitsKey: jsonEncode(stockLimits),
        if (heightCm != null) heightCmKey: '$heightCm',
        if (goalWeightKg != null) goalWeightKgKey: '$goalWeightKg',
      };

  /// @agent claude-opus-5-6
  Map<String, String> importAnswers(String source) =>
      switch (_settings.getString('$_importAnswersKey/$source')) {
        final raw? => Map<String, String>.from(jsonDecode(raw) as Map),
        null => const {},
      };

  /// @agent claude-opus-5-6
  void batchSaveImportAnswers(
          Batch batch, String source, Map<String, String> answers) =>
      _settings.batchSet(
          batch, '$_importAnswersKey/$source', jsonEncode(answers));

  /// @agent claude-opus-5-6
  void batchSaveImportedSettings(
    Batch batch, {
    required int person,
    required Map<String, String> settings,
    required Iterable<Placement> placements,
  }) {
    final theirs = _settings.of(person);
    if (settings[goalWeightKgKey] case final goal?
        when goal != theirs.getString(goalWeightKgKey)) {
      theirs.batchRemove(batch, _goalStartKgKey);
    }
    for (final MapEntry(:key, :value) in settings.entries) {
      theirs.batchSet(batch, key, value);
    }
    final own = switch (theirs.getString(placementsListKey)) {
      final raw? => placementsFromJson(raw),
      null => const <Placement>[],
    };
    final merged = {...own, ...placements};
    if (merged.length > own.length) {
      theirs.batchSet(batch, placementsListKey, placementsToJson(merged));
    }
  }

  /// @agent gemini-4-neon
  /// @agent claude-opus-5-6
  void batchSaveImported(
    Batch batch, {
    required Iterable<Molecule> molecules,
    Iterable<({Molecule molecule, List<CompoundPart> parts})> blends = const [],
    Date? hrtStart,
    bool updateHrtStart = false,
    TimeOfDay? dayStart,
  }) {
    _compounds.batchSaveImported(batch, molecules);
    _compounds.batchSaveBlends(batch, blends);

    if (updateHrtStart) {
      if (hrtStart == null) {
        _settings.batchRemove(batch, _hrtStartDateKey);
      } else {
        _settings.batchSet(batch, _hrtStartDateKey, hrtStart.toString());
      }
    }

    if (dayStart != null) {
      _settings.batchSet(
        batch,
        _logicalDayStartMinutesKey,
        '${dayStart.hour * 60 + dayStart.minute}',
      );
    }
  }

  bool get customThemeEnabled =>
      _prefs.getBool(_customThemeEnabledKey) ?? defaultCustomThemeEnabled;

  Future<void> setCustomThemeEnabled(bool isEnabled) async {
    await _prefs.setBool(_customThemeEnabledKey, isEnabled);
    _notifyEverybody();
  }

  CustomThemeSettings get customTheme {
    final jsonString = _prefs.getString(_customThemeSettingsKey);
    if (jsonString == null || jsonString.isEmpty) {
      return const CustomThemeSettings();
    }
    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is! Map<String, dynamic>) {
        return const CustomThemeSettings();
      }
      return CustomThemeSettings.fromJson(decoded);
    } catch (_) {
      return const CustomThemeSettings();
    }
  }

  Future<void> setCustomTheme(CustomThemeSettings value) async {
    await _prefs.setString(
      _customThemeSettingsKey,
      jsonEncode(value.toJson()),
    );
    _notifyEverybody();
  }

  bool get autoCheckUpdatesEnabled =>
      _prefs.getBool(_autoCheckUpdatesKey) ?? defaultAutoCheckUpdates;

  Future<void> setAutoCheckUpdatesEnabled(bool isEnabled) async {
    await _prefs.setBool(_autoCheckUpdatesKey, isEnabled);
    _notifyEverybody();
  }

  bool get notificationsEnabled =>
      _prefs.getBool(_notificationsEnabledKey) ?? defaultNotificationsEnabled;

  String? get savedLanguageTag {
    final tag = _prefs.getString(_languageTagKey);
    if (tag == null || tag.isEmpty) return null;
    return tag;
  }

  Future<void> setNotificationsEnabled(bool isEnabled) async {
    await _prefs.setBool(_notificationsEnabledKey, isEnabled);
    _notifyEverybody();
  }

  Future<void> setSavedLanguageTag(String? code) async {
    if (code == null || code.isEmpty) {
      await _prefs.remove(_languageTagKey);
    } else {
      await _prefs.setString(_languageTagKey, code);
    }
    _notifyEverybody();
  }

  EstradiolUnit get estradiolUnit => EstradiolUnit.values[
      _settings.getInt(_estradiolUnitKey) ?? defaultEstradiolUnit.index];
  TestosteroneUnit get testosteroneUnit => TestosteroneUnit.values[
      _settings.getInt(_testosteroneUnitKey) ?? defaultTestosteroneUnit.index];

  Future<void> setEstradiolUnit(EstradiolUnit unit) async {
    await _settings.setInt(_estradiolUnitKey, unit.index);
    notifyListeners();
  }

  Future<void> setTestosteroneUnit(TestosteroneUnit unit) async {
    await _settings.setInt(_testosteroneUnitKey, unit.index);
    notifyListeners();
  }

  List<Molecule> get customMolecules =>
      [for (final compound in _compounds.ownCompounds) compound.toMolecule()];

  /// @agent gemini-4-neon
  List<Molecule> get allMolecules =>
      [for (final compound in _compounds.allCompounds) compound.toMolecule()];

  /// @agent gemini-4-neon
  List<Compound> get allCompounds => _compounds.allCompounds;

  /// @agent gemini-4-neon
  List<Compound> get ownCompounds => _compounds.ownCompounds;

  /// @agent gemini-4-neon
  Compound? compoundFor(Molecule molecule) =>
      _compounds.byKey(molecule.normalizedName);

  /// @agent claude-opus-5-6
  Compound compoundOf(Molecule molecule) =>
      compoundFor(molecule) ?? Compound.fromMolecule(molecule);

  /// @agent gemini-4-neon
  Compound? compoundByKey(String key) => _compounds.byKey(key);

  /// @agent gemini-4-neon
  Compound? compoundByName(String name) => _compounds.byDisplayName(name);

  /// @agent gemini-4-neon
  Future<bool> isCompoundInUse(String key) => _compounds.isInUse(key);

  /// @agent gemini-4-neon
  Future<void> saveCompound(Compound compound) async {
    await _compounds.save(compound);
    setActiveCompounds(_compounds.allCompounds);
    _notifyEverybody();
  }

  /// @agent gemini-4-neon
  Future<void> setCompoundDisplayUnit(
    Molecule molecule,
    DoseUnit unit,
  ) async {
    if (molecule.massUnit != 'mg') return;
    final existing = _compounds.byKey(molecule.normalizedName) ??
        Compound.fromMolecule(molecule);
    if (existing.rawUnit != 'mg') return;
    if (unit == DoseUnit.iu && !supportsVitaminDIu(existing.key)) return;
    if (unit == DoseUnit.pieces) return;
    await _compounds.save(existing.copyWith(displayUnit: unit));
    setActiveCompounds(_compounds.allCompounds);
    _notifyEverybody();
  }

  /// @agent claude-opus-5-6
  Future<void> rememberShares(
    Molecule molecule,
    List<CompoundPart> parts,
  ) async {
    final blend = _compounds.byKey(molecule.normalizedName);
    if (blend != null && blend.lacksSharesOf(parts)) {
      await saveCompound(blend.copyWith(parts: parts));
    }
  }

  /// @agent claude-opus-5-6
  Future<void> setHalfLife(
    Molecule molecule,
    Decimal? hours, {
    Ester? ester,
  }) {
    final compound = _compounds.byKey(molecule.normalizedName) ??
        Compound.fromMolecule(molecule);
    return saveCompound(ester == null
        ? compound.copyWith(
            halfLifeHours: hours,
            clearHalfLifeHours: hours == null,
          )
        : compound.copyWith(halfLivesOfEsters: {
            for (final MapEntry(:key, :value)
                in compound.halfLivesOfEsters.entries)
              if (key != ester) key: value,
            if (hours != null) ester: hours,
          }));
  }

  Future<void> addCustomMolecule(Molecule molecule) async {
    if (_compounds.byKey(molecule.normalizedName) != null) {
      return;
    }

    await _compounds.save(Compound.fromMolecule(molecule));
    setActiveCompounds(_compounds.allCompounds);
    _notifyEverybody();
  }

  Future<void> removeCustomMolecule(String name) async {
    await _compounds.delete(name);
    setActiveCompounds(_compounds.allCompounds);
    _notifyEverybody();
  }

  List<Placement> get placementsList {
    final jsonString = _settings.getString(placementsListKey);
    if (jsonString == null) return defaultPlacementsList;

    return placementsFromJson(jsonString);
  }

  Future<void> setPlacementsList(List<Placement> placements) async {
    final jsonString = jsonEncode(placements.map((p) => p.toMap()).toList());
    final write = _settings.setString(placementsListKey, jsonString);
    notifyListeners(); // before await to avoid ui showing old state
    await write;
  }

  /// @agent claude-opus-5-6
  static Future<List<Placement>> storedPlacements(
    DatabaseExecutor db, {
    int person = yourself,
  }) async {
    final settings = PersonSettings(db, person: person);
    await settings.load();
    final json = settings.getString(placementsListKey);
    return json == null ? defaultPlacementsList : placementsFromJson(json);
  }

  /// @agent claude-opus-5-6
  static Future<void> addStoredPlacements(
    DatabaseExecutor db,
    Iterable<Placement> placements, {
    required int person,
  }) async {
    final settings = PersonSettings(db, person: person);
    await settings.load();
    final json = settings.getString(placementsListKey);
    final own = json == null ? const <Placement>[] : placementsFromJson(json);
    final all = {...own, ...placements};
    if (all.length > own.length) {
      await settings.setString(placementsListKey, placementsToJson(all));
    }
  }

  bool get hasOwnPlacements => _settings.containsKey(placementsListKey);

  /// @agent claude-opus-5-6
  void batchSetPlacementsList(Batch batch, List<Placement> placements) =>
      _settings.batchSet(
          batch, placementsListKey, placementsToJson(placements));

  /// @agent claude-opus-5-6
  Future<void> addPlacements(Iterable<Placement> placements) async {
    final own = hasOwnPlacements ? placementsList : const <Placement>[];
    final all = {...own, ...placements};
    if (all.length > own.length) await setPlacementsList([...all]);
  }

  List<int> get scheduleOrder {
    final jsonString = _settings.getString(_scheduleOrderKey);
    if (jsonString == null) return [];

    final List<dynamic> decoded = jsonDecode(jsonString);
    return decoded.cast<int>();
  }

  Future<void> setScheduleOrder(List<int> order) async {
    final jsonString = jsonEncode(order);
    final write = _settings.setString(_scheduleOrderKey, jsonString);
    notifyListeners(); // before await to avoid ui showing old state
    await write;
  }

  bool get placementSuggestionPerSchedule =>
      _settings.getBool(_placementSuggestionPerScheduleKey) ??
      defaultPlacementSuggestionPerSchedule;

  Future<void> setPlacementSuggestionPerSchedule(bool isEnabled) async {
    await _settings.setBool(_placementSuggestionPerScheduleKey, isEnabled);
    notifyListeners();
  }

  bool get hrtCounterEnabled =>
      _prefs.getBool(_hrtCounterEnabledKey) ?? defaultHrtCounterEnabled;

  Future<void> setHrtCounterEnabled(bool isEnabled) async {
    await _prefs.setBool(_hrtCounterEnabledKey, isEnabled);
    _notifyEverybody();
  }

  Date? get hrtStartDate {
    final value = _settings.getString(_hrtStartDateKey);
    return value == null ? null : Date.fromString(value);
  }

  Future<void> setHrtStartDate(Date? date) async {
    if (date == null) {
      await _settings.remove(_hrtStartDateKey);
    } else {
      await _settings.setString(_hrtStartDateKey, date.toString());
    }
    notifyListeners();
  }

  bool get calibrationEnabled =>
      _settings.getBool(_calibrationEnabledKey) ?? defaultCalibrationEnabled;

  Future<void> setCalibrationEnabled(bool isEnabled) async {
    await _settings.setBool(_calibrationEnabledKey, isEnabled);
    notifyListeners();
  }

  bool get slimeModeEnabled =>
      _prefs.getBool(_slimeModeEnabledKey) ?? defaultSlimeModeEnabled;

  Future<void> setSlimeModeEnabled(bool isEnabled) async {
    await _prefs.setBool(_slimeModeEnabledKey, isEnabled);
    _notifyEverybody();
  }

  int get logicalDayStartMinutesRaw =>
      _settings.getInt(_logicalDayStartMinutesKey) ??
      defaultLogicalDayStartMinutes;

  TimeOfDay get logicalDayStart {
    final minutes = logicalDayStartMinutesRaw;
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  Future<void> setLogicalDayStart(TimeOfDay time) async {
    final minutes = time.hour * 60 + time.minute;
    await _settings.setInt(_logicalDayStartMinutesKey, minutes);
    if (_givesDayStart) {
      logicalDayStartMinutes = minutes; // keep the Date global in sync
    }
    notifyListeners();
  }

  /// @agent claude-opus-5-6
  int? get weekStart => switch (_settings.getInt(weekStartKey)) {
        final day? when day >= DateTime.monday && day <= DateTime.sunday => day,
        _ => null,
      };

  /// @agent claude-opus-5-6
  Future<void> setWeekStart(int? weekday) async {
    if (weekday == null) {
      await _settings.remove(weekStartKey);
    } else {
      await _settings.setInt(weekStartKey, weekday);
    }
    notifyListeners();
  }

  /// @agent gemini-4-neon
  WeightUnit get weightUnit {
    final index = _settings.getInt(weightUnitKey);
    if (index == null || index < 0 || index >= WeightUnit.values.length) {
      return WeightUnit.kg;
    }
    return WeightUnit.values[index];
  }

  /// @agent gemini-4-neon
  Future<void> setWeightUnit(WeightUnit unit) async {
    await _settings.setInt(weightUnitKey, unit.index);
    notifyListeners();
  }

  /// @agent gemini-4-neon
  LengthUnit get lengthUnit {
    final index = _settings.getInt(lengthUnitKey);
    if (index == null || index < 0 || index >= LengthUnit.values.length) {
      return LengthUnit.cm;
    }
    return LengthUnit.values[index];
  }

  /// @agent gemini-4-neon
  Future<void> setLengthUnit(LengthUnit unit) async {
    await _settings.setInt(lengthUnitKey, unit.index);
    notifyListeners();
  }

  /// @agent gemini-4-neon
  double? get heightCm {
    final raw = _settings.getString(heightCmKey);
    if (raw == null) return null;
    final value = double.tryParse(raw);
    return value != null && value.isFinite && value > 0 ? value : null;
  }

  /// @agent gemini-4-neon
  Future<void> setHeightCm(double? cm) async {
    if (cm == null) {
      await _settings.remove(heightCmKey);
    } else {
      await _settings.setString(heightCmKey, cm.toString());
    }
    notifyListeners();
  }

  /// @agent gemini-4-neon
  double? get goalWeightKg {
    final raw = _settings.getString(goalWeightKgKey);
    if (raw == null) return null;
    final value = double.tryParse(raw);
    return value != null && value.isFinite && value > 0 ? value : null;
  }

  /// @agent gemini-4-neon
  double? get goalStartKg {
    final raw = _settings.getString(_goalStartKgKey);
    if (raw == null) return null;
    final value = double.tryParse(raw);
    return value != null && value.isFinite && value > 0 ? value : null;
  }

  /// @agent gemini-4-neon
  Future<void> setGoalWeightKg(double? kg, {double? startKg}) async {
    if (kg == null) {
      await _settings.remove(goalWeightKgKey);
      await _settings.remove(_goalStartKgKey);
    } else {
      await _settings.setString(goalWeightKgKey, kg.toString());
      if (startKg != null && startKg.isFinite && startKg > 0) {
        await _settings.setString(_goalStartKgKey, startKg.toString());
      } else {
        await _settings.remove(_goalStartKgKey);
      }
    }
    notifyListeners();
  }

  /// @agent gemini-4-neon
  NavyFormulaChoice get navyFormula {
    final index = _settings.getInt(_navyFormulaKey);
    if (index == null ||
        index < 0 ||
        index >= NavyFormulaChoice.values.length) {
      return NavyFormulaChoice.both;
    }
    return NavyFormulaChoice.values[index];
  }

  /// @agent gemini-4-neon
  Future<void> setNavyFormula(NavyFormulaChoice choice) async {
    final write = _settings.setInt(_navyFormulaKey, choice.index);
    notifyListeners();
    await write;
  }

  /// @agent claude-opus-5-6
  bool get photosInBackups => _settings.getBool(_photosInBackupsKey) ?? false;

  /// @agent claude-opus-5-6
  Future<void> setPhotosInBackups(bool isOn) async {
    await _settings.setBool(_photosInBackupsKey, isOn);
    notifyListeners();
  }

  /// @agent claude-opus-5-6
  static Set<int> peopleWithPhotosInBackups(
    Iterable<Map<String, Object?>> settings,
  ) =>
      {
        for (final row in settings)
          if (row
              case {
                'key': _photosInBackupsKey,
                'value': 'true',
                'person': final int person,
              })
            person,
      };

  /// @agent claude-opus-5-6
  bool get allowsPhotoScreenshots =>
      _settings.getBool(_photoScreenshotsKey) ?? false;

  /// @agent claude-opus-5-6
  Future<void> setAllowsPhotoScreenshots(bool isOn) async {
    await _settings.setBool(_photoScreenshotsKey, isOn);
    notifyListeners();
  }

  /// @agent claude-opus-5-6
  StockLimits get stockLimits =>
      StockLimits.parse(_settings.of(yourself).getString(stockLimitsKey));

  /// @agent claude-opus-5-6
  Future<void> setStockLimits(StockLimits limits) async {
    if (limits == stockLimits) return;
    await _settings.of(yourself).setString(stockLimitsKey, '$limits');
    _notifyEverybody();
  }

  ForecastPlan? get forecastPlan {
    final raw = _settings.getString(_forecastPlanKey);
    return raw == null ? null : ForecastPlan.parse(raw);
  }

  /// @agent claude-opus-5-6
  Future<void> setForecastPlan(ForecastPlan? plan) async {
    if (plan == null) {
      await _settings.remove(_forecastPlanKey);
    } else {
      await _settings.setString(_forecastPlanKey, plan.toJson());
    }
    notifyListeners();
  }

  /// @agent claude-opus-5-6
  List<String>? get overviewRows {
    final raw = _settings.getString(_overviewRowsKey);
    return raw == null ? null : (jsonDecode(raw) as List).cast<String>();
  }

  /// @agent claude-opus-5-6
  Future<void> setOverviewRows(List<String>? rows) async {
    final write = rows == null
        ? _settings.remove(_overviewRowsKey)
        : _settings.setString(_overviewRowsKey, jsonEncode(rows));
    notifyListeners();
    await write;
  }

  /// @agent claude-opus-5-6
  Set<String> get doneLessons {
    final raw = _settings.getString(_doneLessonsKey);
    return raw == null ? {} : (jsonDecode(raw) as List).cast<String>().toSet();
  }

  /// @agent claude-opus-5-6
  Future<void> setLessonDone(String lesson, {required bool isDone}) async {
    final done = doneLessons;
    final write = _settings.setString(
      _doneLessonsKey,
      jsonEncode([
        ...done.where((it) => it != lesson),
        if (isDone) lesson,
      ]),
    );
    notifyListeners();
    await write;
  }

  /// @agent claude-opus-5-6
  String? get lastLesson => _settings.getString(_lastLessonKey);

  /// @agent claude-opus-5-6
  Future<void> setLastLesson(String lesson) async {
    final write = _settings.setString(_lastLessonKey, lesson);
    notifyListeners();
    await write;
  }

  /// @agent claude-opus-5-6
  String? get shadedCompound => _settings.getString(_shadedCompoundKey);

  /// @agent claude-opus-5-6
  Future<void> setShadedCompound(String? compound) async {
    final write = compound == null
        ? _settings.remove(_shadedCompoundKey)
        : _settings.setString(_shadedCompoundKey, compound);
    notifyListeners();
    await write;
  }

  /// @agent claude-opus-5-6
  bool get asksForSymptoms => _settings.getBool(_symptomQuestionKey) ?? true;

  /// @agent claude-opus-5-6
  Future<void> setAsksForSymptoms(bool isEnabled) async {
    final write = _settings.setBool(_symptomQuestionKey, isEnabled);
    notifyListeners();
    await write;
  }

  /// @agent claude-opus-5-6
  bool get showsNightSky => _settings.getBool(_nightSkyKey) ?? true;

  /// @agent claude-opus-5-6
  Future<void> setShowsNightSky(bool isEnabled) async {
    final write = _settings.setBool(_nightSkyKey, isEnabled);
    notifyListeners();
    await write;
  }

  /// @agent gemini-4-neon
  static Future<PreferencesService> init() async {
    final prefs = await SharedPreferences.getInstance();
    await _migrateLegacyUnits(prefs);
    if (prefs.getInt(_logicalDayStartMinutesKey) case final minutes?) {
      logicalDayStartMinutes = minutes;
    }
    final db = await AppDatabase.getInstance().database;
    final settings = PersonSettings(db);
    await settings.load();
    await settings.takeOver(prefs, _diaryKeys);
    final compounds = CompoundStore(db);
    await compounds.load();
    await compounds.migrateLegacy(prefs);
    final service = PreferencesService._(prefs, settings, compounds, []);
    logicalDayStartMinutes = service.logicalDayStartMinutesRaw;
    return service;
  }

  // TODO: remove in later release
  static Future<void> _migrateLegacyUnits(SharedPreferences prefs) async {
    final legacy = prefs.getInt(_unitsTagKey);
    if (legacy == null) return;

    final units = Units.values[legacy];
    if (!prefs.containsKey(_estradiolUnitKey)) {
      await prefs.setInt(_estradiolUnitKey, units.estradiol.index);
    }
    if (!prefs.containsKey(_testosteroneUnitKey)) {
      await prefs.setInt(_testosteroneUnitKey, units.testosterone.index);
    }
    await prefs.remove(_unitsTagKey);
  }
}
