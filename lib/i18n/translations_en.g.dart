///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import

part of 'translations.g.dart';

// Path: <root>
typedef TranslationsEn = Translations; // ignore: unused_element

class Translations with BaseTranslations<AppLocale, Translations> {
  /// Returns the current translations of the given [context].
  ///
  /// Usage:
  /// final t = Translations.of(context);
  static Translations of(BuildContext context) =>
      InheritedLocaleData.of<AppLocale, Translations>(context).translations;

  /// You can call this constructor and build your own translation instance of this locale.
  /// Constructing via the enum [AppLocale.build] is preferred.
  Translations(
      {Map<String, Node>? overrides,
      PluralResolver? cardinalResolver,
      PluralResolver? ordinalResolver,
      TranslationMetadata<AppLocale, Translations>? meta})
      : assert(overrides == null,
            'Set "translation_overrides: true" in order to enable this feature.'),
        $meta = meta ??
            TranslationMetadata(
              locale: AppLocale.en,
              overrides: overrides ?? {},
              cardinalResolver: cardinalResolver,
              ordinalResolver: ordinalResolver,
            ) {
    $meta.setFlatMapFunction(_flatMapFunction);
  }

  /// Metadata for the translations of <en>.
  @override
  final TranslationMetadata<AppLocale, Translations> $meta;

  /// Access flat map
  dynamic operator [](String key) => $meta.getTranslation(key);

  late final Translations _root = this; // ignore: unused_field

  Translations $copyWith(
          {TranslationMetadata<AppLocale, Translations>? meta}) =>
      Translations(meta: meta ?? this.$meta);

  // Translations

  /// en: 'Nikki'
  String get appTitle => 'Nikki';

  /// en: 'Nikki'
  String get nav_home => 'Nikki';

  /// en: 'Intakes'
  String get nav_intakes => 'Intakes';

  /// en: 'Levels'
  String get nav_levels => 'Levels';

  /// en: 'Supplies'
  String get nav_supplies => 'Supplies';

  /// en: 'Take an intake'
  String get takeAnIntake => 'Take an intake';

  /// en: 'Add an item'
  String get addAnItem => 'Add an item';

  /// en: 'Start by adding a schedule in Settings'
  String get empty_home => 'Start by adding a schedule in Settings';

  /// en: 'All done!'
  String get allDone => 'All done!';

  /// en: 'No intakes due today'
  String get noIntakesDue => 'No intakes due today';

  /// en: 'Upcoming'
  String get upcoming => 'Upcoming';

  /// en: 'As needed'
  String get asNeeded => 'As needed';

  /// en: 'Taken'
  String get taken => 'Taken';

  /// en: 'yesterday'
  String get yesterday => 'yesterday';

  /// en: 'tomorrow'
  String get tomorrow => 'tomorrow';

  /// en: 'Last taken'
  String get lastTaken => 'Last taken';

  /// en: 'Never taken yet'
  String get neverTakenYet => 'Never taken yet';

  /// en: 'Daily'
  String get scheduleFrequencyDaily => 'Daily';

  /// en: 'Every day, at specific times'
  String get scheduleFrequencyDailyDescription =>
      'Every day, at specific times';

  /// en: 'Interval'
  String get scheduleFrequencyInterval => 'Interval';

  /// en: 'Every few days'
  String get scheduleFrequencyIntervalDescription => 'Every few days';

  /// en: 'Weekly'
  String get scheduleFrequencyWeekly => 'Weekly';

  /// en: 'Certain days of the week'
  String get scheduleFrequencyWeeklyDescription => 'Certain days of the week';

  /// en: 'Monthly'
  String get scheduleFrequencyMonthly => 'Monthly';

  /// en: 'The same day every month'
  String get scheduleFrequencyMonthlyDescription => 'The same day every month';

  /// en: 'As needed'
  String get scheduleFrequencyAsNeeded => 'As needed';

  /// en: 'No fixed schedule'
  String get scheduleFrequencyAsNeededDescription => 'No fixed schedule';

  /// en: 'A new update is available!'
  String get newUpdateAvailable => 'A new update is available!';

  /// en: 'Go to Settings'
  String get goToSettings => 'Go to Settings';

  /// en: 'Settings'
  String get settingsTitle => 'Settings';

  /// en: 'Notifications'
  String get notifications => 'Notifications';

  /// en: 'Schedules & notifications'
  String get schedulesAndNotifications => 'Schedules & notifications';

  /// en: 'General'
  String get general => 'General';

  /// en: 'Schedules'
  String get schedules => 'Schedules';

  /// en: 'No schedules'
  String get noSchedules => 'No schedules';

  /// en: 'Language'
  String get language => 'Language';

  /// en: 'Follow device language'
  String get languageFollowDevice => 'Follow device language';

  /// en: 'Enable notifications'
  String get enableNotifications => 'Enable notifications';

  /// en: 'Send reminders'
  String get enableNotificationsDescription => 'Send reminders';

  /// en: 'Recalculate based on last intake'
  String get anchorToLastIntake => 'Recalculate based on last intake';

  /// en: 'Schedules the next intake a full interval after you last took it'
  String get anchorToLastIntakeDescription =>
      'Schedules the next intake a full interval after you last took it';

  /// en: 'Notifications are disabled'
  String get notificationsDisabledTitle => 'Notifications are disabled';

  /// en: 'Click to open settings'
  String get clickToOpenSettings => 'Click to open settings';

  /// en: 'Exact reminder times are disabled'
  String get exactRemindersDisabled => 'Exact reminder times are disabled';

  /// en: 'Reminders may be slightly delayed. Tap to open settings.'
  String get remindersDelayed =>
      'Reminders may be slightly delayed. Tap to open settings.';

  /// en: 'Medical settings'
  String get medicalSettings => 'Medical settings';

  /// en: 'Theme'
  String get theme => 'Theme';

  /// en: 'Customize the app colors'
  String get themeCustomizeColors => 'Customize the app colors';

  /// en: 'Custom theme'
  String get customThemeEnabled => 'Custom theme';

  /// en: 'Generate'
  String get themeGenerate => 'Generate';

  /// en: 'Variant'
  String get themeVariant => 'Variant';

  /// en: 'Contrast'
  String get themeContrast => 'Contrast';

  /// en: 'Standard'
  String get themeContrastStandard => 'Standard';

  /// en: 'Medium'
  String get themeContrastMedium => 'Medium';

  /// en: 'High'
  String get themeContrastHigh => 'High';

  /// en: 'Auto-Update'
  String get autoUpdate => 'Auto-Update';

  /// en: 'Automatically check new updates when app is launched'
  String get autoUpdateDescription =>
      'Automatically check new updates when app is launched';

  /// en: 'Check for Updates'
  String get checkForUpdates => 'Check for Updates';

  /// en: 'Check for the latest version manually\nThis will connect you to Internet\n(No data will be sent)'
  String get checkForUpdatesDescription =>
      'Check for the latest version manually\nThis will connect you to Internet\n(No data will be sent)';

  /// en: 'Nikki {version}, a modified version of Mona'
  String appVersion({required Object version}) =>
      'Nikki ${version}, a modified version of Mona';

  /// en: 'Get involved'
  String get getInvolved => 'Get involved';

  /// en: 'Report a bug'
  String get reportBug => 'Report a bug';

  /// en: 'Open an issue on GitHub'
  String get reportBugDescription => 'Open an issue on GitHub';

  /// en: 'Translate the app'
  String get translateApp => 'Translate the app';

  /// en: 'Help translate Mona on Weblate'
  String get translateAppDescription => 'Help translate Mona on Weblate';

  /// en: 'Is a translation missing?'
  String get missingTranslation => 'Is a translation missing?';

  /// en: 'Donate'
  String get donate => 'Donate';

  /// en: 'Support Mona on Ko-fi'
  String get donateDescription => 'Support Mona on Ko-fi';

  /// en: 'Backup saved'
  String get backupSaved => 'Backup saved';

  /// en: 'Failed to export: {error}'
  String exportFailed({required Object error}) => 'Failed to export: ${error}';

  /// en: 'Import Data'
  String get importDataTitle => 'Import Data';

  /// en: 'Restore data from a JSON backup'
  String get importDataSubtitle => 'Restore data from a JSON backup';

  /// en: 'This will overwrite all your current data with the backup. This action cannot be undone. Do you want to continue?'
  String get importDataOverwriteWarning =>
      'This will overwrite all your current data with the backup. This action cannot be undone. Do you want to continue?';

  /// en: 'Import'
  String get importConfirm => 'Import';

  /// en: 'Import Successful'
  String get importSuccessfulTitle => 'Import Successful';

  /// en: 'Please restart the app to apply the restored data.'
  String get importRestartRequired =>
      'Please restart the app to apply the restored data.';

  /// en: 'Close App'
  String get closeApp => 'Close App';

  /// en: 'Failed to import: {error}'
  String importFailed({required Object error}) => 'Failed to import: ${error}';

  /// en: 'Updates'
  String get updates => 'Updates';

  /// en: 'Data Management'
  String get dataManagement => 'Data Management';

  /// en: 'Export Data'
  String get exportDataTitle => 'Export Data';

  /// en: 'Save your data to a JSON file'
  String get exportDataSubtitle => 'Save your data to a JSON file';

  /// en: 'Units'
  String get units => 'Units';

  /// en: 'No compatible update found for your device.'
  String get updateNoCompatibleApk =>
      'No compatible update found for your device.';

  /// en: 'Your app is up to date!'
  String get updateAppUpToDate => 'Your app is up to date!';

  /// en: 'Could not check for updates right now.'
  String get updateCheckNetworkError =>
      'Could not check for updates right now.';

  /// en: 'Update Available'
  String get updateDialogTitle => 'Update Available';

  /// en: 'Version {latest} is available! (Current: {current})\n\nAn update compatible with your device is ready to be installed.'
  String updateDialogBody({required Object latest, required Object current}) =>
      'Version ${latest} is available! (Current: ${current})\n\nAn update compatible with your device is ready to be installed.';

  /// en: 'Download & Install'
  String get updateDownloadAndInstall => 'Download & Install';

  /// en: 'Permission is required to install updates.'
  String get updateInstallPermissionRequired =>
      'Permission is required to install updates.';

  /// en: 'Downloading Update...'
  String get updateDownloadingTitle => 'Downloading Update...';

  /// en: 'Failed to open installer: {message}'
  String updateFailedOpenInstaller({required Object message}) =>
      'Failed to open installer: ${message}';

  /// en: 'Download failed. Please check your connection.'
  String get updateDownloadFailed =>
      'Download failed. Please check your connection.';

  /// en: 'Secret settings'
  String get secretSettings => 'Secret settings';

  /// en: 'Slime mode'
  String get slimeMode => 'Slime mode';

  /// en: 'Time to take {scheduleName}'
  String notificationMedicationReminderTitle({required Object scheduleName}) =>
      'Time to take ${scheduleName}';

  /// en: 'Scheduled for {date}'
  String notificationMedicationReminderBodyDate({required Object date}) =>
      'Scheduled for ${date}';

  /// en: 'Scheduled for {time}'
  String notificationMedicationReminderBodyTime({required Object time}) =>
      'Scheduled for ${time}';

  /// en: 'Scheduled for {weekday}'
  String notificationMedicationReminderBodyWeekday({required Object weekday}) =>
      'Scheduled for ${weekday}';

  /// en: 'Add a schedule'
  String get addSchedule => 'Add a schedule';

  /// en: 'Add a schedule to get started.'
  String get addScheduleToGetStarted => 'Add a schedule to get started.';

  /// en: 'New schedule'
  String get newSchedule => 'New schedule';

  /// en: 'Every'
  String get every => 'Every';

  /// en: 'days'
  String get days => 'days';

  /// en: 'Day of the month'
  String get dayOfMonth => 'Day of the month';

  /// en: 'months'
  String get months => 'months';

  /// en: 'Start date'
  String get startDate => 'Start date';

  /// en: 'Pick a time'
  String get pickATime => 'Pick a time';

  /// en: 'Add a time'
  String get addIntakeTime => 'Add a time';

  /// en: 'Edit schedule info'
  String get editScheduleInfo => 'Edit schedule info';

  /// en: 'Scheduling'
  String get scheduling => 'Scheduling';

  /// en: 'Edit schedule'
  String get editSchedule => 'Edit schedule';

  /// en: 'Delete {name}?'
  String deleteSchedule({required Object name}) => 'Delete ${name}?';

  /// en: 'Add a notification'
  String get addNotification => 'Add a notification';

  /// en: 'Taken intakes will appear here'
  String get empty_intakes => 'Taken intakes will appear here';

  /// en: 'Fit the curve to blood tests'
  String get LevelsCalibration => 'Fit the curve to blood tests';

  /// en: 'Scales the estimated curve to the values you measured'
  String get LevelsCalibrationDescription =>
      'Scales the estimated curve to the values you measured';

  /// en: 'Time on HRT'
  String get HrtCounter => 'Time on HRT';

  /// en: 'Show how long you've been on HRT and your total intakes'
  String get HrtCounterDescription =>
      'Show how long you\'ve been on HRT and your total intakes';

  /// en: 'HRT start date'
  String get hrtStartDate => 'HRT start date';

  /// en: 'Date of your first intake'
  String get hrtStartDateDefault => 'Date of your first intake';

  /// en: 'Open Nikki to log your first intake'
  String get hrtWidgetPlaceholder => 'Open Nikki to log your first intake';

  /// en: 'On HRT for 8 months'
  String get hrtWidgetPreviewSample => 'On HRT for 8 months';

  /// en: '16 intakes logged'
  String get hrtWidgetPreviewIntakeSample => '16 intakes logged';

  /// en: 'Start of day'
  String get startOfDay => 'Start of day';

  /// en: 'Time before {time} counts toward the previous day'
  String startOfDayDescription({required Object time}) =>
      'Time before ${time} counts toward the previous day';

  /// en: 'Choose a schedule'
  String get chooseSchedule => 'Choose a schedule';

  /// en: 'Add schedules first.'
  String get addSchedulesFirst => 'Add schedules first.';

  /// en: 'Edit intake'
  String get editIntake => 'Edit intake';

  /// en: 'Date'
  String get date => 'Date';

  /// en: 'Amount'
  String get amount => 'Amount';

  /// en: 'Taken amount'
  String get takenAmount => 'Taken amount';

  /// en: 'Wasted amount'
  String get wastedAmount => 'Wasted amount';

  /// en: 'Add wasted amount'
  String get addWastedAmount => 'Add wasted amount';

  /// en: 'None'
  String get none => 'None';

  /// en: 'Clear'
  String get clear => 'Clear';

  /// en: 'Supply item'
  String get supplyItem => 'Supply item';

  /// en: 'Choose an item'
  String get chooseItem => 'Choose an item';

  /// en: 'No items available'
  String get noItemsToAdd => 'No items available';

  /// en: 'Injection side'
  String get injectionSide => 'Injection side';

  /// en: 'Delete this intake?'
  String get deleteIntake => 'Delete this intake?';

  /// en: 'Take {scheduleName}'
  String takeMedication({required Object scheduleName}) =>
      'Take ${scheduleName}';

  /// en: 'Take intake'
  String get takeIntake => 'Take intake';

  /// en: 'Intake recorded'
  String get intakeRecorded => 'Intake recorded';

  /// en: 'Dead space'
  String get deadSpace => 'Dead space';

  /// en: 'Add dead space'
  String get addDeadSpace => 'Add dead space';

  /// en: 'Suggested'
  String get suggested => 'Suggested';

  /// en: 'Standard'
  String get deadSpaceStandard => 'Standard';

  /// en: 'Syringe with low dead space'
  String get deadSpaceLowDeadSpaceSyringe => 'Syringe with low dead space';

  /// en: 'Needle with low dead space'
  String get deadSpaceLowDeadSpaceNeedle => 'Needle with low dead space';

  /// en: 'Syringe with a fixed needle'
  String get deadSpaceFixedNeedle => 'Syringe with a fixed needle';

  /// en: 'Custom'
  String get deadSpaceCustom => 'Custom';

  /// en: 'Type the dead space'
  String get enterDeadSpace => 'Type the dead space';

  /// en: 'Notes'
  String get notes => 'Notes';

  /// en: 'Injection type'
  String get injectionType => 'Injection type';

  /// en: 'Intramuscular'
  String get intramuscular => 'Intramuscular';

  /// en: 'Subcutaneous'
  String get subcutaneous => 'Subcutaneous';

  /// en: 'μL'
  String get microliters => 'μL';

  /// en: 'mL'
  String get milliliters => 'mL';

  /// en: 'Add a blood test or log an estradiol injection to get started'
  String get empty_levels =>
      'Add a blood test or log an estradiol injection to get started';

  /// en: 'Blood Tests'
  String get bloodTestsTitle => 'Blood Tests';

  /// en: 'Estradiol levels'
  String get estradiolLevelsTitle => 'Estradiol levels';

  /// en: 'W'
  String get week => 'W';

  /// en: '2 W'
  String get twoWeeks => '2 W';

  /// en: '3 M'
  String get threeMonths => '3 M';

  /// en: '6 M'
  String get sixMonths => '6 M';

  /// en: 'M'
  String get month => 'M';

  /// en: 'Y'
  String get year => 'Y';

  /// en: 'Taken blood tests will appear here. Start by using the Add button!'
  String get empty_blood_tests =>
      'Taken blood tests will appear here. Start by using the Add button!';

  /// en: 'Add a blood test'
  String get addBloodTest => 'Add a blood test';

  /// en: 'Edit blood test'
  String get editBloodTest => 'Edit blood test';

  /// en: 'New blood test'
  String get newBloodTest => 'New blood test';

  /// en: 'Delete this blood test?'
  String get deleteBloodTest => 'Delete this blood test?';

  /// en: 'Estradiol level'
  String get estradiolLevelLabel => 'Estradiol level';

  /// en: 'Testosterone level'
  String get testosteroneLevelLabel => 'Testosterone level';

  /// en: 'Test date'
  String get bloodTestDateLabel => 'Test date';

  /// en: 'Now {value}'
  String chartNowConcentration({required Object value}) => 'Now ${value}';

  /// en: '{date}: {level}'
  String chartBloodTestLevelTooltip(
          {required Object date, required Object level}) =>
      '${date}: ${level}';

  /// en: '{date}: {level}'
  String chartLevelTooltip({required Object date, required Object level}) =>
      '${date}: ${level}';

  /// en: 'No supplies. Add an item to get started.'
  String get empty_supplies => 'No supplies. Add an item to get started.';

  /// en: 'New item'
  String get newItem => 'New item';

  /// en: 'Administration route'
  String get adminRoute => 'Administration route';

  /// en: 'Total amount'
  String get totalAmount => 'Total amount';

  /// en: 'Concentration'
  String get concentration => 'Concentration';

  /// en: 'Dose per {unit}'
  String dosePerUnitLabel({required Object unit}) => 'Dose per ${unit}';

  /// en: 'Edit item'
  String get editItem => 'Edit item';

  /// en: 'Used amount'
  String get usedAmount => 'Used amount';

  /// en: 'Delete {name}?'
  String deleteItem({required Object name}) => 'Delete ${name}?';

  /// en: 'All'
  String get allItemsFilter => 'All';

  /// en: 'Medication'
  String get medicationItemsFilter => 'Medication';

  /// en: 'Consumables'
  String get genericItems => 'Consumables';

  /// en: 'Medication'
  String get medicationItemType => 'Medication';

  /// en: 'Consumable'
  String get genericItemType => 'Consumable';

  /// en: 'Type'
  String get supplyType => 'Type';

  /// en: 'Syringes'
  String get syringe => 'Syringes';

  /// en: 'Wipes'
  String get wipe => 'Wipes';

  /// en: 'Needles'
  String get needle => 'Needles';

  /// en: 'Gloves'
  String get gloves => 'Gloves';

  /// en: 'Bandages'
  String get bandage => 'Bandages';

  /// en: 'Syringe type'
  String get syringeType => 'Syringe type';

  /// en: 'Needle type'
  String get needleType => 'Needle type';

  /// en: 'Not specified'
  String get notSpecified => 'Not specified';

  /// en: 'Standard'
  String get syringeTypeStandard => 'Standard';

  /// en: 'Low dead space'
  String get syringeTypeLowDeadSpace => 'Low dead space';

  /// en: 'Fixed needle'
  String get syringeTypeFixedNeedle => 'Fixed needle';

  /// en: 'Standard'
  String get needleTypeStandard => 'Standard';

  /// en: 'Low dead space'
  String get needleTypeLowDeadSpace => 'Low dead space';

  /// en: 'Add'
  String get add => 'Add';

  /// en: 'Save'
  String get save => 'Save';

  /// en: 'Cancel'
  String get cancel => 'Cancel';

  /// en: 'OK'
  String get ok => 'OK';

  /// en: 'Next'
  String get next => 'Next';

  /// en: 'Delete'
  String get delete => 'Delete';

  /// en: 'Delete this item?'
  String get deleteElement => 'Delete this item?';

  /// en: 'This action can't be undone.'
  String get irreversibleAction => 'This action can\'t be undone.';

  /// en: 'Name'
  String get name => 'Name';

  /// en: 'Molecule'
  String get molecule => 'Molecule';

  /// en: 'Ester'
  String get ester => 'Ester';

  /// en: 'Estradiol'
  String get estradiol => 'Estradiol';

  /// en: 'Progesterone'
  String get progesterone => 'Progesterone';

  /// en: 'Testosterone'
  String get testosterone => 'Testosterone';

  /// en: 'Nandrolone'
  String get nandrolone => 'Nandrolone';

  /// en: 'Dihydrotestosterone'
  String get dihydrotestosterone => 'Dihydrotestosterone';

  /// en: 'Spironolactone'
  String get spironolactone => 'Spironolactone';

  /// en: 'Cyproterone acetate'
  String get cyproteroneAcetate => 'Cyproterone acetate';

  /// en: 'Leuprorelin acetate'
  String get leuprorelinAcetate => 'Leuprorelin acetate';

  /// en: 'Bicalutamide'
  String get bicalutamide => 'Bicalutamide';

  /// en: 'Decapeptyl'
  String get decapeptyl => 'Decapeptyl';

  /// en: 'Raloxifene'
  String get raloxifene => 'Raloxifene';

  /// en: 'Tamoxifen'
  String get tamoxifen => 'Tamoxifen';

  /// en: 'Finasteride'
  String get finasteride => 'Finasteride';

  /// en: 'Dutasteride'
  String get dutasteride => 'Dutasteride';

  /// en: 'Minoxidil'
  String get minoxidil => 'Minoxidil';

  /// en: 'Pioglitazone'
  String get pioglitazone => 'Pioglitazone';

  /// en: 'Enanthate'
  String get enanthate => 'Enanthate';

  /// en: 'Valerate'
  String get valerate => 'Valerate';

  /// en: 'Cypionate'
  String get cypionate => 'Cypionate';

  /// en: 'Undecylate'
  String get undecylate => 'Undecylate';

  /// en: 'Benzoate'
  String get benzoate => 'Benzoate';

  /// en: 'Cypionate suspension'
  String get cypionateSuspension => 'Cypionate suspension';

  /// en: 'Estradiol enanthate'
  String get medicationEstradiolEnanthate => 'Estradiol enanthate';

  /// en: 'Estradiol valerate'
  String get medicationEstradiolValerate => 'Estradiol valerate';

  /// en: 'Estradiol cypionate'
  String get medicationEstradiolCypionate => 'Estradiol cypionate';

  /// en: 'Estradiol undecylate'
  String get medicationEstradiolUndecylate => 'Estradiol undecylate';

  /// en: 'Estradiol benzoate'
  String get medicationEstradiolBenzoate => 'Estradiol benzoate';

  /// en: 'Estradiol cypionate suspension'
  String get medicationEstradiolCypionateSuspension =>
      'Estradiol cypionate suspension';

  /// en: 'Testosterone enanthate'
  String get medicationTestosteroneEnanthate => 'Testosterone enanthate';

  /// en: 'Testosterone valerate'
  String get medicationTestosteroneValerate => 'Testosterone valerate';

  /// en: 'Testosterone cypionate'
  String get medicationTestosteroneCypionate => 'Testosterone cypionate';

  /// en: 'Testosterone undecanoate'
  String get medicationTestosteroneUndecylate => 'Testosterone undecanoate';

  /// en: 'Testosterone benzoate'
  String get medicationTestosteroneBenzoate => 'Testosterone benzoate';

  /// en: 'Testosterone cypionate suspension'
  String get medicationTestosteroneCypionateSuspension =>
      'Testosterone cypionate suspension';

  /// en: 'Injection'
  String get injection => 'Injection';

  /// en: 'Oral'
  String get oral => 'Oral';

  /// en: 'Sublingual'
  String get sublingual => 'Sublingual';

  /// en: 'Patch'
  String get patch => 'Patch';

  /// en: 'Gel'
  String get gel => 'Gel';

  /// en: 'Implant'
  String get implant => 'Implant';

  /// en: 'Suppository'
  String get suppository => 'Suppository';

  /// en: 'Transdermal spray'
  String get transdermalSpray => 'Transdermal spray';

  /// en: 'Transdermal drops'
  String get transdermalDrops => 'Transdermal drops';

  /// en: 'Form'
  String get deliveryForm => 'Form';

  /// en: 'Pump'
  String get deliveryFormPump => 'Pump';

  /// en: 'Sachet'
  String get deliveryFormSachet => 'Sachet';

  /// en: 'Tube'
  String get deliveryFormGram => 'Tube';

  /// en: 'mg'
  String get unitMilligram => 'mg';

  /// en: 'µg/day'
  String get unitMicrogramPerDay => 'µg/day';

  /// en: 'pg/mL'
  String get unitPgPerMl => 'pg/mL';

  /// en: 'pmol/L'
  String get unitPmolPerL => 'pmol/L';

  /// en: 'ng/dL'
  String get unitNgPerDl => 'ng/dL';

  /// en: 'nmol/L'
  String get unitNmolPerL => 'nmol/L';

  /// en: 'ng/mL'
  String get unitNgPerMl => 'ng/mL';

  /// en: 'ng/L'
  String get unitNgPerL => 'ng/L';

  /// en: 'µg/L'
  String get unitMicrogramPerL => 'µg/L';

  /// en: 'Equal to'
  String get valueComparisonEqual => 'Equal to';

  /// en: 'At or below'
  String get valueComparisonBelow => 'At or below';

  /// en: 'At or above'
  String get valueComparisonAbove => 'At or above';

  /// en: 'Left'
  String get injectionSideLeft => 'Left';

  /// en: 'Right'
  String get injectionSideRight => 'Right';

  /// en: 'Left side'
  String get placementLeft => 'Left side';

  /// en: 'Right side'
  String get placementRight => 'Right side';

  /// en: 'Left thigh'
  String get placementLeftThigh => 'Left thigh';

  /// en: 'Right thigh'
  String get placementRightThigh => 'Right thigh';

  /// en: 'Left arm'
  String get placementLeftArm => 'Left arm';

  /// en: 'Right arm'
  String get placementRightArm => 'Right arm';

  /// en: 'Left buttock'
  String get placementLeftButtock => 'Left buttock';

  /// en: 'Right buttock'
  String get placementRightButtock => 'Right buttock';

  /// en: 'Left abdomen'
  String get placementLeftAbdomen => 'Left abdomen';

  /// en: 'Right abdomen'
  String get placementRightAbdomen => 'Right abdomen';

  /// en: 'Application sites'
  String get applicationSites => 'Application sites';

  /// en: 'Manage the sites you rotate between'
  String get applicationSitesDescription =>
      'Manage the sites you rotate between';

  /// en: 'Manage the sites you rotate between. Sites are suggested based on your intakes history. Long press to reorder.'
  String get applicationSitesInstructions =>
      'Manage the sites you rotate between. Sites are suggested based on your intakes history. Long press to reorder.';

  /// en: 'Add site'
  String get addApplicationSite => 'Add site';

  /// en: 'Custom site name'
  String get customSiteLabel => 'Custom site name';

  /// en: 'No sites yet'
  String get noApplicationSitesYet => 'No sites yet';

  /// en: 'Add a site below to get started.'
  String get addSiteToGetStarted => 'Add a site below to get started.';

  /// en: 'Suggest per schedule'
  String get placementSuggestionPerScheduleTitle => 'Suggest per schedule';

  /// en: 'Base the next-site suggestion on this schedule's history only. Schedules with a group always count every dose.'
  String get placementSuggestionPerScheduleDescription =>
      'Base the next-site suggestion on this schedule\'s history only. Schedules with a group always count every dose.';

  /// en: 'Required field'
  String get requiredField => 'Required field';

  /// en: 'Must be a positive number'
  String get mustBePositiveNumber => 'Must be a positive number';

  /// en: 'Must be between 1 and 28'
  String get mustBeBetween1And28 => 'Must be between 1 and 28';

  /// en: 'Must be at most {max}'
  String mustBeAtMost({required Object max}) => 'Must be at most ${max}';

  /// en: 'Invalid total amount'
  String get invalidTotalAmount => 'Invalid total amount';

  /// en: 'Cannot exceed total capacity'
  String get cannotExceedTotalCapacity => 'Cannot exceed total capacity';

  /// en: 'Back up'
  String get backUp => 'Back up';

  /// en: 'Save your whole diary to a file'
  String get backUpDescription => 'Save your whole diary to a file';

  /// en: 'The file is damaged: {error}'
  String backupDamaged({required Object error}) =>
      'The file is damaged: ${error}';

  /// en: 'Nikki scales the curve to the blood tests you add.'
  String get curveCalibration =>
      'Nikki scales the curve to the blood tests you add.';

  /// en: 'Calibration is off. Switch it on in Settings and Nikki scales the curve to the blood tests you add.'
  String get curveCalibrationOff =>
      'Calibration is off. Switch it on in Settings and Nikki scales the curve to the blood tests you add.';

  /// en: 'Estimate. Model by WHSAH, injection values made for Mona'
  String get curveEstimate =>
      'Estimate. Model by WHSAH, injection values made for Mona';

  /// en: 'Daily backup'
  String get dailyBackup => 'Daily backup';

  /// en: 'Choose a folder'
  String get dailyBackupChooseFolder => 'Choose a folder';

  /// en: 'The daily backup failed'
  String get dailyBackupFailed => 'The daily backup failed';

  /// en: 'Nikki can't save into “{folder}”. Tap to choose a folder again.'
  String dailyBackupFailedHint({required Object folder}) =>
      'Nikki can\'t save into “${folder}”. Tap to choose a folder again.';

  /// en: 'Once a day, when you open Nikki, it saves your diary in a folder you choose. The last seven backups stay. Photos and certificates lie beside them in “nikki_files”, each only once. Anybody who gets these files can read your whole diary.'
  String get dailyBackupHint =>
      'Once a day, when you open Nikki, it saves your diary in a folder you choose. The last seven backups stay. Photos and certificates lie beside them in “nikki_files”, each only once.\n\nAnybody who gets these files can read your whole diary.';

  /// en: 'Into a folder you choose, when you open Nikki'
  String get dailyBackupOff => 'Into a folder you choose, when you open Nikki';

  /// en: 'In “{folder}”, last on {date}'
  String dailyBackupOn({required Object folder, required Object date}) =>
      'In “${folder}”, last on ${date}';

  /// en: 'Saving into “{folder}”…'
  String dailyBackupSaving({required Object folder}) =>
      'Saving into “${folder}”…';

  /// en: 'In “{folder}”, not backed up yet'
  String dailyBackupWaiting({required Object folder}) =>
      'In “${folder}”, not backed up yet';

  /// en: 'Facts and sources'
  String get facts => 'Facts and sources';

  /// en: 'Everything Nikki states, with its source'
  String get factsDescription => 'Everything Nikki states, with its source';

  /// en: 'No entry matches'
  String get factsNoMatch => 'No entry matches';

  /// en: 'Other studies found something else'
  String get factsOtherStudies => 'Other studies found something else';

  /// en: 'Search'
  String get factsSearch => 'Search';

  /// en: 'Different in the file'
  String get importChanged => 'Different in the file';

  /// en: 'Only what you tick replaces the entry in Nikki.'
  String get importChangedHint =>
      'Only what you tick replaces the entry in Nikki.';

  /// en: 'Deleted in Nikki. Tick it to bring it back.'
  String get importDeleted => 'Deleted in Nikki. Tick it to bring it back.';

  /// en: 'Import from another app'
  String get importFromApp => 'Import from another app';

  /// en: 'Adds a backup of Mona, the export of Peptide Tracker, a measurements CSV or the files of mifit-exporter and yazio-exporter to your diary'
  String get importFromAppDescription =>
      'Adds a backup of Mona, the export of Peptide Tracker, a measurements CSV or the files of mifit-exporter and yazio-exporter to your diary';

  /// en: 'This is a backup of Nikki. Use “Restore” for it.'
  String get importIsNikkiBackup =>
      'This is a backup of Nikki. Use “Restore” for it.';

  /// en: 'Not in the file'
  String get importMissing => 'Not in the file';

  /// en: 'New'
  String get importNew => 'New';

  /// en: 'This backup comes from a newer version of Mona. Update Nikki first.'
  String get importNewerMona =>
      'This backup comes from a newer version of Mona. Update Nikki first.';

  /// en: 'Everything in this file is already in Nikki.'
  String get importNothingNew => 'Everything in this file is already in Nikki.';

  /// en: 'This backup is too old. Update Mona, open it once and export again.'
  String get importOlderMona =>
      'This backup is too old. Update Mona, open it once and export again.';

  /// en: 'Saved on {date}'
  String importSavedAt({required Object date}) => 'Saved on ${date}';

  /// en: 'Settings saved'
  String get importSettingsSaved => 'Settings saved';

  /// en: 'Not imported'
  String get importUnknown => 'Not imported';

  /// en: 'Nikki doesn't know these parts of the file.'
  String get importUnknownHint =>
      'Nikki doesn\'t know these parts of the file.';

  /// en: 'Nikki can't read this file. Nikki reads backups of Mona, the JSON export of Peptide Tracker, measurement CSV files and the CSV and zip files of mifit-exporter and yazio-exporter.'
  String get importUnreadable =>
      'Nikki can\'t read this file. Nikki reads backups of Mona, the JSON export of Peptide Tracker, measurement CSV files and the CSV and zip files of mifit-exporter and yazio-exporter.';

  /// en: 'Open {source}'
  String openSource({required Object source}) => 'Open ${source}';

  /// en: 'Quote checked by hand, {date}'
  String quoteCheckedByHand({required Object date}) =>
      'Quote checked by hand, ${date}';

  /// en: 'Quote compared with {service}, {date}'
  String quoteCompared({required Object service, required Object date}) =>
      'Quote compared with ${service}, ${date}';

  /// en: 'Restore'
  String get restore => 'Restore';

  /// en: 'Go back to a backup of Nikki'
  String get restoreDescription => 'Go back to a backup of Nikki';

  /// en: 'Backup restored'
  String get restoreDone => 'Backup restored';

  /// en: 'Nothing was restored. {error}'
  String restoreFailed({required Object error}) =>
      'Nothing was restored. ${error}';

  /// en: 'This is a backup of Mona. Use “Import from another app” for it.'
  String get restoreIsMonaBackup =>
      'This is a backup of Mona. Use “Import from another app” for it.';

  /// en: 'This backup comes from a newer version of Nikki. Update Nikki first.'
  String get restoreNewerNikki =>
      'This backup comes from a newer version of Nikki. Update Nikki first.';

  /// en: 'This file isn't a backup of Nikki.'
  String get restoreNoBackup => 'This file isn\'t a backup of Nikki.';

  /// en: 'Replace your diary?'
  String get restoreQuestion => 'Replace your diary?';

  /// en: 'The backup of {date} replaces everything in Nikki. You can't undo this.'
  String restoreWarning({required Object date}) =>
      'The backup of ${date} replaces everything in Nikki. You can\'t undo this.';

  /// en: 'Community model, {name}'
  String sourceCommunityModel({required Object name}) =>
      'Community model, ${name}';

  /// en: 'Guideline, {name}'
  String sourceGuideline({required Object name}) => 'Guideline, ${name}';

  /// en: 'Medicine label, {name}'
  String sourceMedicineLabel({required Object name}) =>
      'Medicine label, ${name}';

  /// en: 'Report, {name}'
  String sourceReport({required Object name}) => 'Report, ${name}';

  /// en: 'Review'
  String get sourceReview => 'Review';

  /// en: 'Review, {who}'
  String sourceReviewOf({required Object who}) => 'Review, ${who}';

  /// en: 'Study, {who}'
  String sourceStudy({required Object who}) => 'Study, ${who}';

  /// en: 'All facts on {name}'
  String allFactsOn({required Object name}) => 'All facts on ${name}';

  /// en: 'All facts on its ingredients'
  String get allFactsOnIngredients => 'All facts on its ingredients';

  /// en: 'µg'
  String get unitMicrogram => 'µg';

  /// en: 'IU'
  String get unitIu => 'IU';

  /// en: 'Meal timing'
  String get mealTiming => 'Meal timing';

  /// en: 'Before a meal'
  String get mealBefore => 'Before a meal';

  /// en: 'With a meal'
  String get mealWith => 'With a meal';

  /// en: 'After a meal'
  String get mealAfter => 'After a meal';

  /// en: 'Independent of meals'
  String get mealIndependent => 'Independent of meals';

  /// en: 'Just taken'
  String get justTaken => 'Just taken';

  /// en: 'Enter {name} as taken'
  String enterAsTaken({required Object name}) => 'Enter ${name} as taken';

  /// en: 'You entered one at {time}'
  String existingIntakeNotice({required Object time}) =>
      'You entered one at ${time}';

  /// en: '{name} taken at {time}'
  String takenAt({required Object name, required Object time}) =>
      '${name} taken at ${time}';

  /// en: 'Undo'
  String get undo => 'Undo';

  /// en: 'All'
  String get filterAll => 'All';

  /// en: 'Compounds'
  String get compounds => 'Compounds';

  /// en: 'Own compounds, blends and multi-nutrient tablets'
  String get compoundsDescription =>
      'Own compounds, blends and multi-nutrient tablets';

  /// en: 'Choose compound'
  String get chooseCompound => 'Choose compound';

  /// en: 'Search compounds'
  String get searchCompounds => 'Search compounds';

  /// en: 'Add compound'
  String get addCompound => 'Add compound';

  /// en: 'New compound'
  String get newCompound => 'New compound';

  /// en: 'Edit compound'
  String get editCompound => 'Edit compound';

  /// en: 'New multi-nutrient tablet'
  String get newMultiNutrientTablet => 'New multi-nutrient tablet';

  /// en: 'Edit multi-nutrient tablet'
  String get editMultiNutrientTablet => 'Edit multi-nutrient tablet';

  /// en: 'Add another ingredient'
  String get addAnotherIngredient => 'Add another ingredient';

  /// en: 'Other ingredients'
  String get extraIngredients => 'Other ingredients';

  /// en: 'Delete {name}?'
  String deleteCompound({required Object name}) => 'Delete ${name}?';

  /// en: 'Used by a schedule, intake, supply, tablet, blend or symptom'
  String get compoundInUse =>
      'Used by a schedule, intake, supply, tablet, blend or symptom';

  /// en: 'A compound with this name already exists'
  String get compoundDuplicate => 'A compound with this name already exists';

  /// en: 'Hormones'
  String get compoundCategoryHormones => 'Hormones';

  /// en: 'Vitamins'
  String get compoundCategoryVitamins => 'Vitamins';

  /// en: 'Medicines'
  String get compoundCategoryMedicines => 'Medicines';

  /// en: 'Peptides and more'
  String get compoundCategoryLibrary => 'Peptides and more';

  /// en: 'Own'
  String get compoundCategoryCustom => 'Own';

  /// en: 'Synonyms'
  String get compoundSynonyms => 'Synonyms';

  /// en: 'separated by commas'
  String get compoundSynonymsHint => 'separated by commas';

  /// en: 'Unit'
  String get compoundUnit => 'Unit';

  /// en: 'Half-life'
  String get halfLife => 'Half-life';

  /// en: 'h'
  String get unitHours => 'h';

  /// en: 'No own compounds yet.'
  String get noOwnCompounds => 'No own compounds yet.';

  /// en: 'Add “{name}”'
  String addByName({required Object name}) => 'Add “${name}”';

  /// en: 'Vitamin D3'
  String get compoundVitaminD3 => 'Vitamin D3';

  /// en: 'Vitamin A'
  String get compoundVitaminA => 'Vitamin A';

  /// en: 'Beta-carotene'
  String get compoundBetaCarotene => 'Beta-carotene';

  /// en: 'Vitamin B1'
  String get compoundVitaminB1 => 'Vitamin B1';

  /// en: 'Vitamin B2'
  String get compoundVitaminB2 => 'Vitamin B2';

  /// en: 'Vitamin B3'
  String get compoundVitaminB3 => 'Vitamin B3';

  /// en: 'Vitamin B6'
  String get compoundVitaminB6 => 'Vitamin B6';

  /// en: 'Biotin'
  String get compoundBiotin => 'Biotin';

  /// en: 'Folate'
  String get compoundFolate => 'Folate';

  /// en: 'Vitamin B12'
  String get compoundVitaminB12 => 'Vitamin B12';

  /// en: 'Pantothenic acid'
  String get compoundPantothenicAcid => 'Pantothenic acid';

  /// en: 'Vitamin C'
  String get compoundVitaminC => 'Vitamin C';

  /// en: 'Vitamin E'
  String get compoundVitaminE => 'Vitamin E';

  /// en: 'Vitamin K1'
  String get compoundVitaminK1 => 'Vitamin K1';

  /// en: 'Vitamin K2'
  String get compoundVitaminK2 => 'Vitamin K2';

  /// en: 'Iron'
  String get compoundIron => 'Iron';

  /// en: 'Calcium'
  String get compoundCalcium => 'Calcium';

  /// en: 'Magnesium'
  String get compoundMagnesium => 'Magnesium';

  /// en: 'Zinc'
  String get compoundZinc => 'Zinc';

  /// en: 'Copper'
  String get compoundCopper => 'Copper';

  /// en: 'Selenium'
  String get compoundSelenium => 'Selenium';

  /// en: 'Potassium'
  String get compoundPotassium => 'Potassium';

  /// en: 'Chloride'
  String get compoundChloride => 'Chloride';

  /// en: 'Phosphorus'
  String get compoundPhosphorus => 'Phosphorus';

  /// en: 'Manganese'
  String get compoundManganese => 'Manganese';

  /// en: 'Fluoride'
  String get compoundFluoride => 'Fluoride';

  /// en: 'Chromium'
  String get compoundChromium => 'Chromium';

  /// en: 'Molybdenum'
  String get compoundMolybdenum => 'Molybdenum';

  /// en: 'Iodine'
  String get compoundIodine => 'Iodine';

  /// en: 'Omega-3'
  String get compoundOmega3 => 'Omega-3';

  /// en: 'Multivitamin (A–Z)'
  String get compoundMultivitamin => 'Multivitamin (A–Z)';

  /// en: 'Isotretinoin'
  String get compoundIsotretinoin => 'Isotretinoin';

  /// en: 'Warfarin'
  String get compoundWarfarin => 'Warfarin';

  /// en: 'Metformin'
  String get compoundMetformin => 'Metformin';

  /// en: 'Levothyroxine'
  String get compoundLevothyroxine => 'Levothyroxine';

  /// en: 'Ciprofloxacin'
  String get compoundCiprofloxacin => 'Ciprofloxacin';

  /// en: 'Doxycycline'
  String get compoundDoxycycline => 'Doxycycline';

  /// en: 'Ethinyl estradiol'
  String get compoundEthinylEstradiol => 'Ethinyl estradiol';

  /// en: 'Levonorgestrel'
  String get compoundLevonorgestrel => 'Levonorgestrel';

  /// en: 'Norgestimate'
  String get compoundNorgestimate => 'Norgestimate';

  /// en: 'Glimepiride'
  String get compoundGlimepiride => 'Glimepiride';

  /// en: 'Glipizide'
  String get compoundGlipizide => 'Glipizide';

  /// en: 'Gliclazide'
  String get compoundGliclazide => 'Gliclazide';

  /// en: 'Glibenclamide'
  String get compoundGlibenclamide => 'Glibenclamide';

  /// en: 'Add a block'
  String get addBlock => 'Add a block';

  /// en: 'Add as taken'
  String get addPastDoses => 'Add as taken';

  /// en: 'Add a step'
  String get addStep => 'Add a step';

  /// en: 'The amounts are in the steps.'
  String get amountIsInSteps => 'The amounts are in the steps.';

  /// en: 'Block {number}'
  String blockNumber({required Object number}) => 'Block ${number}';

  /// en: 'Two blocks have the same day and time.'
  String get blocksClash => 'Two blocks have the same day and time.';

  /// en: 'With breaks'
  String get breaks => 'With breaks';

  /// en: 'Weeks on, then weeks off, counted from the start date'
  String get breaksDescription =>
      'Weeks on, then weeks off, counted from the start date';

  /// en: 'Bring back'
  String get bringBackSchedule => 'Bring back';

  /// en: 'It comes back paused.'
  String get bringBackScheduleDescription => 'It comes back paused.';

  /// en: 'Coming doses'
  String get comingDoses => 'Coming doses';

  /// en: 'Days off'
  String get daysOff => 'Days off';

  /// en: 'Days on'
  String get daysOn => 'Days on';

  /// en: 'Draw'
  String get draw => 'Draw';

  /// en: 'Draw {draw}'
  String drawAmount({required Object draw}) => 'Draw ${draw}';

  /// en: 'For example 50 units. Nikki shows it as you typed it.'
  String get drawHint =>
      'For example 50 units. Nikki shows it as you typed it.';

  /// en: 'Empty means {amount}'
  String emptyMeansAmount({required Object amount}) => 'Empty means ${amount}';

  /// en: 'End date'
  String get endDate => 'End date';

  /// en: 'Open'
  String get endDateOpen => 'Open';

  /// en: 'End date passed on {date}'
  String endDatePassed({required Object date}) => 'End date passed on ${date}';

  /// en: 'End'
  String get endSchedule => 'End';

  /// en: 'No more doses and reminders. You can bring it back later.'
  String get endScheduleDescription =>
      'No more doses and reminders. You can bring it back later.';

  /// en: 'Ended on {date}'
  String endedOn({required Object date}) => 'Ended on ${date}';

  /// en: 'Until {date}'
  String endsOn({required Object date}) => 'Until ${date}';

  /// en: 'The first step starts in week 1.'
  String get firstStepInWeekOne => 'The first step starts in week 1.';

  /// en: 'From week {week}'
  String fromWeek({required Object week}) => 'From week ${week}';

  /// en: 'No dose is due.'
  String get noComingDoses => 'No dose is due.';

  /// en: 'No'
  String get noPastDoses => 'No';

  /// en: 'Add past doses?'
  String get pastDosesQuestion => 'Add past doses?';

  /// en: 'Pause'
  String get pauseSchedule => 'Pause';

  /// en: 'No doses and no reminders until you resume.'
  String get pauseScheduleDescription =>
      'No doses and no reminders until you resume.';

  /// en: 'Paused since {date}'
  String pausedSince({required Object date}) => 'Paused since ${date}';

  /// en: 'From {date}: {phase}'
  String phaseStarts({required Object date, required Object phase}) =>
      'From ${date}: ${phase}';

  /// en: 'Realign'
  String get realignSchedule => 'Realign';

  /// en: 'Choose the day from which the schedule counts. Past days stay as they were.'
  String get realignScheduleDescription =>
      'Choose the day from which the schedule counts. Past days stay as they were.';

  /// en: 'Reason'
  String get reason => 'Reason';

  /// en: 'Reminder only'
  String get reminderOnly => 'Reminder only';

  /// en: 'No amounts and no supply'
  String get reminderOnlyDescription => 'No amounts and no supply';

  /// en: 'Resume'
  String get resumeSchedule => 'Resume';

  /// en: 'Doses and reminders go on from today.'
  String get resumeScheduleDescription =>
      'Doses and reminders go on from today.';

  /// en: 'Schedule changed'
  String get scheduleChanged => 'Schedule changed';

  /// en: 'Changes'
  String get scheduleChanges => 'Changes';

  /// en: 'Weekday blocks'
  String get scheduleFrequencyBlocks => 'Weekday blocks';

  /// en: 'Weekdays with their own times and amounts'
  String get scheduleFrequencyBlocksDescription =>
      'Weekdays with their own times and amounts';

  /// en: 'Cycle'
  String get scheduleFrequencyCycle => 'Cycle';

  /// en: 'Days on, then days off'
  String get scheduleFrequencyCycleDescription => 'Days on, then days off';

  /// en: 'Titration'
  String get scheduleFrequencyTitration => 'Titration';

  /// en: 'An amount that changes over the weeks'
  String get scheduleFrequencyTitrationDescription =>
      'An amount that changes over the weeks';

  /// en: 'Resumed'
  String get scheduleResumed => 'Resumed';

  /// en: 'From week'
  String get startWeek => 'From week';

  /// en: 'Another step starts in this week.'
  String get startWeekTaken => 'Another step starts in this week.';

  /// en: 'Steps'
  String get steps => 'Steps';

  /// en: 'Symptoms'
  String get symptoms => 'Symptoms';

  /// en: 'This time is already in the list.'
  String get timeTaken => 'This time is already in the list.';

  /// en: 'weeks'
  String get unitWeeks => 'weeks';

  /// en: 'Weeks off'
  String get weeksOff => 'Weeks off';

  /// en: 'Weeks on'
  String get weeksOn => 'Weeks on';

  /// en: 'Before the start date'
  String get endDateBeforeStart => 'Before the start date';

  /// en: 'Next: {dose}'
  String nextDose({required Object dose}) => 'Next: ${dose}';

  /// en: 'Paused'
  String get schedulePaused => 'Paused';

  /// en: 'Ended'
  String get scheduleEnded => 'Ended';

  /// en: 'Body'
  String get nav_body => 'Body';

  /// en: 'Overview'
  String get bodyOverview => 'Overview';

  /// en: 'Tape'
  String get bodyTape => 'Tape';

  /// en: 'Progress'
  String get bodyProgress => 'Progress';

  /// en: 'No body values yet. Tap + to add a weight or tape measurement.'
  String get bodyEmpty =>
      'No body values yet. Tap + to add a weight or tape measurement.';

  /// en: 'Add measurement'
  String get bodyAddTitle => 'Add measurement';

  /// en: 'Weight and scale'
  String get bodyAddWeight => 'Weight and scale';

  /// en: 'Weight and optional scale values'
  String get bodyAddWeightSubtitle => 'Weight and optional scale values';

  /// en: 'Tape measurements'
  String get bodyAddTape => 'Tape measurements';

  /// en: 'Body circumferences'
  String get bodyAddTapeSubtitle => 'Body circumferences';

  /// en: 'Edit tape'
  String get bodyEditTape => 'Edit tape';

  /// en: 'Body settings'
  String get bodySettings => 'Body settings';

  /// en: 'Entries'
  String get bodyHistory => 'Entries';

  /// en: 'No measurements recorded yet.'
  String get bodyHistoryEmpty => 'No measurements recorded yet.';

  /// en: 'Weight'
  String get bodyWeight => 'Weight';

  /// en: 'Trend weight'
  String get bodyTrendWeight => 'Trend weight';

  /// en: 'Smoothed over about 10 days, so that daily ups and downs even out'
  String get bodyTrendSubtitle =>
      'Smoothed over about 10 days, so that daily ups and downs even out';

  /// en: 'Last weighed: {value}'
  String bodyLastWeighed({required Object value}) => 'Last weighed: ${value}';

  /// en: '{diff} below the highest weight'
  String bodyBelowPeak({required Object diff}) =>
      '${diff} below the highest weight';

  /// en: 'Difference to the trend'
  String get bodyDiffToTrend => 'Difference to the trend';

  /// en: 'Change in 7 days'
  String get bodyChange7d => 'Change in 7 days';

  /// en: 'Change in 30 days'
  String get bodyChange30d => 'Change in 30 days';

  /// en: 'Average of the last 8 weeks: {rate} per week'
  String bodyAvgLast8Weeks({required Object rate}) =>
      'Average of the last 8 weeks: ${rate} per week';

  /// en: 'Highest weight'
  String get bodyHighestWeight => 'Highest weight';

  /// en: 'Weeks'
  String get bodyWeeksMode => 'Weeks';

  /// en: 'Trend'
  String get bodyTrendMode => 'Trend';

  /// en: '4W'
  String get bodyRange4w => '4W';

  /// en: '12W'
  String get bodyRange12w => '12W';

  /// en: '6M'
  String get bodyRange6m => '6M';

  /// en: '1Y'
  String get bodyRange1y => '1Y';

  /// en: 'Goal weight'
  String get bodyGoalWeight => 'Goal weight';

  /// en: 'Goal {value}'
  String bodyGoalLegend({required Object value}) => 'Goal ${value}';

  /// en: '{pct}% reached, {remaining} left'
  String bodyGoalProgress({required Object pct, required Object remaining}) =>
      '${pct}% reached, ${remaining} left';

  /// en: 'Start {value}'
  String bodyGoalStart({required Object value}) => 'Start ${value}';

  /// en: 'Trend {value}'
  String bodyGoalTrend({required Object value}) => 'Trend ${value}';

  /// en: 'Goal {value}'
  String bodyGoalTarget({required Object value}) => 'Goal ${value}';

  /// en: 'Height'
  String get bodyHeight => 'Height';

  /// en: 'Add your height in Body settings to calculate BMI and tape body fat.'
  String get bodyHeightMissing =>
      'Add your height in Body settings to calculate BMI and tape body fat.';

  /// en: 'BMI'
  String get bodyBmi => 'BMI';

  /// en: 'BMI 25'
  String get bodyBmi25 => 'BMI 25';

  /// en: 'BMI 25 = {value}'
  String bodyBmi25Legend({required Object value}) => 'BMI 25 = ${value}';

  /// en: 'Scale values'
  String get bodyScaleValues => 'Scale values';

  /// en: 'Body composition'
  String get bodyComposition => 'Body composition';

  /// en: 'Mass'
  String get bodyCompositionMass => 'Mass';

  /// en: 'Percent'
  String get bodyCompositionPercent => 'Percent';

  /// en: 'Body fat'
  String get bodyFatPct => 'Body fat';

  /// en: 'Fat mass'
  String get bodyFatMass => 'Fat mass';

  /// en: 'Lean mass'
  String get bodyLeanMass => 'Lean mass';

  /// en: 'Muscle'
  String get bodyMuscle => 'Muscle';

  /// en: 'Body water'
  String get bodyWaterPct => 'Body water';

  /// en: 'Visceral fat'
  String get bodyVisceralFat => 'Visceral fat';

  /// en: 'Bone mass'
  String get bodyBone => 'Bone mass';

  /// en: 'Bust'
  String get bodyBust => 'Bust';

  /// en: 'Under bust'
  String get bodyUnderBust => 'Under bust';

  /// en: 'Waist at navel'
  String get bodyWaistNavel => 'Waist at navel';

  /// en: 'At the navel (US Navy men's formula)'
  String get bodyWaistNavelHint => 'At the navel (US Navy men\'s formula)';

  /// en: 'Narrowest waist'
  String get bodyWaistNarrowest => 'Narrowest waist';

  /// en: 'At the narrowest place (US Navy women's formula)'
  String get bodyWaistNarrowestHint =>
      'At the narrowest place (US Navy women\'s formula)';

  /// en: 'Waist (WHO)'
  String get bodyWaistWho => 'Waist (WHO)';

  /// en: 'Halfway between lowest rib and hip bone (WHO ratio)'
  String get bodyWaistWhoHint =>
      'Halfway between lowest rib and hip bone (WHO ratio)';

  /// en: 'Hip'
  String get bodyHip => 'Hip';

  /// en: 'At the widest point of the buttocks'
  String get bodyHipHint => 'At the widest point of the buttocks';

  /// en: 'Thigh'
  String get bodyThigh => 'Thigh';

  /// en: 'Arm'
  String get bodyArm => 'Arm';

  /// en: 'Neck'
  String get bodyNeck => 'Neck';

  /// en: 'Just below the larynx'
  String get bodyNeckHint => 'Just below the larynx';

  /// en: 'Waist-to-hip ratio'
  String get bodyWhr => 'Waist-to-hip ratio';

  /// en: 'Add waist (WHO) and hip to calculate waist-to-hip ratio.'
  String get bodyWhrMissing =>
      'Add waist (WHO) and hip to calculate waist-to-hip ratio.';

  /// en: 'Body fat from tape (US Navy)'
  String get bodyNavyTitle => 'Body fat from tape (US Navy)';

  /// en: 'Both'
  String get bodyNavyBoth => 'Both';

  /// en: 'Women's'
  String get bodyNavyWomen => 'Women\'s';

  /// en: 'Men's'
  String get bodyNavyMen => 'Men\'s';

  /// en: 'Women's formula (NHRC 84-29)'
  String get bodyNavyWomenLabel => 'Women\'s formula (NHRC 84-29)';

  /// en: 'Men's formula (NHRC 84-11)'
  String get bodyNavyMenLabel => 'Men\'s formula (NHRC 84-11)';

  /// en: '{low}–{high} %'
  String bodyNavyRange({required Object low, required Object high}) =>
      '${low}–${high} %';

  /// en: 'Values are outside the valid range (0–100%). Check your measurements.'
  String get bodyNavyInputError =>
      'Values are outside the valid range (0–100%). Check your measurements.';

  /// en: 'Still needed: {fields}'
  String bodyNavyMissing({required Object fields}) => 'Still needed: ${fields}';

  /// en: 'No tape measurements yet.'
  String get bodyTapeEmpty => 'No tape measurements yet.';

  /// en: 'Phases of loss'
  String get bodyPhases => 'Phases of loss';

  /// en: 'Loss since each phase's peak weight'
  String get bodyPhasesHint => 'Loss since each phase\'s peak weight';

  /// en: 'Current phase'
  String get bodyPhaseCurrent => 'Current phase';

  /// en: 'Previous phase'
  String get bodyPhasePrevious => 'Previous phase';

  /// en: '{weeks} wk · from {start}'
  String bodyPhaseSummary({required Object weeks, required Object start}) =>
      '${weeks} wk · from ${start}';

  /// en: '{weeks} wk · {start} – {end}'
  String bodyPhaseRange(
          {required Object weeks,
          required Object start,
          required Object end}) =>
      '${weeks} wk · ${start} – ${end}';

  /// en: 'W{week}'
  String bodyWeekTick({required Object week}) => 'W${week}';

  /// en: 'Milestones'
  String get bodyMilestones => 'Milestones';

  /// en: 'Reached {date}'
  String bodyMilestoneReached({required Object date}) => 'Reached ${date}';

  /// en: '{remaining} left'
  String bodyMilestoneRemaining({required Object remaining}) =>
      '${remaining} left';

  /// en: 'Days with data per year'
  String get bodyCoverage => 'Days with data per year';

  /// en: 'Year'
  String get bodyCoverageYear => 'Year';

  /// en: 'Weight'
  String get bodyCoverageWeight => 'Weight';

  /// en: 'Scale'
  String get bodyCoverageScale => 'Scale';

  /// en: 'Tape'
  String get bodyCoverageTape => 'Tape';

  /// en: 'Single metric'
  String get bodySingleMetric => 'Single metric';

  /// en: '{title} from {start} to {end}: from {first} to {last}'
  String bodyChartSummary(
          {required Object title,
          required Object start,
          required Object end,
          required Object first,
          required Object last}) =>
      '${title} from ${start} to ${end}: from ${first} to ${last}';

  /// en: '{title} on {date}: {value}'
  String bodyChartSingleSummary(
          {required Object title,
          required Object date,
          required Object value}) =>
      '${title} on ${date}: ${value}';

  /// en: 'Phases of loss over {weeks} weeks: {loss}'
  String bodyPhasesChartSummary(
          {required Object weeks, required Object loss}) =>
      'Phases of loss over ${weeks} weeks: ${loss}';

  /// en: 'Weight unit'
  String get bodyWeightUnit => 'Weight unit';

  /// en: 'Length unit'
  String get bodyLengthUnit => 'Length unit';

  /// en: 'kg'
  String get bodyUnitKg => 'kg';

  /// en: 'lb'
  String get bodyUnitLb => 'lb';

  /// en: 'cm'
  String get bodyUnitCm => 'cm';

  /// en: 'in'
  String get bodyUnitIn => 'in';

  /// en: 'Enter a number up to 100'
  String get bodyMaxPercent => 'Enter a number up to 100';

  /// en: 'Delete measurement?'
  String get bodyDeleteMeasurement => 'Delete measurement?';

  /// en: 'This entry will be removed from your diary.'
  String get bodyDeleteMeasurementConfirm =>
      'This entry will be removed from your diary.';

  /// en: 'Measurements CSV'
  String get measurementsCsv => 'Measurements CSV';

  /// en: 'Export measurements (CSV)'
  String get exportMeasurementsCsv => 'Export measurements (CSV)';

  /// en: 'Save your weight, scale and tape entries as CSV'
  String get exportMeasurementsCsvDescription =>
      'Save your weight, scale and tape entries as CSV';

  /// en: 'No measurements to export.'
  String get exportMeasurementsCsvEmpty => 'No measurements to export.';

  /// en: 'Measurements exported'
  String get exportMeasurementsCsvDone => 'Measurements exported';

  /// en: 'Body values'
  String get bodyValuesTable => 'Body values';

  /// en: 'Time'
  String get bodyColumnTime => 'Time';

  /// en: 'Kind'
  String get bodyColumnKind => 'Kind';

  /// en: 'Value'
  String get bodyColumnValue => 'Value';

  /// en: 'Unit'
  String get bodyColumnUnit => 'Unit';

  /// en: 'Source'
  String get bodyColumnSource => 'Source';

  /// en: 'Skip'
  String get skipDose => 'Skip';

  /// en: 'Skip {name}'
  String skipDoseOf({required Object name}) => 'Skip ${name}';

  /// en: 'Skip {name}?'
  String skipDoseQuestion({required Object name}) => 'Skip ${name}?';

  /// en: 'Reason (optional)'
  String get reasonOptional => 'Reason (optional)';

  /// en: 'Skipped'
  String get doseSkipped => 'Skipped';

  /// en: 'Missed'
  String get doseMissed => 'Missed';

  /// en: 'Open'
  String get doseOpen => 'Open';

  /// en: 'Planned'
  String get dosePlanned => 'Planned';

  /// en: 'Overdue'
  String get overdue => 'Overdue';

  /// en: 'Overdue doses'
  String get overdueDoses => 'Overdue doses';

  /// en: 'One at a time: taken, skipped or missed'
  String get overdueReviewHint => 'One at a time: taken, skipped or missed';

  /// en: 'Nothing is overdue.'
  String get overdueNone => 'Nothing is overdue.';

  /// en: 'What you put off waits on Home.'
  String get overdueLaterLeft => 'What you put off waits on Home.';

  /// en: 'Planned for {date}'
  String plannedFor({required Object date}) => 'Planned for ${date}';

  /// en: 'Decide later'
  String get decideLater => 'Decide later';

  /// en: 'Taken on'
  String get takenOn => 'Taken on';

  /// en: 'This is the planned dose'
  String get fillsPlannedDose => 'This is the planned dose';

  /// en: 'Counts toward adherence'
  String get extraDoseCounts => 'Counts toward adherence';

  /// en: 'It fills no planned dose.'
  String get extraDoseCountsHint => 'It fills no planned dose.';

  /// en: 'today'
  String get today => 'today';

  /// en: 'If you took it after all, enter it here.'
  String get takenAfterAllHint => 'If you took it after all, enter it here.';

  /// en: 'Adherence'
  String get adherence => 'Adherence';

  /// en: 'Last {count} days'
  String lastDays({required Object count}) => 'Last ${count} days';

  /// en: 'Since the start'
  String get sinceStart => 'Since the start';

  /// en: 'No past doses yet'
  String get noPastDosesYet => 'No past doses yet';

  /// en: 'Extra dose'
  String get extraDose => 'Extra dose';

  /// en: 'Taken on {date}'
  String enteredFor({required Object date}) => 'Taken on ${date}';

  /// en: 'History'
  String get doseHistory => 'History';

  /// en: 'Dose calendar'
  String get doseCalendar => 'Dose calendar';

  /// en: 'Enter a dose'
  String get enterDose => 'Enter a dose';

  /// en: 'Enter an extra dose'
  String get enterExtraDose => 'Enter an extra dose';

  /// en: 'current'
  String get currentStep => 'current';

  /// en: 'What is left'
  String get whatIsLeft => 'What is left';

  /// en: 'Month'
  String get calendarMonth => 'Month';

  /// en: 'List'
  String get calendarList => 'List';

  /// en: 'Schedule'
  String get schedule => 'Schedule';

  /// en: 'All schedules'
  String get allSchedules => 'All schedules';

  /// en: 'Previous month'
  String get previousMonth => 'Previous month';

  /// en: 'Next month'
  String get nextMonth => 'Next month';

  /// en: 'No doses'
  String get noDoses => 'No doses';

  /// en: 'This week'
  String get thisWeek => 'This week';

  /// en: 'Start of the week'
  String get weekStart => 'Start of the week';

  /// en: 'As usual in your language'
  String get weekStartByLanguage => 'As usual in your language';

  /// en: 'Before: {rule}'
  String ruleBefore({required Object rule}) => 'Before: ${rule}';

  /// en: 'From {date}'
  String fromDate({required Object date}) => 'From ${date}';

  /// en: 'The end date {date} is dropped.'
  String endDateDropped({required Object date}) =>
      'The end date ${date} is dropped.';

  /// en: 'Single doses or steps hold amounts in the old unit. Remove them under Scheduling first and enter them again after this change.'
  String get ownAmountsKeepUnit =>
      'Single doses or steps hold amounts in the old unit. Remove them under Scheduling first and enter them again after this change.';

  /// en: 'Not chosen'
  String get syringeNone => 'Not chosen';

  /// en: 'Vial'
  String get vial => 'Vial';

  /// en: 'Ready to use or still powder'
  String get vialHint => 'Ready to use or still powder';

  /// en: 'New vial'
  String get newVial => 'New vial';

  /// en: 'Ready to use'
  String get vialReady => 'Ready to use';

  /// en: 'Powder'
  String get vialPowder => 'Powder';

  /// en: 'Total amount'
  String get vialByTotal => 'Total amount';

  /// en: 'Strength'
  String get vialByStrength => 'Strength';

  /// en: 'Amount in total'
  String get vialAmount => 'Amount in total';

  /// en: 'Liquid in total'
  String get vialVolume => 'Liquid in total';

  /// en: 'Strength'
  String get vialStrength => 'Strength';

  /// en: 'How many of these'
  String get vialCount => 'How many of these';

  /// en: 'Keep in reserve'
  String get vialReserveSwitch => 'Keep in reserve';

  /// en: 'Nikki does not suggest it when you log a dose.'
  String get vialReserveHint =>
      'Nikki does not suggest it when you log a dose.';

  /// en: 'Blend'
  String get blend => 'Blend';

  /// en: 'Two to ten compounds in one vial'
  String get blendHint => 'Two to ten compounds in one vial';

  /// en: 'Compounds in the vial'
  String get blendParts => 'Compounds in the vial';

  /// en: 'Together'
  String get blendTotalAmount => 'Together';

  /// en: 'In use'
  String get stageInUse => 'In use';

  /// en: 'In reserve'
  String get stageReserve => 'In reserve';

  /// en: 'Empty'
  String get stageEmpty => 'Empty';

  /// en: 'Discarded'
  String get stageDiscarded => 'Discarded';

  /// en: 'Powder'
  String get stagePowder => 'Powder';

  /// en: 'Mixing liquid'
  String get mixingLiquid => 'Mixing liquid';

  /// en: 'Mixing liquids'
  String get mixingLiquids => 'Mixing liquids';

  /// en: 'For example a bottle of BAC water'
  String get mixingLiquidHint => 'For example a bottle of BAC water';

  /// en: 'Liquid in the full bottle'
  String get bottleVolume => 'Liquid in the full bottle';

  /// en: 'Bottle'
  String get bottle => 'Bottle';

  /// en: 'No bottle'
  String get bottleNone => 'No bottle';

  /// en: 'Used so far'
  String get bottleUsed => 'Used so far';

  /// en: 'Brand'
  String get brand => 'Brand';

  /// en: 'Lot number'
  String get lotNumber => 'Lot number';

  /// en: 'Pharmacy'
  String get pharmacy => 'Pharmacy';

  /// en: 'Mixed on'
  String get mixedOn => 'Mixed on';

  /// en: 'Opened on'
  String get openedOn => 'Opened on';

  /// en: 'Expires on'
  String get expiresOn => 'Expires on';

  /// en: 'Discard on'
  String get discardOn => 'Discard on';

  /// en: 'Remove the date'
  String get clearDate => 'Remove the date';

  /// en: 'Details'
  String get vialDetails => 'Details';

  /// en: 'Edit details'
  String get editDetails => 'Edit details';

  /// en: 'Left'
  String get left => 'Left';

  /// en: '{left} left'
  String leftOf({required Object left}) => '${left} left';

  /// en: 'of {total}'
  String leftOfTotal({required Object total}) => 'of ${total}';

  /// en: 'Mix'
  String get mixVial => 'Mix';

  /// en: 'Liquid added'
  String get mixingLiquidAdded => 'Liquid added';

  /// en: 'From another bottle too'
  String get anotherBottle => 'From another bottle too';

  /// en: 'Remove this liquid'
  String get removeBottle => 'Remove this liquid';

  /// en: 'In it afterwards'
  String get mixedResult => 'In it afterwards';

  /// en: 'Add liquid'
  String get addLiquid => 'Add liquid';

  /// en: 'It gets weaker, the draw bigger.'
  String get addLiquidHint => 'It gets weaker, the draw bigger.';

  /// en: 'Change liquid'
  String get changeLiquid => 'Change liquid';

  /// en: 'Fill in one. Nikki works out the other two.'
  String get liquidExplanation => 'Fill in one. Nikki works out the other two.';

  /// en: 'Liquid added'
  String get liquidAdded => 'Liquid added';

  /// en: 'Before'
  String get before => 'Before';

  /// en: 'After'
  String get after => 'After';

  /// en: 'What changes'
  String get strengthChanges => 'What changes';

  /// en: 'What is left'
  String get amountStays => 'What is left';

  /// en: 'Check this one yourself'
  String get checkYourself => 'Check this one yourself';

  /// en: 'You typed its draw: {draw}'
  String checkYourselfHint({required Object draw}) =>
      'You typed its draw: ${draw}';

  /// en: 'This also changes the strength of {name} now.'
  String strengthChangeNotice({required Object name}) =>
      'This also changes the strength of ${name} now.';

  /// en: 'Save anyway'
  String get applyChange => 'Save anyway';

  /// en: 'Which one is right?'
  String get doseQuestions => 'Which one is right?';

  /// en: '{date}: entered with {typed}, but it was {real}.'
  String doseQuestion(
          {required Object date,
          required Object typed,
          required Object real}) =>
      '${date}: entered with ${typed}, but it was ${real}.';

  /// en: '{draw} drawn, that was {dose}'
  String keepDrawnAnswer({required Object draw, required Object dose}) =>
      '${draw} drawn, that was ${dose}';

  /// en: '{dose} taken, that was {draw}'
  String keepDoseAnswer({required Object dose, required Object draw}) =>
      '${dose} taken, that was ${draw}';

  /// en: 'Which strength did it have?'
  String get doseHasQuestion => 'Which strength did it have?';

  /// en: 'The strength was another one at that time. Answer it on the supply's page.'
  String get doseHasQuestionHint =>
      'The strength was another one at that time. Answer it on the supply\'s page.';

  /// en: 'Adjust what is left'
  String get adjustVial => 'Adjust what is left';

  /// en: 'Something was spilled, or you counted'
  String get adjustVialHint => 'Something was spilled, or you counted';

  /// en: 'Left in it now'
  String get leftInVialNow => 'Left in it now';

  /// en: 'Reason'
  String get adjustmentReason => 'Reason';

  /// en: 'Spilled'
  String get reasonSpilled => 'Spilled';

  /// en: 'Measured again'
  String get reasonCounted => 'Measured again';

  /// en: 'Other'
  String get reasonOther => 'Other';

  /// en: 'Edited'
  String get reasonEdited => 'Edited';

  /// en: 'Import'
  String get reasonImport => 'Import';

  /// en: 'Delete this adjustment?'
  String get deleteAdjustment => 'Delete this adjustment?';

  /// en: 'Delete this liquid?'
  String get deleteLiquid => 'Delete this liquid?';

  /// en: 'Put in reserve'
  String get putInReserve => 'Put in reserve';

  /// en: 'Use this vial'
  String get putInUse => 'Use this vial';

  /// en: 'Mark as discarded'
  String get discardVial => 'Mark as discarded';

  /// en: 'Its history stays.'
  String get discardVialHint => 'Its history stays.';

  /// en: 'At the start'
  String get vialFilled => 'At the start';

  /// en: 'Correct the start'
  String get correctStart => 'Correct the start';

  /// en: 'Another unit would turn earlier amounts into other ones'
  String get unitWouldChange =>
      'Another unit would turn earlier amounts into other ones';

  /// en: 'Mixed'
  String get vialMixed => 'Mixed';

  /// en: 'with {amount} lost'
  String historyWaste({required Object amount}) => 'with ${amount} lost';

  /// en: 'Adjusted'
  String get historyAdjustment => 'Adjusted';

  /// en: 'Liquid added'
  String get historyLiquid => 'Liquid added';

  /// en: 'then {left}'
  String historyLeft({required Object left}) => 'then ${left}';

  /// en: 'new strength {strength}'
  String historyNewStrength({required Object strength}) =>
      'new strength ${strength}';

  /// en: 'Show all ({count})'
  String moreHistory({required Object count}) => 'Show all (${count})';

  /// en: 'Without a date'
  String get undated => 'Without a date';

  /// en: 'Draw'
  String get drawTitle => 'Draw';

  /// en: '{units} ({volume})'
  String drawPair({required Object units, required Object volume}) =>
      '${units} (${volume})';

  /// en: '{draw} on a syringe with {size}'
  String drawOnSyringe({required Object draw, required Object size}) =>
      '${draw} on a syringe with ${size}';

  /// en: 'In this draw'
  String get inThisDraw => 'In this draw';

  /// en: 'Take the rest from another one'
  String get takeRestFrom => 'Take the rest from another one';

  /// en: 'Only from one'
  String get onlyOneVial => 'Only from one';

  /// en: '1. {name}'
  String firstVial({required Object name}) => '1. ${name}';

  /// en: '2. {name}'
  String secondVial({required Object name}) => '2. ${name}';

  /// en: 'Taken from two'
  String get splitVials => 'Taken from two';

  /// en: 'Deleted supply'
  String get deletedVial => 'Deleted supply';

  /// en: 'Smaller than what came from the other one'
  String get splitTooSmall => 'Smaller than what came from the other one';

  /// en: 'What happened to the strength?'
  String get strengthWrongTitle => 'What happened to the strength?';

  /// en: 'It was wrong from the start'
  String get strengthWrongFromStart => 'It was wrong from the start';

  /// en: 'The liquid stays, the amount is worked out anew.'
  String get strengthWrongFromStartHint =>
      'The liquid stays, the amount is worked out anew.';

  /// en: 'I added liquid'
  String get strengthLiquidAdded => 'I added liquid';

  /// en: 'The amount stays, it gets weaker.'
  String get strengthLiquidAddedHint => 'The amount stays, it gets weaker.';

  /// en: 'Liquid was added to this. Correct volume and strength in the entries on its page.'
  String get strengthInEntries =>
      'Liquid was added to this. Correct volume and strength in the entries on its page.';

  /// en: 'Mixing calculator'
  String get mixingCalculator => 'Mixing calculator';

  /// en: 'New vial'
  String get calculatorNewVial => 'New vial';

  /// en: 'Vial in use'
  String get calculatorInUse => 'Vial in use';

  /// en: 'Choose a vial'
  String get calculatorChooseVial => 'Choose a vial';

  /// en: 'Dose'
  String get calculatorDose => 'Dose';

  /// en: 'No vial is in use.'
  String get calculatorNoVials => 'No vial is in use.';

  /// en: 'Nikki calculates with what you type in and suggests nothing.'
  String get calculatorArithmetic =>
      'Nikki calculates with what you type in and suggests nothing.';

  /// en: 'No liquid yet'
  String get problemNotMixed => 'No liquid yet';

  /// en: 'The strength is missing'
  String get problemNoStrength => 'The strength is missing';

  /// en: 'The amount is missing'
  String get problemNoDose => 'The amount is missing';

  /// en: 'It was empty when the liquid came in'
  String get problemEmptyWhenLiquidCame =>
      'It was empty when the liquid came in';

  /// en: 'Nothing is left in it'
  String get problemEmpty => 'Nothing is left in it';

  /// en: 'Enter a number above 0'
  String get problemNotPositive => 'Enter a number above 0';

  /// en: 'This takes liquid away. If some is missing, adjust what is left. If the strength was wrong from the start, correct it there.'
  String get problemTakesLiquidAway =>
      'This takes liquid away. If some is missing, adjust what is left. If the strength was wrong from the start, correct it there.';

  /// en: 'This is not after the mixing'
  String get problemBeforeMixing => 'This is not after the mixing';

  /// en: 'The bottle does not hold that much'
  String get problemBottleTooEmpty => 'The bottle does not hold that much';

  /// en: 'It does not hold that much'
  String get problemVialTooEmpty => 'It does not hold that much';

  /// en: 'More than it ever held'
  String get problemMoreThanItHeld => 'More than it ever held';

  /// en: 'Does not fit into this syringe'
  String get problemSyringeTooSmall => 'Does not fit into this syringe';

  /// en: 'The compounds have different units'
  String get problemDifferentUnits => 'The compounds have different units';

  /// en: 'Answer the questions about earlier doses first'
  String get problemDosesToAnswer =>
      'Answer the questions about earlier doses first';

  /// en: 'Delete {name}?'
  String deleteVialQuestion({required Object name}) => 'Delete ${name}?';

  /// en: 'The liquid goes back into its bottle. If you used the vial, mark it as discarded instead: then its history stays.'
  String get deleteMixedVialHint =>
      'The liquid goes back into its bottle. If you used the vial, mark it as discarded instead: then its history stays.';

  /// en: 'Time'
  String get time => 'Time';

  /// en: 'Syringe'
  String get syringeSize => 'Syringe';

  /// en: 'In it afterwards'
  String get volumeAfterwards => 'In it afterwards';

  /// en: 'Strength afterwards'
  String get strengthAfterwards => 'Strength afterwards';

  /// en: 'Compound (optional)'
  String get compoundOptional => 'Compound (optional)';

  /// en: 'Sign in'
  String get signIn => 'Sign in';

  /// en: 'Sign in again'
  String get signInAgain => 'Sign in again';

  /// en: 'Sign out'
  String get signOut => 'Sign out';

  /// en: 'Energy eaten'
  String get energyEaten => 'Energy eaten';

  /// en: 'Calorie goal'
  String get energyGoal => 'Calorie goal';

  /// en: 'Carbohydrates'
  String get carbs => 'Carbohydrates';

  /// en: 'Protein'
  String get protein => 'Protein';

  /// en: 'Fat'
  String get fat => 'Fat';

  /// en: 'Water'
  String get water => 'Water';

  /// en: 'Active energy'
  String get activeEnergy => 'Active energy';

  /// en: 'Meals'
  String get meals => 'Meals';

  /// en: 'Meal'
  String get meal => 'Meal';

  /// en: 'Nutrients'
  String get nutrients => 'Nutrients';

  /// en: 'Linked apps'
  String get linkedApps => 'Linked apps';

  /// en: 'Mi Fit, YAZIO and Health Connect'
  String get linkedAppsDescription => 'Mi Fit, YAZIO and Health Connect';

  /// en: 'Mi Fit and YAZIO do not offer this access officially. It can stop working at any time, and your diary stays as it is.'
  String get linkedAppsUnofficial =>
      'Mi Fit and YAZIO do not offer this access officially. It can stop working at any time, and your diary stays as it is.';

  /// en: 'Weight and body values from your Xiaomi scale'
  String get miFitDescription =>
      'Weight and body values from your Xiaomi scale';

  /// en: 'Meals, water, steps, weight and your calorie goal'
  String get yazioDescription =>
      'Meals, water, steps, weight and your calorie goal';

  /// en: 'Signed in as'
  String get signedInAs => 'Signed in as';

  /// en: 'Sync now'
  String get fetchNow => 'Sync now';

  /// en: 'Not synced yet'
  String get neverFetched => 'Not synced yet';

  /// en: 'Last sync {date}'
  String lastFetched({required Object date}) => 'Last sync ${date}';

  /// en: 'Day {done} of {total}'
  String fetchProgress({required Object done, required Object total}) =>
      'Day ${done} of ${total}';

  /// en: '{app} can't be reached. Check your connection.'
  String appUnreachable({required Object app}) =>
      '${app} can\'t be reached. Check your connection.';

  /// en: '{app} got too many requests. Try again in a few hours.'
  String appBusy({required Object app}) =>
      '${app} got too many requests. Try again in a few hours.';

  /// en: '{app} did not accept this address or password. Check both and try again.'
  String appWrongPassword({required Object app}) =>
      '${app} did not accept this address or password. Check both and try again.';

  /// en: 'Xiaomi asks for a check that Nikki can't show. Sign in once at account.xiaomi.com in your browser, then try again here.'
  String get appNeedsBrowser =>
      'Xiaomi asks for a check that Nikki can\'t show. Sign in once at account.xiaomi.com in your browser, then try again here.';

  /// en: '{app} no longer accepts this sign-in. Sign in again.'
  String appSignedOut({required Object app}) =>
      '${app} no longer accepts this sign-in. Sign in again.';

  /// en: '{app} sent something Nikki can't read. What is in your diary stays.'
  String appNonsense({required Object app}) =>
      '${app} sent something Nikki can\'t read. What is in your diary stays.';

  /// en: '{app} did not answer as expected. Try again later.'
  String appFailed({required Object app}) =>
      '${app} did not answer as expected. Try again later.';

  /// en: 'This phone could not save it. Check the free space.'
  String get appNotStored =>
      'This phone could not save it. Check the free space.';

  /// en: 'This phone can't read the saved sign-in any more. Sign in again, your diary is still here.'
  String get appUnreadable =>
      'This phone can\'t read the saved sign-in any more. Sign in again, your diary is still here.';

  /// en: 'Sign in to {app}'
  String signInToApp({required Object app}) => 'Sign in to ${app}';

  /// en: 'Email address'
  String get emailAddress => 'Email address';

  /// en: 'Xiaomi account'
  String get xiaomiUser => 'Xiaomi account';

  /// en: 'Email, phone number or ID'
  String get xiaomiUserHint => 'Email, phone number or ID';

  /// en: 'Password'
  String get password => 'Password';

  /// en: 'Show password'
  String get showPassword => 'Show password';

  /// en: 'Hide password'
  String get hidePassword => 'Hide password';

  /// en: 'Your password goes to {app} once and is not saved. The sign-in stays on this phone and is in no backup.'
  String passwordUsedOnce({required Object app}) =>
      'Your password goes to ${app} once and is not saved. The sign-in stays on this phone and is in no backup.';

  /// en: 'Enter code'
  String get enterCode => 'Enter code';

  /// en: 'Code'
  String get code => 'Code';

  /// en: 'Xiaomi sent you a code.'
  String get codeSent => 'Xiaomi sent you a code.';

  /// en: 'Xiaomi sent a code to {target}.'
  String codeSentTo({required Object target}) =>
      'Xiaomi sent a code to ${target}.';

  /// en: 'This code is wrong or has expired. Cancel and sign in again for a new one.'
  String get wrongCode =>
      'This code is wrong or has expired. Cancel and sign in again for a new one.';

  /// en: 'Sign out of {app}?'
  String signOutOfApp({required Object app}) => 'Sign out of ${app}?';

  /// en: 'What {app} brought into your diary can stay or go too. Values you typed or corrected yourself always stay.'
  String signOutOfAppQuestion({required Object app}) =>
      'What ${app} brought into your diary can stay or go too. Values you typed or corrected yourself always stay.';

  /// en: 'Keep data'
  String get keepAppData => 'Keep data';

  /// en: 'Delete data'
  String get deleteAppData => 'Delete data';

  /// en: 'Signing out did not work. Try again.'
  String get signOutFailed => 'Signing out did not work. Try again.';

  /// en: 'Take into use'
  String get takeIntoUse => 'Take into use';

  /// en: 'Open'
  String get openPart => 'Open';

  /// en: 'Notes today as the day it was opened'
  String get openPartHint => 'Notes today as the day it was opened';

  /// en: 'Mark as empty'
  String get markEmpty => 'Mark as empty';

  /// en: 'Sets what is left to zero'
  String get markEmptyHint => 'Sets what is left to zero';

  /// en: 'Bring back'
  String get bringBack => 'Bring back';

  /// en: 'Pack'
  String get batch => 'Pack';

  /// en: 'Packs'
  String get batches => 'Packs';

  /// en: 'Group as a pack'
  String get batchSwitch => 'Group as a pack';

  /// en: 'Nikki shows how many are still unopened.'
  String get batchSwitchHint => 'Nikki shows how many are still unopened.';

  /// en: 'Bought on'
  String get boughtOn => 'Bought on';

  /// en: 'Unopened'
  String get unopened => 'Unopened';

  /// en: '{count} of {total}'
  String unopenedOf({required Object count, required Object total}) =>
      '${count} of ${total}';

  /// en: '{count} of {total} unopened'
  String unopenedOfSummary({required Object count, required Object total}) =>
      '${count} of ${total} unopened';

  /// en: 'In this pack'
  String get batchContents => 'In this pack';

  /// en: 'Nothing is in this pack any more.'
  String get batchIsEmpty => 'Nothing is in this pack any more.';

  /// en: 'What is in it stays. Its photos and certificates are deleted.'
  String get deleteBatchHint =>
      'What is in it stays. Its photos and certificates are deleted.';

  /// en: 'Photos and certificates'
  String get photosAndCertificates => 'Photos and certificates';

  /// en: 'They stay on this phone and in your backups.'
  String get photosAndCertificatesHint =>
      'They stay on this phone and in your backups.';

  /// en: 'Take a photo'
  String get takePhoto => 'Take a photo';

  /// en: 'Choose a photo or PDF'
  String get chooseFile => 'Choose a photo or PDF';

  /// en: 'Not on this phone'
  String get fileMissing => 'Not on this phone';

  /// en: 'Nikki takes photos and PDF files.'
  String get fileUnsupported => 'Nikki takes photos and PDF files.';

  /// en: 'This did not work: {error}'
  String fileFailed({required Object error}) => 'This did not work: ${error}';

  /// en: 'No app on this phone opens this file.'
  String get noAppForFile => 'No app on this phone opens this file.';

  /// en: 'Nikki can't show this photo.'
  String get photoUnreadable => 'Nikki can\'t show this photo.';

  /// en: 'Running low'
  String get lowStock => 'Running low';

  /// en: 'Not enough for the dose on {date}'
  String runsOutOn({required Object date}) =>
      'Not enough for the dose on ${date}';

  /// en: 'Expired on'
  String get expiredOn => 'Expired on';

  /// en: 'Low stock'
  String get stockLimits => 'Low stock';

  /// en: 'From when Nikki points it out'
  String get stockLimitsDescription => 'From when Nikki points it out';

  /// en: 'An empty field switches it off.'
  String get stockLimitsHint => 'An empty field switches it off.';

  /// en: 'Vials, pens and the like'
  String get limitVials => 'Vials, pens and the like';

  /// en: 'Mixing liquids'
  String get limitBottles => 'Mixing liquids';

  /// en: 'Tablets, patches, needles and the like'
  String get limitPieces => 'Tablets, patches, needles and the like';

  /// en: 'Before it runs out, expires or is to be discarded'
  String get limitDays => 'Before it runs out, expires or is to be discarded';

  /// en: 'From {value} % left'
  String limitVialsValue({required Object value}) => 'From ${value} % left';

  /// en: 'From {value} mL left'
  String limitBottlesValue({required Object value}) => 'From ${value} mL left';

  /// en: 'Off'
  String get limitOff => 'Off';

  /// en: 'Only whole numbers up to {max}'
  String limitWhole({required Object max}) => 'Only whole numbers up to ${max}';

  /// en: 'Groups'
  String get siteGroups => 'Groups';

  /// en: 'New group'
  String get newSiteGroup => 'New group';

  /// en: 'Edit group'
  String get editSiteGroup => 'Edit group';

  /// en: 'A schedule with a group only rotates through its sites. Every dose counts, whatever its schedule.'
  String get siteGroupsHint =>
      'A schedule with a group only rotates through its sites. Every dose counts, whatever its schedule.';

  /// en: 'Choose at least one site.'
  String get siteGroupNoSite => 'Choose at least one site.';

  /// en: 'Schedules with this group go back to all sites. Past doses stay.'
  String get siteGroupDeleteHint =>
      'Schedules with this group go back to all sites. Past doses stay.';

  /// en: 'There is already a group with this name.'
  String get siteGroupTaken => 'There is already a group with this name.';

  /// en: 'Sites'
  String get siteRotation => 'Sites';

  /// en: 'All sites'
  String get siteRotationAll => 'All sites';

  /// en: 'Other sites'
  String get siteRotationOther => 'Other sites';

  /// en: 'Suggested'
  String get siteSuggested => 'Suggested';

  /// en: 'Never used'
  String get siteNeverUsed => 'Never used';

  /// en: 'Last used: {when}'
  String siteLastUse({required Object when}) => 'Last used: ${when}';

  /// en: 'Rename site'
  String get siteRename => 'Rename site';

  /// en: 'Past doses get the new name too.'
  String get siteRenameHint => 'Past doses get the new name too.';

  /// en: 'There is already a site with this name.'
  String get siteTaken => 'There is already a site with this name.';

  /// en: 'Delete site'
  String get siteDelete => 'Delete site';

  /// en: 'It is no longer suggested. Past doses keep it.'
  String get siteDeleteHint => 'It is no longer suggested. Past doses keep it.';

  /// en: 'Bring back'
  String get siteBringBack => 'Bring back';

  /// en: 'Deleted, but in past doses'
  String get sitesEarlier => 'Deleted, but in past doses';

  /// en: 'Start with twelve sites'
  String get sitesTwelve => 'Start with twelve sites';

  /// en: 'Pick which ones to add. You can rename and delete them.'
  String get sitesTwelveHint =>
      'Pick which ones to add. You can rename and delete them.';

  /// en: 'Upper left abdomen'
  String get siteUpperLeftAbdomen => 'Upper left abdomen';

  /// en: 'Upper right abdomen'
  String get siteUpperRightAbdomen => 'Upper right abdomen';

  /// en: 'Lower left abdomen'
  String get siteLowerLeftAbdomen => 'Lower left abdomen';

  /// en: 'Lower right abdomen'
  String get siteLowerRightAbdomen => 'Lower right abdomen';

  /// en: 'Left hip'
  String get siteLeftHip => 'Left hip';

  /// en: 'Right hip'
  String get siteRightHip => 'Right hip';

  /// en: 'Food'
  String get bodyFood => 'Food';

  /// en: 'No food yet. It comes with YAZIO, under Settings, or from its exported files.'
  String get foodEmpty =>
      'No food yet. It comes with YAZIO, under Settings, or from its exported files.';

  /// en: 'Breakfast'
  String get breakfast => 'Breakfast';

  /// en: 'Lunch'
  String get lunch => 'Lunch';

  /// en: 'Dinner'
  String get dinner => 'Dinner';

  /// en: 'Snacks'
  String get snacks => 'Snacks';

  /// en: 'Other'
  String get otherMeals => 'Other';

  /// en: 'Fiber'
  String get fiber => 'Fiber';

  /// en: 'Sugar'
  String get sugar => 'Sugar';

  /// en: 'Saturated fat'
  String get saturatedFat => 'Saturated fat';

  /// en: 'Salt'
  String get salt => 'Salt';

  /// en: 'Alcohol'
  String get alcohol => 'Alcohol';

  /// en: 'Without a name'
  String get unnamedFood => 'Without a name';

  /// en: 'Today so far'
  String get soFarToday => 'Today so far';

  /// en: 'Goal {value}'
  String goalOfDay({required Object value}) => 'Goal ${value}';

  /// en: 'No more than the calorie goal'
  String get upToGoal => 'No more than the calorie goal';

  /// en: '{within} of {days} days'
  String upToGoalDays({required Object within, required Object days}) =>
      '${within} of ${days} days';

  /// en: 'Weeks'
  String get foodWeeks => 'Weeks';

  /// en: 'All weeks'
  String get allWeeks => 'All weeks';

  /// en: 'Average per day'
  String get averagePerDay => 'Average per day';

  /// en: 'Share of each meal'
  String get mealShares => 'Share of each meal';

  /// en: 'Days of the week'
  String get weekdayPattern => 'Days of the week';

  /// en: 'Most energy from'
  String get mostEnergyFrom => 'Most energy from';

  /// en: 'Search foods'
  String get searchFoods => 'Search foods';

  /// en: 'Nothing found'
  String get noFoodFound => 'Nothing found';

  /// en: '{kcal} on average each time'
  String averageEachTime({required Object kcal}) =>
      '${kcal} on average each time';

  /// en: '26 weeks'
  String get trackingCalendar => '26 weeks';

  /// en: 'Food'
  String get trackedFood => 'Food';

  /// en: 'Only a weigh-in'
  String get trackedWeightOnly => 'Only a weigh-in';

  /// en: 'No entry'
  String get trackedNothing => 'No entry';

  /// en: 'Days with food: {food}, only a weigh-in: {weight}'
  String trackedSummary({required Object food, required Object weight}) =>
      'Days with food: ${food}, only a weigh-in: ${weight}';

  /// en: 'All days'
  String get allDays => 'All days';

  /// en: 'Day'
  String get dayTitle => 'Day';

  /// en: 'Earlier day'
  String get earlierDay => 'Earlier day';

  /// en: 'Later day'
  String get laterDay => 'Later day';

  /// en: 'Nothing is entered on this day.'
  String get dayEmpty => 'Nothing is entered on this day.';

  /// en: 'Doses'
  String get doses => 'Doses';

  /// en: 'No day has all of this.'
  String get noDayMatches => 'No day has all of this.';

  /// en: 'Food values over time'
  String get foodValues => 'Food values over time';

  /// en: 'Value'
  String get foodValue => 'Value';

  /// en: 'Only days on which every entry has this value'
  String get onlyCompleteDays =>
      'Only days on which every entry has this value';

  /// en: 'No values in this time.'
  String get noValues => 'No values in this time.';

  /// en: 'Energy'
  String get energy => 'Energy';

  /// en: 'Expenditure and balance'
  String get energyOpen => 'Expenditure and balance';

  /// en: 'Balance'
  String get energyBalance => 'Balance';

  /// en: 'Expenditure'
  String get energyExpenditure => 'Expenditure';

  /// en: 'Eaten'
  String get energyIntake => 'Eaten';

  /// en: 'Resting energy'
  String get energyResting => 'Resting energy';

  /// en: '{value} a day'
  String perDay({required Object value}) => '${value} a day';

  /// en: 'Estimate from food, weight and body fat'
  String get energyEstimate => 'Estimate from food, weight and body fat';

  /// en: 'Calculated from your entries, not measured. It says nothing about how much you should eat.'
  String get energyMeaning =>
      'Calculated from your entries, not measured. It says nothing about how much you should eat.';

  /// en: 'Still needed for an estimate'
  String get energyMissing => 'Still needed for an estimate';

  /// en: 'Food on {needed} of {days} days, so far on {have}'
  String energyNeedsFood(
          {required Object needed,
          required Object days,
          required Object have}) =>
      'Food on ${needed} of ${days} days, so far on ${have}';

  /// en: 'Weigh-ins on {needed} days, the first and last {span} days apart. So far on {have}, {apart} days apart'
  String energyNeedsWeighIns(
          {required Object needed,
          required Object span,
          required Object have,
          required Object apart}) =>
      'Weigh-ins on ${needed} days, the first and last ${span} days apart. So far on ${have}, ${apart} days apart';

  /// en: 'Body fat, at least once in these {days} days'
  String energyNeedsBodyFat({required Object days}) =>
      'Body fat, at least once in these ${days} days';

  /// en: 'Food and weight in these days don't fit together. Check the entries.'
  String get energyContradiction =>
      'Food and weight in these days don\'t fit together. Check the entries.';

  /// en: 'Food that is not logged makes the expenditure look lower.'
  String get energyUnlogged =>
      'Food that is not logged makes the expenditure look lower.';

  /// en: 'How this is calculated'
  String get howCalculated => 'How this is calculated';

  /// en: 'Sum of the logged days ÷ {days} days = {kcal}. Days without entries are left out.'
  String formulaIntake({required Object days, required Object kcal}) =>
      'Sum of the logged days ÷ ${days} days = ${kcal}. Days without entries are left out.';

  /// en: 'A straight line through {count} weigh-ins gives {change} in {days} days, starting at {start}.'
  String formulaWeight(
          {required Object count,
          required Object change,
          required Object days,
          required Object start}) =>
      'A straight line through ${count} weigh-ins gives ${change} in ${days} days, starting at ${start}.';

  /// en: 'Body fat {pct} of {start} = {fat}'
  String formulaFat(
          {required Object pct, required Object start, required Object fat}) =>
      'Body fat ${pct} of ${start} = ${fat}';

  /// en: 'Of the change, {fat} is fat and {lean} is lean mass.'
  String formulaSplit({required Object fat, required Object lean}) =>
      'Of the change, ${fat} is fat and ${lean} is lean mass.';

  /// en: 'Eaten {intake} − balance ({balance}) = {expenditure}'
  String formulaExpenditure(
          {required Object intake,
          required Object balance,
          required Object expenditure}) =>
      'Eaten ${intake} − balance (${balance}) = ${expenditure}';

  /// en: 'Share a summary'
  String get shareSummary => 'Share a summary';

  /// en: 'Summary'
  String get summary => 'Summary';

  /// en: 'This is exactly the text that is shared. You choose with whom.'
  String get summaryHint =>
      'This is exactly the text that is shared. You choose with whom.';

  /// en: 'Share text'
  String get shareText => 'Share text';

  /// en: 'The text could not be shared.'
  String get shareFailed => 'The text could not be shared.';

  /// en: 'Trend {value}, {change} in 30 days'
  String summaryTrend({required Object value, required Object change}) =>
      'Trend ${value}, ${change} in 30 days';

  /// en: 'Last weeks'
  String get summaryLastWeeks => 'Last weeks';

  /// en: 'Each point covers the 28 days before it'
  String get energyChartHint => 'Each point covers the 28 days before it';

  /// en: 'Sleep'
  String get sleep => 'Sleep';

  /// en: 'Heart rate'
  String get heartRate => 'Heart rate';

  /// en: 'Resting heart rate'
  String get restingHeartRate => 'Resting heart rate';

  /// en: 'Heart rate variability'
  String get hrv => 'Heart rate variability';

  /// en: 'Blood pressure'
  String get bloodPressure => 'Blood pressure';

  /// en: 'Systolic'
  String get systolic => 'Systolic';

  /// en: 'Diastolic'
  String get diastolic => 'Diastolic';

  /// en: '{hours} h {minutes} min'
  String hoursAndMinutes({required Object hours, required Object minutes}) =>
      '${hours} h ${minutes} min';

  /// en: 'Sleep, heart rate, blood pressure, steps and more from other apps on this phone'
  String get healthConnectDescription =>
      'Sleep, heart rate, blood pressure, steps and more from other apps on this phone';

  /// en: 'Choose values'
  String get healthConnectChoose => 'Choose values';

  /// en: 'Nikki only reads, only what you tick, and sends it to nobody. A value from Health Connect counts only on days on which no other source has it.'
  String get healthConnectChooseHint =>
      'Nikki only reads, only what you tick, and sends it to nobody. A value from Health Connect counts only on days on which no other source has it.';

  /// en: 'Allow and read'
  String get healthConnectAllow => 'Allow and read';

  /// en: 'Open Health Connect'
  String get healthConnectOpen => 'Open Health Connect';

  /// en: 'See and change there what each app may read'
  String get healthConnectOpenHint =>
      'See and change there what each app may read';

  /// en: 'Health Connect does not run on this phone.'
  String get healthConnectMissing =>
      'Health Connect does not run on this phone.';

  /// en: 'Health Connect is missing or too old. Install or update it, then come back.'
  String get healthConnectOutdated =>
      'Health Connect is missing or too old. Install or update it, then come back.';

  /// en: 'Get Health Connect'
  String get healthConnectInstall => 'Get Health Connect';

  /// en: 'Nothing was allowed. If Health Connect no longer asks, allow it there yourself.'
  String get healthConnectNothingAllowed =>
      'Nothing was allowed. If Health Connect no longer asks, allow it there yourself.';

  /// en: 'Reading stopped because Nikki was closed. It goes on when Nikki is open.'
  String get healthConnectInterrupted =>
      'Reading stopped because Nikki was closed. It goes on when Nikki is open.';

  /// en: 'Everything from before'
  String get healthConnectHistory => 'Everything from before';

  /// en: 'Without it, Health Connect only gives the last 30 days'
  String get healthConnectHistoryHint =>
      'Without it, Health Connect only gives the last 30 days';

  /// en: 'Not allowed at the moment'
  String get healthNotAllowed => 'Not allowed at the moment';

  /// en: 'How long you slept, on the day you woke up'
  String get healthSleepDescription =>
      'How long you slept, on the day you woke up';

  /// en: 'The average of each day'
  String get healthAverageDescription => 'The average of each day';

  /// en: 'RMSSD, the average of each day'
  String get healthHrvDescription => 'RMSSD, the average of each day';

  /// en: 'Both values, the average of each day'
  String get healthBloodPressureDescription =>
      'Both values, the average of each day';

  /// en: 'The sum of each day'
  String get healthStepsDescription => 'The sum of each day';

  /// en: 'What Health Connect counts as burned by moving'
  String get healthActiveEnergyDescription =>
      'What Health Connect counts as burned by moving';

  /// en: 'The average of each day'
  String get healthWeightDescription => 'The average of each day';

  /// en: 'Energy, carbs, protein and fat of each day, not the single meals'
  String get healthFoodDescription =>
      'Energy, carbs, protein and fat of each day, not the single meals';

  /// en: 'What you drank each day'
  String get healthWaterDescription => 'What you drank each day';

  /// en: '{app} no longer lets Nikki read. Allow it again. Your diary stays as it is.'
  String appNotAllowed({required Object app}) =>
      '${app} no longer lets Nikki read. Allow it again. Your diary stays as it is.';

  /// en: 'Disconnect'
  String get disconnect => 'Disconnect';

  /// en: 'Disconnect {app}?'
  String disconnectApp({required Object app}) => 'Disconnect ${app}?';

  /// en: 'Disconnecting did not work. Try again.'
  String get disconnectFailed => 'Disconnecting did not work. Try again.';

  /// en: 'Values'
  String get dayValues => 'Values';

  /// en: 'Values of a day'
  String get dayValuesOfDay => 'Values of a day';

  /// en: 'Sleep, heart rate, blood pressure, steps, food and more'
  String get dayValuesSubtitle =>
      'Sleep, heart rate, blood pressure, steps, food and more';

  /// en: 'What you type here counts instead of what an app sent, and no sync changes it. Clear a field to delete its value.'
  String get dayValuesHint =>
      'What you type here counts instead of what an app sent, and no sync changes it. Clear a field to delete its value.';

  /// en: 'No values yet. Tap + to type some, or connect Health Connect in the settings.'
  String get dayValuesEmpty =>
      'No values yet. Tap + to type some, or connect Health Connect in the settings.';

  /// en: 'Sleep, hours'
  String get sleepHours => 'Sleep, hours';

  /// en: 'Sleep, minutes'
  String get sleepMinutes => 'Sleep, minutes';

  /// en: 'At most {highest}'
  String valueTooHigh({required Object highest}) => 'At most ${highest}';

  /// en: 'Last on {date}'
  String lastOn({required Object date}) => 'Last on ${date}';

  /// en: 'Nikki reads only the values you tick and shows them in your diary. They become part of your diary and of its backups. Nikki sends them to nobody and writes nothing into Health Connect.'
  String get healthConnectReasons =>
      'Nikki reads only the values you tick and shows them in your diary. They become part of your diary and of its backups. Nikki sends them to nobody and writes nothing into Health Connect.';

  /// en: '{app} only takes the permissions back once Nikki was closed. Close Nikki completely, open it again and then connect.'
  String appNeedsRestart({required Object app}) =>
      '${app} only takes the permissions back once Nikki was closed. Close Nikki completely, open it again and then connect.';

  /// en: 'This comes from your meals. Type another value instead.'
  String get valueFromMeals =>
      'This comes from your meals. Type another value instead.';

  /// en: 'Delete these values?'
  String get deleteDayValues => 'Delete these values?';

  /// en: 'They disappear from this day, no matter where they came from. Later syncs do not bring them back.'
  String get deleteDayValuesHint =>
      'They disappear from this day, no matter where they came from. Later syncs do not bring them back.';

  /// en: 'typed by you'
  String get typedByHand => 'typed by you';

  /// en: 'imported'
  String get importedValue => 'imported';

  /// en: 'Add symptom'
  String get addSymptom => 'Add symptom';

  /// en: 'Edit symptom'
  String get editSymptom => 'Edit symptom';

  /// en: 'Edit'
  String get edit => 'Edit';

  /// en: 'Felt fine'
  String get feltFine => 'Felt fine';

  /// en: 'I noticed something'
  String get noticedSomething => 'I noticed something';

  /// en: 'Did you notice anything?'
  String get symptomQuestion => 'Did you notice anything?';

  /// en: 'From {from} to {to}'
  String fromTo({required Object from, required Object to}) =>
      'From ${from} to ${to}';

  /// en: 'Ask once a week'
  String get asksForSymptoms => 'Ask once a week';

  /// en: 'The question stands on Home, a week after your last answer.'
  String get asksForSymptomsHint =>
      'The question stands on Home, a week after your last answer.';

  /// en: 'What did you notice?'
  String get symptomName => 'What did you notice?';

  /// en: 'In your own words'
  String get symptomOwnWords => 'In your own words';

  /// en: 'On which days?'
  String get symptomDays => 'On which days?';

  /// en: 'Began earlier'
  String get beganEarlier => 'Began earlier';

  /// en: 'Before the first day you chose'
  String get beganEarlierHint => 'Before the first day you chose';

  /// en: 'How much did it get in the way?'
  String get symptomImpact => 'How much did it get in the way?';

  /// en: 'Noticed it'
  String get impactNoticed => 'Noticed it';

  /// en: 'Got in the way'
  String get impactGotInTheWay => 'Got in the way';

  /// en: 'Stopped the day'
  String get impactStoppedTheDay => 'Stopped the day';

  /// en: 'Which one do you suspect?'
  String get suspectedCompound => 'Which one do you suspect?';

  /// en: 'Not sure'
  String get notSure => 'Not sure';

  /// en: 'Your own guess. Nikki doesn't check it.'
  String get suspectedCompoundHint =>
      'Your own guess. Nikki doesn\'t check it.';

  /// en: 'Your guess: {compound}'
  String suspected({required Object compound}) => 'Your guess: ${compound}';

  /// en: 'What stands here happened on the same days, nothing more. It says nothing about a cause.'
  String get sameTimeNote =>
      'What stands here happened on the same days, nothing more. It says nothing about a cause.';

  /// en: 'Nothing else entered for this day.'
  String get nothingOnDay => 'Nothing else entered for this day.';

  /// en: '{low} to {high} {unit}'
  String estradiolRange(
          {required Object low, required Object high, required Object unit}) =>
      '${low} to ${high} ${unit}';

  /// en: 'Symptoms you enter will appear here'
  String get noSymptoms => 'Symptoms you enter will appear here';

  /// en: 'Nothing entered yet'
  String get noSymptomsYet => 'Nothing entered yet';

  /// en: 'Entered with a change of {schedule}'
  String enteredWithChange({required Object schedule}) =>
      'Entered with a change of ${schedule}';

  /// en: 'Entered on {date}'
  String enteredOn({required Object date}) => 'Entered on ${date}';

  /// en: 'Answer to the weekly question of {date}'
  String answeredOn({required Object date}) =>
      'Answer to the weekly question of ${date}';

  /// en: 'Delete this answer?'
  String get deleteAnswer => 'Delete this answer?';

  /// en: 'Nikki may ask about these days again.'
  String get deleteAnswerHint => 'Nikki may ask about these days again.';

  /// en: 'Delete this symptom?'
  String get deleteSymptom => 'Delete this symptom?';

  /// en: 'Weekly questions'
  String get symptomChecks => 'Weekly questions';

  /// en: 'Impact'
  String get symptomColumnImpact => 'Impact';

  /// en: 'Your guess'
  String get symptomColumnCompound => 'Your guess';

  /// en: 'Nausea'
  String get symptomNausea => 'Nausea';

  /// en: 'Vomiting'
  String get symptomVomiting => 'Vomiting';

  /// en: 'Diarrhea'
  String get symptomDiarrhea => 'Diarrhea';

  /// en: 'Constipation'
  String get symptomConstipation => 'Constipation';

  /// en: 'Stomach pain'
  String get symptomStomachPain => 'Stomach pain';

  /// en: 'Bloating'
  String get symptomBloating => 'Bloating';

  /// en: 'Less appetite'
  String get symptomLessAppetite => 'Less appetite';

  /// en: 'Headache'
  String get symptomHeadache => 'Headache';

  /// en: 'Dizziness'
  String get symptomDizziness => 'Dizziness';

  /// en: 'Tiredness'
  String get symptomTiredness => 'Tiredness';

  /// en: 'Poor sleep'
  String get symptomPoorSleep => 'Poor sleep';

  /// en: 'Hot flashes'
  String get symptomHotFlashes => 'Hot flashes';

  /// en: 'Sweating'
  String get symptomSweating => 'Sweating';

  /// en: 'Palpitations'
  String get symptomPalpitations => 'Palpitations';

  /// en: 'Mood swings'
  String get symptomMoodSwings => 'Mood swings';

  /// en: 'Low mood'
  String get symptomLowMood => 'Low mood';

  /// en: 'Anxiety'
  String get symptomAnxiety => 'Anxiety';

  /// en: 'Tender breasts'
  String get symptomBreastTenderness => 'Tender breasts';

  /// en: 'Joint pain'
  String get symptomJointPain => 'Joint pain';

  /// en: 'Muscle cramps'
  String get symptomMuscleCramps => 'Muscle cramps';

  /// en: 'Pimples'
  String get symptomPimples => 'Pimples';

  /// en: 'Itching'
  String get symptomItching => 'Itching';

  /// en: 'Sore injection site'
  String get symptomSoreInjectionSite => 'Sore injection site';

  /// en: 'Hair loss'
  String get symptomHairLoss => 'Hair loss';

  /// en: 'Forecast'
  String get forecast => 'Forecast';

  /// en: 'Weight, fat and lean mass over time'
  String get forecastSubtitle => 'Weight, fat and lean mass over time';

  /// en: 'Starts on {date} with {weight} and {kcal} a day, from your food, weigh-ins and body fat of the 28 days before.'
  String forecastBasis(
          {required Object date,
          required Object weight,
          required Object kcal}) =>
      'Starts on ${date} with ${weight} and ${kcal} a day, from your food, weigh-ins and body fat of the 28 days before.';

  /// en: 'The range is the same calculation with more and with less energy used.'
  String get forecastRangeHint =>
      'The range is the same calculation with more and with less energy used.';

  /// en: 'Still needed for a forecast'
  String get forecastMissing => 'Still needed for a forecast';

  /// en: 'Your height'
  String get forecastNeedsHeight => 'Your height';

  /// en: 'Food from the last {days} days'
  String forecastNeedsFood({required Object days}) =>
      'Food from the last ${days} days';

  /// en: 'The day your hormones started'
  String get forecastNeedsHormoneStart => 'The day your hormones started';

  /// en: 'The estimated expenditure is no higher than rest and digestion by the formulas. Check whether all food is logged.'
  String get forecastNeedsActivity =>
      'The estimated expenditure is no higher than rest and digestion by the formulas. Check whether all food is logged.';

  /// en: 'Nikki doesn't calculate weights below a BMI of {bmi}.'
  String forecastLimit({required Object bmi}) =>
      'Nikki doesn\'t calculate weights below a BMI of ${bmi}.';

  /// en: 'The calculation ends on {date}.'
  String forecastEnds({required Object date}) =>
      'The calculation ends on ${date}.';

  /// en: 'Present course'
  String get forecastPresent => 'Present course';

  /// en: 'Your plan'
  String get forecastPlan => 'Your plan';

  /// en: 'Range from'
  String get forecastFrom => 'Range from';

  /// en: 'Range to'
  String get forecastTo => 'Range to';

  /// en: 'Calculate a change'
  String get forecastMakePlan => 'Calculate a change';

  /// en: 'Food, activity, hormones'
  String get forecastMakePlanHint => 'Food, activity, hormones';

  /// en: 'Change the plan'
  String get forecastEditPlan => 'Change the plan';

  /// en: 'Already reached'
  String get forecastGoalNow => 'Already reached';

  /// en: 'Not within the calculated time'
  String get forecastGoalNever => 'Not within the calculated time';

  /// en: '{date} at the earliest'
  String forecastGoalEarliest({required Object date}) =>
      '${date} at the earliest';

  /// en: 'Stages'
  String get forecastStages => 'Stages';

  /// en: 'Transition'
  String get forecastTransition => 'Transition';

  /// en: 'Upkeep'
  String get forecastUpkeep => 'Upkeep';

  /// en: '{kcal} a day'
  String forecastStageFood({required Object kcal}) => '${kcal} a day';

  /// en: 'Energy use {kcal} a day'
  String forecastStageUpkeep({required Object kcal}) =>
      'Energy use ${kcal} a day';

  /// en: 'about {weight}'
  String forecastStageWeight({required Object weight}) => 'about ${weight}';

  /// en: 'Food in kcal a day'
  String get forecastPlanIntake => 'Food in kcal a day';

  /// en: 'Average so far: {kcal}'
  String forecastPlanIntakeHint({required Object kcal}) =>
      'Average so far: ${kcal}';

  /// en: 'Extra activity'
  String get forecastPlanActivity => 'Extra activity';

  /// en: 'A day, on top of the time before the start'
  String get forecastPlanActivityHint =>
      'A day, on top of the time before the start';

  /// en: 'Start'
  String get forecastPlanStart => 'Start';

  /// en: 'End of the plan'
  String get forecastPlanEnd => 'End of the plan';

  /// en: 'At the goal'
  String get forecastEndAtGoal => 'At the goal';

  /// en: 'On a day'
  String get forecastEndOnDate => 'On a day';

  /// en: 'Open'
  String get forecastEndNever => 'Open';

  /// en: 'Ends on'
  String get forecastPlanEndDate => 'Ends on';

  /// en: 'Must be after the start'
  String get forecastPlanEndBeforeStart => 'Must be after the start';

  /// en: 'Transition weeks'
  String get forecastPlanWeeks => 'Transition weeks';

  /// en: '0 = at once'
  String get forecastPlanWeeksHint => '0 = at once';

  /// en: '0 = at once. The goal is reached at the end of these weeks.'
  String get forecastPlanWeeksGoalHint =>
      '0 = at once. The goal is reached at the end of these weeks.';

  /// en: 'Above upkeep'
  String get forecastPlanSurplus => 'Above upkeep';

  /// en: 'A day, after the transition'
  String get forecastPlanSurplusHint => 'A day, after the transition';

  /// en: 'Enter a number up to {max}'
  String forecastPlanTooHigh({required Object max}) =>
      'Enter a number up to ${max}';

  /// en: 'Hormones'
  String get forecastHormones => 'Hormones';

  /// en: 'Don't count'
  String get forecastHormonesNone => 'Don\'t count';

  /// en: 'Trans women'
  String get forecastHormonesTransWomen => 'Trans women';

  /// en: 'Trans men'
  String get forecastHormonesTransMen => 'Trans men';

  /// en: 'Counts the average change measured in studies on this group, from your start date on.'
  String get forecastHormonesHint =>
      'Counts the average change measured in studies on this group, from your start date on.';

  /// en: 'Activity'
  String get forecastActivity => 'Activity';

  /// en: 'Digestion'
  String get forecastDigestion => 'Digestion';

  /// en: 'Fat and lean mass'
  String get forecastTissue => 'Fat and lean mass';

  /// en: 'Range'
  String get forecastRange => 'Range';

  /// en: 'What is left out'
  String get forecastLeftOut => 'What is left out';

  /// en: 'Source follows'
  String get sourceFollows => 'Source follows';

  /// en: 'What is left of the expenditure after rest and digestion counts as activity: {kcal} a day, or {perKg} for each {unit}.'
  String formulaActivity(
          {required Object kcal,
          required Object perKg,
          required Object unit}) =>
      'What is left of the expenditure after rest and digestion counts as activity: ${kcal} a day, or ${perKg} for each ${unit}.';

  /// en: 'It rises and falls with the weight. Extra activity counts in full and does the same.'
  String get formulaActivityScales =>
      'It rises and falls with the weight. Extra activity counts in full and does the same.';

  /// en: 'Extra activity from your plan that is already in the measured days isn't added again.'
  String get formulaActivityMeasured =>
      'Extra activity from your plan that is already in the measured days isn\'t added again.';

  /// en: 'Counted from carbohydrates, protein and fat of these days: {share} of the energy eaten.'
  String formulaDigestionShare({required Object share}) =>
      'Counted from carbohydrates, protein and fat of these days: ${share} of the energy eaten.';

  /// en: 'Carbohydrates, protein and fat are missing on too many days, so a share for mixed food counts: {share} of the energy eaten.'
  String formulaDigestionMixed({required Object share}) =>
      'Carbohydrates, protein and fat are missing on too many days, so a share for mixed food counts: ${share} of the energy eaten.';

  /// en: 'Every day: eaten − used = energy that goes into fat and lean mass or comes out of them.'
  String get formulaTissue =>
      'Every day: eaten − used = energy that goes into fat and lean mass or comes out of them.';

  /// en: 'At the start: fat mass {fat}, lean mass {lean}.'
  String formulaTissueStart({required Object fat, required Object lean}) =>
      'At the start: fat mass ${fat}, lean mass ${lean}.';

  /// en: 'Straight lines run through the measured points. After the last one nothing more is added.'
  String get formulaHormones =>
      'Straight lines run through the measured points. After the last one nothing more is added.';

  /// en: 'What the hormones changed in the measured days is taken out of the expenditure first, so it doesn't count twice.'
  String get formulaHormonesMeasured =>
      'What the hormones changed in the measured days is taken out of the expenditure first, so it doesn\'t count twice.';

  /// en: 'Weight has its own line, because in the studies it changed by more than fat and lean mass together.'
  String get formulaHormonesWeight =>
      'Weight has its own line, because in the studies it changed by more than fat and lean mass together.';

  /// en: 'Everything is calculated three times: with your expenditure, with more and with less.'
  String get formulaRange =>
      'Everything is calculated three times: with your expenditure, with more and with less.';

  /// en: 'More and less is {share}, here {kcal} a day.'
  String formulaRangeShare({required Object share, required Object kcal}) =>
      'More and less is ${share}, here ${kcal} a day.';

  /// en: 'Not counted: water, salt and stored carbohydrates.'
  String get formulaLeftOutWater =>
      'Not counted: water, salt and stored carbohydrates.';

  /// en: 'Not counted: energy use that changes by more than weight, fat and lean mass explain.'
  String get formulaLeftOutAdaptation =>
      'Not counted: energy use that changes by more than weight, fat and lean mass explain.';

  /// en: 'Not counted: moving less at other times because of extra activity.'
  String get formulaLeftOutActivity =>
      'Not counted: moving less at other times because of extra activity.';

  /// en: 'Not counted: energy it takes to build fat and lean mass.'
  String get formulaLeftOutGain =>
      'Not counted: energy it takes to build fat and lean mass.';

  /// en: 'Not counted: strength training, illness and medicines.'
  String get formulaLeftOutOther =>
      'Not counted: strength training, illness and medicines.';

  /// en: 'Digestion counts as a share of the energy eaten.'
  String get formulaDigestion =>
      'Digestion counts as a share of the energy eaten.';

  /// en: 'From {kcal} a day to upkeep'
  String forecastStageTransition({required Object kcal}) =>
      'From ${kcal} a day to upkeep';

  /// en: 'Left of the doses'
  String get curvesTitle => 'Left of the doses';

  /// en: 'Left'
  String get curveLeft => 'Left';

  /// en: 'Left now'
  String get curveLeftNow => 'Left now';

  /// en: '{percent} of the last dose ({dose})'
  String curveShare({required Object percent, required Object dose}) =>
      '${percent} of the last dose (${dose})';

  /// en: 'Estimate. Half-life {halfLife}, from a source'
  String curveSourced({required Object halfLife}) =>
      'Estimate. Half-life ${halfLife}, from a source';

  /// en: 'Estimate. Half-life {halfLife}, typed by you'
  String curveTyped({required Object halfLife}) =>
      'Estimate. Half-life ${halfLife}, typed by you';

  /// en: 'Other sources: {halfLife}'
  String curveOtherSources({required Object halfLife}) =>
      'Other sources: ${halfLife}';

  /// en: 'You typed this half-life. Nikki has not checked it.'
  String get curveTypedBy =>
      'You typed this half-life. Nikki has not checked it.';

  /// en: 'Logged doses'
  String get curveLogged => 'Logged doses';

  /// en: 'With planned doses'
  String get curvePlanned => 'With planned doses';

  /// en: 'Without further doses'
  String get curveNoMore => 'Without further doses';

  /// en: 'Now'
  String get curveNow => 'Now';

  /// en: 'The band lies between the shorter and the longer half-life.'
  String get curveBand =>
      'The band lies between the shorter and the longer half-life.';

  /// en: 'Planned doses without a time count from noon.'
  String get curveNoonDoses => 'Planned doses without a time count from noon.';

  /// en: 'There are no doses of this compound anymore.'
  String get curveGone => 'There are no doses of this compound anymore.';

  /// en: 'Without a half-life'
  String get halfLifeMissingTitle => 'Without a half-life';

  /// en: 'Without a half-life there is no curve. Tap a compound and type in its half-life, for example from the package leaflet.'
  String get halfLifeMissingHow =>
      'Without a half-life there is no curve. Tap a compound and type in its half-life, for example from the package leaflet.';

  /// en: 'Every compound has a half-life'
  String get halfLifeNoneMissing => 'Every compound has a half-life';

  /// en: 'Type in a half-life'
  String get halfLifeType => 'Type in a half-life';

  /// en: 'The time in which half of it is gone. Your number replaces one from a source. If you delete it, the source counts again.'
  String get halfLifeHint =>
      'The time in which half of it is gone. Your number replaces one from a source. If you delete it, the source counts again.';

  /// en: 'Patches are not counted.'
  String get curvePatches => 'Patches are not counted.';

  /// en: 'Highest {peak} after a dose, from a source'
  String curveRisesTo({required Object peak}) =>
      'Highest ${peak} after a dose, from a source';

  /// en: 'Pure arithmetic: a dose rises until the moment a source names, then every half-life half of the rest is gone. Only doses, times, the half-life and that moment go into it. It is not a blood level.'
  String get curveRisingArithmetic =>
      'Pure arithmetic: a dose rises until the moment a source names, then every half-life half of the rest is gone. Only doses, times, the half-life and that moment go into it. It is not a blood level.';

  /// en: 'A half-life counts for everybody in this app.'
  String get halfLifeForEverybody =>
      'A half-life counts for everybody in this app.';

  /// en: 'Your number counts only for {compound}.'
  String halfLifeForEster({required Object compound}) =>
      'Your number counts only for ${compound}.';

  /// en: 'Your number counts for every ester without a number of its own. If it is meant for one ester only, delete it here and type it in at the curve of that ester.'
  String get halfLifeForEsters =>
      'Your number counts for every ester without a number of its own. If it is meant for one ester only, delete it here and type it in at the curve of that ester.';

  /// en: 'These doses don't say how they were injected. For injections into a muscle there is a half-life with a source. Enter it in the schedule or at the dose.'
  String get halfLifeLacksType =>
      'These doses don\'t say how they were injected. For injections into a muscle there is a half-life with a source. Enter it in the schedule or at the dose.';

  /// en: 'Half-life calculator'
  String get halfLifeCalculator => 'Half-life calculator';

  /// en: 'Dose interval'
  String get halfLifeInterval => 'Dose interval';

  /// en: 'Left when the next dose comes'
  String get halfLifeLeftAtNext => 'Left when the next dose comes';

  /// en: 'Highest, right after a dose'
  String get halfLifeHighest => 'Highest, right after a dose';

  /// en: 'Lowest, right before a dose'
  String get halfLifeLowest => 'Lowest, right before a dose';

  /// en: '{amount} × one dose'
  String halfLifeTimesDose({required Object amount}) => '${amount} × one dose';

  /// en: 'Nearly level after'
  String get halfLifeNearlyLevel => 'Nearly level after';

  /// en: 'Once it has levelled off'
  String get halfLifeOnceLevel => 'Once it has levelled off';

  /// en: 'Left, in doses'
  String get halfLifeDrawn => 'Left, in doses';

  /// en: 'Doses at the same interval, from the first one'
  String get halfLifeDrawing =>
      'Doses at the same interval, from the first one';

  /// en: 'After one half-life half is left, after two a quarter. What is left adds up with the next dose. After {count} half-lives {percent} of the final amount is reached.'
  String halfLifeArithmetic({required Object count, required Object percent}) =>
      'After one half-life half is left, after two a quarter. What is left adds up with the next dose. After ${count} half-lives ${percent} of the final amount is reached.';

  /// en: 'These two times are too far apart to calculate with.'
  String get halfLifeTooFar =>
      'These two times are too far apart to calculate with.';

  /// en: '{from} to {to}'
  String numberRange({required Object from, required Object to}) =>
      '${from} to ${to}';

  /// en: 'less than {value}'
  String lessThan({required Object value}) => 'less than ${value}';

  /// en: 'Nasal'
  String get intranasal => 'Nasal';

  /// en: 'Other'
  String get otherRoute => 'Other';

  /// en: 'Intravenous'
  String get intravenous => 'Intravenous';

  /// en: 'that is {count}'
  String thatIs({required Object count}) => 'that is ${count}';

  /// en: 'To take'
  String get takeTitle => 'To take';

  /// en: 'Pen'
  String get pen => 'Pen';

  /// en: 'By volume, set doses or clicks'
  String get penHint => 'By volume, set doses or clicks';

  /// en: 'New pen'
  String get newPen => 'New pen';

  /// en: 'How the pen counts'
  String get penKind => 'How the pen counts';

  /// en: 'By volume'
  String get penByVolume => 'By volume';

  /// en: 'Set doses'
  String get penByDoses => 'Set doses';

  /// en: 'Clicks'
  String get penByClicks => 'Clicks';

  /// en: 'You know the amount and the liquid in the whole pen.'
  String get penByVolumeHint =>
      'You know the amount and the liquid in the whole pen.';

  /// en: 'It gives the same dose a fixed number of times.'
  String get penByDosesHint =>
      'It gives the same dose a fixed number of times.';

  /// en: 'You dial the dose in clicks.'
  String get penByClicksHint => 'You dial the dose in clicks.';

  /// en: 'Doses in the full pen'
  String get penDoses => 'Doses in the full pen';

  /// en: 'Clicks in the full pen'
  String get penClicks => 'Clicks in the full pen';

  /// en: 'Amount in the pen'
  String get penAmount => 'Amount in the pen';

  /// en: 'Liquid in the pen'
  String get penVolume => 'Liquid in the pen';

  /// en: 'Amount per dose'
  String get amountPerDose => 'Amount per dose';

  /// en: 'Left empty, Nikki counts clicks only. Then the pen does not fit a dose in {unit}.'
  String penAmountOptional({required Object unit}) =>
      'Left empty, Nikki counts clicks only. Then the pen does not fit a dose in ${unit}.';

  /// en: 'Nasal spray'
  String get nasalSpray => 'Nasal spray';

  /// en: 'Counts the sprays in the bottle'
  String get nasalSprayHint => 'Counts the sprays in the bottle';

  /// en: 'New nasal spray'
  String get newNasalSpray => 'New nasal spray';

  /// en: 'Sprays in the full bottle'
  String get spraysPerBottle => 'Sprays in the full bottle';

  /// en: 'Amount per spray'
  String get amountPerSpray => 'Amount per spray';

  /// en: 'Liquid per spray'
  String get sprayVolume => 'Liquid per spray';

  /// en: 'Only needed if you add liquid later.'
  String get sprayVolumeHint => 'Only needed if you add liquid later.';

  /// en: 'Capsules or tablets'
  String get tablets => 'Capsules or tablets';

  /// en: 'By piece, with batch and expiry'
  String get tabletsHint => 'By piece, with batch and expiry';

  /// en: 'New capsules or tablets'
  String get newTablets => 'New capsules or tablets';

  /// en: 'Pieces in the full pack'
  String get piecesPerPack => 'Pieces in the full pack';

  /// en: 'Amount per piece'
  String get amountPerPiece => 'Amount per piece';

  /// en: 'Full it holds'
  String get wholeHolds => 'Full it holds';

  /// en: 'Enter in {unit}'
  String enterInstead({required Object unit}) => 'Enter in ${unit}';

  /// en: 'units'
  String get enterInsteadUnits => 'units';

  /// en: 'It counts clicks only, your dose is in {unit}. Add the amount in the pen.'
  String penNeedsAmount({required Object unit}) =>
      'It counts clicks only, your dose is in ${unit}. Add the amount in the pen.';

  /// en: 'It is entered in {entered}, your dose is in {unit}. Correct the entry.'
  String supplyInOtherUnit({required Object entered, required Object unit}) =>
      'It is entered in ${entered}, your dose is in ${unit}. Correct the entry.';

  /// en: 'Correct the contents at "{start}" on its page.'
  String contentsInStart({required Object start}) =>
      'Correct the contents at "${start}" on its page.';

  /// en: 'Each spray then holds less.'
  String get addSprayLiquidHint => 'Each spray then holds less.';

  /// en: 'Stage, batch and expiry'
  String get trackDetails => 'Stage, batch and expiry';

  /// en: 'Opens a page with the history of this supply'
  String get trackDetailsHint => 'Opens a page with the history of this supply';

  /// en: 'The liquid per spray is missing. Enter it at the start of this bottle.'
  String get problemNoSprayVolume =>
      'The liquid per spray is missing. Enter it at the start of this bottle.';

  /// en: 'No liquid can be added to this'
  String get problemTakesNoLiquid => 'No liquid can be added to this';

  /// en: 'This is not a whole number. Exactly this much is taken off what is left.'
  String get problemNotWhole =>
      'This is not a whole number. Exactly this much is taken off what is left.';

  /// en: 'The two count differently. See each below.'
  String get problemDifferentMeasures =>
      'The two count differently. See each below.';

  /// en: 'Counts {unit} only'
  String countsOnly({required Object unit}) => 'Counts ${unit} only';

  /// en: '{count} taken, that was {dose}'
  String keepCountAnswer({required Object count, required Object dose}) =>
      '${count} taken, that was ${dose}';

  /// en: 'Doses were already taken from this, so its unit stays. Add it anew with what is left and mark this one as discarded.'
  String get unitStaysAfterDoses =>
      'Doses were already taken from this, so its unit stays. Add it anew with what is left and mark this one as discarded.';

  /// en: 'LH (luteinizing hormone)'
  String get labMarkerLh => 'LH (luteinizing hormone)';

  /// en: 'FSH (follicle-stimulating hormone)'
  String get labMarkerFsh => 'FSH (follicle-stimulating hormone)';

  /// en: 'Prolactin'
  String get labMarkerProlactin => 'Prolactin';

  /// en: 'Progesterone'
  String get labMarkerProgesterone => 'Progesterone';

  /// en: 'Estrone (E1)'
  String get labMarkerEstrone => 'Estrone (E1)';

  /// en: 'SHBG (sex hormone-binding globulin)'
  String get labMarkerShbg => 'SHBG (sex hormone-binding globulin)';

  /// en: 'Free testosterone'
  String get labMarkerFreeTestosterone => 'Free testosterone';

  /// en: 'Dihydrotestosterone (DHT)'
  String get labMarkerDihydrotestosterone => 'Dihydrotestosterone (DHT)';

  /// en: 'DHEA sulfate (DHEA-S)'
  String get labMarkerDheaSulfate => 'DHEA sulfate (DHEA-S)';

  /// en: 'IGF-I (insulin-like growth factor 1, IGF-1)'
  String get labMarkerIgf1 => 'IGF-I (insulin-like growth factor 1, IGF-1)';

  /// en: 'Cortisol'
  String get labMarkerCortisol => 'Cortisol';

  /// en: 'Insulin'
  String get labMarkerInsulin => 'Insulin';

  /// en: 'TSH (thyroid-stimulating hormone)'
  String get labMarkerTsh => 'TSH (thyroid-stimulating hormone)';

  /// en: 'Free T3 (fT3)'
  String get labMarkerFreeT3 => 'Free T3 (fT3)';

  /// en: 'Free T4 (fT4)'
  String get labMarkerFreeT4 => 'Free T4 (fT4)';

  /// en: 'HbA1c (glycated haemoglobin)'
  String get labMarkerHba1c => 'HbA1c (glycated haemoglobin)';

  /// en: 'Glucose'
  String get labMarkerGlucose => 'Glucose';

  /// en: 'Total cholesterol'
  String get labMarkerTotalCholesterol => 'Total cholesterol';

  /// en: 'LDL cholesterol (LDL)'
  String get labMarkerLdlCholesterol => 'LDL cholesterol (LDL)';

  /// en: 'HDL cholesterol (HDL)'
  String get labMarkerHdlCholesterol => 'HDL cholesterol (HDL)';

  /// en: 'Triglycerides'
  String get labMarkerTriglycerides => 'Triglycerides';

  /// en: 'Lipoprotein(a)'
  String get labMarkerLipoproteinA => 'Lipoprotein(a)';

  /// en: 'Apolipoprotein B (ApoB)'
  String get labMarkerApolipoproteinB => 'Apolipoprotein B (ApoB)';

  /// en: 'ALT (alanine aminotransferase, GPT)'
  String get labMarkerAlt => 'ALT (alanine aminotransferase, GPT)';

  /// en: 'AST (aspartate aminotransferase, GOT)'
  String get labMarkerAst => 'AST (aspartate aminotransferase, GOT)';

  /// en: 'GGT (gamma-glutamyl transferase, γ-GT)'
  String get labMarkerGgt => 'GGT (gamma-glutamyl transferase, γ-GT)';

  /// en: 'Alkaline phosphatase (ALP)'
  String get labMarkerAlkalinePhosphatase => 'Alkaline phosphatase (ALP)';

  /// en: 'Lipase'
  String get labMarkerLipase => 'Lipase';

  /// en: 'Creatine kinase (CK)'
  String get labMarkerCreatineKinase => 'Creatine kinase (CK)';

  /// en: 'Bilirubin'
  String get labMarkerBilirubin => 'Bilirubin';

  /// en: 'Albumin'
  String get labMarkerAlbumin => 'Albumin';

  /// en: 'Creatinine'
  String get labMarkerCreatinine => 'Creatinine';

  /// en: 'Cystatin C'
  String get labMarkerCystatinC => 'Cystatin C';

  /// en: 'eGFR (estimated glomerular filtration rate)'
  String get labMarkerEgfr => 'eGFR (estimated glomerular filtration rate)';

  /// en: 'Urea'
  String get labMarkerUrea => 'Urea';

  /// en: 'Uric acid'
  String get labMarkerUricAcid => 'Uric acid';

  /// en: 'Sodium'
  String get labMarkerSodium => 'Sodium';

  /// en: 'Potassium'
  String get labMarkerPotassium => 'Potassium';

  /// en: 'Calcium'
  String get labMarkerCalcium => 'Calcium';

  /// en: 'Magnesium'
  String get labMarkerMagnesium => 'Magnesium';

  /// en: 'Phosphate'
  String get labMarkerPhosphate => 'Phosphate';

  /// en: 'Haemoglobin (Hb)'
  String get labMarkerHaemoglobin => 'Haemoglobin (Hb)';

  /// en: 'Haematocrit (Hct)'
  String get labMarkerHaematocrit => 'Haematocrit (Hct)';

  /// en: 'Red blood cells (RBC)'
  String get labMarkerRedCells => 'Red blood cells (RBC)';

  /// en: 'MCV (mean corpuscular volume)'
  String get labMarkerMcv => 'MCV (mean corpuscular volume)';

  /// en: 'White blood cells (WBC)'
  String get labMarkerWhiteCells => 'White blood cells (WBC)';

  /// en: 'Platelets (PLT)'
  String get labMarkerPlatelets => 'Platelets (PLT)';

  /// en: 'Ferritin'
  String get labMarkerFerritin => 'Ferritin';

  /// en: 'Iron'
  String get labMarkerIron => 'Iron';

  /// en: 'Transferrin saturation'
  String get labMarkerTransferrinSaturation => 'Transferrin saturation';

  /// en: 'Vitamin D (25-OH)'
  String get labMarkerVitaminD => 'Vitamin D (25-OH)';

  /// en: 'Parathyroid hormone (PTH)'
  String get labMarkerParathyroidHormone => 'Parathyroid hormone (PTH)';

  /// en: 'Vitamin B12'
  String get labMarkerVitaminB12 => 'Vitamin B12';

  /// en: 'Holotranscobalamin (Holo-TC)'
  String get labMarkerHolotranscobalamin => 'Holotranscobalamin (Holo-TC)';

  /// en: 'Folate'
  String get labMarkerFolate => 'Folate';

  /// en: 'Zinc'
  String get labMarkerZinc => 'Zinc';

  /// en: 'CRP (C-reactive protein)'
  String get labMarkerCrp => 'CRP (C-reactive protein)';

  /// en: 'PSA (prostate-specific antigen)'
  String get labMarkerPsa => 'PSA (prostate-specific antigen)';

  /// en: 'Other lab values'
  String get labOtherValues => 'Other lab values';

  /// en: 'Add a lab value'
  String get labAddValue => 'Add a lab value';

  /// en: 'Choose a lab value'
  String get labChooseMarker => 'Choose a lab value';

  /// en: 'Name'
  String get labSearch => 'Name';

  /// en: 'Already in your diary'
  String get labInDiary => 'Already in your diary';

  /// en: 'All'
  String get labAllMarkers => 'All';

  /// en: 'Estradiol and testosterone have fields of their own in the blood test.'
  String get labOwnField =>
      'Estradiol and testosterone have fields of their own in the blood test.';

  /// en: 'Value'
  String get labValue => 'Value';

  /// en: 'Write the number without a thousands separator, and “{separator}” before the decimals.'
  String labThousands({required Object separator}) =>
      'Write the number without a thousands separator, and “${separator}” before the decimals.';

  /// en: 'Only the number, with at most 15 digits. The unit has its own field.'
  String get labOnlyNumber =>
      'Only the number, with at most 15 digits. The unit has its own field.';

  /// en: 'Unit'
  String get labUnit => 'Unit';

  /// en: 'Another unit'
  String get labOtherUnit => 'Another unit';

  /// en: 'As on the report. Nikki does not convert it.'
  String get labUnitHint => 'As on the report. Nikki does not convert it.';

  /// en: 'Reference range'
  String get labReferenceRange => 'Reference range';

  /// en: 'As printed there. Nikki knows no ranges of its own.'
  String get labReferenceRangeHint =>
      'As printed there. Nikki knows no ranges of its own.';

  /// en: 'Reference range on this report: {range}'
  String labReferenceOf({required Object range}) =>
      'Reference range on this report: ${range}';

  /// en: 'The value itself'
  String get labExact => 'The value itself';

  /// en: 'Below this number'
  String get labBelow => 'Below this number';

  /// en: 'Above this number'
  String get labAbove => 'Above this number';

  /// en: 'Report says “<”: below the number shown'
  String get labBelowLegend => 'Report says “<”: below the number shown';

  /// en: 'Report says “>”: above the number shown'
  String get labAboveLegend => 'Report says “>”: above the number shown';

  /// en: 'Done'
  String get labDone => 'Done';

  /// en: 'Values in different units are not joined. Each unit has its own chart.'
  String get labUnitsApart =>
      'Values in different units are not joined. Each unit has its own chart.';

  /// en: 'Without a unit'
  String get labWithoutUnit => 'Without a unit';

  /// en: 'Report'
  String get labReport => 'Report';

  /// en: 'Save and add the report'
  String get labAddReport => 'Save and add the report';

  /// en: 'As a photo or PDF'
  String get labAddReportHint => 'As a photo or PDF';

  /// en: 'You'
  String get you => 'You';

  /// en: 'Household'
  String get household => 'Household';

  /// en: 'Keep a diary for more than one person'
  String get householdDescription => 'Keep a diary for more than one person';

  /// en: 'Everybody here has their own schedules, doses, sites and curves. Body values, food and photos are only for you.'
  String get householdHint =>
      'Everybody here has their own schedules, doses, sites and curves. Body values, food and photos are only for you.';

  /// en: 'Diary: {name}'
  String diaryOf({required Object name}) => 'Diary: ${name}';

  /// en: 'Switch person'
  String get switchPerson => 'Switch person';

  /// en: 'Whose diary?'
  String get whoseDiary => 'Whose diary?';

  /// en: 'Add a person'
  String get addPerson => 'Add a person';

  /// en: 'Archived'
  String get archivedPeople => 'Archived';

  /// en: 'Somebody here already has this name'
  String get nameTaken => 'Somebody here already has this name';

  /// en: 'Tick what is theirs. It moves to them with all its doses.'
  String get newPersonHint =>
      'Tick what is theirs. It moves to them with all its doses.';

  /// en: 'Which schedules are theirs?'
  String get theirSchedules => 'Which schedules are theirs?';

  /// en: 'Schedules: {name}'
  String schedulesOf({required Object name}) => 'Schedules: ${name}';

  /// en: 'Goes along'
  String get goesAlong => 'Goes along';

  /// en: 'With their history, skipped days and sites'
  String get goesAlongHint => 'With their history, skipped days and sites';

  /// en: 'Supplies only for them'
  String get keepSuppliesForThem => 'Supplies only for them';

  /// en: 'Only used for this'
  String get onlyForThese => 'Only used for this';

  /// en: 'Not used yet'
  String get notUsedYet => 'Not used yet';

  /// en: 'Hand over'
  String get handOver => 'Hand over';

  /// en: 'Give this schedule to somebody else in the household'
  String get handOverDescription =>
      'Give this schedule to somebody else in the household';

  /// en: 'Who gets {name}?'
  String handOverTo({required Object name}) => 'Who gets ${name}?';

  /// en: '{name} moved to: {person}'
  String handedOver({required Object name, required Object person}) =>
      '${name} moved to: ${person}';

  /// en: 'This is you. Without a name, Nikki writes “You”.'
  String get yourselfHint => 'This is you. Without a name, Nikki writes “You”.';

  /// en: 'In this diary'
  String get theirDiary => 'In this diary';

  /// en: 'Archive'
  String get archivePerson => 'Archive';

  /// en: 'Nikki hides this diary and sends no reminders for it. Nothing is deleted.'
  String get archivePersonHint =>
      'Nikki hides this diary and sends no reminders for it. Nothing is deleted.';

  /// en: 'Bring back'
  String get restorePerson => 'Bring back';

  /// en: 'The diary and its reminders come back.'
  String get restorePersonHint => 'The diary and its reminders come back.';

  /// en: 'Delete {name}?'
  String deletePersonQuestion({required Object name}) => 'Delete ${name}?';

  /// en: 'The diary and the settings of this person are deleted. You can't undo this.'
  String get deletePersonHint =>
      'The diary and the settings of this person are deleted. You can\'t undo this.';

  /// en: 'Shared supplies stay, with what is left in them.'
  String get deletePersonSupplies =>
      'Shared supplies stay, with what is left in them.';

  /// en: 'Everybody'
  String get everybody => 'Everybody';

  /// en: 'Only for: {name}'
  String keptFor({required Object name}) => 'Only for: ${name}';

  /// en: 'For everybody'
  String get keptForEverybody => 'For everybody';

  /// en: 'Who can take doses from it'
  String get keptForHint => 'Who can take doses from it';

  /// en: 'Already used by: {name}'
  String usedBy({required Object name}) => 'Already used by: ${name}';

  /// en: 'This file holds body values or food. Nikki keeps those only for you. Switch to your own diary to import it.'
  String get importBodyOnlyYours =>
      'This file holds body values or food. Nikki keeps those only for you. Switch to your own diary to import it.';

  /// en: 'In the file'
  String get importInFile => 'In the file';

  /// en: '{read} of {count} can be imported'
  String importSectionRead({required Object read, required Object count}) =>
      '${read} of ${count} can be imported';

  /// en: 'Good to know'
  String get importNotices => 'Good to know';

  /// en: 'Is this right?'
  String get importQuestions => 'Is this right?';

  /// en: 'Nikki already has such a dose. Tick it only if this is another one.'
  String get importSimilar =>
      'Nikki already has such a dose. Tick it only if this is another one.';

  /// en: 'People'
  String get importPeople => 'People';

  /// en: 'Person'
  String get importPerson => 'Person';

  /// en: 'Schedule details'
  String get importScheduleStates => 'Schedule details';

  /// en: 'Schedule changes'
  String get importScheduleChanges => 'Schedule changes';

  /// en: 'Skipped and missed doses'
  String get importSkippedDoses => 'Skipped and missed doses';

  /// en: 'Dose details'
  String get importIntakeDetails => 'Dose details';

  /// en: 'Vials of the doses'
  String get importIntakeSupplies => 'Vials of the doses';

  /// en: 'Vial details'
  String get importVials => 'Vial details';

  /// en: 'Photos and PDFs'
  String get importFiles => 'Photos and PDFs';

  /// en: 'Nikki has no place for this'
  String get importNoPlace => 'Nikki has no place for this';

  /// en: 'Nikki doesn't know this kind of entry yet'
  String get importUnknownShape => 'Nikki doesn\'t know this kind of entry yet';

  /// en: 'Nikki doesn't know this word'
  String get importUnknownWord => 'Nikki doesn\'t know this word';

  /// en: 'Could not be read'
  String get importPartUnreadable => 'Could not be read';

  /// en: 'You left this out'
  String get importLeftOut => 'You left this out';

  /// en: 'Nikki can't tell what it belongs to'
  String get importUnclear => 'Nikki can\'t tell what it belongs to';

  /// en: 'Marked as taken, but there is no dose for it'
  String get importNoDose => 'Marked as taken, but there is no dose for it';

  /// en: 'Twice in the file'
  String get importDoubled => 'Twice in the file';

  /// en: 'Without an answer'
  String get importUnanswered => 'Without an answer';

  /// en: '{reason} ({count})'
  String importUnusedCount({required Object reason, required Object count}) =>
      '${reason} (${count})';

  /// en: 'Nikki doesn't know the time zone “{zone}” of this file and can't tell when your doses were. Set your time zone in Peptide Tracker and export again.'
  String importUnknownZone({required Object zone}) =>
      'Nikki doesn\'t know the time zone “${zone}” of this file and can\'t tell when your doses were. Set your time zone in Peptide Tracker and export again.';

  /// en: 'This export is newer than the ones Nikki knows. Nikki takes what it understands and lists the rest.'
  String get importNewerExport =>
      'This export is newer than the ones Nikki knows. Nikki takes what it understands and lists the rest.';

  /// en: 'Nikki can't take over the rhythm of {name}. It comes in as needed, its past doses stay as they were.'
  String importRhythmUnknown({required Object name}) =>
      'Nikki can\'t take over the rhythm of ${name}. It comes in as needed, its past doses stay as they were.';

  /// en: 'This file is from the account {email}. Peptide Tracker puts one account into a file.'
  String importFromAccount({required Object email}) =>
      'This file is from the account ${email}. Peptide Tracker puts one account into a file.';

  /// en: 'There are no supplies in this file.'
  String get importNoSupplies => 'There are no supplies in this file.';

  /// en: 'What is left in your vials comes from the file. Imported doses are not subtracted again.'
  String get importStockAsInFile =>
      'What is left in your vials comes from the file. Imported doses are not subtracted again.';

  /// en: 'Nikki doesn't keep when an entry was made or last changed.'
  String get importEntryTimesUnused =>
      'Nikki doesn\'t keep when an entry was made or last changed.';

  /// en: '“{name}” has the same site twice. If two people share this name, Nikki can't tell them apart and takes them for one.'
  String importTwoPeople({required Object name}) =>
      '“${name}” has the same site twice. If two people share this name, Nikki can\'t tell them apart and takes them for one.';

  /// en: 'Some times in this file are marked {other}, which doesn't belong to {zone}. Nikki takes them for times in {zone}.'
  String importOtherZone({required Object other, required Object zone}) =>
      'Some times in this file are marked ${other}, which doesn\'t belong to ${zone}. Nikki takes them for times in ${zone}.';

  /// en: '{name}: the first dose in the night to {date} gets no reminder. In Nikki, doses before 4:00 belong to the day before.'
  String importNightMissing({required Object name, required Object date}) =>
      '${name}: the first dose in the night to ${date} gets no reminder. In Nikki, doses before 4:00 belong to the day before.';

  /// en: '{name} gives one reminder too many, in the night to {date}. In Nikki, doses before 4:00 belong to the day before.'
  String importNightTooMany({required Object name, required Object date}) =>
      '${name} gives one reminder too many, in the night to ${date}. In Nikki, doses before 4:00 belong to the day before.';

  /// en: 'Not needed in Nikki'
  String get importNotNeeded => 'Not needed in Nikki';

  /// en: 'Who is {name}?'
  String importWhoIs({required Object name}) => 'Who is ${name}?';

  /// en: 'That's me'
  String get importWhoMe => 'That\'s me';

  /// en: 'Someone else, add as a person'
  String get importWhoAdd => 'Someone else, add as a person';

  /// en: 'Leave out'
  String get importWhoLeaveOut => 'Leave out';

  /// en: 'Which vial is the {compound} from?'
  String importWhichVial({required Object compound}) =>
      'Which vial is the ${compound} from?';

  /// en: 'I don't know'
  String get importVialUnknown => 'I don\'t know';

  /// en: '{name}, mixed on {date}'
  String importVialMixedOn({required Object name, required Object date}) =>
      '${name}, mixed on ${date}';

  /// en: '{amount} left'
  String importVialLeft({required Object amount}) => '${amount} left';

  /// en: 'Account'
  String get importSectionAccount => 'Account';

  /// en: 'Planned doses'
  String get importSectionPlannedDoseHistory => 'Planned doses';

  /// en: 'Logged doses'
  String get importSectionDoseHistory => 'Logged doses';

  /// en: 'Corrected amounts'
  String get importSectionVolumeAdjustments => 'Corrected amounts';

  /// en: 'Certificates'
  String get importSectionCoas => 'Certificates';

  /// en: 'Connected health app'
  String get importSectionHealthConnection => 'Connected health app';

  /// en: 'Lab reports'
  String get importSectionLabReports => 'Lab reports';

  /// en: 'Uploaded lab reports'
  String get importSectionLabReportUploads => 'Uploaded lab reports';

  /// en: 'Health exports'
  String get importSectionHealthExports => 'Health exports';

  /// en: 'Answers about you'
  String get importSectionProfileAnswers => 'Answers about you';

  /// en: 'Reminder settings'
  String get importSectionReminders => 'Reminder settings';

  /// en: 'Courses'
  String get importSectionLearningProgress => 'Courses';

  /// en: 'Community questions'
  String get importSectionCommunityQuestions => 'Community questions';

  /// en: 'Community replies'
  String get importSectionCommunityReplies => 'Community replies';

  /// en: 'Community wins'
  String get importSectionCommunityWins => 'Community wins';

  /// en: 'Community introduction'
  String get importSectionCommunityIntro => 'Community introduction';

  /// en: 'Chat with the assistant'
  String get importSectionAssistantConversation => 'Chat with the assistant';

  /// en: 'e-mail'
  String get importFieldEmail => 'e-mail';

  /// en: 'phone'
  String get importFieldPhone => 'phone';

  /// en: 'country at sign-up'
  String get importFieldCountryAtSignup => 'country at sign-up';

  /// en: 'latest country'
  String get importFieldLatestCountry => 'latest country';

  /// en: 'privacy region'
  String get importFieldPrivacyRegion => 'privacy region';

  /// en: '12 or 24 hours'
  String get importFieldClockFormat => '12 or 24 hours';

  /// en: 'gender'
  String get importFieldGender => 'gender';

  /// en: 'height'
  String get importFieldHeight => 'height';

  /// en: 'goal weight'
  String get importFieldGoalWeight => 'goal weight';

  /// en: 'joined on'
  String get importFieldJoined => 'joined on';

  /// en: 'units'
  String get importFieldMeasurementSystem => 'units';

  /// en: 'start of the week'
  String get importFieldCalendarWeekStartsOn => 'start of the week';

  /// en: 'color'
  String get importFieldColor => 'color';

  /// en: 'notes'
  String get importFieldNotes => 'notes';

  /// en: 'way of taking'
  String get importFieldDeliveryMethod => 'way of taking';

  /// en: 'group of sites'
  String get importFieldRotationGroup => 'group of sites';

  /// en: 'dose when needed'
  String get importFieldDoseWhenNeeded => 'dose when needed';

  /// en: 'days and times'
  String get importFieldDosingSchedules => 'days and times';

  /// en: 'rhythm'
  String get importFieldDosingPattern => 'rhythm';

  /// en: 'days of the week'
  String get importFieldWeekdays => 'days of the week';

  /// en: 'times'
  String get importFieldDoseTimes => 'times';

  /// en: 'interval in days'
  String get importFieldRepeatEveryDays => 'interval in days';

  /// en: 'days on'
  String get importFieldDaysOn => 'days on';

  /// en: 'days off'
  String get importFieldDaysOff => 'days off';

  /// en: 'counted from'
  String get importFieldCountingFrom => 'counted from';

  /// en: 'dose steps'
  String get importFieldSteps => 'dose steps';

  /// en: 'breaks'
  String get importFieldWashouts => 'breaks';

  /// en: 'paused'
  String get importFieldPaused => 'paused';

  /// en: 'status'
  String get importFieldStatus => 'status';

  /// en: 'old status'
  String get importFieldFrom => 'old status';

  /// en: 'new status'
  String get importFieldTo => 'new status';

  /// en: 'changed by'
  String get importFieldBy => 'changed by';

  /// en: 'schedule'
  String get importFieldTreatmentPlan => 'schedule';

  /// en: 'dose'
  String get importFieldDose => 'dose';

  /// en: 'amount'
  String get importFieldAmount => 'amount';

  /// en: 'unit'
  String get importFieldUnit => 'unit';

  /// en: 'draw'
  String get importFieldDrawAmount => 'draw';

  /// en: 'drawn volume'
  String get importFieldDrawVolumeMl => 'drawn volume';

  /// en: 'second vial'
  String get importFieldSecondVialLabel => 'second vial';

  /// en: 'volume from the second vial'
  String get importFieldSecondVialDrawVolumeMl => 'volume from the second vial';

  /// en: 'number of pieces'
  String get importFieldQuantityUsed => 'number of pieces';

  /// en: 'syringe'
  String get importFieldSyringeSizeMl => 'syringe';

  /// en: 'device'
  String get importFieldDevice => 'device';

  /// en: 'kind of supply'
  String get importFieldInventoryKind => 'kind of supply';

  /// en: 'name of the vial'
  String get importFieldInventoryLabel => 'name of the vial';

  /// en: 'site'
  String get importFieldInjectionLocation => 'site';

  /// en: 'kind'
  String get importFieldKind => 'kind';

  /// en: 'compound'
  String get importFieldCompound => 'compound';

  /// en: 'name'
  String get importFieldLabel => 'name';

  /// en: 'name'
  String get importFieldName => 'name';

  /// en: 'person it is for'
  String get importFieldUsedFor => 'person it is for';

  /// en: 'person'
  String get importFieldFor => 'person';

  /// en: 'amount in the vial'
  String get importFieldPowder => 'amount in the vial';

  /// en: 'ingredients'
  String get importFieldComponents => 'ingredients';

  /// en: 'brand'
  String get importFieldBrand => 'brand';

  /// en: 'product name'
  String get importFieldProductName => 'product name';

  /// en: 'pharmacy'
  String get importFieldPharmacy => 'pharmacy';

  /// en: 'lot number'
  String get importFieldLot => 'lot number';

  /// en: 'batch number'
  String get importFieldBatch => 'batch number';

  /// en: 'mixing liquid'
  String get importFieldMixingLiquidVolumeMl => 'mixing liquid';

  /// en: 'what is left'
  String get importFieldRemainingVolumeMl => 'what is left';

  /// en: 'name of the mixing liquid'
  String get importFieldMixingLiquidLabel => 'name of the mixing liquid';

  /// en: 'liquid from several bottles'
  String get importFieldMixingLiquidContributions =>
      'liquid from several bottles';

  /// en: 'pack'
  String get importFieldBatchAdded => 'pack';

  /// en: 'mixed on'
  String get importFieldMixed => 'mixed on';

  /// en: 'opened on'
  String get importFieldOpened => 'opened on';

  /// en: 'expires on'
  String get importFieldExpires => 'expires on';

  /// en: 'printed expiry date'
  String get importFieldPrintedExpiration => 'printed expiry date';

  /// en: 'discard on'
  String get importFieldDiscardAfter => 'discard on';

  /// en: 'flag'
  String get importFieldFlagged => 'flag';

  /// en: 'warnings'
  String get importFieldWarnings => 'warnings';

  /// en: 'country of origin'
  String get importFieldCountryOfOrigin => 'country of origin';

  /// en: 'number of containers'
  String get importFieldContainers => 'number of containers';

  /// en: 'volume'
  String get importFieldVolumeMl => 'volume';

  /// en: 'kind of supply'
  String get importFieldContainer => 'kind of supply';

  /// en: 'start'
  String get importFieldStarts => 'start';

  /// en: 'end'
  String get importFieldEnds => 'end';

  /// en: 'time'
  String get importFieldTaken => 'time';

  /// en: 'time'
  String get importFieldChanged => 'time';

  /// en: 'time'
  String get importFieldScheduledFor => 'time';

  /// en: 'answer'
  String get importFieldAnswered => 'answer';

  /// en: 'answer'
  String get importFieldAnswer => 'answer';

  /// en: 'asked on'
  String get importFieldAsked => 'asked on';

  /// en: 'choices offered'
  String get importFieldOptionsOffered => 'choices offered';

  /// en: 'first day'
  String get importFieldWeekFrom => 'first day';

  /// en: 'last day'
  String get importFieldWeekTo => 'last day';

  /// en: 'goal'
  String get importFieldGoal => 'goal';

  /// en: 'experience'
  String get importFieldExperienceLevel => 'experience';

  /// en: 'where you buy'
  String get importFieldSourcing => 'where you buy';

  /// en: 'monthly spending'
  String get importFieldMonthlySpend => 'monthly spending';

  /// en: 'age'
  String get importFieldAgeRange => 'age';

  /// en: 'wearable'
  String get importFieldWearableType => 'wearable';

  /// en: 'how often you test your blood'
  String get importFieldBloodTestingFrequency =>
      'how often you test your blood';

  /// en: 'how you found the app'
  String get importFieldReferralSource => 'how you found the app';

  /// en: 'details on how you found the app'
  String get importFieldReferralDetail => 'details on how you found the app';

  /// en: 'interest in a provider'
  String get importFieldProviderInterest => 'interest in a provider';

  /// en: 'interest in peptide tests'
  String get importFieldPeptideTestingInterests => 'interest in peptide tests';

  /// en: 'how often you test peptides'
  String get importFieldPeptideTestingFrequency =>
      'how often you test peptides';

  /// en: 'budget for peptide tests'
  String get importFieldPeptideTestingBudget => 'budget for peptide tests';

  /// en: 'answered on'
  String get importFieldCompleted => 'answered on';

  /// en: 'kind of reminder'
  String get importFieldType => 'kind of reminder';

  /// en: 'on or off'
  String get importFieldEnabled => 'on or off';

  /// en: 'reason'
  String get importFieldSkipReason => 'reason';

  /// en: 'reason'
  String get importFieldSkipReasonText => 'reason';

  /// en: 'Mixing liquids'
  String get importLiquids => 'Mixing liquids';

  /// en: 'Sites'
  String get importSectionInjectionLocations => 'Sites';

  /// en: 'All doses'
  String get allDoses => 'All doses';

  /// en: 'Everything on one chart'
  String get overviewTitle => 'Everything on one chart';

  /// en: 'Doses, values and symptoms on one time axis'
  String get overviewSubtitle => 'Doses, values and symptoms on one time axis';

  /// en: 'Choose rows'
  String get overviewRows => 'Choose rows';

  /// en: 'Shown'
  String get overviewShown => 'Shown';

  /// en: 'Hold a row and drag it to move it.'
  String get overviewOrderHint => 'Hold a row and drag it to move it.';

  /// en: 'Back to the suggestion'
  String get overviewSuggestion => 'Back to the suggestion';

  /// en: 'No row is chosen.'
  String get overviewNoRows => 'No row is chosen.';

  /// en: 'Nothing is entered yet that could stand on a chart.'
  String get overviewEmpty =>
      'Nothing is entered yet that could stand on a chart.';

  /// en: 'All'
  String get overviewAllTime => 'All';

  /// en: 'Show {name}'
  String showRow({required Object name}) => 'Show ${name}';

  /// en: 'Hide {name}'
  String hideRow({required Object name}) => 'Hide ${name}';

  /// en: 'Move up'
  String get moveUp => 'Move up';

  /// en: 'Move down'
  String get moveDown => 'Move down';

  /// en: 'Shade days'
  String get shadeDays => 'Shade days';

  /// en: 'Shades the days on which a compound ran, without pauses and without days or weeks off.'
  String get shadeDaysHint =>
      'Shades the days on which a compound ran, without pauses and without days or weeks off.';

  /// en: 'Nothing'
  String get shadeNothing => 'Nothing';

  /// en: 'Shaded: {compound}'
  String shadedCompound({required Object compound}) => 'Shaded: ${compound}';

  /// en: '{compound} ran'
  String compoundRan({required Object compound}) => '${compound} ran';

  /// en: 'Hormones and curves'
  String get curvesAndHormones => 'Hormones and curves';

  /// en: 'Blood test'
  String get bloodTest => 'Blood test';

  /// en: 'Night sky'
  String get nightSky => 'Night sky';

  /// en: 'A star for every day with all doses'
  String get nightSkyHint => 'A star for every day with all doses';

  /// en: 'A star will appear here for every day on which all due doses were taken.'
  String get nightSkyEmpty =>
      'A star will appear here for every day on which all due doses were taken.';

  /// en: 'Tap a star to see its day'
  String get nightSkyTap => 'Tap a star to see its day';

  /// en: 'Recap'
  String get recap => 'Recap';

  /// en: 'Three months in numbers'
  String get recapHint => 'Three months in numbers';

  /// en: 'Nothing was entered in these three months.'
  String get recapEmpty => 'Nothing was entered in these three months.';

  /// en: 'These three months are still running.'
  String get recapRunning => 'These three months are still running.';

  /// en: 'Previous three months'
  String get previousSeason => 'Previous three months';

  /// en: 'Next three months'
  String get nextSeason => 'Next three months';

  /// en: 'Doses taken'
  String get dosesTaken => 'Doses taken';

  /// en: 'Longest run'
  String get longestRun => 'Longest run';

  /// en: 'Most used sites'
  String get mostUsedSites => 'Most used sites';

  /// en: 'Night sky and recap'
  String get showsNightSky => 'Night sky and recap';

  /// en: 'Both stand on the Intakes page.'
  String get showsNightSkyHint => 'Both stand on the Intakes page.';

  /// en: 'Progress photos'
  String get progressPhotos => 'Progress photos';

  /// en: 'Add a photo'
  String get addProgressPhoto => 'Add a photo';

  /// en: 'Change the photo'
  String get editProgressPhoto => 'Change the photo';

  /// en: 'Delete this photo?'
  String get deleteProgressPhoto => 'Delete this photo?';

  /// en: 'Delete all photos'
  String get deleteProgressPhotos => 'Delete all photos';

  /// en: 'You can't undo this. Backups you already made keep what is in them.'
  String get deleteProgressPhotoHint =>
      'You can\'t undo this. Backups you already made keep what is in them.';

  /// en: 'No photos yet. They stay in Nikki on this phone and never show up in your gallery.'
  String get noProgressPhotos =>
      'No photos yet. They stay in Nikki on this phone and never show up in your gallery.';

  /// en: 'Pose'
  String get pose => 'Pose';

  /// en: 'Front'
  String get poseFront => 'Front';

  /// en: 'Side'
  String get poseSide => 'Side';

  /// en: 'Back'
  String get poseBack => 'Back';

  /// en: 'Face'
  String get poseFace => 'Face';

  /// en: 'Another pose'
  String get poseOther => 'Another pose';

  /// en: 'All poses'
  String get allPoses => 'All poses';

  /// en: 'Date'
  String get photoDate => 'Date';

  /// en: 'Choose a photo'
  String get choosePhoto => 'Choose a photo';

  /// en: 'Nikki keeps its own copy without the place, the device and names. The photo you choose stays where it is.'
  String get photoStrippedHint =>
      'Nikki keeps its own copy without the place, the device and names. The photo you choose stays where it is.';

  /// en: 'Nikki can't read this file as a photo.'
  String get notAPhoto => 'Nikki can\'t read this file as a photo.';

  /// en: 'This photo is not on this phone.'
  String get photoMissing => 'This photo is not on this phone.';

  /// en: 'Compare'
  String get comparePhotos => 'Compare';

  /// en: 'You need two photos to compare.'
  String get compareNeedsTwo => 'You need two photos to compare.';

  /// en: 'Choose another photo'
  String get changePhoto => 'Choose another photo';

  /// en: 'No weight that day'
  String get noWeightThatDay => 'No weight that day';

  /// en: '{pose}, {date}'
  String photoOf({required Object pose, required Object date}) =>
      '${pose}, ${date}';

  /// en: 'Photo settings'
  String get photoSettings => 'Photo settings';

  /// en: 'Progress photos in backups'
  String get photosInBackups => 'Progress photos in backups';

  /// en: 'Whoever gets a backup can look at them. When this is off, new backups leave them out, and they are gone when you lose this phone. Backups you already made keep them.'
  String get photosInBackupsHint =>
      'Whoever gets a backup can look at them. When this is off, new backups leave them out, and they are gone when you lose this phone. Backups you already made keep them.';

  /// en: 'Allow screenshots'
  String get allowPhotoScreenshots => 'Allow screenshots';

  /// en: 'When this is off, Android blocks screenshots of the pages with photos, yours too. The list of recent apps hides them. Before Android 13 it only does that while this is off.'
  String get allowPhotoScreenshotsHint =>
      'When this is off, Android blocks screenshots of the pages with photos, yours too. The list of recent apps hides them. Before Android 13 it only does that while this is off.';

  /// en: 'Camera'
  String get camera => 'Camera';

  /// en: 'Nikki may not use the camera. You can choose a photo instead, or allow the camera in Android's settings.'
  String get cameraDenied =>
      'Nikki may not use the camera. You can choose a photo instead, or allow the camera in Android\'s settings.';

  /// en: 'The camera did not start. You can choose a photo instead.'
  String get cameraFailed =>
      'The camera did not start. You can choose a photo instead.';

  /// en: 'Open settings'
  String get openAppSettings => 'Open settings';

  /// en: 'Switch camera'
  String get switchCamera => 'Switch camera';

  /// en: 'Show the last photo'
  String get showGuide => 'Show the last photo';

  /// en: 'Hide the last photo'
  String get hideGuide => 'Hide the last photo';

  /// en: 'How strong the last photo shows'
  String get guideStrength => 'How strong the last photo shows';

  /// en: 'Your progress photos are not in this backup. They stay on this phone.'
  String get restoreKeepsPhotos =>
      'Your progress photos are not in this backup. They stay on this phone.';

  /// en: 'Where are the photos?'
  String get besidesQuestion => 'Where are the photos?';

  /// en: 'Without them'
  String get restoreWithoutFiles => 'Without them';

  /// en: 'Not chosen'
  String get injectionTypeNotChosen => 'Not chosen';

  /// en: 'Under the skin or into the muscle?'
  String get injectionTypeQuestion => 'Under the skin or into the muscle?';

  /// en: 'Into the muscle'
  String get injectionIntoMuscle => 'Into the muscle';

  /// en: 'Under the skin'
  String get injectionUnderSkin => 'Under the skin';

  /// en: 'Into a vein'
  String get injectionIntoVein => 'Into a vein';

  /// en: 'Less than one dose left'
  String get lessThanOneDoseLeft => 'Less than one dose left';

  /// en: '{amount} missing'
  String missingInSupply({required Object amount}) => '${amount} missing';

  /// en: 'For whom'
  String get keptForQuestion => 'For whom';

  /// en: 'What is left in it'
  String get leftInStarted => 'What is left in it';

  /// en: 'Only if it is already in use. Empty means full.'
  String get leftInStartedHint =>
      'Only if it is already in use. Empty means full.';

  /// en: 'Add another like this'
  String get anotherLikeThis => 'Add another like this';

  /// en: 'Everything filled in but lot, dates, notes and files'
  String get anotherLikeThisHint =>
      'Everything filled in but lot, dates, notes and files';

  /// en: 'Used for'
  String get schedulesUsingIt => 'Used for';

  /// en: 'Add a supply'
  String get addSupply => 'Add a supply';

  /// en: 'Began on {date}'
  String startedOn({required Object date}) => 'Began on ${date}';

  /// en: 'Color'
  String get color => 'Color';

  /// en: 'Red'
  String get colorRed => 'Red';

  /// en: 'Orange'
  String get colorOrange => 'Orange';

  /// en: 'Yellow'
  String get colorYellow => 'Yellow';

  /// en: 'Green'
  String get colorGreen => 'Green';

  /// en: 'Teal'
  String get colorTeal => 'Teal';

  /// en: 'Blue'
  String get colorBlue => 'Blue';

  /// en: 'Purple'
  String get colorPurple => 'Purple';

  /// en: 'Pink'
  String get colorPink => 'Pink';

  /// en: 'All taken'
  String get allTaken => 'All taken';

  /// en: 'Skip all'
  String get skipAll => 'Skip all';

  /// en: 'Enter all for {time} as taken'
  String enterAllAsTaken({required Object time}) =>
      'Enter all for ${time} as taken';

  /// en: 'Every day'
  String get everyDay => 'Every day';

  /// en: '{percent} % taken in the last {count} days'
  String takenInLastDays({required Object percent, required Object count}) =>
      '${percent} % taken in the last ${count} days';

  /// en: 'The doses you have entered stay.'
  String get deleteScheduleHint => 'The doses you have entered stay.';

  /// en: 'Counts from {date}'
  String countsFromDate({required Object date}) => 'Counts from ${date}';

  /// en: 'Clear'
  String get clearDays => 'Clear';

  /// en: 'Everything for {time}'
  String everythingFor({required Object time}) => 'Everything for ${time}';

  /// en: 'Library'
  String get library => 'Library';

  /// en: 'Find a name'
  String get librarySearch => 'Find a name';

  /// en: 'In your diary'
  String get libraryInDiary => 'In your diary';

  /// en: 'Own compounds'
  String get libraryOwn => 'Own compounds';

  /// en: 'By topic'
  String get libraryTopics => 'By topic';

  /// en: 'The topics help you find a name. They don't say what a compound does.'
  String get libraryTopicsHint =>
      'The topics help you find a name. They don\'t say what a compound does.';

  /// en: 'No compound with this name'
  String get libraryNoMatch => 'No compound with this name';

  /// en: 'Search all facts for “{query}”'
  String librarySearchFacts({required Object query}) =>
      'Search all facts for “${query}”';

  /// en: 'Weight and blood sugar'
  String get topicWeightAndBloodSugar => 'Weight and blood sugar';

  /// en: 'Hormones'
  String get topicHormones => 'Hormones';

  /// en: 'Hormone blockers'
  String get topicHormoneBlockers => 'Hormone blockers';

  /// en: 'Growth hormone and muscle'
  String get topicGrowthHormoneAndMuscle => 'Growth hormone and muscle';

  /// en: 'Tissue and immune system'
  String get topicTissueAndImmuneSystem => 'Tissue and immune system';

  /// en: 'Skin, hair and tan'
  String get topicSkinAndHair => 'Skin, hair and tan';

  /// en: 'Sexuality and fertility'
  String get topicSexualityAndFertility => 'Sexuality and fertility';

  /// en: 'Brain and sleep'
  String get topicBrainAndSleep => 'Brain and sleep';

  /// en: 'Cells and aging'
  String get topicCellsAndAging => 'Cells and aging';

  /// en: 'Vitamins'
  String get topicVitamins => 'Vitamins';

  /// en: 'Minerals and more'
  String get topicMineralsAndNutrients => 'Minerals and more';

  /// en: 'Other medicines'
  String get topicOtherMedicines => 'Other medicines';

  /// en: 'No facts in Nikki'
  String get noFacts => 'No facts in Nikki';

  /// en: 'Nikki has no facts on {name}.'
  String noFactsOn({required Object name}) => 'Nikki has no facts on ${name}.';

  /// en: 'Nikki has no facts on {name} as a combination. Below are the facts on its parts.'
  String onlyFactsOnParts({required Object name}) =>
      'Nikki has no facts on ${name} as a combination. Below are the facts on its parts.';

  /// en: 'About {name}'
  String aboutCompound({required Object name}) => 'About ${name}';

  /// en: 'Approval and authorities'
  String get aspectStatus => 'Approval and authorities';

  /// en: 'What it is'
  String get aspectMechanism => 'What it is';

  /// en: 'Studied in people'
  String get aspectStudied => 'Studied in people';

  /// en: 'Dose in the label or a study'
  String get aspectDose => 'Dose in the label or a study';

  /// en: 'How to take it'
  String get aspectTaking => 'How to take it';

  /// en: 'Side effects'
  String get aspectSideEffects => 'Side effects';

  /// en: 'Warnings'
  String get aspectWarnings => 'Warnings';

  /// en: 'Storage'
  String get aspectStorage => 'Storage';

  /// en: 'Units'
  String get aspectUnits => 'Units';

  /// en: 'Blood tests'
  String get aspectLabs => 'Blood tests';

  /// en: 'About several: {names}'
  String factsAboutSeveral({required Object names}) =>
      'About several: ${names}';

  /// en: 'About {names}'
  String factsAbout({required Object names}) => 'About ${names}';

  /// en: 'On a part of it: {names}'
  String factsOnPart({required Object names}) => 'On a part of it: ${names}';

  /// en: 'Together with {names}'
  String factsTogetherWith({required Object names}) => 'Together with ${names}';

  /// en: 'medicines you swallow'
  String get swallowedMedicines => 'medicines you swallow';

  /// en: '{names} and {last}'
  String namesJoined({required Object names, required Object last}) =>
      '${names} and ${last}';

  /// en: 'Course'
  String get course => 'Course';

  /// en: 'Short lessons made of facts with their sources'
  String get courseDescription =>
      'Short lessons made of facts with their sources';

  /// en: 'Start with the first lesson'
  String get courseStart => 'Start with the first lesson';

  /// en: 'Continue'
  String get courseContinue => 'Continue';

  /// en: 'Done'
  String get lessonDone => 'Done';

  /// en: 'Mark as done'
  String get lessonMarkDone => 'Mark as done';

  /// en: 'Mark as not done'
  String get lessonMarkOpen => 'Mark as not done';

  /// en: 'Next lesson'
  String get lessonNext => 'Next lesson';

  /// en: 'Example with made-up numbers'
  String get courseExample => 'Example with made-up numbers';

  /// en: 'Powder'
  String get examplePowder => 'Powder';

  /// en: 'Liquid added'
  String get exampleLiquid => 'Liquid added';

  /// en: 'Dose'
  String get exampleDose => 'Dose';

  /// en: 'Draw with {liquid} added'
  String exampleDraw({required Object liquid}) => 'Draw with ${liquid} added';

  /// en: '{amount} of vitamin D'
  String exampleVitaminD({required Object amount}) => '${amount} of vitamin D';

  /// en: 'Try the mixing calculator'
  String get placeMixingCalculator => 'Try the mixing calculator';

  /// en: 'Try the half-life calculator'
  String get placeHalfLifeCalculator => 'Try the half-life calculator';

  /// en: 'Enter a vial'
  String get placeNewVial => 'Enter a vial';

  /// en: 'Create a schedule'
  String get placeNewSchedule => 'Create a schedule';

  /// en: 'Open the dose calendar'
  String get placeDoseCalendar => 'Open the dose calendar';

  /// en: 'Manage your application sites'
  String get placeSites => 'Manage your application sites';

  /// en: 'Write down symptoms'
  String get placeSymptoms => 'Write down symptoms';

  /// en: 'Enter a blood test'
  String get placeNewBloodTest => 'Enter a blood test';

  /// en: 'Choose your units'
  String get placeUnits => 'Choose your units';

  /// en: 'Open your measurements'
  String get placeMeasurements => 'Open your measurements';

  /// en: 'See everything on one chart'
  String get placeOverview => 'See everything on one chart';

  /// en: 'Search all facts'
  String get placeFacts => 'Search all facts';

  /// en: 'New blend'
  String get newBlend => 'New blend';

  /// en: 'Edit blend'
  String get editBlend => 'Edit blend';

  /// en: 'Vials you already have stay as they are.'
  String get blendKeepsVials => 'Vials you already have stay as they are.';

  /// en: 'A blend needs at least two compounds.'
  String get blendNeedsTwo => 'A blend needs at least two compounds.';

  /// en: 'Still missing: {what}'
  String calculatorMissing({required Object what}) => 'Still missing: ${what}';

  /// en: 'amount of {name}'
  String calculatorAmountOf({required Object name}) => 'amount of ${name}';

  /// en: 'Take compound and dose from a schedule'
  String get calculatorFromSchedule => 'Take compound and dose from a schedule';

  /// en: 'The dose is that of'
  String get calculatorDoseOf => 'The dose is that of';

  /// en: 'Full doses in this vial'
  String get calculatorFullDoses => 'Full doses in this vial';

  /// en: 'Full doses left'
  String get calculatorDosesLeft => 'Full doses left';

  /// en: 'Save as a supply'
  String get calculatorSave => 'Save as a supply';

  /// en: 'Start over'
  String get calculatorStartOver => 'Start over';

  /// en: 'Today's and overdue doses of all on Home'
  String get everybodyHint => 'Today\'s and overdue doses of all on Home';

  /// en: 'Other pages: {name}'
  String otherPagesOf({required Object name}) => 'Other pages: ${name}';

  /// en: 'This page: {name}. Home shows everybody.'
  String onlyOnePerson({required Object name}) =>
      'This page: ${name}. Home shows everybody.';

  /// en: 'Dose due: {names}'
  String dueForOthers({required Object names}) => 'Dose due: ${names}';

  /// en: 'Show everybody'
  String get showEverybody => 'Show everybody';

  /// en: '{what} in the file: {value}. Which unit?'
  String importWhichUnit({required Object what, required Object value}) =>
      '${what} in the file: ${value}. Which unit?';

  /// en: 'Longest run up to the goal'
  String get longestGoalRun => 'Longest run up to the goal';

  /// en: 'Run up to now'
  String get currentGoalRun => 'Run up to now';

  /// en: 'Nikki keeps height and goal weight only for you. They are left out here.'
  String get importHeightOnlyYours =>
      'Nikki keeps height and goal weight only for you. They are left out here.';

  /// en: 'Highest compared with lowest'
  String get halfLifeHighestToLowest => 'Highest compared with lowest';

  /// en: '{number} to 1'
  String halfLifeRatio({required Object number}) => '${number} to 1';

  /// en: 'over {number} to 1'
  String halfLifeRatioAbove({required Object number}) => 'over ${number} to 1';

  /// en: 'Counted from weigh-ins on {days} days.'
  String energyCountedFrom({required Object days}) =>
      'Counted from weigh-ins on ${days} days.';

  /// en: 'Pure arithmetic: a dose counts in full from the moment it is taken. Every half-life, half of the rest is gone. Only doses, times and the half-life go into it. It is not a blood level.'
  String get curveOnlyArithmetic =>
      'Pure arithmetic: a dose counts in full from the moment it is taken. Every half-life, half of the rest is gone. Only doses, times and the half-life go into it. It is not a blood level.';

  /// en: 'Save for Mona'
  String get exportForMona => 'Save for Mona';

  /// en: 'A file that Mona can restore, in case you leave Nikki'
  String get exportForMonaDescription =>
      'A file that Mona can restore, in case you leave Nikki';

  /// en: 'Restoring the file in Mona replaces everything that is in Mona. Nothing changes in Nikki.'
  String get monaFileReplaces =>
      'Restoring the file in Mona replaces everything that is in Mona. Nothing changes in Nikki.';

  /// en: 'There is nothing in this diary that Mona can read.'
  String get monaFileEmpty =>
      'There is nothing in this diary that Mona can read.';

  /// en: 'In the file'
  String get monaFileHolds => 'In the file';

  /// en: 'In the file, only from this diary: {name}'
  String monaFileHoldsDiaryOf({required Object name}) =>
      'In the file, only from this diary: ${name}';

  /// en: 'Not in the file, Mona can't read it'
  String get monaFileLeavesOut => 'Not in the file, Mona can\'t read it';

  /// en: 'Not in the file, Mona has no place for it'
  String get monaFileLacks => 'Not in the file, Mona has no place for it';

  /// en: 'Mona's backups hold none'
  String get monaFileLacksSettings => 'Mona\'s backups hold none';

  /// en: 'Not in the file, other people'
  String get monaFileLacksPeople => 'Not in the file, other people';

  /// en: 'Schedules with days off, dose steps or times that differ by weekday'
  String get monaLacksScheduleRhythm =>
      'Schedules with days off, dose steps or times that differ by weekday';

  /// en: 'Schedules with the route “Nasal” or “Other”'
  String get monaLacksScheduleRoute =>
      'Schedules with the route “Nasal” or “Other”';

  /// en: 'Schedules without an amount'
  String get monaLacksScheduleAmount => 'Schedules without an amount';

  /// en: 'Doses with the route “Nasal” or “Other”'
  String get monaLacksDoseRoute => 'Doses with the route “Nasal” or “Other”';

  /// en: 'Intravenous doses'
  String get monaLacksDoseIntravenous => 'Intravenous doses';

  /// en: 'Doses without an amount'
  String get monaLacksDoseAmount => 'Doses without an amount';

  /// en: 'Doses with waste counted in clicks or doses'
  String get monaLacksDoseWaste =>
      'Doses with waste counted in clicks or doses';

  /// en: 'Supplies with the route “Nasal” or “Other”'
  String get monaLacksSupplyRoute =>
      'Supplies with the route “Nasal” or “Other”';

  /// en: 'Pens that count doses or clicks'
  String get monaLacksSupplyMeasure => 'Pens that count doses or clicks';

  /// en: 'Supplies without an amount'
  String get monaLacksSupplyAmount => 'Supplies without an amount';

  /// en: 'Pauses, ends and changes of schedules'
  String get monaLacksScheduleChanges =>
      'Pauses, ends and changes of schedules';

  /// en: 'Notes of schedules'
  String get monaLacksScheduleNotes => 'Notes of schedules';

  /// en: 'Colors of schedules'
  String get monaLacksScheduleColors => 'Colors of schedules';

  /// en: 'Schedules with an end date, a meal, a draw, a group of sites or a kind of injection'
  String get monaLacksScheduleDetails =>
      'Schedules with an end date, a meal, a draw, a group of sites or a kind of injection';

  /// en: 'Doses from two vials, Mona only gets the first'
  String get monaLacksFurtherVials =>
      'Doses from two vials, Mona only gets the first';

  /// en: 'Groups of sites'
  String get monaLacksSiteGroups => 'Groups of sites';

  /// en: 'Pen details'
  String get monaLacksPens => 'Pen details';

  /// en: 'Spray details'
  String get monaLacksSprays => 'Spray details';

  /// en: 'Details of tablets and other pieces'
  String get monaLacksPacks => 'Details of tablets and other pieces';

  /// en: 'Powders'
  String get monaLacksPowders => 'Powders';

  /// en: 'Notes of supplies and packs'
  String get monaLacksSupplyNotes => 'Notes of supplies and packs';

  /// en: 'Weight and body values'
  String get monaLacksBodyValues => 'Weight and body values';

  /// en: 'Compounds you added or changed'
  String get monaLacksCompounds => 'Compounds you added or changed';

  /// en: 'Typed half-lives'
  String get monaLacksHalfLives => 'Typed half-lives';

  /// en: '(one) {{count} day ago} (other) {{count} days ago}'
  String daysAgoCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} day ago',
        other: '${count} days ago',
      );

  /// en: '(one) {in {count} day} (other) {in {count} days}'
  String inDaysCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'in ${count} day',
        other: 'in ${count} days',
      );

  /// en: '(one) {Every day} (other) {Every {count} days}'
  String scheduleFrequencyEveryNDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'Every day',
        other: 'Every ${count} days',
      );

  /// en: '(one) {Day {day}, every month} (other) {Day {day}, every {count} months}'
  String scheduleFrequencyOnDayEveryNMonths(
          {required num count, required Object day}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'Day ${day}, every month',
        other: 'Day ${day}, every ${count} months',
      );

  /// en: '(one) {{count} created} (other) {{count} created}'
  String schedulesCreated({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} created',
        other: '${count} created',
      );

  /// en: '(one) {On HRT for 1 day} (other) {On HRT for {count} days}'
  String onHrtForDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'On HRT for 1 day',
        other: 'On HRT for ${count} days',
      );

  /// en: '(one) {On HRT for 1 week} (other) {On HRT for {count} weeks}'
  String onHrtForWeeks({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'On HRT for 1 week',
        other: 'On HRT for ${count} weeks',
      );

  /// en: '(one) {On HRT for 1 month} (other) {On HRT for {count} months}'
  String onHrtForMonths({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'On HRT for 1 month',
        other: 'On HRT for ${count} months',
      );

  /// en: '(one) {On HRT for 1 year} (other) {On HRT for {count} years}'
  String onHrtForYears({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'On HRT for 1 year',
        other: 'On HRT for ${count} years',
      );

  /// en: '(one) {1 intake logged} (other) {{count} intakes logged}'
  String intakesLoggedCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '1 intake logged',
        other: '${count} intakes logged',
      );

  /// en: '(one) {{count} {unit} remaining} (other) {{count} {unit} remaining}'
  String remaining({required num count, required Object unit}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} ${unit} remaining',
        other: '${count} ${unit} remaining',
      );

  /// en: '(one) {1 syringe remaining} (other) {{count} syringes remaining}'
  String syringeRemaining({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '1 syringe remaining',
        other: '${count} syringes remaining',
      );

  /// en: '(one) {1 wipe remaining} (other) {{count} wipes remaining}'
  String wipeRemaining({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '1 wipe remaining',
        other: '${count} wipes remaining',
      );

  /// en: '(one) {1 needle remaining} (other) {{count} needles remaining}'
  String needleRemaining({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '1 needle remaining',
        other: '${count} needles remaining',
      );

  /// en: '(one) {1 glove remaining} (other) {{count} gloves remaining}'
  String glovesRemaining({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '1 glove remaining',
        other: '${count} gloves remaining',
      );

  /// en: '(one) {1 bandage remaining} (other) {{count} bandages remaining}'
  String bandageRemaining({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '1 bandage remaining',
        other: '${count} bandages remaining',
      );

  /// en: '(one) {ml} (other) {ml}'
  String administrationRouteUnitMl({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'ml',
        other: 'ml',
      );

  /// en: '(one) {pill} (other) {pills}'
  String administrationRouteUnitPill({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'pill',
        other: 'pills',
      );

  /// en: '(one) {patch} (other) {patches}'
  String administrationRouteUnitPatch({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'patch',
        other: 'patches',
      );

  /// en: '(one) {pump} (other) {pumps}'
  String administrationRouteUnitPump({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'pump',
        other: 'pumps',
      );

  /// en: '(one) {sachet} (other) {sachets}'
  String administrationRouteUnitSachet({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'sachet',
        other: 'sachets',
      );

  /// en: '(one) {gram} (other) {grams}'
  String administrationRouteUnitGram({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'gram',
        other: 'grams',
      );

  /// en: '(one) {implant} (other) {implants}'
  String administrationRouteUnitImplant({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'implant',
        other: 'implants',
      );

  /// en: '(one) {suppository} (other) {suppositories}'
  String administrationRouteUnitSuppository({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'suppository',
        other: 'suppositories',
      );

  /// en: '(one) {spray} (other) {sprays}'
  String administrationRouteUnitSpray({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'spray',
        other: 'sprays',
      );

  /// en: '(one) {{count} entry imported} (other) {{count} entries imported}'
  String importDone({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} entry imported',
        other: '${count} entries imported',
      );

  /// en: '(one) {{count} entry is already in Nikki} (other) {{count} entries are already in Nikki}'
  String importPresent({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} entry is already in Nikki',
        other: '${count} entries are already in Nikki',
      );

  /// en: '(one) {1 line could not be read: {lines}} (other) {{count} lines could not be read: {lines}}'
  String importSkippedLines({required num count, required Object lines}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '1 line could not be read: ${lines}',
        other: '${count} lines could not be read: ${lines}',
      );

  /// en: '(one) {{count} more fact} (other) {{count} more facts}'
  String moreFacts({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} more fact',
        other: '${count} more facts',
      );

  /// en: '(one) {piece} (other) {pieces}'
  String unitPieces({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'piece',
        other: 'pieces',
      );

  /// en: '(one) {{count} day off} (other) {{count} days off}'
  String daysOffCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} day off',
        other: '${count} days off',
      );

  /// en: '(one) {{count} day on} (other) {{count} days on}'
  String daysOnCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} day on',
        other: '${count} days on',
      );

  /// en: '(one) {{count} dose was due between {date} and today. Nikki can add it as taken on time. Your supplies stay as they are.} (other) {{count} doses were due between {date} and today. Nikki can add them as taken on time. Your supplies stay as they are.}'
  String pastDosesExplanation({required num count, required Object date}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one:
            '${count} dose was due between ${date} and today. Nikki can add it as taken on time. Your supplies stay as they are.',
        other:
            '${count} doses were due between ${date} and today. Nikki can add them as taken on time. Your supplies stay as they are.',
      );

  /// en: '(one) {Titration, {count} step} (other) {Titration, {count} steps}'
  String titrationSteps({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'Titration, ${count} step',
        other: 'Titration, ${count} steps',
      );

  /// en: '(one) {{count} week off} (other) {{count} weeks off}'
  String weeksOffCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} week off',
        other: '${count} weeks off',
      );

  /// en: '(one) {{count} week on} (other) {{count} weeks on}'
  String weeksOnCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} week on',
        other: '${count} weeks on',
      );

  /// en: '(one) {Go through {count} dose} (other) {Go through {count} doses}'
  String overdueReview({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'Go through ${count} dose',
        other: 'Go through ${count} doses',
      );

  /// en: '(one) {{count} dose left} (other) {{count} doses left}'
  String overdueLeft({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} dose left',
        other: '${count} doses left',
      );

  /// en: '(one) {unit} (other) {units}'
  String syringeUnits({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'unit',
        other: 'units',
      );

  /// en: '(one) {Afterwards Nikki asks about {count} dose.} (other) {Afterwards Nikki asks about {count} doses.}'
  String dosesToAnswerLater({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'Afterwards Nikki asks about ${count} dose.',
        other: 'Afterwards Nikki asks about ${count} doses.',
      );

  /// en: '(one) {{count} value made no sense and was left out} (other) {{count} values made no sense and were left out}'
  String appLeftOut({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} value made no sense and was left out',
        other: '${count} values made no sense and were left out',
      );

  /// en: '(one) {{count} day could not be read and stays as it was} (other) {{count} days could not be read and stay as they were}'
  String appSkippedDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} day could not be read and stays as it was',
        other: '${count} days could not be read and stay as they were',
      );

  /// en: '(one) {From {count} piece left} (other) {From {count} pieces left}'
  String limitPiecesValue({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'From ${count} piece left',
        other: 'From ${count} pieces left',
      );

  /// en: '(one) {{count} day before, on Home and as a reminder} (other) {{count} days before, on Home and as a reminder}'
  String limitDaysValue({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} day before, on Home and as a reminder',
        other: '${count} days before, on Home and as a reminder',
      );

  /// en: '(one) {{count} dose} (other) {{count} doses}'
  String siteUses({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} dose',
        other: '${count} doses',
      );

  /// en: '(one) {{amount} portion} (other) {{amount} portions}'
  String portions({required num count, required Object amount}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${amount} portion',
        other: '${amount} portions',
      );

  /// en: '(one) {Without 1 entry that has no value for it} (other) {Without {count} entries that have no value for it}'
  String foodWithoutValue({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'Without 1 entry that has no value for it',
        other: 'Without ${count} entries that have no value for it',
      );

  /// en: '(one) {Average of 1 logged day} (other) {Average of {count} logged days}'
  String averageOfDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'Average of 1 logged day',
        other: 'Average of ${count} logged days',
      );

  /// en: '(one) {{name}, average of 1 day with a value} (other) {{name}, average of {count} days with a value}'
  String averageOfValues({required num count, required Object name}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${name}, average of 1 day with a value',
        other: '${name}, average of ${count} days with a value',
      );

  /// en: '(one) {{value} on 1 day} (other) {{value} on {count} days}'
  String valueOnDays({required num count, required Object value}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${value} on 1 day',
        other: '${value} on ${count} days',
      );

  /// en: '(one) {1 logged day} (other) {{count} logged days}'
  String loggedDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '1 logged day',
        other: '${count} logged days',
      );

  /// en: '(one) {{kcal} on 1 day} (other) {{kcal} on average, on {count} days}'
  String mealAverage({required num count, required Object kcal}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${kcal} on 1 day',
        other: '${kcal} on average, on ${count} days',
      );

  /// en: '(one) {Once} (other) {{count} times}'
  String timesEaten({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'Once',
        other: '${count} times',
      );

  /// en: '(one) {1 dose} (other) {{count} doses}'
  String doseCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '1 dose',
        other: '${count} doses',
      );

  /// en: '(one) {1 day} (other) {{count} days}'
  String daysFound({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '1 day',
        other: '${count} days',
      );

  /// en: '(one) {{count} compound without a half-life} (other) {{count} compounds without a half-life}'
  String halfLifeMissing({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} compound without a half-life',
        other: '${count} compounds without a half-life',
      );

  /// en: '(one) {hour} (other) {hours}'
  String hoursName({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'hour',
        other: 'hours',
      );

  /// en: '(one) {day} (other) {days}'
  String daysName({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'day',
        other: 'days',
      );

  /// en: '(one) {week} (other) {weeks}'
  String weeksName({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'week',
        other: 'weeks',
      );

  /// en: '(one) {dose} (other) {doses}'
  String unitDoses({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'dose',
        other: 'doses',
      );

  /// en: '(one) {click} (other) {clicks}'
  String unitClicks({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'click',
        other: 'clicks',
      );

  /// en: '(one) {spray} (other) {sprays}'
  String unitSprays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'spray',
        other: 'sprays',
      );

  /// en: '(one) {{count} more value} (other) {{count} more values}'
  String labMoreValues({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} more value',
        other: '${count} more values',
      );

  /// en: '(one) {{count} dose} (other) {{count} doses}'
  String countedDoses({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} dose',
        other: '${count} doses',
      );

  /// en: '(one) {{count} schedule} (other) {{count} schedules}'
  String countedSchedules({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} schedule',
        other: '${count} schedules',
      );

  /// en: '(one) {{count} supply kept only for them} (other) {{count} supplies kept only for them}'
  String countedSupplies({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} supply kept only for them',
        other: '${count} supplies kept only for them',
      );

  /// en: '(one) {{count} group of sites} (other) {{count} groups of sites}'
  String countedSiteGroups({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} group of sites',
        other: '${count} groups of sites',
      );

  /// en: '(one) {{count} blood test} (other) {{count} blood tests}'
  String countedBloodTests({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} blood test',
        other: '${count} blood tests',
      );

  /// en: '(one) {{count} symptom entry} (other) {{count} symptom entries}'
  String countedSymptoms({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} symptom entry',
        other: '${count} symptom entries',
      );

  /// en: '(one) {{count} dose, {days}} (other) {{count} doses, {days}}'
  String importWhichVialHint({required num count, required Object days}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} dose, ${days}',
        other: '${count} doses, ${days}',
      );

  /// en: '(one) {{count} dose day} (other) {{count} dose days in a row}'
  String runOfDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} dose day',
        other: '${count} dose days in a row',
      );

  /// en: '(one) {{month}, {count} star} (other) {{month}, {count} stars}'
  String starsInMonth({required num count, required Object month}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${month}, ${count} star',
        other: '${month}, ${count} stars',
      );

  /// en: '(one) {Delete your photo?} (other) {Delete all {count} photos?}'
  String deleteProgressPhotosQuestion({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'Delete your photo?',
        other: 'Delete all ${count} photos?',
      );

  /// en: '(one) {A photo or certificate lies beside this backup, in the folder “nikki_files”. Choose the folder the backup is in.} (other) {{count} photos and certificates lie beside this backup, in the folder “nikki_files”. Choose the folder the backup is in.}'
  String besidesHint({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one:
            'A photo or certificate lies beside this backup, in the folder “nikki_files”. Choose the folder the backup is in.',
        other:
            '${count} photos and certificates lie beside this backup, in the folder “nikki_files”. Choose the folder the backup is in.',
      );

  /// en: '(one) {Backup restored. One photo or certificate was not found.} (other) {Backup restored. {count} photos and certificates were not found.}'
  String filesNotRestored({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'Backup restored. One photo or certificate was not found.',
        other:
            'Backup restored. ${count} photos and certificates were not found.',
      );

  /// en: '(one) {{count} dose left} (other) {{count} doses left}'
  String dosesLeft({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} dose left',
        other: '${count} doses left',
      );

  /// en: '(one) {{count} week} (other) {{count} weeks}'
  String weekCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} week',
        other: '${count} weeks',
      );

  /// en: '(one) {{count} fact} (other) {{count} facts}'
  String factCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} fact',
        other: '${count} facts',
      );

  /// en: '(one) {{count} fact on its parts} (other) {{count} facts on its parts}'
  String factCountOfParts({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} fact on its parts',
        other: '${count} facts on its parts',
      );

  /// en: '(one) {{count} warning} (other) {{count} warnings}'
  String jumpToWarnings({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} warning',
        other: '${count} warnings',
      );

  /// en: '(one) {After {count} half-life} (other) {After {count} half-lives}'
  String exampleAfterHalfLives({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: 'After ${count} half-life',
        other: 'After ${count} half-lives',
      );

  /// en: '(one) {{count} entered day} (other) {{count} entered days}'
  String enteredDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} entered day',
        other: '${count} entered days',
      );

  /// en: '(one) {{count} schedule is paused or has an end. Mona knows neither, it runs on there.} (other) {{count} schedules are paused or have an end. Mona knows neither, they run on there.}'
  String monaFileEndless({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one:
            '${count} schedule is paused or has an end. Mona knows neither, it runs on there.',
        other:
            '${count} schedules are paused or have an end. Mona knows neither, they run on there.',
      );

  /// en: '(one) {{count} dose comes along without its schedule} (other) {{count} doses come along without their schedule}'
  String monaFileDosesWithoutSchedule({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} dose comes along without its schedule',
        other: '${count} doses come along without their schedule',
      );

  /// en: '(one) {{count} dose comes along without its supply} (other) {{count} doses come along without their supply}'
  String monaFileDosesWithoutSupply({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
        count,
        one: '${count} dose comes along without its supply',
        other: '${count} doses come along without their supply',
      );
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
  dynamic _flatMapFunction(String path) {
    return switch (path) {
          'appTitle' => 'Nikki',
          'nav_home' => 'Nikki',
          'nav_intakes' => 'Intakes',
          'nav_levels' => 'Levels',
          'nav_supplies' => 'Supplies',
          'takeAnIntake' => 'Take an intake',
          'addAnItem' => 'Add an item',
          'empty_home' => 'Start by adding a schedule in Settings',
          'allDone' => 'All done!',
          'noIntakesDue' => 'No intakes due today',
          'upcoming' => 'Upcoming',
          'asNeeded' => 'As needed',
          'taken' => 'Taken',
          'yesterday' => 'yesterday',
          'tomorrow' => 'tomorrow',
          'lastTaken' => 'Last taken',
          'neverTakenYet' => 'Never taken yet',
          'scheduleFrequencyDaily' => 'Daily',
          'scheduleFrequencyDailyDescription' => 'Every day, at specific times',
          'scheduleFrequencyInterval' => 'Interval',
          'scheduleFrequencyIntervalDescription' => 'Every few days',
          'scheduleFrequencyWeekly' => 'Weekly',
          'scheduleFrequencyWeeklyDescription' => 'Certain days of the week',
          'scheduleFrequencyMonthly' => 'Monthly',
          'scheduleFrequencyMonthlyDescription' => 'The same day every month',
          'scheduleFrequencyAsNeeded' => 'As needed',
          'scheduleFrequencyAsNeededDescription' => 'No fixed schedule',
          'newUpdateAvailable' => 'A new update is available!',
          'goToSettings' => 'Go to Settings',
          'settingsTitle' => 'Settings',
          'notifications' => 'Notifications',
          'schedulesAndNotifications' => 'Schedules & notifications',
          'general' => 'General',
          'schedules' => 'Schedules',
          'noSchedules' => 'No schedules',
          'language' => 'Language',
          'languageFollowDevice' => 'Follow device language',
          'enableNotifications' => 'Enable notifications',
          'enableNotificationsDescription' => 'Send reminders',
          'anchorToLastIntake' => 'Recalculate based on last intake',
          'anchorToLastIntakeDescription' =>
            'Schedules the next intake a full interval after you last took it',
          'notificationsDisabledTitle' => 'Notifications are disabled',
          'clickToOpenSettings' => 'Click to open settings',
          'exactRemindersDisabled' => 'Exact reminder times are disabled',
          'remindersDelayed' =>
            'Reminders may be slightly delayed. Tap to open settings.',
          'medicalSettings' => 'Medical settings',
          'theme' => 'Theme',
          'themeCustomizeColors' => 'Customize the app colors',
          'customThemeEnabled' => 'Custom theme',
          'themeGenerate' => 'Generate',
          'themeVariant' => 'Variant',
          'themeContrast' => 'Contrast',
          'themeContrastStandard' => 'Standard',
          'themeContrastMedium' => 'Medium',
          'themeContrastHigh' => 'High',
          'autoUpdate' => 'Auto-Update',
          'autoUpdateDescription' =>
            'Automatically check new updates when app is launched',
          'checkForUpdates' => 'Check for Updates',
          'checkForUpdatesDescription' =>
            'Check for the latest version manually\nThis will connect you to Internet\n(No data will be sent)',
          'appVersion' => ({required Object version}) =>
              'Nikki ${version}, a modified version of Mona',
          'getInvolved' => 'Get involved',
          'reportBug' => 'Report a bug',
          'reportBugDescription' => 'Open an issue on GitHub',
          'translateApp' => 'Translate the app',
          'translateAppDescription' => 'Help translate Mona on Weblate',
          'missingTranslation' => 'Is a translation missing?',
          'donate' => 'Donate',
          'donateDescription' => 'Support Mona on Ko-fi',
          'backupSaved' => 'Backup saved',
          'exportFailed' => ({required Object error}) =>
              'Failed to export: ${error}',
          'importDataTitle' => 'Import Data',
          'importDataSubtitle' => 'Restore data from a JSON backup',
          'importDataOverwriteWarning' =>
            'This will overwrite all your current data with the backup. This action cannot be undone. Do you want to continue?',
          'importConfirm' => 'Import',
          'importSuccessfulTitle' => 'Import Successful',
          'importRestartRequired' =>
            'Please restart the app to apply the restored data.',
          'closeApp' => 'Close App',
          'importFailed' => ({required Object error}) =>
              'Failed to import: ${error}',
          'updates' => 'Updates',
          'dataManagement' => 'Data Management',
          'exportDataTitle' => 'Export Data',
          'exportDataSubtitle' => 'Save your data to a JSON file',
          'units' => 'Units',
          'updateNoCompatibleApk' =>
            'No compatible update found for your device.',
          'updateAppUpToDate' => 'Your app is up to date!',
          'updateCheckNetworkError' => 'Could not check for updates right now.',
          'updateDialogTitle' => 'Update Available',
          'updateDialogBody' => (
                  {required Object latest, required Object current}) =>
              'Version ${latest} is available! (Current: ${current})\n\nAn update compatible with your device is ready to be installed.',
          'updateDownloadAndInstall' => 'Download & Install',
          'updateInstallPermissionRequired' =>
            'Permission is required to install updates.',
          'updateDownloadingTitle' => 'Downloading Update...',
          'updateFailedOpenInstaller' => ({required Object message}) =>
              'Failed to open installer: ${message}',
          'updateDownloadFailed' =>
            'Download failed. Please check your connection.',
          'secretSettings' => 'Secret settings',
          'slimeMode' => 'Slime mode',
          'notificationMedicationReminderTitle' =>
            ({required Object scheduleName}) => 'Time to take ${scheduleName}',
          'notificationMedicationReminderBodyDate' =>
            ({required Object date}) => 'Scheduled for ${date}',
          'notificationMedicationReminderBodyTime' =>
            ({required Object time}) => 'Scheduled for ${time}',
          'notificationMedicationReminderBodyWeekday' =>
            ({required Object weekday}) => 'Scheduled for ${weekday}',
          'addSchedule' => 'Add a schedule',
          'addScheduleToGetStarted' => 'Add a schedule to get started.',
          'newSchedule' => 'New schedule',
          'every' => 'Every',
          'days' => 'days',
          'dayOfMonth' => 'Day of the month',
          'months' => 'months',
          'startDate' => 'Start date',
          'pickATime' => 'Pick a time',
          'addIntakeTime' => 'Add a time',
          'editScheduleInfo' => 'Edit schedule info',
          'scheduling' => 'Scheduling',
          'editSchedule' => 'Edit schedule',
          'deleteSchedule' => ({required Object name}) => 'Delete ${name}?',
          'addNotification' => 'Add a notification',
          'empty_intakes' => 'Taken intakes will appear here',
          'LevelsCalibration' => 'Fit the curve to blood tests',
          'LevelsCalibrationDescription' =>
            'Scales the estimated curve to the values you measured',
          'HrtCounter' => 'Time on HRT',
          'HrtCounterDescription' =>
            'Show how long you\'ve been on HRT and your total intakes',
          'hrtStartDate' => 'HRT start date',
          'hrtStartDateDefault' => 'Date of your first intake',
          'hrtWidgetPlaceholder' => 'Open Nikki to log your first intake',
          'hrtWidgetPreviewSample' => 'On HRT for 8 months',
          'hrtWidgetPreviewIntakeSample' => '16 intakes logged',
          'startOfDay' => 'Start of day',
          'startOfDayDescription' => ({required Object time}) =>
              'Time before ${time} counts toward the previous day',
          'chooseSchedule' => 'Choose a schedule',
          'addSchedulesFirst' => 'Add schedules first.',
          'editIntake' => 'Edit intake',
          'date' => 'Date',
          'amount' => 'Amount',
          'takenAmount' => 'Taken amount',
          'wastedAmount' => 'Wasted amount',
          'addWastedAmount' => 'Add wasted amount',
          'none' => 'None',
          'clear' => 'Clear',
          'supplyItem' => 'Supply item',
          'chooseItem' => 'Choose an item',
          'noItemsToAdd' => 'No items available',
          'injectionSide' => 'Injection side',
          'deleteIntake' => 'Delete this intake?',
          'takeMedication' => ({required Object scheduleName}) =>
              'Take ${scheduleName}',
          'takeIntake' => 'Take intake',
          'intakeRecorded' => 'Intake recorded',
          'deadSpace' => 'Dead space',
          'addDeadSpace' => 'Add dead space',
          'suggested' => 'Suggested',
          'deadSpaceStandard' => 'Standard',
          'deadSpaceLowDeadSpaceSyringe' => 'Syringe with low dead space',
          'deadSpaceLowDeadSpaceNeedle' => 'Needle with low dead space',
          'deadSpaceFixedNeedle' => 'Syringe with a fixed needle',
          'deadSpaceCustom' => 'Custom',
          'enterDeadSpace' => 'Type the dead space',
          'notes' => 'Notes',
          'injectionType' => 'Injection type',
          'intramuscular' => 'Intramuscular',
          'subcutaneous' => 'Subcutaneous',
          'microliters' => 'μL',
          'milliliters' => 'mL',
          'empty_levels' =>
            'Add a blood test or log an estradiol injection to get started',
          'bloodTestsTitle' => 'Blood Tests',
          'estradiolLevelsTitle' => 'Estradiol levels',
          'week' => 'W',
          'twoWeeks' => '2 W',
          'threeMonths' => '3 M',
          'sixMonths' => '6 M',
          'month' => 'M',
          'year' => 'Y',
          'empty_blood_tests' =>
            'Taken blood tests will appear here. Start by using the Add button!',
          'addBloodTest' => 'Add a blood test',
          'editBloodTest' => 'Edit blood test',
          'newBloodTest' => 'New blood test',
          'deleteBloodTest' => 'Delete this blood test?',
          'estradiolLevelLabel' => 'Estradiol level',
          'testosteroneLevelLabel' => 'Testosterone level',
          'bloodTestDateLabel' => 'Test date',
          'chartNowConcentration' => ({required Object value}) =>
              'Now ${value}',
          'chartBloodTestLevelTooltip' => (
                  {required Object date, required Object level}) =>
              '${date}: ${level}',
          'chartLevelTooltip' => (
                  {required Object date, required Object level}) =>
              '${date}: ${level}',
          'empty_supplies' => 'No supplies. Add an item to get started.',
          'newItem' => 'New item',
          'adminRoute' => 'Administration route',
          'totalAmount' => 'Total amount',
          'concentration' => 'Concentration',
          'dosePerUnitLabel' => ({required Object unit}) => 'Dose per ${unit}',
          'editItem' => 'Edit item',
          'usedAmount' => 'Used amount',
          'deleteItem' => ({required Object name}) => 'Delete ${name}?',
          'allItemsFilter' => 'All',
          'medicationItemsFilter' => 'Medication',
          'genericItems' => 'Consumables',
          'medicationItemType' => 'Medication',
          'genericItemType' => 'Consumable',
          'supplyType' => 'Type',
          'syringe' => 'Syringes',
          'wipe' => 'Wipes',
          'needle' => 'Needles',
          'gloves' => 'Gloves',
          'bandage' => 'Bandages',
          'syringeType' => 'Syringe type',
          'needleType' => 'Needle type',
          'notSpecified' => 'Not specified',
          'syringeTypeStandard' => 'Standard',
          'syringeTypeLowDeadSpace' => 'Low dead space',
          'syringeTypeFixedNeedle' => 'Fixed needle',
          'needleTypeStandard' => 'Standard',
          'needleTypeLowDeadSpace' => 'Low dead space',
          'add' => 'Add',
          'save' => 'Save',
          'cancel' => 'Cancel',
          'ok' => 'OK',
          'next' => 'Next',
          'delete' => 'Delete',
          'deleteElement' => 'Delete this item?',
          'irreversibleAction' => 'This action can\'t be undone.',
          'name' => 'Name',
          'molecule' => 'Molecule',
          'ester' => 'Ester',
          'estradiol' => 'Estradiol',
          'progesterone' => 'Progesterone',
          'testosterone' => 'Testosterone',
          'nandrolone' => 'Nandrolone',
          'dihydrotestosterone' => 'Dihydrotestosterone',
          'spironolactone' => 'Spironolactone',
          'cyproteroneAcetate' => 'Cyproterone acetate',
          'leuprorelinAcetate' => 'Leuprorelin acetate',
          'bicalutamide' => 'Bicalutamide',
          'decapeptyl' => 'Decapeptyl',
          'raloxifene' => 'Raloxifene',
          'tamoxifen' => 'Tamoxifen',
          'finasteride' => 'Finasteride',
          'dutasteride' => 'Dutasteride',
          'minoxidil' => 'Minoxidil',
          'pioglitazone' => 'Pioglitazone',
          'enanthate' => 'Enanthate',
          'valerate' => 'Valerate',
          'cypionate' => 'Cypionate',
          'undecylate' => 'Undecylate',
          'benzoate' => 'Benzoate',
          'cypionateSuspension' => 'Cypionate suspension',
          'medicationEstradiolEnanthate' => 'Estradiol enanthate',
          'medicationEstradiolValerate' => 'Estradiol valerate',
          'medicationEstradiolCypionate' => 'Estradiol cypionate',
          'medicationEstradiolUndecylate' => 'Estradiol undecylate',
          'medicationEstradiolBenzoate' => 'Estradiol benzoate',
          'medicationEstradiolCypionateSuspension' =>
            'Estradiol cypionate suspension',
          'medicationTestosteroneEnanthate' => 'Testosterone enanthate',
          'medicationTestosteroneValerate' => 'Testosterone valerate',
          'medicationTestosteroneCypionate' => 'Testosterone cypionate',
          'medicationTestosteroneUndecylate' => 'Testosterone undecanoate',
          'medicationTestosteroneBenzoate' => 'Testosterone benzoate',
          'medicationTestosteroneCypionateSuspension' =>
            'Testosterone cypionate suspension',
          'injection' => 'Injection',
          'oral' => 'Oral',
          'sublingual' => 'Sublingual',
          'patch' => 'Patch',
          'gel' => 'Gel',
          'implant' => 'Implant',
          'suppository' => 'Suppository',
          'transdermalSpray' => 'Transdermal spray',
          'transdermalDrops' => 'Transdermal drops',
          'deliveryForm' => 'Form',
          'deliveryFormPump' => 'Pump',
          'deliveryFormSachet' => 'Sachet',
          'deliveryFormGram' => 'Tube',
          'unitMilligram' => 'mg',
          'unitMicrogramPerDay' => 'µg/day',
          'unitPgPerMl' => 'pg/mL',
          'unitPmolPerL' => 'pmol/L',
          'unitNgPerDl' => 'ng/dL',
          'unitNmolPerL' => 'nmol/L',
          'unitNgPerMl' => 'ng/mL',
          'unitNgPerL' => 'ng/L',
          'unitMicrogramPerL' => 'µg/L',
          'valueComparisonEqual' => 'Equal to',
          'valueComparisonBelow' => 'At or below',
          'valueComparisonAbove' => 'At or above',
          'injectionSideLeft' => 'Left',
          'injectionSideRight' => 'Right',
          'placementLeft' => 'Left side',
          'placementRight' => 'Right side',
          'placementLeftThigh' => 'Left thigh',
          'placementRightThigh' => 'Right thigh',
          'placementLeftArm' => 'Left arm',
          'placementRightArm' => 'Right arm',
          'placementLeftButtock' => 'Left buttock',
          'placementRightButtock' => 'Right buttock',
          'placementLeftAbdomen' => 'Left abdomen',
          'placementRightAbdomen' => 'Right abdomen',
          'applicationSites' => 'Application sites',
          'applicationSitesDescription' =>
            'Manage the sites you rotate between',
          'applicationSitesInstructions' =>
            'Manage the sites you rotate between. Sites are suggested based on your intakes history. Long press to reorder.',
          'addApplicationSite' => 'Add site',
          'customSiteLabel' => 'Custom site name',
          'noApplicationSitesYet' => 'No sites yet',
          'addSiteToGetStarted' => 'Add a site below to get started.',
          'placementSuggestionPerScheduleTitle' => 'Suggest per schedule',
          'placementSuggestionPerScheduleDescription' =>
            'Base the next-site suggestion on this schedule\'s history only. Schedules with a group always count every dose.',
          'requiredField' => 'Required field',
          'mustBePositiveNumber' => 'Must be a positive number',
          'mustBeBetween1And28' => 'Must be between 1 and 28',
          'mustBeAtMost' => ({required Object max}) => 'Must be at most ${max}',
          'invalidTotalAmount' => 'Invalid total amount',
          'cannotExceedTotalCapacity' => 'Cannot exceed total capacity',
          'backUp' => 'Back up',
          'backUpDescription' => 'Save your whole diary to a file',
          'backupDamaged' => ({required Object error}) =>
              'The file is damaged: ${error}',
          'curveCalibration' =>
            'Nikki scales the curve to the blood tests you add.',
          'curveCalibrationOff' =>
            'Calibration is off. Switch it on in Settings and Nikki scales the curve to the blood tests you add.',
          'curveEstimate' =>
            'Estimate. Model by WHSAH, injection values made for Mona',
          'dailyBackup' => 'Daily backup',
          'dailyBackupChooseFolder' => 'Choose a folder',
          'dailyBackupFailed' => 'The daily backup failed',
          'dailyBackupFailedHint' => ({required Object folder}) =>
              'Nikki can\'t save into “${folder}”. Tap to choose a folder again.',
          'dailyBackupHint' =>
            'Once a day, when you open Nikki, it saves your diary in a folder you choose. The last seven backups stay. Photos and certificates lie beside them in “nikki_files”, each only once.\n\nAnybody who gets these files can read your whole diary.',
          'dailyBackupOff' => 'Into a folder you choose, when you open Nikki',
          'dailyBackupOn' => ({required Object folder, required Object date}) =>
              'In “${folder}”, last on ${date}',
          'dailyBackupSaving' => ({required Object folder}) =>
              'Saving into “${folder}”…',
          'dailyBackupWaiting' => ({required Object folder}) =>
              'In “${folder}”, not backed up yet',
          'facts' => 'Facts and sources',
          'factsDescription' => 'Everything Nikki states, with its source',
          'factsNoMatch' => 'No entry matches',
          'factsOtherStudies' => 'Other studies found something else',
          'factsSearch' => 'Search',
          'importChanged' => 'Different in the file',
          'importChangedHint' =>
            'Only what you tick replaces the entry in Nikki.',
          'importDeleted' => 'Deleted in Nikki. Tick it to bring it back.',
          'importFromApp' => 'Import from another app',
          'importFromAppDescription' =>
            'Adds a backup of Mona, the export of Peptide Tracker, a measurements CSV or the files of mifit-exporter and yazio-exporter to your diary',
          'importIsNikkiBackup' =>
            'This is a backup of Nikki. Use “Restore” for it.',
          'importMissing' => 'Not in the file',
          'importNew' => 'New',
          'importNewerMona' =>
            'This backup comes from a newer version of Mona. Update Nikki first.',
          'importNothingNew' => 'Everything in this file is already in Nikki.',
          'importOlderMona' =>
            'This backup is too old. Update Mona, open it once and export again.',
          'importSavedAt' => ({required Object date}) => 'Saved on ${date}',
          'importSettingsSaved' => 'Settings saved',
          'importUnknown' => 'Not imported',
          'importUnknownHint' => 'Nikki doesn\'t know these parts of the file.',
          'importUnreadable' =>
            'Nikki can\'t read this file. Nikki reads backups of Mona, the JSON export of Peptide Tracker, measurement CSV files and the CSV and zip files of mifit-exporter and yazio-exporter.',
          'openSource' => ({required Object source}) => 'Open ${source}',
          'quoteCheckedByHand' => ({required Object date}) =>
              'Quote checked by hand, ${date}',
          'quoteCompared' => (
                  {required Object service, required Object date}) =>
              'Quote compared with ${service}, ${date}',
          'restore' => 'Restore',
          'restoreDescription' => 'Go back to a backup of Nikki',
          'restoreDone' => 'Backup restored',
          'restoreFailed' => ({required Object error}) =>
              'Nothing was restored. ${error}',
          'restoreIsMonaBackup' =>
            'This is a backup of Mona. Use “Import from another app” for it.',
          'restoreNewerNikki' =>
            'This backup comes from a newer version of Nikki. Update Nikki first.',
          'restoreNoBackup' => 'This file isn\'t a backup of Nikki.',
          'restoreQuestion' => 'Replace your diary?',
          'restoreWarning' => ({required Object date}) =>
              'The backup of ${date} replaces everything in Nikki. You can\'t undo this.',
          'sourceCommunityModel' => ({required Object name}) =>
              'Community model, ${name}',
          'sourceGuideline' => ({required Object name}) => 'Guideline, ${name}',
          'sourceMedicineLabel' => ({required Object name}) =>
              'Medicine label, ${name}',
          'sourceReport' => ({required Object name}) => 'Report, ${name}',
          'sourceReview' => 'Review',
          'sourceReviewOf' => ({required Object who}) => 'Review, ${who}',
          'sourceStudy' => ({required Object who}) => 'Study, ${who}',
          'allFactsOn' => ({required Object name}) => 'All facts on ${name}',
          'allFactsOnIngredients' => 'All facts on its ingredients',
          'unitMicrogram' => 'µg',
          'unitIu' => 'IU',
          'mealTiming' => 'Meal timing',
          'mealBefore' => 'Before a meal',
          'mealWith' => 'With a meal',
          'mealAfter' => 'After a meal',
          'mealIndependent' => 'Independent of meals',
          'justTaken' => 'Just taken',
          'enterAsTaken' => ({required Object name}) =>
              'Enter ${name} as taken',
          'existingIntakeNotice' => ({required Object time}) =>
              'You entered one at ${time}',
          'takenAt' => ({required Object name, required Object time}) =>
              '${name} taken at ${time}',
          'undo' => 'Undo',
          'filterAll' => 'All',
          'compounds' => 'Compounds',
          'compoundsDescription' =>
            'Own compounds, blends and multi-nutrient tablets',
          'chooseCompound' => 'Choose compound',
          'searchCompounds' => 'Search compounds',
          'addCompound' => 'Add compound',
          'newCompound' => 'New compound',
          'editCompound' => 'Edit compound',
          'newMultiNutrientTablet' => 'New multi-nutrient tablet',
          'editMultiNutrientTablet' => 'Edit multi-nutrient tablet',
          'addAnotherIngredient' => 'Add another ingredient',
          'extraIngredients' => 'Other ingredients',
          'deleteCompound' => ({required Object name}) => 'Delete ${name}?',
          'compoundInUse' =>
            'Used by a schedule, intake, supply, tablet, blend or symptom',
          'compoundDuplicate' => 'A compound with this name already exists',
          'compoundCategoryHormones' => 'Hormones',
          'compoundCategoryVitamins' => 'Vitamins',
          'compoundCategoryMedicines' => 'Medicines',
          'compoundCategoryLibrary' => 'Peptides and more',
          'compoundCategoryCustom' => 'Own',
          'compoundSynonyms' => 'Synonyms',
          'compoundSynonymsHint' => 'separated by commas',
          'compoundUnit' => 'Unit',
          'halfLife' => 'Half-life',
          'unitHours' => 'h',
          'noOwnCompounds' => 'No own compounds yet.',
          'addByName' => ({required Object name}) => 'Add “${name}”',
          'compoundVitaminD3' => 'Vitamin D3',
          'compoundVitaminA' => 'Vitamin A',
          'compoundBetaCarotene' => 'Beta-carotene',
          'compoundVitaminB1' => 'Vitamin B1',
          'compoundVitaminB2' => 'Vitamin B2',
          'compoundVitaminB3' => 'Vitamin B3',
          'compoundVitaminB6' => 'Vitamin B6',
          'compoundBiotin' => 'Biotin',
          'compoundFolate' => 'Folate',
          'compoundVitaminB12' => 'Vitamin B12',
          'compoundPantothenicAcid' => 'Pantothenic acid',
          'compoundVitaminC' => 'Vitamin C',
          'compoundVitaminE' => 'Vitamin E',
          'compoundVitaminK1' => 'Vitamin K1',
          'compoundVitaminK2' => 'Vitamin K2',
          'compoundIron' => 'Iron',
          'compoundCalcium' => 'Calcium',
          'compoundMagnesium' => 'Magnesium',
          'compoundZinc' => 'Zinc',
          'compoundCopper' => 'Copper',
          'compoundSelenium' => 'Selenium',
          'compoundPotassium' => 'Potassium',
          'compoundChloride' => 'Chloride',
          'compoundPhosphorus' => 'Phosphorus',
          'compoundManganese' => 'Manganese',
          'compoundFluoride' => 'Fluoride',
          'compoundChromium' => 'Chromium',
          'compoundMolybdenum' => 'Molybdenum',
          'compoundIodine' => 'Iodine',
          'compoundOmega3' => 'Omega-3',
          'compoundMultivitamin' => 'Multivitamin (A–Z)',
          'compoundIsotretinoin' => 'Isotretinoin',
          'compoundWarfarin' => 'Warfarin',
          'compoundMetformin' => 'Metformin',
          'compoundLevothyroxine' => 'Levothyroxine',
          'compoundCiprofloxacin' => 'Ciprofloxacin',
          'compoundDoxycycline' => 'Doxycycline',
          'compoundEthinylEstradiol' => 'Ethinyl estradiol',
          'compoundLevonorgestrel' => 'Levonorgestrel',
          'compoundNorgestimate' => 'Norgestimate',
          'compoundGlimepiride' => 'Glimepiride',
          'compoundGlipizide' => 'Glipizide',
          'compoundGliclazide' => 'Gliclazide',
          'compoundGlibenclamide' => 'Glibenclamide',
          'addBlock' => 'Add a block',
          'addPastDoses' => 'Add as taken',
          'addStep' => 'Add a step',
          'amountIsInSteps' => 'The amounts are in the steps.',
          'blockNumber' => ({required Object number}) => 'Block ${number}',
          'blocksClash' => 'Two blocks have the same day and time.',
          'breaks' => 'With breaks',
          'breaksDescription' =>
            'Weeks on, then weeks off, counted from the start date',
          'bringBackSchedule' => 'Bring back',
          'bringBackScheduleDescription' => 'It comes back paused.',
          'comingDoses' => 'Coming doses',
          'daysOff' => 'Days off',
          'daysOn' => 'Days on',
          'draw' => 'Draw',
          'drawAmount' => ({required Object draw}) => 'Draw ${draw}',
          'drawHint' => 'For example 50 units. Nikki shows it as you typed it.',
          'emptyMeansAmount' => ({required Object amount}) =>
              'Empty means ${amount}',
          'endDate' => 'End date',
          'endDateOpen' => 'Open',
          'endDatePassed' => ({required Object date}) =>
              'End date passed on ${date}',
          'endSchedule' => 'End',
          'endScheduleDescription' =>
            'No more doses and reminders. You can bring it back later.',
          'endedOn' => ({required Object date}) => 'Ended on ${date}',
          'endsOn' => ({required Object date}) => 'Until ${date}',
          'firstStepInWeekOne' => 'The first step starts in week 1.',
          'fromWeek' => ({required Object week}) => 'From week ${week}',
          'noComingDoses' => 'No dose is due.',
          'noPastDoses' => 'No',
          'pastDosesQuestion' => 'Add past doses?',
          'pauseSchedule' => 'Pause',
          'pauseScheduleDescription' =>
            'No doses and no reminders until you resume.',
          'pausedSince' => ({required Object date}) => 'Paused since ${date}',
          'phaseStarts' => ({required Object date, required Object phase}) =>
              'From ${date}: ${phase}',
          'realignSchedule' => 'Realign',
          'realignScheduleDescription' =>
            'Choose the day from which the schedule counts. Past days stay as they were.',
          'reason' => 'Reason',
          'reminderOnly' => 'Reminder only',
          'reminderOnlyDescription' => 'No amounts and no supply',
          'resumeSchedule' => 'Resume',
          'resumeScheduleDescription' =>
            'Doses and reminders go on from today.',
          'scheduleChanged' => 'Schedule changed',
          'scheduleChanges' => 'Changes',
          'scheduleFrequencyBlocks' => 'Weekday blocks',
          'scheduleFrequencyBlocksDescription' =>
            'Weekdays with their own times and amounts',
          'scheduleFrequencyCycle' => 'Cycle',
          'scheduleFrequencyCycleDescription' => 'Days on, then days off',
          'scheduleFrequencyTitration' => 'Titration',
          'scheduleFrequencyTitrationDescription' =>
            'An amount that changes over the weeks',
          'scheduleResumed' => 'Resumed',
          'startWeek' => 'From week',
          'startWeekTaken' => 'Another step starts in this week.',
          'steps' => 'Steps',
          'symptoms' => 'Symptoms',
          'timeTaken' => 'This time is already in the list.',
          'unitWeeks' => 'weeks',
          'weeksOff' => 'Weeks off',
          'weeksOn' => 'Weeks on',
          'endDateBeforeStart' => 'Before the start date',
          'nextDose' => ({required Object dose}) => 'Next: ${dose}',
          'schedulePaused' => 'Paused',
          'scheduleEnded' => 'Ended',
          'nav_body' => 'Body',
          'bodyOverview' => 'Overview',
          'bodyTape' => 'Tape',
          'bodyProgress' => 'Progress',
          'bodyEmpty' =>
            'No body values yet. Tap + to add a weight or tape measurement.',
          'bodyAddTitle' => 'Add measurement',
          'bodyAddWeight' => 'Weight and scale',
          _ => null,
        } ??
        switch (path) {
          'bodyAddWeightSubtitle' => 'Weight and optional scale values',
          'bodyAddTape' => 'Tape measurements',
          'bodyAddTapeSubtitle' => 'Body circumferences',
          'bodyEditTape' => 'Edit tape',
          'bodySettings' => 'Body settings',
          'bodyHistory' => 'Entries',
          'bodyHistoryEmpty' => 'No measurements recorded yet.',
          'bodyWeight' => 'Weight',
          'bodyTrendWeight' => 'Trend weight',
          'bodyTrendSubtitle' =>
            'Smoothed over about 10 days, so that daily ups and downs even out',
          'bodyLastWeighed' => ({required Object value}) =>
              'Last weighed: ${value}',
          'bodyBelowPeak' => ({required Object diff}) =>
              '${diff} below the highest weight',
          'bodyDiffToTrend' => 'Difference to the trend',
          'bodyChange7d' => 'Change in 7 days',
          'bodyChange30d' => 'Change in 30 days',
          'bodyAvgLast8Weeks' => ({required Object rate}) =>
              'Average of the last 8 weeks: ${rate} per week',
          'bodyHighestWeight' => 'Highest weight',
          'bodyWeeksMode' => 'Weeks',
          'bodyTrendMode' => 'Trend',
          'bodyRange4w' => '4W',
          'bodyRange12w' => '12W',
          'bodyRange6m' => '6M',
          'bodyRange1y' => '1Y',
          'bodyGoalWeight' => 'Goal weight',
          'bodyGoalLegend' => ({required Object value}) => 'Goal ${value}',
          'bodyGoalProgress' => (
                  {required Object pct, required Object remaining}) =>
              '${pct}% reached, ${remaining} left',
          'bodyGoalStart' => ({required Object value}) => 'Start ${value}',
          'bodyGoalTrend' => ({required Object value}) => 'Trend ${value}',
          'bodyGoalTarget' => ({required Object value}) => 'Goal ${value}',
          'bodyHeight' => 'Height',
          'bodyHeightMissing' =>
            'Add your height in Body settings to calculate BMI and tape body fat.',
          'bodyBmi' => 'BMI',
          'bodyBmi25' => 'BMI 25',
          'bodyBmi25Legend' => ({required Object value}) => 'BMI 25 = ${value}',
          'bodyScaleValues' => 'Scale values',
          'bodyComposition' => 'Body composition',
          'bodyCompositionMass' => 'Mass',
          'bodyCompositionPercent' => 'Percent',
          'bodyFatPct' => 'Body fat',
          'bodyFatMass' => 'Fat mass',
          'bodyLeanMass' => 'Lean mass',
          'bodyMuscle' => 'Muscle',
          'bodyWaterPct' => 'Body water',
          'bodyVisceralFat' => 'Visceral fat',
          'bodyBone' => 'Bone mass',
          'bodyBust' => 'Bust',
          'bodyUnderBust' => 'Under bust',
          'bodyWaistNavel' => 'Waist at navel',
          'bodyWaistNavelHint' => 'At the navel (US Navy men\'s formula)',
          'bodyWaistNarrowest' => 'Narrowest waist',
          'bodyWaistNarrowestHint' =>
            'At the narrowest place (US Navy women\'s formula)',
          'bodyWaistWho' => 'Waist (WHO)',
          'bodyWaistWhoHint' =>
            'Halfway between lowest rib and hip bone (WHO ratio)',
          'bodyHip' => 'Hip',
          'bodyHipHint' => 'At the widest point of the buttocks',
          'bodyThigh' => 'Thigh',
          'bodyArm' => 'Arm',
          'bodyNeck' => 'Neck',
          'bodyNeckHint' => 'Just below the larynx',
          'bodyWhr' => 'Waist-to-hip ratio',
          'bodyWhrMissing' =>
            'Add waist (WHO) and hip to calculate waist-to-hip ratio.',
          'bodyNavyTitle' => 'Body fat from tape (US Navy)',
          'bodyNavyBoth' => 'Both',
          'bodyNavyWomen' => 'Women\'s',
          'bodyNavyMen' => 'Men\'s',
          'bodyNavyWomenLabel' => 'Women\'s formula (NHRC 84-29)',
          'bodyNavyMenLabel' => 'Men\'s formula (NHRC 84-11)',
          'bodyNavyRange' => ({required Object low, required Object high}) =>
              '${low}–${high} %',
          'bodyNavyInputError' =>
            'Values are outside the valid range (0–100%). Check your measurements.',
          'bodyNavyMissing' => ({required Object fields}) =>
              'Still needed: ${fields}',
          'bodyTapeEmpty' => 'No tape measurements yet.',
          'bodyPhases' => 'Phases of loss',
          'bodyPhasesHint' => 'Loss since each phase\'s peak weight',
          'bodyPhaseCurrent' => 'Current phase',
          'bodyPhasePrevious' => 'Previous phase',
          'bodyPhaseSummary' => (
                  {required Object weeks, required Object start}) =>
              '${weeks} wk · from ${start}',
          'bodyPhaseRange' => (
                  {required Object weeks,
                  required Object start,
                  required Object end}) =>
              '${weeks} wk · ${start} – ${end}',
          'bodyWeekTick' => ({required Object week}) => 'W${week}',
          'bodyMilestones' => 'Milestones',
          'bodyMilestoneReached' => ({required Object date}) =>
              'Reached ${date}',
          'bodyMilestoneRemaining' => ({required Object remaining}) =>
              '${remaining} left',
          'bodyCoverage' => 'Days with data per year',
          'bodyCoverageYear' => 'Year',
          'bodyCoverageWeight' => 'Weight',
          'bodyCoverageScale' => 'Scale',
          'bodyCoverageTape' => 'Tape',
          'bodySingleMetric' => 'Single metric',
          'bodyChartSummary' => (
                  {required Object title,
                  required Object start,
                  required Object end,
                  required Object first,
                  required Object last}) =>
              '${title} from ${start} to ${end}: from ${first} to ${last}',
          'bodyChartSingleSummary' => (
                  {required Object title,
                  required Object date,
                  required Object value}) =>
              '${title} on ${date}: ${value}',
          'bodyPhasesChartSummary' => (
                  {required Object weeks, required Object loss}) =>
              'Phases of loss over ${weeks} weeks: ${loss}',
          'bodyWeightUnit' => 'Weight unit',
          'bodyLengthUnit' => 'Length unit',
          'bodyUnitKg' => 'kg',
          'bodyUnitLb' => 'lb',
          'bodyUnitCm' => 'cm',
          'bodyUnitIn' => 'in',
          'bodyMaxPercent' => 'Enter a number up to 100',
          'bodyDeleteMeasurement' => 'Delete measurement?',
          'bodyDeleteMeasurementConfirm' =>
            'This entry will be removed from your diary.',
          'measurementsCsv' => 'Measurements CSV',
          'exportMeasurementsCsv' => 'Export measurements (CSV)',
          'exportMeasurementsCsvDescription' =>
            'Save your weight, scale and tape entries as CSV',
          'exportMeasurementsCsvEmpty' => 'No measurements to export.',
          'exportMeasurementsCsvDone' => 'Measurements exported',
          'bodyValuesTable' => 'Body values',
          'bodyColumnTime' => 'Time',
          'bodyColumnKind' => 'Kind',
          'bodyColumnValue' => 'Value',
          'bodyColumnUnit' => 'Unit',
          'bodyColumnSource' => 'Source',
          'skipDose' => 'Skip',
          'skipDoseOf' => ({required Object name}) => 'Skip ${name}',
          'skipDoseQuestion' => ({required Object name}) => 'Skip ${name}?',
          'reasonOptional' => 'Reason (optional)',
          'doseSkipped' => 'Skipped',
          'doseMissed' => 'Missed',
          'doseOpen' => 'Open',
          'dosePlanned' => 'Planned',
          'overdue' => 'Overdue',
          'overdueDoses' => 'Overdue doses',
          'overdueReviewHint' => 'One at a time: taken, skipped or missed',
          'overdueNone' => 'Nothing is overdue.',
          'overdueLaterLeft' => 'What you put off waits on Home.',
          'plannedFor' => ({required Object date}) => 'Planned for ${date}',
          'decideLater' => 'Decide later',
          'takenOn' => 'Taken on',
          'fillsPlannedDose' => 'This is the planned dose',
          'extraDoseCounts' => 'Counts toward adherence',
          'extraDoseCountsHint' => 'It fills no planned dose.',
          'today' => 'today',
          'takenAfterAllHint' => 'If you took it after all, enter it here.',
          'adherence' => 'Adherence',
          'lastDays' => ({required Object count}) => 'Last ${count} days',
          'sinceStart' => 'Since the start',
          'noPastDosesYet' => 'No past doses yet',
          'extraDose' => 'Extra dose',
          'enteredFor' => ({required Object date}) => 'Taken on ${date}',
          'doseHistory' => 'History',
          'doseCalendar' => 'Dose calendar',
          'enterDose' => 'Enter a dose',
          'enterExtraDose' => 'Enter an extra dose',
          'currentStep' => 'current',
          'whatIsLeft' => 'What is left',
          'calendarMonth' => 'Month',
          'calendarList' => 'List',
          'schedule' => 'Schedule',
          'allSchedules' => 'All schedules',
          'previousMonth' => 'Previous month',
          'nextMonth' => 'Next month',
          'noDoses' => 'No doses',
          'thisWeek' => 'This week',
          'weekStart' => 'Start of the week',
          'weekStartByLanguage' => 'As usual in your language',
          'ruleBefore' => ({required Object rule}) => 'Before: ${rule}',
          'fromDate' => ({required Object date}) => 'From ${date}',
          'endDateDropped' => ({required Object date}) =>
              'The end date ${date} is dropped.',
          'ownAmountsKeepUnit' =>
            'Single doses or steps hold amounts in the old unit. Remove them under Scheduling first and enter them again after this change.',
          'syringeNone' => 'Not chosen',
          'vial' => 'Vial',
          'vialHint' => 'Ready to use or still powder',
          'newVial' => 'New vial',
          'vialReady' => 'Ready to use',
          'vialPowder' => 'Powder',
          'vialByTotal' => 'Total amount',
          'vialByStrength' => 'Strength',
          'vialAmount' => 'Amount in total',
          'vialVolume' => 'Liquid in total',
          'vialStrength' => 'Strength',
          'vialCount' => 'How many of these',
          'vialReserveSwitch' => 'Keep in reserve',
          'vialReserveHint' => 'Nikki does not suggest it when you log a dose.',
          'blend' => 'Blend',
          'blendHint' => 'Two to ten compounds in one vial',
          'blendParts' => 'Compounds in the vial',
          'blendTotalAmount' => 'Together',
          'stageInUse' => 'In use',
          'stageReserve' => 'In reserve',
          'stageEmpty' => 'Empty',
          'stageDiscarded' => 'Discarded',
          'stagePowder' => 'Powder',
          'mixingLiquid' => 'Mixing liquid',
          'mixingLiquids' => 'Mixing liquids',
          'mixingLiquidHint' => 'For example a bottle of BAC water',
          'bottleVolume' => 'Liquid in the full bottle',
          'bottle' => 'Bottle',
          'bottleNone' => 'No bottle',
          'bottleUsed' => 'Used so far',
          'brand' => 'Brand',
          'lotNumber' => 'Lot number',
          'pharmacy' => 'Pharmacy',
          'mixedOn' => 'Mixed on',
          'openedOn' => 'Opened on',
          'expiresOn' => 'Expires on',
          'discardOn' => 'Discard on',
          'clearDate' => 'Remove the date',
          'vialDetails' => 'Details',
          'editDetails' => 'Edit details',
          'left' => 'Left',
          'leftOf' => ({required Object left}) => '${left} left',
          'leftOfTotal' => ({required Object total}) => 'of ${total}',
          'mixVial' => 'Mix',
          'mixingLiquidAdded' => 'Liquid added',
          'anotherBottle' => 'From another bottle too',
          'removeBottle' => 'Remove this liquid',
          'mixedResult' => 'In it afterwards',
          'addLiquid' => 'Add liquid',
          'addLiquidHint' => 'It gets weaker, the draw bigger.',
          'changeLiquid' => 'Change liquid',
          'liquidExplanation' => 'Fill in one. Nikki works out the other two.',
          'liquidAdded' => 'Liquid added',
          'before' => 'Before',
          'after' => 'After',
          'strengthChanges' => 'What changes',
          'amountStays' => 'What is left',
          'checkYourself' => 'Check this one yourself',
          'checkYourselfHint' => ({required Object draw}) =>
              'You typed its draw: ${draw}',
          'strengthChangeNotice' => ({required Object name}) =>
              'This also changes the strength of ${name} now.',
          'applyChange' => 'Save anyway',
          'doseQuestions' => 'Which one is right?',
          'doseQuestion' => (
                  {required Object date,
                  required Object typed,
                  required Object real}) =>
              '${date}: entered with ${typed}, but it was ${real}.',
          'keepDrawnAnswer' => ({required Object draw, required Object dose}) =>
              '${draw} drawn, that was ${dose}',
          'keepDoseAnswer' => ({required Object dose, required Object draw}) =>
              '${dose} taken, that was ${draw}',
          'doseHasQuestion' => 'Which strength did it have?',
          'doseHasQuestionHint' =>
            'The strength was another one at that time. Answer it on the supply\'s page.',
          'adjustVial' => 'Adjust what is left',
          'adjustVialHint' => 'Something was spilled, or you counted',
          'leftInVialNow' => 'Left in it now',
          'adjustmentReason' => 'Reason',
          'reasonSpilled' => 'Spilled',
          'reasonCounted' => 'Measured again',
          'reasonOther' => 'Other',
          'reasonEdited' => 'Edited',
          'reasonImport' => 'Import',
          'deleteAdjustment' => 'Delete this adjustment?',
          'deleteLiquid' => 'Delete this liquid?',
          'putInReserve' => 'Put in reserve',
          'putInUse' => 'Use this vial',
          'discardVial' => 'Mark as discarded',
          'discardVialHint' => 'Its history stays.',
          'vialFilled' => 'At the start',
          'correctStart' => 'Correct the start',
          'unitWouldChange' =>
            'Another unit would turn earlier amounts into other ones',
          'vialMixed' => 'Mixed',
          'historyWaste' => ({required Object amount}) => 'with ${amount} lost',
          'historyAdjustment' => 'Adjusted',
          'historyLiquid' => 'Liquid added',
          'historyLeft' => ({required Object left}) => 'then ${left}',
          'historyNewStrength' => ({required Object strength}) =>
              'new strength ${strength}',
          'moreHistory' => ({required Object count}) => 'Show all (${count})',
          'undated' => 'Without a date',
          'drawTitle' => 'Draw',
          'drawPair' => ({required Object units, required Object volume}) =>
              '${units} (${volume})',
          'drawOnSyringe' => ({required Object draw, required Object size}) =>
              '${draw} on a syringe with ${size}',
          'inThisDraw' => 'In this draw',
          'takeRestFrom' => 'Take the rest from another one',
          'onlyOneVial' => 'Only from one',
          'firstVial' => ({required Object name}) => '1. ${name}',
          'secondVial' => ({required Object name}) => '2. ${name}',
          'splitVials' => 'Taken from two',
          'deletedVial' => 'Deleted supply',
          'splitTooSmall' => 'Smaller than what came from the other one',
          'strengthWrongTitle' => 'What happened to the strength?',
          'strengthWrongFromStart' => 'It was wrong from the start',
          'strengthWrongFromStartHint' =>
            'The liquid stays, the amount is worked out anew.',
          'strengthLiquidAdded' => 'I added liquid',
          'strengthLiquidAddedHint' => 'The amount stays, it gets weaker.',
          'strengthInEntries' =>
            'Liquid was added to this. Correct volume and strength in the entries on its page.',
          'mixingCalculator' => 'Mixing calculator',
          'calculatorNewVial' => 'New vial',
          'calculatorInUse' => 'Vial in use',
          'calculatorChooseVial' => 'Choose a vial',
          'calculatorDose' => 'Dose',
          'calculatorNoVials' => 'No vial is in use.',
          'calculatorArithmetic' =>
            'Nikki calculates with what you type in and suggests nothing.',
          'problemNotMixed' => 'No liquid yet',
          'problemNoStrength' => 'The strength is missing',
          'problemNoDose' => 'The amount is missing',
          'problemEmptyWhenLiquidCame' =>
            'It was empty when the liquid came in',
          'problemEmpty' => 'Nothing is left in it',
          'problemNotPositive' => 'Enter a number above 0',
          'problemTakesLiquidAway' =>
            'This takes liquid away. If some is missing, adjust what is left. If the strength was wrong from the start, correct it there.',
          'problemBeforeMixing' => 'This is not after the mixing',
          'problemBottleTooEmpty' => 'The bottle does not hold that much',
          'problemVialTooEmpty' => 'It does not hold that much',
          'problemMoreThanItHeld' => 'More than it ever held',
          'problemSyringeTooSmall' => 'Does not fit into this syringe',
          'problemDifferentUnits' => 'The compounds have different units',
          'problemDosesToAnswer' =>
            'Answer the questions about earlier doses first',
          'deleteVialQuestion' => ({required Object name}) => 'Delete ${name}?',
          'deleteMixedVialHint' =>
            'The liquid goes back into its bottle. If you used the vial, mark it as discarded instead: then its history stays.',
          'time' => 'Time',
          'syringeSize' => 'Syringe',
          'volumeAfterwards' => 'In it afterwards',
          'strengthAfterwards' => 'Strength afterwards',
          'compoundOptional' => 'Compound (optional)',
          'signIn' => 'Sign in',
          'signInAgain' => 'Sign in again',
          'signOut' => 'Sign out',
          'energyEaten' => 'Energy eaten',
          'energyGoal' => 'Calorie goal',
          'carbs' => 'Carbohydrates',
          'protein' => 'Protein',
          'fat' => 'Fat',
          'water' => 'Water',
          'activeEnergy' => 'Active energy',
          'meals' => 'Meals',
          'meal' => 'Meal',
          'nutrients' => 'Nutrients',
          'linkedApps' => 'Linked apps',
          'linkedAppsDescription' => 'Mi Fit, YAZIO and Health Connect',
          'linkedAppsUnofficial' =>
            'Mi Fit and YAZIO do not offer this access officially. It can stop working at any time, and your diary stays as it is.',
          'miFitDescription' => 'Weight and body values from your Xiaomi scale',
          'yazioDescription' =>
            'Meals, water, steps, weight and your calorie goal',
          'signedInAs' => 'Signed in as',
          'fetchNow' => 'Sync now',
          'neverFetched' => 'Not synced yet',
          'lastFetched' => ({required Object date}) => 'Last sync ${date}',
          'fetchProgress' => ({required Object done, required Object total}) =>
              'Day ${done} of ${total}',
          'appUnreachable' => ({required Object app}) =>
              '${app} can\'t be reached. Check your connection.',
          'appBusy' => ({required Object app}) =>
              '${app} got too many requests. Try again in a few hours.',
          'appWrongPassword' => ({required Object app}) =>
              '${app} did not accept this address or password. Check both and try again.',
          'appNeedsBrowser' =>
            'Xiaomi asks for a check that Nikki can\'t show. Sign in once at account.xiaomi.com in your browser, then try again here.',
          'appSignedOut' => ({required Object app}) =>
              '${app} no longer accepts this sign-in. Sign in again.',
          'appNonsense' => ({required Object app}) =>
              '${app} sent something Nikki can\'t read. What is in your diary stays.',
          'appFailed' => ({required Object app}) =>
              '${app} did not answer as expected. Try again later.',
          'appNotStored' =>
            'This phone could not save it. Check the free space.',
          'appUnreadable' =>
            'This phone can\'t read the saved sign-in any more. Sign in again, your diary is still here.',
          'signInToApp' => ({required Object app}) => 'Sign in to ${app}',
          'emailAddress' => 'Email address',
          'xiaomiUser' => 'Xiaomi account',
          'xiaomiUserHint' => 'Email, phone number or ID',
          'password' => 'Password',
          'showPassword' => 'Show password',
          'hidePassword' => 'Hide password',
          'passwordUsedOnce' => ({required Object app}) =>
              'Your password goes to ${app} once and is not saved. The sign-in stays on this phone and is in no backup.',
          'enterCode' => 'Enter code',
          'code' => 'Code',
          'codeSent' => 'Xiaomi sent you a code.',
          'codeSentTo' => ({required Object target}) =>
              'Xiaomi sent a code to ${target}.',
          'wrongCode' =>
            'This code is wrong or has expired. Cancel and sign in again for a new one.',
          'signOutOfApp' => ({required Object app}) => 'Sign out of ${app}?',
          'signOutOfAppQuestion' => ({required Object app}) =>
              'What ${app} brought into your diary can stay or go too. Values you typed or corrected yourself always stay.',
          'keepAppData' => 'Keep data',
          'deleteAppData' => 'Delete data',
          'signOutFailed' => 'Signing out did not work. Try again.',
          'takeIntoUse' => 'Take into use',
          'openPart' => 'Open',
          'openPartHint' => 'Notes today as the day it was opened',
          'markEmpty' => 'Mark as empty',
          'markEmptyHint' => 'Sets what is left to zero',
          'bringBack' => 'Bring back',
          'batch' => 'Pack',
          'batches' => 'Packs',
          'batchSwitch' => 'Group as a pack',
          'batchSwitchHint' => 'Nikki shows how many are still unopened.',
          'boughtOn' => 'Bought on',
          'unopened' => 'Unopened',
          'unopenedOf' => ({required Object count, required Object total}) =>
              '${count} of ${total}',
          'unopenedOfSummary' => (
                  {required Object count, required Object total}) =>
              '${count} of ${total} unopened',
          'batchContents' => 'In this pack',
          'batchIsEmpty' => 'Nothing is in this pack any more.',
          'deleteBatchHint' =>
            'What is in it stays. Its photos and certificates are deleted.',
          'photosAndCertificates' => 'Photos and certificates',
          'photosAndCertificatesHint' =>
            'They stay on this phone and in your backups.',
          'takePhoto' => 'Take a photo',
          'chooseFile' => 'Choose a photo or PDF',
          'fileMissing' => 'Not on this phone',
          'fileUnsupported' => 'Nikki takes photos and PDF files.',
          'fileFailed' => ({required Object error}) =>
              'This did not work: ${error}',
          'noAppForFile' => 'No app on this phone opens this file.',
          'photoUnreadable' => 'Nikki can\'t show this photo.',
          'lowStock' => 'Running low',
          'runsOutOn' => ({required Object date}) =>
              'Not enough for the dose on ${date}',
          'expiredOn' => 'Expired on',
          'stockLimits' => 'Low stock',
          'stockLimitsDescription' => 'From when Nikki points it out',
          'stockLimitsHint' => 'An empty field switches it off.',
          'limitVials' => 'Vials, pens and the like',
          'limitBottles' => 'Mixing liquids',
          'limitPieces' => 'Tablets, patches, needles and the like',
          'limitDays' => 'Before it runs out, expires or is to be discarded',
          'limitVialsValue' => ({required Object value}) =>
              'From ${value} % left',
          'limitBottlesValue' => ({required Object value}) =>
              'From ${value} mL left',
          'limitOff' => 'Off',
          'limitWhole' => ({required Object max}) =>
              'Only whole numbers up to ${max}',
          'siteGroups' => 'Groups',
          'newSiteGroup' => 'New group',
          'editSiteGroup' => 'Edit group',
          'siteGroupsHint' =>
            'A schedule with a group only rotates through its sites. Every dose counts, whatever its schedule.',
          'siteGroupNoSite' => 'Choose at least one site.',
          'siteGroupDeleteHint' =>
            'Schedules with this group go back to all sites. Past doses stay.',
          'siteGroupTaken' => 'There is already a group with this name.',
          'siteRotation' => 'Sites',
          'siteRotationAll' => 'All sites',
          'siteRotationOther' => 'Other sites',
          'siteSuggested' => 'Suggested',
          'siteNeverUsed' => 'Never used',
          'siteLastUse' => ({required Object when}) => 'Last used: ${when}',
          'siteRename' => 'Rename site',
          'siteRenameHint' => 'Past doses get the new name too.',
          'siteTaken' => 'There is already a site with this name.',
          'siteDelete' => 'Delete site',
          'siteDeleteHint' => 'It is no longer suggested. Past doses keep it.',
          'siteBringBack' => 'Bring back',
          'sitesEarlier' => 'Deleted, but in past doses',
          'sitesTwelve' => 'Start with twelve sites',
          'sitesTwelveHint' =>
            'Pick which ones to add. You can rename and delete them.',
          'siteUpperLeftAbdomen' => 'Upper left abdomen',
          'siteUpperRightAbdomen' => 'Upper right abdomen',
          'siteLowerLeftAbdomen' => 'Lower left abdomen',
          'siteLowerRightAbdomen' => 'Lower right abdomen',
          'siteLeftHip' => 'Left hip',
          'siteRightHip' => 'Right hip',
          'bodyFood' => 'Food',
          'foodEmpty' =>
            'No food yet. It comes with YAZIO, under Settings, or from its exported files.',
          'breakfast' => 'Breakfast',
          'lunch' => 'Lunch',
          'dinner' => 'Dinner',
          'snacks' => 'Snacks',
          'otherMeals' => 'Other',
          'fiber' => 'Fiber',
          'sugar' => 'Sugar',
          'saturatedFat' => 'Saturated fat',
          'salt' => 'Salt',
          'alcohol' => 'Alcohol',
          'unnamedFood' => 'Without a name',
          'soFarToday' => 'Today so far',
          'goalOfDay' => ({required Object value}) => 'Goal ${value}',
          'upToGoal' => 'No more than the calorie goal',
          'upToGoalDays' => ({required Object within, required Object days}) =>
              '${within} of ${days} days',
          'foodWeeks' => 'Weeks',
          'allWeeks' => 'All weeks',
          'averagePerDay' => 'Average per day',
          'mealShares' => 'Share of each meal',
          'weekdayPattern' => 'Days of the week',
          'mostEnergyFrom' => 'Most energy from',
          'searchFoods' => 'Search foods',
          'noFoodFound' => 'Nothing found',
          'averageEachTime' => ({required Object kcal}) =>
              '${kcal} on average each time',
          'trackingCalendar' => '26 weeks',
          'trackedFood' => 'Food',
          'trackedWeightOnly' => 'Only a weigh-in',
          'trackedNothing' => 'No entry',
          'trackedSummary' => (
                  {required Object food, required Object weight}) =>
              'Days with food: ${food}, only a weigh-in: ${weight}',
          'allDays' => 'All days',
          'dayTitle' => 'Day',
          'earlierDay' => 'Earlier day',
          'laterDay' => 'Later day',
          'dayEmpty' => 'Nothing is entered on this day.',
          'doses' => 'Doses',
          'noDayMatches' => 'No day has all of this.',
          'foodValues' => 'Food values over time',
          'foodValue' => 'Value',
          'onlyCompleteDays' => 'Only days on which every entry has this value',
          'noValues' => 'No values in this time.',
          'energy' => 'Energy',
          'energyOpen' => 'Expenditure and balance',
          'energyBalance' => 'Balance',
          'energyExpenditure' => 'Expenditure',
          'energyIntake' => 'Eaten',
          'energyResting' => 'Resting energy',
          'perDay' => ({required Object value}) => '${value} a day',
          'energyEstimate' => 'Estimate from food, weight and body fat',
          'energyMeaning' =>
            'Calculated from your entries, not measured. It says nothing about how much you should eat.',
          'energyMissing' => 'Still needed for an estimate',
          'energyNeedsFood' => (
                  {required Object needed,
                  required Object days,
                  required Object have}) =>
              'Food on ${needed} of ${days} days, so far on ${have}',
          'energyNeedsWeighIns' => (
                  {required Object needed,
                  required Object span,
                  required Object have,
                  required Object apart}) =>
              'Weigh-ins on ${needed} days, the first and last ${span} days apart. So far on ${have}, ${apart} days apart',
          'energyNeedsBodyFat' => ({required Object days}) =>
              'Body fat, at least once in these ${days} days',
          'energyContradiction' =>
            'Food and weight in these days don\'t fit together. Check the entries.',
          'energyUnlogged' =>
            'Food that is not logged makes the expenditure look lower.',
          'howCalculated' => 'How this is calculated',
          'formulaIntake' => ({required Object days, required Object kcal}) =>
              'Sum of the logged days ÷ ${days} days = ${kcal}. Days without entries are left out.',
          'formulaWeight' => (
                  {required Object count,
                  required Object change,
                  required Object days,
                  required Object start}) =>
              'A straight line through ${count} weigh-ins gives ${change} in ${days} days, starting at ${start}.',
          'formulaFat' => (
                  {required Object pct,
                  required Object start,
                  required Object fat}) =>
              'Body fat ${pct} of ${start} = ${fat}',
          'formulaSplit' => ({required Object fat, required Object lean}) =>
              'Of the change, ${fat} is fat and ${lean} is lean mass.',
          'formulaExpenditure' => (
                  {required Object intake,
                  required Object balance,
                  required Object expenditure}) =>
              'Eaten ${intake} − balance (${balance}) = ${expenditure}',
          'shareSummary' => 'Share a summary',
          'summary' => 'Summary',
          'summaryHint' =>
            'This is exactly the text that is shared. You choose with whom.',
          'shareText' => 'Share text',
          'shareFailed' => 'The text could not be shared.',
          'summaryTrend' => ({required Object value, required Object change}) =>
              'Trend ${value}, ${change} in 30 days',
          'summaryLastWeeks' => 'Last weeks',
          'energyChartHint' => 'Each point covers the 28 days before it',
          'sleep' => 'Sleep',
          'heartRate' => 'Heart rate',
          'restingHeartRate' => 'Resting heart rate',
          'hrv' => 'Heart rate variability',
          'bloodPressure' => 'Blood pressure',
          'systolic' => 'Systolic',
          'diastolic' => 'Diastolic',
          'hoursAndMinutes' => (
                  {required Object hours, required Object minutes}) =>
              '${hours} h ${minutes} min',
          'healthConnectDescription' =>
            'Sleep, heart rate, blood pressure, steps and more from other apps on this phone',
          'healthConnectChoose' => 'Choose values',
          'healthConnectChooseHint' =>
            'Nikki only reads, only what you tick, and sends it to nobody. A value from Health Connect counts only on days on which no other source has it.',
          'healthConnectAllow' => 'Allow and read',
          'healthConnectOpen' => 'Open Health Connect',
          'healthConnectOpenHint' =>
            'See and change there what each app may read',
          'healthConnectMissing' =>
            'Health Connect does not run on this phone.',
          'healthConnectOutdated' =>
            'Health Connect is missing or too old. Install or update it, then come back.',
          'healthConnectInstall' => 'Get Health Connect',
          'healthConnectNothingAllowed' =>
            'Nothing was allowed. If Health Connect no longer asks, allow it there yourself.',
          'healthConnectInterrupted' =>
            'Reading stopped because Nikki was closed. It goes on when Nikki is open.',
          'healthConnectHistory' => 'Everything from before',
          'healthConnectHistoryHint' =>
            'Without it, Health Connect only gives the last 30 days',
          'healthNotAllowed' => 'Not allowed at the moment',
          'healthSleepDescription' =>
            'How long you slept, on the day you woke up',
          'healthAverageDescription' => 'The average of each day',
          'healthHrvDescription' => 'RMSSD, the average of each day',
          'healthBloodPressureDescription' =>
            'Both values, the average of each day',
          'healthStepsDescription' => 'The sum of each day',
          'healthActiveEnergyDescription' =>
            'What Health Connect counts as burned by moving',
          _ => null,
        } ??
        switch (path) {
          'healthWeightDescription' => 'The average of each day',
          'healthFoodDescription' =>
            'Energy, carbs, protein and fat of each day, not the single meals',
          'healthWaterDescription' => 'What you drank each day',
          'appNotAllowed' => ({required Object app}) =>
              '${app} no longer lets Nikki read. Allow it again. Your diary stays as it is.',
          'disconnect' => 'Disconnect',
          'disconnectApp' => ({required Object app}) => 'Disconnect ${app}?',
          'disconnectFailed' => 'Disconnecting did not work. Try again.',
          'dayValues' => 'Values',
          'dayValuesOfDay' => 'Values of a day',
          'dayValuesSubtitle' =>
            'Sleep, heart rate, blood pressure, steps, food and more',
          'dayValuesHint' =>
            'What you type here counts instead of what an app sent, and no sync changes it. Clear a field to delete its value.',
          'dayValuesEmpty' =>
            'No values yet. Tap + to type some, or connect Health Connect in the settings.',
          'sleepHours' => 'Sleep, hours',
          'sleepMinutes' => 'Sleep, minutes',
          'valueTooHigh' => ({required Object highest}) => 'At most ${highest}',
          'lastOn' => ({required Object date}) => 'Last on ${date}',
          'healthConnectReasons' =>
            'Nikki reads only the values you tick and shows them in your diary. They become part of your diary and of its backups. Nikki sends them to nobody and writes nothing into Health Connect.',
          'appNeedsRestart' => ({required Object app}) =>
              '${app} only takes the permissions back once Nikki was closed. Close Nikki completely, open it again and then connect.',
          'valueFromMeals' =>
            'This comes from your meals. Type another value instead.',
          'deleteDayValues' => 'Delete these values?',
          'deleteDayValuesHint' =>
            'They disappear from this day, no matter where they came from. Later syncs do not bring them back.',
          'typedByHand' => 'typed by you',
          'importedValue' => 'imported',
          'addSymptom' => 'Add symptom',
          'editSymptom' => 'Edit symptom',
          'edit' => 'Edit',
          'feltFine' => 'Felt fine',
          'noticedSomething' => 'I noticed something',
          'symptomQuestion' => 'Did you notice anything?',
          'fromTo' => ({required Object from, required Object to}) =>
              'From ${from} to ${to}',
          'asksForSymptoms' => 'Ask once a week',
          'asksForSymptomsHint' =>
            'The question stands on Home, a week after your last answer.',
          'symptomName' => 'What did you notice?',
          'symptomOwnWords' => 'In your own words',
          'symptomDays' => 'On which days?',
          'beganEarlier' => 'Began earlier',
          'beganEarlierHint' => 'Before the first day you chose',
          'symptomImpact' => 'How much did it get in the way?',
          'impactNoticed' => 'Noticed it',
          'impactGotInTheWay' => 'Got in the way',
          'impactStoppedTheDay' => 'Stopped the day',
          'suspectedCompound' => 'Which one do you suspect?',
          'notSure' => 'Not sure',
          'suspectedCompoundHint' => 'Your own guess. Nikki doesn\'t check it.',
          'suspected' => ({required Object compound}) =>
              'Your guess: ${compound}',
          'sameTimeNote' =>
            'What stands here happened on the same days, nothing more. It says nothing about a cause.',
          'nothingOnDay' => 'Nothing else entered for this day.',
          'estradiolRange' => (
                  {required Object low,
                  required Object high,
                  required Object unit}) =>
              '${low} to ${high} ${unit}',
          'noSymptoms' => 'Symptoms you enter will appear here',
          'noSymptomsYet' => 'Nothing entered yet',
          'enteredWithChange' => ({required Object schedule}) =>
              'Entered with a change of ${schedule}',
          'enteredOn' => ({required Object date}) => 'Entered on ${date}',
          'answeredOn' => ({required Object date}) =>
              'Answer to the weekly question of ${date}',
          'deleteAnswer' => 'Delete this answer?',
          'deleteAnswerHint' => 'Nikki may ask about these days again.',
          'deleteSymptom' => 'Delete this symptom?',
          'symptomChecks' => 'Weekly questions',
          'symptomColumnImpact' => 'Impact',
          'symptomColumnCompound' => 'Your guess',
          'symptomNausea' => 'Nausea',
          'symptomVomiting' => 'Vomiting',
          'symptomDiarrhea' => 'Diarrhea',
          'symptomConstipation' => 'Constipation',
          'symptomStomachPain' => 'Stomach pain',
          'symptomBloating' => 'Bloating',
          'symptomLessAppetite' => 'Less appetite',
          'symptomHeadache' => 'Headache',
          'symptomDizziness' => 'Dizziness',
          'symptomTiredness' => 'Tiredness',
          'symptomPoorSleep' => 'Poor sleep',
          'symptomHotFlashes' => 'Hot flashes',
          'symptomSweating' => 'Sweating',
          'symptomPalpitations' => 'Palpitations',
          'symptomMoodSwings' => 'Mood swings',
          'symptomLowMood' => 'Low mood',
          'symptomAnxiety' => 'Anxiety',
          'symptomBreastTenderness' => 'Tender breasts',
          'symptomJointPain' => 'Joint pain',
          'symptomMuscleCramps' => 'Muscle cramps',
          'symptomPimples' => 'Pimples',
          'symptomItching' => 'Itching',
          'symptomSoreInjectionSite' => 'Sore injection site',
          'symptomHairLoss' => 'Hair loss',
          'forecast' => 'Forecast',
          'forecastSubtitle' => 'Weight, fat and lean mass over time',
          'forecastBasis' => (
                  {required Object date,
                  required Object weight,
                  required Object kcal}) =>
              'Starts on ${date} with ${weight} and ${kcal} a day, from your food, weigh-ins and body fat of the 28 days before.',
          'forecastRangeHint' =>
            'The range is the same calculation with more and with less energy used.',
          'forecastMissing' => 'Still needed for a forecast',
          'forecastNeedsHeight' => 'Your height',
          'forecastNeedsFood' => ({required Object days}) =>
              'Food from the last ${days} days',
          'forecastNeedsHormoneStart' => 'The day your hormones started',
          'forecastNeedsActivity' =>
            'The estimated expenditure is no higher than rest and digestion by the formulas. Check whether all food is logged.',
          'forecastLimit' => ({required Object bmi}) =>
              'Nikki doesn\'t calculate weights below a BMI of ${bmi}.',
          'forecastEnds' => ({required Object date}) =>
              'The calculation ends on ${date}.',
          'forecastPresent' => 'Present course',
          'forecastPlan' => 'Your plan',
          'forecastFrom' => 'Range from',
          'forecastTo' => 'Range to',
          'forecastMakePlan' => 'Calculate a change',
          'forecastMakePlanHint' => 'Food, activity, hormones',
          'forecastEditPlan' => 'Change the plan',
          'forecastGoalNow' => 'Already reached',
          'forecastGoalNever' => 'Not within the calculated time',
          'forecastGoalEarliest' => ({required Object date}) =>
              '${date} at the earliest',
          'forecastStages' => 'Stages',
          'forecastTransition' => 'Transition',
          'forecastUpkeep' => 'Upkeep',
          'forecastStageFood' => ({required Object kcal}) => '${kcal} a day',
          'forecastStageUpkeep' => ({required Object kcal}) =>
              'Energy use ${kcal} a day',
          'forecastStageWeight' => ({required Object weight}) =>
              'about ${weight}',
          'forecastPlanIntake' => 'Food in kcal a day',
          'forecastPlanIntakeHint' => ({required Object kcal}) =>
              'Average so far: ${kcal}',
          'forecastPlanActivity' => 'Extra activity',
          'forecastPlanActivityHint' =>
            'A day, on top of the time before the start',
          'forecastPlanStart' => 'Start',
          'forecastPlanEnd' => 'End of the plan',
          'forecastEndAtGoal' => 'At the goal',
          'forecastEndOnDate' => 'On a day',
          'forecastEndNever' => 'Open',
          'forecastPlanEndDate' => 'Ends on',
          'forecastPlanEndBeforeStart' => 'Must be after the start',
          'forecastPlanWeeks' => 'Transition weeks',
          'forecastPlanWeeksHint' => '0 = at once',
          'forecastPlanWeeksGoalHint' =>
            '0 = at once. The goal is reached at the end of these weeks.',
          'forecastPlanSurplus' => 'Above upkeep',
          'forecastPlanSurplusHint' => 'A day, after the transition',
          'forecastPlanTooHigh' => ({required Object max}) =>
              'Enter a number up to ${max}',
          'forecastHormones' => 'Hormones',
          'forecastHormonesNone' => 'Don\'t count',
          'forecastHormonesTransWomen' => 'Trans women',
          'forecastHormonesTransMen' => 'Trans men',
          'forecastHormonesHint' =>
            'Counts the average change measured in studies on this group, from your start date on.',
          'forecastActivity' => 'Activity',
          'forecastDigestion' => 'Digestion',
          'forecastTissue' => 'Fat and lean mass',
          'forecastRange' => 'Range',
          'forecastLeftOut' => 'What is left out',
          'sourceFollows' => 'Source follows',
          'formulaActivity' => (
                  {required Object kcal,
                  required Object perKg,
                  required Object unit}) =>
              'What is left of the expenditure after rest and digestion counts as activity: ${kcal} a day, or ${perKg} for each ${unit}.',
          'formulaActivityScales' =>
            'It rises and falls with the weight. Extra activity counts in full and does the same.',
          'formulaActivityMeasured' =>
            'Extra activity from your plan that is already in the measured days isn\'t added again.',
          'formulaDigestionShare' => ({required Object share}) =>
              'Counted from carbohydrates, protein and fat of these days: ${share} of the energy eaten.',
          'formulaDigestionMixed' => ({required Object share}) =>
              'Carbohydrates, protein and fat are missing on too many days, so a share for mixed food counts: ${share} of the energy eaten.',
          'formulaTissue' =>
            'Every day: eaten − used = energy that goes into fat and lean mass or comes out of them.',
          'formulaTissueStart' => (
                  {required Object fat, required Object lean}) =>
              'At the start: fat mass ${fat}, lean mass ${lean}.',
          'formulaHormones' =>
            'Straight lines run through the measured points. After the last one nothing more is added.',
          'formulaHormonesMeasured' =>
            'What the hormones changed in the measured days is taken out of the expenditure first, so it doesn\'t count twice.',
          'formulaHormonesWeight' =>
            'Weight has its own line, because in the studies it changed by more than fat and lean mass together.',
          'formulaRange' =>
            'Everything is calculated three times: with your expenditure, with more and with less.',
          'formulaRangeShare' => (
                  {required Object share, required Object kcal}) =>
              'More and less is ${share}, here ${kcal} a day.',
          'formulaLeftOutWater' =>
            'Not counted: water, salt and stored carbohydrates.',
          'formulaLeftOutAdaptation' =>
            'Not counted: energy use that changes by more than weight, fat and lean mass explain.',
          'formulaLeftOutActivity' =>
            'Not counted: moving less at other times because of extra activity.',
          'formulaLeftOutGain' =>
            'Not counted: energy it takes to build fat and lean mass.',
          'formulaLeftOutOther' =>
            'Not counted: strength training, illness and medicines.',
          'formulaDigestion' =>
            'Digestion counts as a share of the energy eaten.',
          'forecastStageTransition' => ({required Object kcal}) =>
              'From ${kcal} a day to upkeep',
          'curvesTitle' => 'Left of the doses',
          'curveLeft' => 'Left',
          'curveLeftNow' => 'Left now',
          'curveShare' => ({required Object percent, required Object dose}) =>
              '${percent} of the last dose (${dose})',
          'curveSourced' => ({required Object halfLife}) =>
              'Estimate. Half-life ${halfLife}, from a source',
          'curveTyped' => ({required Object halfLife}) =>
              'Estimate. Half-life ${halfLife}, typed by you',
          'curveOtherSources' => ({required Object halfLife}) =>
              'Other sources: ${halfLife}',
          'curveTypedBy' =>
            'You typed this half-life. Nikki has not checked it.',
          'curveLogged' => 'Logged doses',
          'curvePlanned' => 'With planned doses',
          'curveNoMore' => 'Without further doses',
          'curveNow' => 'Now',
          'curveBand' =>
            'The band lies between the shorter and the longer half-life.',
          'curveNoonDoses' => 'Planned doses without a time count from noon.',
          'curveGone' => 'There are no doses of this compound anymore.',
          'halfLifeMissingTitle' => 'Without a half-life',
          'halfLifeMissingHow' =>
            'Without a half-life there is no curve. Tap a compound and type in its half-life, for example from the package leaflet.',
          'halfLifeNoneMissing' => 'Every compound has a half-life',
          'halfLifeType' => 'Type in a half-life',
          'halfLifeHint' =>
            'The time in which half of it is gone. Your number replaces one from a source. If you delete it, the source counts again.',
          'curvePatches' => 'Patches are not counted.',
          'curveRisesTo' => ({required Object peak}) =>
              'Highest ${peak} after a dose, from a source',
          'curveRisingArithmetic' =>
            'Pure arithmetic: a dose rises until the moment a source names, then every half-life half of the rest is gone. Only doses, times, the half-life and that moment go into it. It is not a blood level.',
          'halfLifeForEverybody' =>
            'A half-life counts for everybody in this app.',
          'halfLifeForEster' => ({required Object compound}) =>
              'Your number counts only for ${compound}.',
          'halfLifeForEsters' =>
            'Your number counts for every ester without a number of its own. If it is meant for one ester only, delete it here and type it in at the curve of that ester.',
          'halfLifeLacksType' =>
            'These doses don\'t say how they were injected. For injections into a muscle there is a half-life with a source. Enter it in the schedule or at the dose.',
          'halfLifeCalculator' => 'Half-life calculator',
          'halfLifeInterval' => 'Dose interval',
          'halfLifeLeftAtNext' => 'Left when the next dose comes',
          'halfLifeHighest' => 'Highest, right after a dose',
          'halfLifeLowest' => 'Lowest, right before a dose',
          'halfLifeTimesDose' => ({required Object amount}) =>
              '${amount} × one dose',
          'halfLifeNearlyLevel' => 'Nearly level after',
          'halfLifeOnceLevel' => 'Once it has levelled off',
          'halfLifeDrawn' => 'Left, in doses',
          'halfLifeDrawing' => 'Doses at the same interval, from the first one',
          'halfLifeArithmetic' => (
                  {required Object count, required Object percent}) =>
              'After one half-life half is left, after two a quarter. What is left adds up with the next dose. After ${count} half-lives ${percent} of the final amount is reached.',
          'halfLifeTooFar' =>
            'These two times are too far apart to calculate with.',
          'numberRange' => ({required Object from, required Object to}) =>
              '${from} to ${to}',
          'lessThan' => ({required Object value}) => 'less than ${value}',
          'intranasal' => 'Nasal',
          'otherRoute' => 'Other',
          'intravenous' => 'Intravenous',
          'thatIs' => ({required Object count}) => 'that is ${count}',
          'takeTitle' => 'To take',
          'pen' => 'Pen',
          'penHint' => 'By volume, set doses or clicks',
          'newPen' => 'New pen',
          'penKind' => 'How the pen counts',
          'penByVolume' => 'By volume',
          'penByDoses' => 'Set doses',
          'penByClicks' => 'Clicks',
          'penByVolumeHint' =>
            'You know the amount and the liquid in the whole pen.',
          'penByDosesHint' => 'It gives the same dose a fixed number of times.',
          'penByClicksHint' => 'You dial the dose in clicks.',
          'penDoses' => 'Doses in the full pen',
          'penClicks' => 'Clicks in the full pen',
          'penAmount' => 'Amount in the pen',
          'penVolume' => 'Liquid in the pen',
          'amountPerDose' => 'Amount per dose',
          'penAmountOptional' => ({required Object unit}) =>
              'Left empty, Nikki counts clicks only. Then the pen does not fit a dose in ${unit}.',
          'nasalSpray' => 'Nasal spray',
          'nasalSprayHint' => 'Counts the sprays in the bottle',
          'newNasalSpray' => 'New nasal spray',
          'spraysPerBottle' => 'Sprays in the full bottle',
          'amountPerSpray' => 'Amount per spray',
          'sprayVolume' => 'Liquid per spray',
          'sprayVolumeHint' => 'Only needed if you add liquid later.',
          'tablets' => 'Capsules or tablets',
          'tabletsHint' => 'By piece, with batch and expiry',
          'newTablets' => 'New capsules or tablets',
          'piecesPerPack' => 'Pieces in the full pack',
          'amountPerPiece' => 'Amount per piece',
          'wholeHolds' => 'Full it holds',
          'enterInstead' => ({required Object unit}) => 'Enter in ${unit}',
          'enterInsteadUnits' => 'units',
          'penNeedsAmount' => ({required Object unit}) =>
              'It counts clicks only, your dose is in ${unit}. Add the amount in the pen.',
          'supplyInOtherUnit' => (
                  {required Object entered, required Object unit}) =>
              'It is entered in ${entered}, your dose is in ${unit}. Correct the entry.',
          'contentsInStart' => ({required Object start}) =>
              'Correct the contents at "${start}" on its page.',
          'addSprayLiquidHint' => 'Each spray then holds less.',
          'trackDetails' => 'Stage, batch and expiry',
          'trackDetailsHint' => 'Opens a page with the history of this supply',
          'problemNoSprayVolume' =>
            'The liquid per spray is missing. Enter it at the start of this bottle.',
          'problemTakesNoLiquid' => 'No liquid can be added to this',
          'problemNotWhole' =>
            'This is not a whole number. Exactly this much is taken off what is left.',
          'problemDifferentMeasures' =>
            'The two count differently. See each below.',
          'countsOnly' => ({required Object unit}) => 'Counts ${unit} only',
          'keepCountAnswer' => (
                  {required Object count, required Object dose}) =>
              '${count} taken, that was ${dose}',
          'unitStaysAfterDoses' =>
            'Doses were already taken from this, so its unit stays. Add it anew with what is left and mark this one as discarded.',
          'labMarkerLh' => 'LH (luteinizing hormone)',
          'labMarkerFsh' => 'FSH (follicle-stimulating hormone)',
          'labMarkerProlactin' => 'Prolactin',
          'labMarkerProgesterone' => 'Progesterone',
          'labMarkerEstrone' => 'Estrone (E1)',
          'labMarkerShbg' => 'SHBG (sex hormone-binding globulin)',
          'labMarkerFreeTestosterone' => 'Free testosterone',
          'labMarkerDihydrotestosterone' => 'Dihydrotestosterone (DHT)',
          'labMarkerDheaSulfate' => 'DHEA sulfate (DHEA-S)',
          'labMarkerIgf1' => 'IGF-I (insulin-like growth factor 1, IGF-1)',
          'labMarkerCortisol' => 'Cortisol',
          'labMarkerInsulin' => 'Insulin',
          'labMarkerTsh' => 'TSH (thyroid-stimulating hormone)',
          'labMarkerFreeT3' => 'Free T3 (fT3)',
          'labMarkerFreeT4' => 'Free T4 (fT4)',
          'labMarkerHba1c' => 'HbA1c (glycated haemoglobin)',
          'labMarkerGlucose' => 'Glucose',
          'labMarkerTotalCholesterol' => 'Total cholesterol',
          'labMarkerLdlCholesterol' => 'LDL cholesterol (LDL)',
          'labMarkerHdlCholesterol' => 'HDL cholesterol (HDL)',
          'labMarkerTriglycerides' => 'Triglycerides',
          'labMarkerLipoproteinA' => 'Lipoprotein(a)',
          'labMarkerApolipoproteinB' => 'Apolipoprotein B (ApoB)',
          'labMarkerAlt' => 'ALT (alanine aminotransferase, GPT)',
          'labMarkerAst' => 'AST (aspartate aminotransferase, GOT)',
          'labMarkerGgt' => 'GGT (gamma-glutamyl transferase, γ-GT)',
          'labMarkerAlkalinePhosphatase' => 'Alkaline phosphatase (ALP)',
          'labMarkerLipase' => 'Lipase',
          'labMarkerCreatineKinase' => 'Creatine kinase (CK)',
          'labMarkerBilirubin' => 'Bilirubin',
          'labMarkerAlbumin' => 'Albumin',
          'labMarkerCreatinine' => 'Creatinine',
          'labMarkerCystatinC' => 'Cystatin C',
          'labMarkerEgfr' => 'eGFR (estimated glomerular filtration rate)',
          'labMarkerUrea' => 'Urea',
          'labMarkerUricAcid' => 'Uric acid',
          'labMarkerSodium' => 'Sodium',
          'labMarkerPotassium' => 'Potassium',
          'labMarkerCalcium' => 'Calcium',
          'labMarkerMagnesium' => 'Magnesium',
          'labMarkerPhosphate' => 'Phosphate',
          'labMarkerHaemoglobin' => 'Haemoglobin (Hb)',
          'labMarkerHaematocrit' => 'Haematocrit (Hct)',
          'labMarkerRedCells' => 'Red blood cells (RBC)',
          'labMarkerMcv' => 'MCV (mean corpuscular volume)',
          'labMarkerWhiteCells' => 'White blood cells (WBC)',
          'labMarkerPlatelets' => 'Platelets (PLT)',
          'labMarkerFerritin' => 'Ferritin',
          'labMarkerIron' => 'Iron',
          'labMarkerTransferrinSaturation' => 'Transferrin saturation',
          'labMarkerVitaminD' => 'Vitamin D (25-OH)',
          'labMarkerParathyroidHormone' => 'Parathyroid hormone (PTH)',
          'labMarkerVitaminB12' => 'Vitamin B12',
          'labMarkerHolotranscobalamin' => 'Holotranscobalamin (Holo-TC)',
          'labMarkerFolate' => 'Folate',
          'labMarkerZinc' => 'Zinc',
          'labMarkerCrp' => 'CRP (C-reactive protein)',
          'labMarkerPsa' => 'PSA (prostate-specific antigen)',
          'labOtherValues' => 'Other lab values',
          'labAddValue' => 'Add a lab value',
          'labChooseMarker' => 'Choose a lab value',
          'labSearch' => 'Name',
          'labInDiary' => 'Already in your diary',
          'labAllMarkers' => 'All',
          'labOwnField' =>
            'Estradiol and testosterone have fields of their own in the blood test.',
          'labValue' => 'Value',
          'labThousands' => ({required Object separator}) =>
              'Write the number without a thousands separator, and “${separator}” before the decimals.',
          'labOnlyNumber' =>
            'Only the number, with at most 15 digits. The unit has its own field.',
          'labUnit' => 'Unit',
          'labOtherUnit' => 'Another unit',
          'labUnitHint' => 'As on the report. Nikki does not convert it.',
          'labReferenceRange' => 'Reference range',
          'labReferenceRangeHint' =>
            'As printed there. Nikki knows no ranges of its own.',
          'labReferenceOf' => ({required Object range}) =>
              'Reference range on this report: ${range}',
          'labExact' => 'The value itself',
          'labBelow' => 'Below this number',
          'labAbove' => 'Above this number',
          'labBelowLegend' => 'Report says “<”: below the number shown',
          'labAboveLegend' => 'Report says “>”: above the number shown',
          'labDone' => 'Done',
          'labUnitsApart' =>
            'Values in different units are not joined. Each unit has its own chart.',
          'labWithoutUnit' => 'Without a unit',
          'labReport' => 'Report',
          'labAddReport' => 'Save and add the report',
          'labAddReportHint' => 'As a photo or PDF',
          'you' => 'You',
          'household' => 'Household',
          'householdDescription' => 'Keep a diary for more than one person',
          'householdHint' =>
            'Everybody here has their own schedules, doses, sites and curves. Body values, food and photos are only for you.',
          'diaryOf' => ({required Object name}) => 'Diary: ${name}',
          'switchPerson' => 'Switch person',
          'whoseDiary' => 'Whose diary?',
          'addPerson' => 'Add a person',
          'archivedPeople' => 'Archived',
          'nameTaken' => 'Somebody here already has this name',
          'newPersonHint' =>
            'Tick what is theirs. It moves to them with all its doses.',
          'theirSchedules' => 'Which schedules are theirs?',
          'schedulesOf' => ({required Object name}) => 'Schedules: ${name}',
          'goesAlong' => 'Goes along',
          'goesAlongHint' => 'With their history, skipped days and sites',
          'keepSuppliesForThem' => 'Supplies only for them',
          'onlyForThese' => 'Only used for this',
          'notUsedYet' => 'Not used yet',
          'handOver' => 'Hand over',
          'handOverDescription' =>
            'Give this schedule to somebody else in the household',
          'handOverTo' => ({required Object name}) => 'Who gets ${name}?',
          'handedOver' => ({required Object name, required Object person}) =>
              '${name} moved to: ${person}',
          'yourselfHint' => 'This is you. Without a name, Nikki writes “You”.',
          'theirDiary' => 'In this diary',
          'archivePerson' => 'Archive',
          'archivePersonHint' =>
            'Nikki hides this diary and sends no reminders for it. Nothing is deleted.',
          'restorePerson' => 'Bring back',
          'restorePersonHint' => 'The diary and its reminders come back.',
          'deletePersonQuestion' => ({required Object name}) =>
              'Delete ${name}?',
          'deletePersonHint' =>
            'The diary and the settings of this person are deleted. You can\'t undo this.',
          'deletePersonSupplies' =>
            'Shared supplies stay, with what is left in them.',
          'everybody' => 'Everybody',
          'keptFor' => ({required Object name}) => 'Only for: ${name}',
          'keptForEverybody' => 'For everybody',
          'keptForHint' => 'Who can take doses from it',
          'usedBy' => ({required Object name}) => 'Already used by: ${name}',
          'importBodyOnlyYours' =>
            'This file holds body values or food. Nikki keeps those only for you. Switch to your own diary to import it.',
          'importInFile' => 'In the file',
          'importSectionRead' => (
                  {required Object read, required Object count}) =>
              '${read} of ${count} can be imported',
          'importNotices' => 'Good to know',
          'importQuestions' => 'Is this right?',
          'importSimilar' =>
            'Nikki already has such a dose. Tick it only if this is another one.',
          'importPeople' => 'People',
          'importPerson' => 'Person',
          'importScheduleStates' => 'Schedule details',
          'importScheduleChanges' => 'Schedule changes',
          'importSkippedDoses' => 'Skipped and missed doses',
          'importIntakeDetails' => 'Dose details',
          'importIntakeSupplies' => 'Vials of the doses',
          'importVials' => 'Vial details',
          'importFiles' => 'Photos and PDFs',
          'importNoPlace' => 'Nikki has no place for this',
          'importUnknownShape' => 'Nikki doesn\'t know this kind of entry yet',
          'importUnknownWord' => 'Nikki doesn\'t know this word',
          'importPartUnreadable' => 'Could not be read',
          'importLeftOut' => 'You left this out',
          'importUnclear' => 'Nikki can\'t tell what it belongs to',
          'importNoDose' => 'Marked as taken, but there is no dose for it',
          'importDoubled' => 'Twice in the file',
          'importUnanswered' => 'Without an answer',
          'importUnusedCount' => (
                  {required Object reason, required Object count}) =>
              '${reason} (${count})',
          'importUnknownZone' => ({required Object zone}) =>
              'Nikki doesn\'t know the time zone “${zone}” of this file and can\'t tell when your doses were. Set your time zone in Peptide Tracker and export again.',
          'importNewerExport' =>
            'This export is newer than the ones Nikki knows. Nikki takes what it understands and lists the rest.',
          'importRhythmUnknown' => ({required Object name}) =>
              'Nikki can\'t take over the rhythm of ${name}. It comes in as needed, its past doses stay as they were.',
          'importFromAccount' => ({required Object email}) =>
              'This file is from the account ${email}. Peptide Tracker puts one account into a file.',
          'importNoSupplies' => 'There are no supplies in this file.',
          'importStockAsInFile' =>
            'What is left in your vials comes from the file. Imported doses are not subtracted again.',
          'importEntryTimesUnused' =>
            'Nikki doesn\'t keep when an entry was made or last changed.',
          'importTwoPeople' => ({required Object name}) =>
              '“${name}” has the same site twice. If two people share this name, Nikki can\'t tell them apart and takes them for one.',
          'importOtherZone' => (
                  {required Object other, required Object zone}) =>
              'Some times in this file are marked ${other}, which doesn\'t belong to ${zone}. Nikki takes them for times in ${zone}.',
          'importNightMissing' => (
                  {required Object name, required Object date}) =>
              '${name}: the first dose in the night to ${date} gets no reminder. In Nikki, doses before 4:00 belong to the day before.',
          'importNightTooMany' => (
                  {required Object name, required Object date}) =>
              '${name} gives one reminder too many, in the night to ${date}. In Nikki, doses before 4:00 belong to the day before.',
          'importNotNeeded' => 'Not needed in Nikki',
          'importWhoIs' => ({required Object name}) => 'Who is ${name}?',
          'importWhoMe' => 'That\'s me',
          'importWhoAdd' => 'Someone else, add as a person',
          'importWhoLeaveOut' => 'Leave out',
          'importWhichVial' => ({required Object compound}) =>
              'Which vial is the ${compound} from?',
          'importVialUnknown' => 'I don\'t know',
          'importVialMixedOn' => (
                  {required Object name, required Object date}) =>
              '${name}, mixed on ${date}',
          'importVialLeft' => ({required Object amount}) => '${amount} left',
          'importSectionAccount' => 'Account',
          'importSectionPlannedDoseHistory' => 'Planned doses',
          'importSectionDoseHistory' => 'Logged doses',
          'importSectionVolumeAdjustments' => 'Corrected amounts',
          'importSectionCoas' => 'Certificates',
          'importSectionHealthConnection' => 'Connected health app',
          'importSectionLabReports' => 'Lab reports',
          'importSectionLabReportUploads' => 'Uploaded lab reports',
          'importSectionHealthExports' => 'Health exports',
          'importSectionProfileAnswers' => 'Answers about you',
          'importSectionReminders' => 'Reminder settings',
          'importSectionLearningProgress' => 'Courses',
          'importSectionCommunityQuestions' => 'Community questions',
          'importSectionCommunityReplies' => 'Community replies',
          'importSectionCommunityWins' => 'Community wins',
          'importSectionCommunityIntro' => 'Community introduction',
          'importSectionAssistantConversation' => 'Chat with the assistant',
          'importFieldEmail' => 'e-mail',
          'importFieldPhone' => 'phone',
          'importFieldCountryAtSignup' => 'country at sign-up',
          'importFieldLatestCountry' => 'latest country',
          'importFieldPrivacyRegion' => 'privacy region',
          'importFieldClockFormat' => '12 or 24 hours',
          'importFieldGender' => 'gender',
          'importFieldHeight' => 'height',
          'importFieldGoalWeight' => 'goal weight',
          'importFieldJoined' => 'joined on',
          'importFieldMeasurementSystem' => 'units',
          'importFieldCalendarWeekStartsOn' => 'start of the week',
          'importFieldColor' => 'color',
          'importFieldNotes' => 'notes',
          'importFieldDeliveryMethod' => 'way of taking',
          'importFieldRotationGroup' => 'group of sites',
          'importFieldDoseWhenNeeded' => 'dose when needed',
          'importFieldDosingSchedules' => 'days and times',
          'importFieldDosingPattern' => 'rhythm',
          'importFieldWeekdays' => 'days of the week',
          'importFieldDoseTimes' => 'times',
          'importFieldRepeatEveryDays' => 'interval in days',
          'importFieldDaysOn' => 'days on',
          'importFieldDaysOff' => 'days off',
          'importFieldCountingFrom' => 'counted from',
          'importFieldSteps' => 'dose steps',
          'importFieldWashouts' => 'breaks',
          'importFieldPaused' => 'paused',
          'importFieldStatus' => 'status',
          'importFieldFrom' => 'old status',
          'importFieldTo' => 'new status',
          'importFieldBy' => 'changed by',
          'importFieldTreatmentPlan' => 'schedule',
          'importFieldDose' => 'dose',
          'importFieldAmount' => 'amount',
          'importFieldUnit' => 'unit',
          'importFieldDrawAmount' => 'draw',
          'importFieldDrawVolumeMl' => 'drawn volume',
          'importFieldSecondVialLabel' => 'second vial',
          'importFieldSecondVialDrawVolumeMl' => 'volume from the second vial',
          'importFieldQuantityUsed' => 'number of pieces',
          'importFieldSyringeSizeMl' => 'syringe',
          'importFieldDevice' => 'device',
          'importFieldInventoryKind' => 'kind of supply',
          'importFieldInventoryLabel' => 'name of the vial',
          'importFieldInjectionLocation' => 'site',
          'importFieldKind' => 'kind',
          'importFieldCompound' => 'compound',
          'importFieldLabel' => 'name',
          'importFieldName' => 'name',
          'importFieldUsedFor' => 'person it is for',
          'importFieldFor' => 'person',
          'importFieldPowder' => 'amount in the vial',
          'importFieldComponents' => 'ingredients',
          'importFieldBrand' => 'brand',
          'importFieldProductName' => 'product name',
          'importFieldPharmacy' => 'pharmacy',
          'importFieldLot' => 'lot number',
          'importFieldBatch' => 'batch number',
          'importFieldMixingLiquidVolumeMl' => 'mixing liquid',
          'importFieldRemainingVolumeMl' => 'what is left',
          'importFieldMixingLiquidLabel' => 'name of the mixing liquid',
          'importFieldMixingLiquidContributions' =>
            'liquid from several bottles',
          'importFieldBatchAdded' => 'pack',
          'importFieldMixed' => 'mixed on',
          'importFieldOpened' => 'opened on',
          'importFieldExpires' => 'expires on',
          'importFieldPrintedExpiration' => 'printed expiry date',
          'importFieldDiscardAfter' => 'discard on',
          'importFieldFlagged' => 'flag',
          'importFieldWarnings' => 'warnings',
          'importFieldCountryOfOrigin' => 'country of origin',
          'importFieldContainers' => 'number of containers',
          'importFieldVolumeMl' => 'volume',
          'importFieldContainer' => 'kind of supply',
          'importFieldStarts' => 'start',
          'importFieldEnds' => 'end',
          'importFieldTaken' => 'time',
          'importFieldChanged' => 'time',
          'importFieldScheduledFor' => 'time',
          'importFieldAnswered' => 'answer',
          'importFieldAnswer' => 'answer',
          _ => null,
        } ??
        switch (path) {
          'importFieldAsked' => 'asked on',
          'importFieldOptionsOffered' => 'choices offered',
          'importFieldWeekFrom' => 'first day',
          'importFieldWeekTo' => 'last day',
          'importFieldGoal' => 'goal',
          'importFieldExperienceLevel' => 'experience',
          'importFieldSourcing' => 'where you buy',
          'importFieldMonthlySpend' => 'monthly spending',
          'importFieldAgeRange' => 'age',
          'importFieldWearableType' => 'wearable',
          'importFieldBloodTestingFrequency' => 'how often you test your blood',
          'importFieldReferralSource' => 'how you found the app',
          'importFieldReferralDetail' => 'details on how you found the app',
          'importFieldProviderInterest' => 'interest in a provider',
          'importFieldPeptideTestingInterests' => 'interest in peptide tests',
          'importFieldPeptideTestingFrequency' => 'how often you test peptides',
          'importFieldPeptideTestingBudget' => 'budget for peptide tests',
          'importFieldCompleted' => 'answered on',
          'importFieldType' => 'kind of reminder',
          'importFieldEnabled' => 'on or off',
          'importFieldSkipReason' => 'reason',
          'importFieldSkipReasonText' => 'reason',
          'importLiquids' => 'Mixing liquids',
          'importSectionInjectionLocations' => 'Sites',
          'allDoses' => 'All doses',
          'overviewTitle' => 'Everything on one chart',
          'overviewSubtitle' => 'Doses, values and symptoms on one time axis',
          'overviewRows' => 'Choose rows',
          'overviewShown' => 'Shown',
          'overviewOrderHint' => 'Hold a row and drag it to move it.',
          'overviewSuggestion' => 'Back to the suggestion',
          'overviewNoRows' => 'No row is chosen.',
          'overviewEmpty' =>
            'Nothing is entered yet that could stand on a chart.',
          'overviewAllTime' => 'All',
          'showRow' => ({required Object name}) => 'Show ${name}',
          'hideRow' => ({required Object name}) => 'Hide ${name}',
          'moveUp' => 'Move up',
          'moveDown' => 'Move down',
          'shadeDays' => 'Shade days',
          'shadeDaysHint' =>
            'Shades the days on which a compound ran, without pauses and without days or weeks off.',
          'shadeNothing' => 'Nothing',
          'shadedCompound' => ({required Object compound}) =>
              'Shaded: ${compound}',
          'compoundRan' => ({required Object compound}) => '${compound} ran',
          'curvesAndHormones' => 'Hormones and curves',
          'bloodTest' => 'Blood test',
          'nightSky' => 'Night sky',
          'nightSkyHint' => 'A star for every day with all doses',
          'nightSkyEmpty' =>
            'A star will appear here for every day on which all due doses were taken.',
          'nightSkyTap' => 'Tap a star to see its day',
          'recap' => 'Recap',
          'recapHint' => 'Three months in numbers',
          'recapEmpty' => 'Nothing was entered in these three months.',
          'recapRunning' => 'These three months are still running.',
          'previousSeason' => 'Previous three months',
          'nextSeason' => 'Next three months',
          'dosesTaken' => 'Doses taken',
          'longestRun' => 'Longest run',
          'mostUsedSites' => 'Most used sites',
          'showsNightSky' => 'Night sky and recap',
          'showsNightSkyHint' => 'Both stand on the Intakes page.',
          'progressPhotos' => 'Progress photos',
          'addProgressPhoto' => 'Add a photo',
          'editProgressPhoto' => 'Change the photo',
          'deleteProgressPhoto' => 'Delete this photo?',
          'deleteProgressPhotos' => 'Delete all photos',
          'deleteProgressPhotoHint' =>
            'You can\'t undo this. Backups you already made keep what is in them.',
          'noProgressPhotos' =>
            'No photos yet. They stay in Nikki on this phone and never show up in your gallery.',
          'pose' => 'Pose',
          'poseFront' => 'Front',
          'poseSide' => 'Side',
          'poseBack' => 'Back',
          'poseFace' => 'Face',
          'poseOther' => 'Another pose',
          'allPoses' => 'All poses',
          'photoDate' => 'Date',
          'choosePhoto' => 'Choose a photo',
          'photoStrippedHint' =>
            'Nikki keeps its own copy without the place, the device and names. The photo you choose stays where it is.',
          'notAPhoto' => 'Nikki can\'t read this file as a photo.',
          'photoMissing' => 'This photo is not on this phone.',
          'comparePhotos' => 'Compare',
          'compareNeedsTwo' => 'You need two photos to compare.',
          'changePhoto' => 'Choose another photo',
          'noWeightThatDay' => 'No weight that day',
          'photoOf' => ({required Object pose, required Object date}) =>
              '${pose}, ${date}',
          'photoSettings' => 'Photo settings',
          'photosInBackups' => 'Progress photos in backups',
          'photosInBackupsHint' =>
            'Whoever gets a backup can look at them. When this is off, new backups leave them out, and they are gone when you lose this phone. Backups you already made keep them.',
          'allowPhotoScreenshots' => 'Allow screenshots',
          'allowPhotoScreenshotsHint' =>
            'When this is off, Android blocks screenshots of the pages with photos, yours too. The list of recent apps hides them. Before Android 13 it only does that while this is off.',
          'camera' => 'Camera',
          'cameraDenied' =>
            'Nikki may not use the camera. You can choose a photo instead, or allow the camera in Android\'s settings.',
          'cameraFailed' =>
            'The camera did not start. You can choose a photo instead.',
          'openAppSettings' => 'Open settings',
          'switchCamera' => 'Switch camera',
          'showGuide' => 'Show the last photo',
          'hideGuide' => 'Hide the last photo',
          'guideStrength' => 'How strong the last photo shows',
          'restoreKeepsPhotos' =>
            'Your progress photos are not in this backup. They stay on this phone.',
          'besidesQuestion' => 'Where are the photos?',
          'restoreWithoutFiles' => 'Without them',
          'injectionTypeNotChosen' => 'Not chosen',
          'injectionTypeQuestion' => 'Under the skin or into the muscle?',
          'injectionIntoMuscle' => 'Into the muscle',
          'injectionUnderSkin' => 'Under the skin',
          'injectionIntoVein' => 'Into a vein',
          'lessThanOneDoseLeft' => 'Less than one dose left',
          'missingInSupply' => ({required Object amount}) =>
              '${amount} missing',
          'keptForQuestion' => 'For whom',
          'leftInStarted' => 'What is left in it',
          'leftInStartedHint' =>
            'Only if it is already in use. Empty means full.',
          'anotherLikeThis' => 'Add another like this',
          'anotherLikeThisHint' =>
            'Everything filled in but lot, dates, notes and files',
          'schedulesUsingIt' => 'Used for',
          'addSupply' => 'Add a supply',
          'startedOn' => ({required Object date}) => 'Began on ${date}',
          'color' => 'Color',
          'colorRed' => 'Red',
          'colorOrange' => 'Orange',
          'colorYellow' => 'Yellow',
          'colorGreen' => 'Green',
          'colorTeal' => 'Teal',
          'colorBlue' => 'Blue',
          'colorPurple' => 'Purple',
          'colorPink' => 'Pink',
          'allTaken' => 'All taken',
          'skipAll' => 'Skip all',
          'enterAllAsTaken' => ({required Object time}) =>
              'Enter all for ${time} as taken',
          'everyDay' => 'Every day',
          'takenInLastDays' => (
                  {required Object percent, required Object count}) =>
              '${percent} % taken in the last ${count} days',
          'deleteScheduleHint' => 'The doses you have entered stay.',
          'countsFromDate' => ({required Object date}) => 'Counts from ${date}',
          'clearDays' => 'Clear',
          'everythingFor' => ({required Object time}) =>
              'Everything for ${time}',
          'library' => 'Library',
          'librarySearch' => 'Find a name',
          'libraryInDiary' => 'In your diary',
          'libraryOwn' => 'Own compounds',
          'libraryTopics' => 'By topic',
          'libraryTopicsHint' =>
            'The topics help you find a name. They don\'t say what a compound does.',
          'libraryNoMatch' => 'No compound with this name',
          'librarySearchFacts' => ({required Object query}) =>
              'Search all facts for “${query}”',
          'topicWeightAndBloodSugar' => 'Weight and blood sugar',
          'topicHormones' => 'Hormones',
          'topicHormoneBlockers' => 'Hormone blockers',
          'topicGrowthHormoneAndMuscle' => 'Growth hormone and muscle',
          'topicTissueAndImmuneSystem' => 'Tissue and immune system',
          'topicSkinAndHair' => 'Skin, hair and tan',
          'topicSexualityAndFertility' => 'Sexuality and fertility',
          'topicBrainAndSleep' => 'Brain and sleep',
          'topicCellsAndAging' => 'Cells and aging',
          'topicVitamins' => 'Vitamins',
          'topicMineralsAndNutrients' => 'Minerals and more',
          'topicOtherMedicines' => 'Other medicines',
          'noFacts' => 'No facts in Nikki',
          'noFactsOn' => ({required Object name}) =>
              'Nikki has no facts on ${name}.',
          'onlyFactsOnParts' => ({required Object name}) =>
              'Nikki has no facts on ${name} as a combination. Below are the facts on its parts.',
          'aboutCompound' => ({required Object name}) => 'About ${name}',
          'aspectStatus' => 'Approval and authorities',
          'aspectMechanism' => 'What it is',
          'aspectStudied' => 'Studied in people',
          'aspectDose' => 'Dose in the label or a study',
          'aspectTaking' => 'How to take it',
          'aspectSideEffects' => 'Side effects',
          'aspectWarnings' => 'Warnings',
          'aspectStorage' => 'Storage',
          'aspectUnits' => 'Units',
          'aspectLabs' => 'Blood tests',
          'factsAboutSeveral' => ({required Object names}) =>
              'About several: ${names}',
          'factsAbout' => ({required Object names}) => 'About ${names}',
          'factsOnPart' => ({required Object names}) =>
              'On a part of it: ${names}',
          'factsTogetherWith' => ({required Object names}) =>
              'Together with ${names}',
          'swallowedMedicines' => 'medicines you swallow',
          'namesJoined' => ({required Object names, required Object last}) =>
              '${names} and ${last}',
          'course' => 'Course',
          'courseDescription' =>
            'Short lessons made of facts with their sources',
          'courseStart' => 'Start with the first lesson',
          'courseContinue' => 'Continue',
          'lessonDone' => 'Done',
          'lessonMarkDone' => 'Mark as done',
          'lessonMarkOpen' => 'Mark as not done',
          'lessonNext' => 'Next lesson',
          'courseExample' => 'Example with made-up numbers',
          'examplePowder' => 'Powder',
          'exampleLiquid' => 'Liquid added',
          'exampleDose' => 'Dose',
          'exampleDraw' => ({required Object liquid}) =>
              'Draw with ${liquid} added',
          'exampleVitaminD' => ({required Object amount}) =>
              '${amount} of vitamin D',
          'placeMixingCalculator' => 'Try the mixing calculator',
          'placeHalfLifeCalculator' => 'Try the half-life calculator',
          'placeNewVial' => 'Enter a vial',
          'placeNewSchedule' => 'Create a schedule',
          'placeDoseCalendar' => 'Open the dose calendar',
          'placeSites' => 'Manage your application sites',
          'placeSymptoms' => 'Write down symptoms',
          'placeNewBloodTest' => 'Enter a blood test',
          'placeUnits' => 'Choose your units',
          'placeMeasurements' => 'Open your measurements',
          'placeOverview' => 'See everything on one chart',
          'placeFacts' => 'Search all facts',
          'newBlend' => 'New blend',
          'editBlend' => 'Edit blend',
          'blendKeepsVials' => 'Vials you already have stay as they are.',
          'blendNeedsTwo' => 'A blend needs at least two compounds.',
          'calculatorMissing' => ({required Object what}) =>
              'Still missing: ${what}',
          'calculatorAmountOf' => ({required Object name}) =>
              'amount of ${name}',
          'calculatorFromSchedule' => 'Take compound and dose from a schedule',
          'calculatorDoseOf' => 'The dose is that of',
          'calculatorFullDoses' => 'Full doses in this vial',
          'calculatorDosesLeft' => 'Full doses left',
          'calculatorSave' => 'Save as a supply',
          'calculatorStartOver' => 'Start over',
          'everybodyHint' => 'Today\'s and overdue doses of all on Home',
          'otherPagesOf' => ({required Object name}) => 'Other pages: ${name}',
          'onlyOnePerson' => ({required Object name}) =>
              'This page: ${name}. Home shows everybody.',
          'dueForOthers' => ({required Object names}) => 'Dose due: ${names}',
          'showEverybody' => 'Show everybody',
          'importWhichUnit' => (
                  {required Object what, required Object value}) =>
              '${what} in the file: ${value}. Which unit?',
          'longestGoalRun' => 'Longest run up to the goal',
          'currentGoalRun' => 'Run up to now',
          'importHeightOnlyYours' =>
            'Nikki keeps height and goal weight only for you. They are left out here.',
          'halfLifeHighestToLowest' => 'Highest compared with lowest',
          'halfLifeRatio' => ({required Object number}) => '${number} to 1',
          'halfLifeRatioAbove' => ({required Object number}) =>
              'over ${number} to 1',
          'energyCountedFrom' => ({required Object days}) =>
              'Counted from weigh-ins on ${days} days.',
          'curveOnlyArithmetic' =>
            'Pure arithmetic: a dose counts in full from the moment it is taken. Every half-life, half of the rest is gone. Only doses, times and the half-life go into it. It is not a blood level.',
          'exportForMona' => 'Save for Mona',
          'exportForMonaDescription' =>
            'A file that Mona can restore, in case you leave Nikki',
          'monaFileReplaces' =>
            'Restoring the file in Mona replaces everything that is in Mona. Nothing changes in Nikki.',
          'monaFileEmpty' =>
            'There is nothing in this diary that Mona can read.',
          'monaFileHolds' => 'In the file',
          'monaFileHoldsDiaryOf' => ({required Object name}) =>
              'In the file, only from this diary: ${name}',
          'monaFileLeavesOut' => 'Not in the file, Mona can\'t read it',
          'monaFileLacks' => 'Not in the file, Mona has no place for it',
          'monaFileLacksSettings' => 'Mona\'s backups hold none',
          'monaFileLacksPeople' => 'Not in the file, other people',
          'monaLacksScheduleRhythm' =>
            'Schedules with days off, dose steps or times that differ by weekday',
          'monaLacksScheduleRoute' =>
            'Schedules with the route “Nasal” or “Other”',
          'monaLacksScheduleAmount' => 'Schedules without an amount',
          'monaLacksDoseRoute' => 'Doses with the route “Nasal” or “Other”',
          'monaLacksDoseIntravenous' => 'Intravenous doses',
          'monaLacksDoseAmount' => 'Doses without an amount',
          'monaLacksDoseWaste' => 'Doses with waste counted in clicks or doses',
          'monaLacksSupplyRoute' =>
            'Supplies with the route “Nasal” or “Other”',
          'monaLacksSupplyMeasure' => 'Pens that count doses or clicks',
          'monaLacksSupplyAmount' => 'Supplies without an amount',
          'monaLacksScheduleChanges' => 'Pauses, ends and changes of schedules',
          'monaLacksScheduleNotes' => 'Notes of schedules',
          'monaLacksScheduleColors' => 'Colors of schedules',
          'monaLacksScheduleDetails' =>
            'Schedules with an end date, a meal, a draw, a group of sites or a kind of injection',
          'monaLacksFurtherVials' =>
            'Doses from two vials, Mona only gets the first',
          'monaLacksSiteGroups' => 'Groups of sites',
          'monaLacksPens' => 'Pen details',
          'monaLacksSprays' => 'Spray details',
          'monaLacksPacks' => 'Details of tablets and other pieces',
          'monaLacksPowders' => 'Powders',
          'monaLacksSupplyNotes' => 'Notes of supplies and packs',
          'monaLacksBodyValues' => 'Weight and body values',
          'monaLacksCompounds' => 'Compounds you added or changed',
          'monaLacksHalfLives' => 'Typed half-lives',
          'daysAgoCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} day ago',
                other: '${count} days ago',
              ),
          'inDaysCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'in ${count} day',
                other: 'in ${count} days',
              ),
          'scheduleFrequencyEveryNDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'Every day',
                other: 'Every ${count} days',
              ),
          'scheduleFrequencyOnDayEveryNMonths' => (
                  {required num count, required Object day}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'Day ${day}, every month',
                other: 'Day ${day}, every ${count} months',
              ),
          'schedulesCreated' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} created',
                other: '${count} created',
              ),
          'onHrtForDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'On HRT for 1 day',
                other: 'On HRT for ${count} days',
              ),
          'onHrtForWeeks' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'On HRT for 1 week',
                other: 'On HRT for ${count} weeks',
              ),
          'onHrtForMonths' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'On HRT for 1 month',
                other: 'On HRT for ${count} months',
              ),
          'onHrtForYears' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'On HRT for 1 year',
                other: 'On HRT for ${count} years',
              ),
          'intakesLoggedCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '1 intake logged',
                other: '${count} intakes logged',
              ),
          'remaining' => ({required num count, required Object unit}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} ${unit} remaining',
                other: '${count} ${unit} remaining',
              ),
          'syringeRemaining' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '1 syringe remaining',
                other: '${count} syringes remaining',
              ),
          'wipeRemaining' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '1 wipe remaining',
                other: '${count} wipes remaining',
              ),
          'needleRemaining' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '1 needle remaining',
                other: '${count} needles remaining',
              ),
          'glovesRemaining' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '1 glove remaining',
                other: '${count} gloves remaining',
              ),
          'bandageRemaining' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '1 bandage remaining',
                other: '${count} bandages remaining',
              ),
          'administrationRouteUnitMl' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'ml',
                other: 'ml',
              ),
          'administrationRouteUnitPill' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'pill',
                other: 'pills',
              ),
          'administrationRouteUnitPatch' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'patch',
                other: 'patches',
              ),
          'administrationRouteUnitPump' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'pump',
                other: 'pumps',
              ),
          'administrationRouteUnitSachet' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'sachet',
                other: 'sachets',
              ),
          'administrationRouteUnitGram' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'gram',
                other: 'grams',
              ),
          'administrationRouteUnitImplant' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'implant',
                other: 'implants',
              ),
          'administrationRouteUnitSuppository' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'suppository',
                other: 'suppositories',
              ),
          'administrationRouteUnitSpray' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'spray',
                other: 'sprays',
              ),
          'importDone' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} entry imported',
                other: '${count} entries imported',
              ),
          'importPresent' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} entry is already in Nikki',
                other: '${count} entries are already in Nikki',
              ),
          'importSkippedLines' => (
                  {required num count, required Object lines}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '1 line could not be read: ${lines}',
                other: '${count} lines could not be read: ${lines}',
              ),
          'moreFacts' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} more fact',
                other: '${count} more facts',
              ),
          'unitPieces' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'piece',
                other: 'pieces',
              ),
          'daysOffCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} day off',
                other: '${count} days off',
              ),
          'daysOnCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} day on',
                other: '${count} days on',
              ),
          'pastDosesExplanation' => (
                  {required num count, required Object date}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one:
                    '${count} dose was due between ${date} and today. Nikki can add it as taken on time. Your supplies stay as they are.',
                other:
                    '${count} doses were due between ${date} and today. Nikki can add them as taken on time. Your supplies stay as they are.',
              ),
          'titrationSteps' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'Titration, ${count} step',
                other: 'Titration, ${count} steps',
              ),
          'weeksOffCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} week off',
                other: '${count} weeks off',
              ),
          'weeksOnCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} week on',
                other: '${count} weeks on',
              ),
          'overdueReview' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'Go through ${count} dose',
                other: 'Go through ${count} doses',
              ),
          'overdueLeft' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} dose left',
                other: '${count} doses left',
              ),
          'syringeUnits' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'unit',
                other: 'units',
              ),
          'dosesToAnswerLater' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'Afterwards Nikki asks about ${count} dose.',
                other: 'Afterwards Nikki asks about ${count} doses.',
              ),
          'appLeftOut' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} value made no sense and was left out',
                other: '${count} values made no sense and were left out',
              ),
          'appSkippedDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} day could not be read and stays as it was',
                other: '${count} days could not be read and stay as they were',
              ),
          'limitPiecesValue' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'From ${count} piece left',
                other: 'From ${count} pieces left',
              ),
          'limitDaysValue' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} day before, on Home and as a reminder',
                other: '${count} days before, on Home and as a reminder',
              ),
          'siteUses' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} dose',
                other: '${count} doses',
              ),
          'portions' => ({required num count, required Object amount}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${amount} portion',
                other: '${amount} portions',
              ),
          'foodWithoutValue' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'Without 1 entry that has no value for it',
                other: 'Without ${count} entries that have no value for it',
              ),
          'averageOfDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'Average of 1 logged day',
                other: 'Average of ${count} logged days',
              ),
          'averageOfValues' => ({required num count, required Object name}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${name}, average of 1 day with a value',
                other: '${name}, average of ${count} days with a value',
              ),
          'valueOnDays' => ({required num count, required Object value}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${value} on 1 day',
                other: '${value} on ${count} days',
              ),
          'loggedDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '1 logged day',
                other: '${count} logged days',
              ),
          'mealAverage' => ({required num count, required Object kcal}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${kcal} on 1 day',
                other: '${kcal} on average, on ${count} days',
              ),
          'timesEaten' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'Once',
                other: '${count} times',
              ),
          'doseCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '1 dose',
                other: '${count} doses',
              ),
          'daysFound' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '1 day',
                other: '${count} days',
              ),
          'halfLifeMissing' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} compound without a half-life',
                other: '${count} compounds without a half-life',
              ),
          'hoursName' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'hour',
                other: 'hours',
              ),
          'daysName' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'day',
                other: 'days',
              ),
          'weeksName' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'week',
                other: 'weeks',
              ),
          'unitDoses' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'dose',
                other: 'doses',
              ),
          'unitClicks' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'click',
                other: 'clicks',
              ),
          'unitSprays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'spray',
                other: 'sprays',
              ),
          'labMoreValues' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} more value',
                other: '${count} more values',
              ),
          'countedDoses' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} dose',
                other: '${count} doses',
              ),
          'countedSchedules' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} schedule',
                other: '${count} schedules',
              ),
          'countedSupplies' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} supply kept only for them',
                other: '${count} supplies kept only for them',
              ),
          'countedSiteGroups' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} group of sites',
                other: '${count} groups of sites',
              ),
          'countedBloodTests' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} blood test',
                other: '${count} blood tests',
              ),
          'countedSymptoms' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} symptom entry',
                other: '${count} symptom entries',
              ),
          'importWhichVialHint' => (
                  {required num count, required Object days}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} dose, ${days}',
                other: '${count} doses, ${days}',
              ),
          'runOfDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} dose day',
                other: '${count} dose days in a row',
              ),
          'starsInMonth' => ({required num count, required Object month}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${month}, ${count} star',
                other: '${month}, ${count} stars',
              ),
          'deleteProgressPhotosQuestion' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'Delete your photo?',
                other: 'Delete all ${count} photos?',
              ),
          'besidesHint' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one:
                    'A photo or certificate lies beside this backup, in the folder “nikki_files”. Choose the folder the backup is in.',
                other:
                    '${count} photos and certificates lie beside this backup, in the folder “nikki_files”. Choose the folder the backup is in.',
              ),
          'filesNotRestored' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'Backup restored. One photo or certificate was not found.',
                other:
                    'Backup restored. ${count} photos and certificates were not found.',
              ),
          'dosesLeft' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} dose left',
                other: '${count} doses left',
              ),
          'weekCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} week',
                other: '${count} weeks',
              ),
          'factCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} fact',
                other: '${count} facts',
              ),
          'factCountOfParts' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} fact on its parts',
                other: '${count} facts on its parts',
              ),
          'jumpToWarnings' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} warning',
                other: '${count} warnings',
              ),
          'exampleAfterHalfLives' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: 'After ${count} half-life',
                other: 'After ${count} half-lives',
              ),
          'enteredDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} entered day',
                other: '${count} entered days',
              ),
          'monaFileEndless' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one:
                    '${count} schedule is paused or has an end. Mona knows neither, it runs on there.',
                other:
                    '${count} schedules are paused or have an end. Mona knows neither, they run on there.',
              ),
          'monaFileDosesWithoutSchedule' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} dose comes along without its schedule',
                other: '${count} doses come along without their schedule',
              ),
          'monaFileDosesWithoutSupply' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(
                count,
                one: '${count} dose comes along without its supply',
                other: '${count} doses come along without their supply',
              ),
          _ => null,
        };
  }
}
