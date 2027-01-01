///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'translations.g.dart';

// Path: <root>
class TranslationsDe extends Translations
    with BaseTranslations<AppLocale, Translations> {
  /// You can call this constructor and build your own translation instance of this locale.
  /// Constructing via the enum [AppLocale.build] is preferred.
  TranslationsDe(
      {Map<String, Node>? overrides,
      PluralResolver? cardinalResolver,
      PluralResolver? ordinalResolver,
      TranslationMetadata<AppLocale, Translations>? meta})
      : assert(overrides == null,
            'Set "translation_overrides: true" in order to enable this feature.'),
        $meta = meta ??
            TranslationMetadata(
              locale: AppLocale.de,
              overrides: overrides ?? {},
              cardinalResolver: cardinalResolver,
              ordinalResolver: ordinalResolver,
            ),
        super(
            cardinalResolver: cardinalResolver,
            ordinalResolver: ordinalResolver) {
    super.$meta.setFlatMapFunction(
        $meta.getTranslation); // copy base translations to super.$meta
    $meta.setFlatMapFunction(_flatMapFunction);
  }

  /// Metadata for the translations of <de>.
  @override
  final TranslationMetadata<AppLocale, Translations> $meta;

  /// Access flat map
  @override
  dynamic operator [](String key) =>
      $meta.getTranslation(key) ?? super.$meta.getTranslation(key);

  late final TranslationsDe _root = this; // ignore: unused_field

  @override
  TranslationsDe $copyWith(
          {TranslationMetadata<AppLocale, Translations>? meta}) =>
      TranslationsDe(meta: meta ?? this.$meta);

  // Translations
  @override
  String get appTitle => 'Nikki';
  @override
  String get nav_home => 'Nikki';
  @override
  String get nav_intakes => 'Einnahmen';
  @override
  String get nav_levels => 'Werte';
  @override
  String get nav_supplies => 'Vorräte';
  @override
  String get takeAnIntake => 'Eine Einnahme erfassen';
  @override
  String get addAnItem => 'Eintrag hinzufügen';
  @override
  String get empty_home =>
      'Beginne, indem du einen Zeitplan in den Einstellungen erstellst';
  @override
  String get allDone => 'Alles erledigt!';
  @override
  String get noIntakesDue => 'Heute sind keine Einnahmen fällig';
  @override
  String get upcoming => 'Bevorstehend';
  @override
  String get taken => 'Genommen';
  @override
  String get yesterday => 'gestern';
  @override
  String get tomorrow => 'morgen';
  @override
  String get lastTaken => 'Zuletzt genommen';
  @override
  String get neverTakenYet => 'Noch nie genommen';
  @override
  String get scheduleFrequencyDaily => 'Täglich';
  @override
  String get scheduleFrequencyInterval => 'Intervall';
  @override
  String get scheduleFrequencyWeekly => 'Wöchentlich';
  @override
  String get newUpdateAvailable => 'Ein neues Update ist verfügbar!';
  @override
  String get goToSettings => 'Zu den Einstellungen';
  @override
  String get settingsTitle => 'Einstellungen';
  @override
  String get notifications => 'Benachrichtigungen';
  @override
  String get schedulesAndNotifications => 'Zeitpläne und Benachrichtigungen';
  @override
  String get general => 'Allgemein';
  @override
  String get schedules => 'Zeitpläne';
  @override
  String get noSchedules => 'Keine Zeitpläne';
  @override
  String get language => 'Sprache';
  @override
  String get languageFollowDevice => 'Gerätesprache verwenden';
  @override
  String get enableNotifications => 'Benachrichtigungen aktivieren';
  @override
  String get enableNotificationsDescription => 'Erinnerungen senden';
  @override
  String get notificationsDisabledTitle =>
      'Benachrichtigungen sind deaktiviert';
  @override
  String get clickToOpenSettings => 'Tippe, um die Einstellungen zu öffnen';
  @override
  String get exactRemindersDisabled =>
      'Exakte Erinnerungszeiten sind deaktiviert';
  @override
  String get remindersDelayed =>
      'Erinnerungen können sich leicht verzögern. Tippe, um die Einstellungen zu öffnen.';
  @override
  String get autoUpdate => 'Automatische Updates';
  @override
  String get autoUpdateDescription =>
      'Beim Start der App automatisch nach Updates suchen';
  @override
  String get checkForUpdates => 'Nach Updates suchen';
  @override
  String get checkForUpdatesDescription =>
      'Manuell nach der neuesten Version suchen\nDies stellt eine Internetverbindung her\n(Es werden keine Daten gesendet)';
  @override
  String appVersion({required Object version}) =>
      'Nikki ${version}, eine veränderte Fassung von Mona';
  @override
  String exportFailed({required Object error}) =>
      'Export fehlgeschlagen: ${error}';
  @override
  String get importDataTitle => 'Daten importieren';
  @override
  String get importDataSubtitle =>
      'Daten aus einer JSON-Sicherung wiederherstellen';
  @override
  String get importDataOverwriteWarning =>
      'Dadurch werden alle aktuellen Daten durch das Backup überschrieben. Diese Aktion kann nicht rückgängig gemacht werden. Möchtest du fortfahren?';
  @override
  String get importConfirm => 'Importieren';
  @override
  String get importSuccessfulTitle => 'Import erfolgreich';
  @override
  String get importRestartRequired =>
      'Bitte starte die App neu, um die wiederhergestellten Daten zu übernehmen.';
  @override
  String get closeApp => 'App schließen';
  @override
  String importFailed({required Object error}) =>
      'Import fehlgeschlagen: ${error}';
  @override
  String get updates => 'Aktualisierungen';
  @override
  String get dataManagement => 'Datenverwaltung';
  @override
  String get exportDataTitle => 'Daten exportieren';
  @override
  String get exportDataSubtitle => 'Daten in einer JSON-Datei speichern';
  @override
  String get units => 'Einheiten';
  @override
  String get updateNoCompatibleApk =>
      'Keine kompatible Aktualisierung für dein Gerät gefunden.';
  @override
  String get updateAppUpToDate => 'Deine App ist auf dem neuesten Stand!';
  @override
  String get updateCheckNetworkError =>
      'Aktualisierungen konnten gerade nicht geprüft werden.';
  @override
  String get updateDialogTitle => 'Aktualisierung verfügbar';
  @override
  String updateDialogBody({required Object latest, required Object current}) =>
      'Version ${latest} ist verfügbar! (Aktuell: ${current})\n\nEine mit deinem Gerät kompatible Aktualisierung kann installiert werden.';
  @override
  String get updateDownloadAndInstall => 'Herunterladen & installieren';
  @override
  String get updateInstallPermissionRequired =>
      'Zum Installieren von Aktualisierungen ist eine Berechtigung erforderlich.';
  @override
  String get updateDownloadingTitle => 'Aktualisierung wird heruntergeladen …';
  @override
  String updateFailedOpenInstaller({required Object message}) =>
      'Installer konnte nicht geöffnet werden: ${message}';
  @override
  String get updateDownloadFailed =>
      'Download fehlgeschlagen. Bitte prüfe deine Verbindung.';
  @override
  String notificationMedicationReminderTitle({required Object scheduleName}) =>
      'Zeit, ${scheduleName} einzunehmen';
  @override
  String notificationMedicationReminderBodyDate({required Object date}) =>
      'Geplant für den ${date}';
  @override
  String notificationMedicationReminderBodyTime({required Object time}) =>
      'Geplant für ${time}';
  @override
  String notificationMedicationReminderBodyWeekday({required Object weekday}) =>
      'Geplant für ${weekday}';
  @override
  String get addSchedule => 'Zeitplan hinzufügen';
  @override
  String get addScheduleToGetStarted =>
      'Füge einen Zeitplan hinzu, um zu beginnen.';
  @override
  String get newSchedule => 'Neuer Zeitplan';
  @override
  String get every => 'Alle';
  @override
  String get days => 'Tage';
  @override
  String get startDate => 'Startdatum';
  @override
  String get pickATime => 'Uhrzeit auswählen';
  @override
  String get addIntakeTime => 'Uhrzeit hinzufügen';
  @override
  String get editScheduleInfo => 'Zeitplaninformation bearbeiten';
  @override
  String get scheduling => 'Zeitplanung';
  @override
  String get editSchedule => 'Zeitplan bearbeiten';
  @override
  String deleteSchedule({required Object name}) => '${name} löschen?';
  @override
  String get addNotification => 'Benachrichtigung hinzufügen';
  @override
  String get empty_intakes => 'Erfasste Einnahmen werden hier angezeigt';
  @override
  String get chooseSchedule => 'Zeitplan auswählen';
  @override
  String get addSchedulesFirst => 'Erstelle zuerst Zeitpläne.';
  @override
  String get editIntake => 'Einnahme bearbeiten';
  @override
  String get date => 'Datum';
  @override
  String get amount => 'Menge';
  @override
  String get takenAmount => 'Eingenommene Menge';
  @override
  String get wastedAmount => 'Verworfene Menge';
  @override
  String get none => 'Keine';
  @override
  String get supplyItem => 'Vorratselement';
  @override
  String get injectionSide => 'Injektionsseite';
  @override
  String get deleteIntake => 'Diese Einnahme löschen?';
  @override
  String takeMedication({required Object scheduleName}) =>
      '${scheduleName} einnehmen';
  @override
  String get takeIntake => 'Einnahme erfassen';
  @override
  String get intakeRecorded => 'Einnahme erfasst';
  @override
  String get deadSpace => 'Totraum';
  @override
  String get notes => 'Notizen';
  @override
  String get microliters => 'μL';
  @override
  String get milliliters => 'mL';
  @override
  String get bloodTestsTitle => 'Bluttests';
  @override
  String get empty_blood_tests =>
      'Erfasste Bluttests werden hier angezeigt. Starte mit der Schaltfläche „Hinzufügen“!';
  @override
  String get addBloodTest => 'Bluttest hinzufügen';
  @override
  String get editBloodTest => 'Bluttest bearbeiten';
  @override
  String get newBloodTest => 'Neuer Bluttest';
  @override
  String get deleteBloodTest => 'Diesen Bluttest löschen?';
  @override
  String get estradiolLevelLabel => 'Östradiolspiegel';
  @override
  String get testosteroneLevelLabel => 'Testosteronspiegel';
  @override
  String get bloodTestDateLabel => 'Testdatum';
  @override
  String chartNowConcentration({required Object value}) => 'Jetzt ${value}';
  @override
  String chartBloodTestLevelTooltip(
          {required Object date, required Object level}) =>
      '${date}: ${level}';
  @override
  String chartLevelTooltip({required Object date, required Object level}) =>
      '${date}: ${level}';
  @override
  String get empty_supplies =>
      'Keine Vorräte. Füge einen Eintrag hinzu, um zu beginnen.';
  @override
  String get newItem => 'Neuer Eintrag';
  @override
  String get adminRoute => 'Anwendungsart';
  @override
  String get totalAmount => 'Gesamtmenge';
  @override
  String get concentration => 'Konzentration';
  @override
  String get editItem => 'Eintrag bearbeiten';
  @override
  String get usedAmount => 'Verwendete Menge';
  @override
  String deleteItem({required Object name}) => '${name} löschen?';
  @override
  String get supplyType => 'Typ';
  @override
  String get syringe => 'Spritzen';
  @override
  String get wipe => 'Tupfer';
  @override
  String get needle => 'Nadeln';
  @override
  String get gloves => 'Handschuhe';
  @override
  String get bandage => 'Pflaster';
  @override
  String get add => 'Hinzufügen';
  @override
  String get save => 'Speichern';
  @override
  String get cancel => 'Abbrechen';
  @override
  String get next => 'Weiter';
  @override
  String get delete => 'Löschen';
  @override
  String get deleteElement => 'Diesen Eintrag löschen?';
  @override
  String get irreversibleAction =>
      'Diese Aktion kann nicht rückgängig gemacht werden.';
  @override
  String get name => 'Name';
  @override
  String get molecule => 'Wirkstoff';
  @override
  String get ester => 'Ester';
  @override
  String get estradiol => 'Estradiol';
  @override
  String get progesterone => 'Progesteron';
  @override
  String get testosterone => 'Testosteron';
  @override
  String get nandrolone => 'Nandrolon';
  @override
  String get dihydrotestosterone => 'Dihydrotestosteron';
  @override
  String get spironolactone => 'Spironolacton';
  @override
  String get cyproteroneAcetate => 'Cyproteronacetat';
  @override
  String get leuprorelinAcetate => 'Leuprorelinacetat';
  @override
  String get bicalutamide => 'Bicalutamid';
  @override
  String get decapeptyl => 'Decapeptyl';
  @override
  String get raloxifene => 'Raloxifen';
  @override
  String get tamoxifen => 'Tamoxifen';
  @override
  String get finasteride => 'Finasterid';
  @override
  String get dutasteride => 'Dutasterid';
  @override
  String get minoxidil => 'Minoxidil';
  @override
  String get pioglitazone => 'Pioglitazon';
  @override
  String get enanthate => 'Enanthat';
  @override
  String get valerate => 'Valerat';
  @override
  String get cypionate => 'Cypionat';
  @override
  String get undecylate => 'Undecylat';
  @override
  String get benzoate => 'Benzoat';
  @override
  String get cypionateSuspension => 'Cypionat-Suspension';
  @override
  String get medicationEstradiolEnanthate => 'Estradiolenantat';
  @override
  String get medicationEstradiolValerate => 'Estradiolvalerat';
  @override
  String get medicationEstradiolCypionate => 'Estradiolcypionat';
  @override
  String get medicationEstradiolUndecylate => 'Estradiolundecylat';
  @override
  String get medicationEstradiolBenzoate => 'Estradiolbenzoat';
  @override
  String get medicationEstradiolCypionateSuspension =>
      'Estradiolcypionat-Suspension';
  @override
  String get medicationTestosteroneEnanthate => 'Testosteronenantat';
  @override
  String get medicationTestosteroneValerate => 'Testosteronvalerat';
  @override
  String get medicationTestosteroneCypionate => 'Testosteroncypionat';
  @override
  String get medicationTestosteroneUndecylate => 'Testosteronundecanoat';
  @override
  String get medicationTestosteroneBenzoate => 'Testosteronbenzoat';
  @override
  String get medicationTestosteroneCypionateSuspension =>
      'Testosteroncypionat-Suspension';
  @override
  String get injection => 'Injektion';
  @override
  String get oral => 'Oral';
  @override
  String get sublingual => 'Sublingual';
  @override
  String get patch => 'Pflaster';
  @override
  String get gel => 'Gel';
  @override
  String get implant => 'Implantat';
  @override
  String get suppository => 'Zäpfchen';
  @override
  String get transdermalSpray => 'Transdermales Spray';
  @override
  String get transdermalDrops => 'Transdermale Tropfen';
  @override
  String get unitMilligram => 'mg';
  @override
  String get unitPgPerMl => 'pg/mL';
  @override
  String get unitPmolPerL => 'pmol/L';
  @override
  String get unitNgPerDl => 'ng/dL';
  @override
  String get unitNmolPerL => 'nmol/L';
  @override
  String get injectionSideLeft => 'Links';
  @override
  String get injectionSideRight => 'Rechts';
  @override
  String get placementLeft => 'Linke Seite';
  @override
  String get placementRight => 'Rechte Seite';
  @override
  String get requiredField => 'Pflichtfeld';
  @override
  String get mustBePositiveNumber => 'Muss eine positive Zahl sein';
  @override
  String get invalidTotalAmount => 'Ungültige Gesamtmenge';
  @override
  String get cannotExceedTotalCapacity =>
      'Darf die Gesamtkapazität nicht überschreiten';
  @override
  String get allItemsFilter => 'Alle';
  @override
  String get medicationItemsFilter => 'Medikamente';
  @override
  String get genericItems => 'Verbrauchsmaterialien';
  @override
  String get medicationItemType => 'Medikament';
  @override
  String get genericItemType => 'Verbrauchsmaterial';
  @override
  String get medicalSettings => 'Medizinische Einstellungen';
  @override
  String get theme => 'Design';
  @override
  String get themeVariant => 'Variante';
  @override
  String get themeContrast => 'Kontrast';
  @override
  String get themeContrastStandard => 'Standard';
  @override
  String get themeContrastHigh => 'Hoch';
  @override
  String get themeGenerate => 'Generieren';
  @override
  String get themeContrastMedium => 'Mittel';
  @override
  String get themeCustomizeColors => 'App-Farben anpassen';
  @override
  String get customThemeEnabled => 'Eigenes Design';
  @override
  String get placementLeftThigh => 'Linker Oberschenkel';
  @override
  String get placementRightThigh => 'Rechter Oberschenkel';
  @override
  String get placementLeftArm => 'Linker Arm';
  @override
  String get placementRightArm => 'Rechter Arm';
  @override
  String get placementLeftAbdomen => 'Linker Bauch';
  @override
  String get placementRightAbdomen => 'Rechter Bauch';
  @override
  String get addApplicationSite => 'Stelle hinzufügen';
  @override
  String get customSiteLabel => 'Eigener Stellenname';
  @override
  String get noApplicationSitesYet => 'Noch keine Stellen';
  @override
  String get addSiteToGetStarted => 'Füge eine Stelle hinzu, um zu beginnen.';
  @override
  String get placementLeftButtock => 'Linkes Gesäß';
  @override
  String get placementRightButtock => 'Rechtes Gesäß';
  @override
  String get scheduleFrequencyMonthly => 'Monatlich';
  @override
  String get anchorToLastIntake => 'Anhand der letzten Einnahme neu berechnen';
  @override
  String get anchorToLastIntakeDescription =>
      'Plant die nächste Einnahme ein volles Intervall nach der letzten Einnahme';
  @override
  String get dayOfMonth => 'Tag des Monats';
  @override
  String get months => 'Monate';
  @override
  String get HrtCounter => 'Zeit auf HET';
  @override
  String get HrtCounterDescription =>
      'Zeigt, wie lange du schon HET nimmst, sowie die Gesamtzahl deiner Einnahmen';
  @override
  String get hrtWidgetPlaceholder =>
      'Öffne Nikki, um deine erste Einnahme zu erfassen';
  @override
  String get hrtWidgetPreviewSample => 'Seit 8 Monaten auf HET';
  @override
  String get hrtWidgetPreviewIntakeSample => '16 Einnahmen erfasst';
  @override
  String get startOfDay => 'Tagesbeginn';
  @override
  String startOfDayDescription({required Object time}) =>
      'Zeit vor ${time} zählt zum vorherigen Tag';
  @override
  String get chooseItem => 'Eintrag auswählen';
  @override
  String get noItemsToAdd => 'Keine Einträge verfügbar';
  @override
  String dosePerUnitLabel({required Object unit}) => 'Dosis pro ${unit}';
  @override
  String get applicationSitesDescription =>
      'Verwalte die Stellen, zwischen denen du wechselst';
  @override
  String get placementSuggestionPerScheduleTitle => 'Zeitpläne einzeln';
  @override
  String get placementSuggestionPerScheduleDescription =>
      'Nächste Stelle nur anhand der Historie dieses Zeitplans vorschlagen. Bei Zeitplänen mit Gruppe zählt immer jede Dosis.';
  @override
  String get mustBeBetween1And28 => 'Muss zwischen 1 und 28 liegen';
  @override
  String get asNeeded => 'Nach Bedarf';
  @override
  String get scheduleFrequencyDailyDescription =>
      'Täglich, zu bestimmten Zeiten';
  @override
  String get scheduleFrequencyIntervalDescription => 'Alle paar Tage';
  @override
  String get scheduleFrequencyWeeklyDescription => 'Bestimmte Tage der Woche';
  @override
  String get scheduleFrequencyMonthlyDescription => 'Jeden Monat am selben Tag';
  @override
  String get scheduleFrequencyAsNeeded => 'Nach Bedarf';
  @override
  String get empty_levels =>
      'Trage eine Blutuntersuchung oder Estradiol-Injektion ein, um loszulegen';
  @override
  String get estradiolLevelsTitle => 'Estradiol-Werte';
  @override
  String get unitNgPerMl => 'ng/mL';
  @override
  String get scheduleFrequencyAsNeededDescription =>
      'Kein festgelegter Zeitplan';
  @override
  String get getInvolved => 'Mach mit';
  @override
  String get reportBug => 'Melde Fehler';
  @override
  String get reportBugDescription => 'Öffne einen Fehler auf GitHub';
  @override
  String get translateApp => 'Die App übersetzen';
  @override
  String get translateAppDescription => 'Hilf Mona auf Weblate zu Übersetzen';
  @override
  String get missingTranslation => 'Fehlt eine Übersetzung?';
  @override
  String get donate => 'Spenden';
  @override
  String get donateDescription => 'Mona auf Ko-fi unterstützen';
  @override
  String get backupSaved => 'Backup gespeichert';
  @override
  String get secretSettings => 'Geheime Einstellungen';
  @override
  String get slimeMode => 'Schleim-Modus';
  @override
  String get injectionType => 'Injektionstyp';
  @override
  String get intramuscular => 'Intramuskulär';
  @override
  String get subcutaneous => 'Subkutan';
  @override
  String get week => 'W';
  @override
  String get twoWeeks => '2 W';
  @override
  String get threeMonths => '3 M';
  @override
  String get sixMonths => '6 M';
  @override
  String get month => 'M';
  @override
  String get year => 'J';
  @override
  String get unitMicrogramPerDay => 'µg/Tag';
  @override
  String get unitNgPerL => 'ng/L';
  @override
  String get unitMicrogramPerL => 'µg/L';
  @override
  String get valueComparisonEqual => 'Ist gleich';
  @override
  String get valueComparisonBelow => 'Kleiner oder gleich';
  @override
  String get valueComparisonAbove => 'Größer oder gleich';
  @override
  String get applicationSites => 'Anwendungsstellen';
  @override
  String get applicationSitesInstructions =>
      'Verwalte die Stellen, zwischen denen du wechselst. Stellen werden basierend auf deinen vorherigen Einnahmen vorgeschlagen. Gedrückt halten zum Umsortieren.';
  @override
  String mustBeAtMost({required Object max}) => 'Darf maximal ${max} sein';
  @override
  String get deliveryForm => 'Anwendungsform';
  @override
  String get deliveryFormPump => 'Pumpe';
  @override
  String get deliveryFormSachet => 'Beutel';
  @override
  String get deliveryFormGram => 'Tube';
  @override
  String get backUp => 'Backup erstellen';
  @override
  String get backUpDescription =>
      'Dein ganzes Tagebuch in einer Datei speichern';
  @override
  String backupDamaged({required Object error}) =>
      'Die Datei ist beschädigt: ${error}';
  @override
  String get curveCalibration =>
      'Nikki passt die Kurve an die Blutwerte an, die du einträgst.';
  @override
  String get curveCalibrationOff =>
      'Die Kalibrierung ist aus. Schalte sie in den Einstellungen ein, dann passt Nikki die Kurve an die Blutwerte an, die du einträgst.';
  @override
  String get curveEstimate =>
      'Schätzung. Modell von WHSAH, Injektionswerte für Mona erstellt';
  @override
  String get dailyBackup => 'Tägliches Backup';
  @override
  String get dailyBackupChooseFolder => 'Ordner auswählen';
  @override
  String get dailyBackupFailed => 'Das tägliche Backup ist fehlgeschlagen';
  @override
  String dailyBackupFailedHint({required Object folder}) =>
      'Nikki kann nicht in „${folder}“ speichern. Tippe hier, um den Ordner neu auszuwählen.';
  @override
  String get dailyBackupHint =>
      'Einmal am Tag, wenn du Nikki öffnest, speichert die App dein Tagebuch in einem Ordner deiner Wahl. Die letzten sieben Backups bleiben. Fotos und Zertifikate liegen daneben in „nikki_files“, jedes nur einmal.\n\nWer diese Dateien bekommt, kann dein ganzes Tagebuch lesen.';
  @override
  String get dailyBackupOff =>
      'In einen Ordner deiner Wahl, wenn du Nikki öffnest';
  @override
  String dailyBackupOn({required Object folder, required Object date}) =>
      'In „${folder}“, zuletzt am ${date}';
  @override
  String dailyBackupSaving({required Object folder}) =>
      'Speichert in „${folder}“…';
  @override
  String dailyBackupWaiting({required Object folder}) =>
      'In „${folder}“, noch kein Backup';
  @override
  String get facts => 'Fakten und Quellen';
  @override
  String get factsDescription => 'Alles, was Nikki behauptet, mit Quelle';
  @override
  String get factsNoMatch => 'Kein Eintrag passt';
  @override
  String get factsOtherStudies => 'Andere Studien fanden etwas anderes';
  @override
  String get factsSearch => 'Suchen';
  @override
  String get hrtStartDate => 'Beginn der HET';
  @override
  String get hrtStartDateDefault => 'Datum deiner ersten Einnahme';
  @override
  String get importChanged => 'Anders in der Datei';
  @override
  String get importChangedHint =>
      'Nur was du ankreuzt, ersetzt den Eintrag in Nikki.';
  @override
  String get importDeleted =>
      'In Nikki gelöscht. Kreuze es an, um es zurückzuholen.';
  @override
  String get importFromApp => 'Aus einer anderen App importieren';
  @override
  String get importFromAppDescription =>
      'Fügt ein Backup von Mona, den Export von Peptide Tracker, eine Messwerte-CSV oder die Dateien von mifit-exporter und yazio-exporter zu deinem Tagebuch hinzu';
  @override
  String get importIsNikkiBackup =>
      'Das ist ein Backup von Nikki. Nimm dafür „Wiederherstellen“.';
  @override
  String get importMissing => 'Fehlt in der Datei';
  @override
  String get importNew => 'Neu';
  @override
  String get importNewerMona =>
      'Dieses Backup kommt aus einer neueren Version von Mona. Aktualisiere zuerst Nikki.';
  @override
  String get importNothingNew => 'Alles aus dieser Datei ist schon in Nikki.';
  @override
  String get importOlderMona =>
      'Dieses Backup ist zu alt. Aktualisiere Mona, öffne die App einmal und exportiere noch mal.';
  @override
  String importSavedAt({required Object date}) => 'Gespeichert am ${date}';
  @override
  String get importSettingsSaved => 'Einstellungen gespeichert';
  @override
  String get importUnknown => 'Wird nicht importiert';
  @override
  String get importUnknownHint => 'Diese Teile der Datei kennt Nikki nicht.';
  @override
  String get importUnreadable =>
      'Diese Datei kann Nikki nicht lesen. Nikki liest Backups von Mona, den JSON-Export von Peptide Tracker, Messwerte-CSV-Dateien und die CSV- und Zip-Dateien von mifit-exporter und yazio-exporter.';
  @override
  String openSource({required Object source}) => '${source} öffnen';
  @override
  String quoteCheckedByHand({required Object date}) =>
      'Zitat von Hand geprüft, ${date}';
  @override
  String quoteCompared({required Object service, required Object date}) =>
      'Zitat mit ${service} verglichen, ${date}';
  @override
  String get restore => 'Wiederherstellen';
  @override
  String get restoreDescription => 'Zu einem Backup von Nikki zurückkehren';
  @override
  String get restoreDone => 'Backup wiederhergestellt';
  @override
  String restoreFailed({required Object error}) =>
      'Nichts wurde wiederhergestellt. ${error}';
  @override
  String get restoreIsMonaBackup =>
      'Das ist ein Backup von Mona. Nimm dafür „Aus einer anderen App importieren“.';
  @override
  String get restoreNewerNikki =>
      'Dieses Backup kommt aus einer neueren Version von Nikki. Aktualisiere zuerst Nikki.';
  @override
  String get restoreNoBackup => 'Diese Datei ist kein Backup von Nikki.';
  @override
  String get restoreQuestion => 'Tagebuch ersetzen?';
  @override
  String restoreWarning({required Object date}) =>
      'Das Backup vom ${date} ersetzt alles in Nikki. Das lässt sich nicht rückgängig machen.';
  @override
  String sourceCommunityModel({required Object name}) =>
      'Community-Modell, ${name}';
  @override
  String sourceGuideline({required Object name}) => 'Leitlinie, ${name}';
  @override
  String sourceMedicineLabel({required Object name}) =>
      'Fachinformation, ${name}';
  @override
  String sourceReport({required Object name}) => 'Bericht, ${name}';
  @override
  String get sourceReview => 'Übersichtsarbeit';
  @override
  String sourceReviewOf({required Object who}) => 'Übersichtsarbeit, ${who}';
  @override
  String sourceStudy({required Object who}) => 'Studie, ${who}';
  @override
  String allFactsOn({required Object name}) => 'Alle Fakten zu ${name}';
  @override
  String get allFactsOnIngredients => 'Alle Fakten zu den Bestandteilen';
  @override
  String get unitMicrogram => 'µg';
  @override
  String get unitIu => 'IE';
  @override
  String get mealTiming => 'Zu Mahlzeiten';
  @override
  String get mealBefore => 'Vor dem Essen';
  @override
  String get mealWith => 'Zum Essen';
  @override
  String get mealAfter => 'Nach dem Essen';
  @override
  String get mealIndependent => 'Unabhängig vom Essen';
  @override
  String get justTaken => 'Eben genommen';
  @override
  String enterAsTaken({required Object name}) =>
      '${name} als genommen eintragen';
  @override
  String existingIntakeNotice({required Object time}) =>
      'Du hast schon eine um ${time} eingetragen';
  @override
  String takenAt({required Object name, required Object time}) =>
      '${name} um ${time} genommen';
  @override
  String get undo => 'Rückgängig';
  @override
  String get filterAll => 'Alle';
  @override
  String get compounds => 'Wirkstoffe';
  @override
  String get compoundsDescription =>
      'Eigene Wirkstoffe, Mischungen und Kombi-Tabletten';
  @override
  String get chooseCompound => 'Wirkstoff wählen';
  @override
  String get searchCompounds => 'Wirkstoffe suchen';
  @override
  String get addCompound => 'Wirkstoff hinzufügen';
  @override
  String get newCompound => 'Neuer Wirkstoff';
  @override
  String get editCompound => 'Wirkstoff bearbeiten';
  @override
  String get newMultiNutrientTablet => 'Neue Kombi-Tablette';
  @override
  String get editMultiNutrientTablet => 'Kombi-Tablette bearbeiten';
  @override
  String get addAnotherIngredient => 'Weiteren Bestandteil hinzufügen';
  @override
  String get extraIngredients => 'Weitere Bestandteile';
  @override
  String deleteCompound({required Object name}) => '${name} löschen?';
  @override
  String get compoundInUse =>
      'Wird in einem Plan, einer Einnahme, einem Vorrat, einer Tablette, einer Mischung oder einem Symptom genutzt';
  @override
  String get compoundDuplicate =>
      'Ein Wirkstoff mit diesem Namen existiert schon';
  @override
  String get compoundCategoryHormones => 'Hormone';
  @override
  String get compoundCategoryVitamins => 'Vitamine';
  @override
  String get compoundCategoryMedicines => 'Medikamente';
  @override
  String get compoundCategoryLibrary => 'Peptide & mehr';
  @override
  String get compoundCategoryCustom => 'Eigene';
  @override
  String get compoundSynonyms => 'Synonyme';
  @override
  String get compoundSynonymsHint => 'mit Komma getrennt';
  @override
  String get compoundUnit => 'Einheit';
  @override
  String get halfLife => 'Halbwertszeit';
  @override
  String get unitHours => 'Std.';
  @override
  String get noOwnCompounds => 'Noch keine eigenen Wirkstoffe.';
  @override
  String addByName({required Object name}) => '„${name}“ hinzufügen';
  @override
  String get compoundVitaminD3 => 'Vitamin D3';
  @override
  String get compoundVitaminA => 'Vitamin A';
  @override
  String get compoundBetaCarotene => 'Beta-Carotin';
  @override
  String get compoundVitaminB1 => 'Vitamin B1';
  @override
  String get compoundVitaminB2 => 'Vitamin B2';
  @override
  String get compoundVitaminB3 => 'Vitamin B3';
  @override
  String get compoundVitaminB6 => 'Vitamin B6';
  @override
  String get compoundBiotin => 'Biotin';
  @override
  String get compoundFolate => 'Folat';
  @override
  String get compoundVitaminB12 => 'Vitamin B12';
  @override
  String get compoundPantothenicAcid => 'Pantothensäure';
  @override
  String get compoundVitaminC => 'Vitamin C';
  @override
  String get compoundVitaminE => 'Vitamin E';
  @override
  String get compoundVitaminK1 => 'Vitamin K1';
  @override
  String get compoundVitaminK2 => 'Vitamin K2';
  @override
  String get compoundIron => 'Eisen';
  @override
  String get compoundCalcium => 'Calcium';
  @override
  String get compoundMagnesium => 'Magnesium';
  @override
  String get compoundZinc => 'Zink';
  @override
  String get compoundCopper => 'Kupfer';
  @override
  String get compoundSelenium => 'Selen';
  @override
  String get compoundPotassium => 'Kalium';
  @override
  String get compoundChloride => 'Chlorid';
  @override
  String get compoundPhosphorus => 'Phosphor';
  @override
  String get compoundManganese => 'Mangan';
  @override
  String get compoundFluoride => 'Fluorid';
  @override
  String get compoundChromium => 'Chrom';
  @override
  String get compoundMolybdenum => 'Molybdän';
  @override
  String get compoundIodine => 'Jod';
  @override
  String get compoundOmega3 => 'Omega-3';
  @override
  String get compoundMultivitamin => 'Multivitamin (A–Z)';
  @override
  String get compoundIsotretinoin => 'Isotretinoin';
  @override
  String get compoundWarfarin => 'Warfarin';
  @override
  String get compoundMetformin => 'Metformin';
  @override
  String get compoundLevothyroxine => 'Levothyroxin';
  @override
  String get compoundCiprofloxacin => 'Ciprofloxacin';
  @override
  String get compoundDoxycycline => 'Doxycyclin';
  @override
  String get compoundEthinylEstradiol => 'Ethinylestradiol';
  @override
  String get compoundLevonorgestrel => 'Levonorgestrel';
  @override
  String get compoundNorgestimate => 'Norgestimat';
  @override
  String get compoundGlimepiride => 'Glimepirid';
  @override
  String get compoundGlipizide => 'Glipizid';
  @override
  String get compoundGliclazide => 'Gliclazid';
  @override
  String get compoundGlibenclamide => 'Glibenclamid';
  @override
  String get addBlock => 'Block hinzufügen';
  @override
  String get addPastDoses => 'Als genommen eintragen';
  @override
  String get addStep => 'Schritt hinzufügen';
  @override
  String get amountIsInSteps => 'Die Mengen stehen in den Schritten.';
  @override
  String blockNumber({required Object number}) => 'Block ${number}';
  @override
  String get blocksClash =>
      'Zwei Blöcke haben denselben Tag und dieselbe Uhrzeit.';
  @override
  String get breaks => 'Mit Pausen';
  @override
  String get breaksDescription =>
      'Erst Wochen mit Einnahme, dann Wochen Pause, ab dem Startdatum gezählt';
  @override
  String get bringBackSchedule => 'Zurückholen';
  @override
  String get bringBackScheduleDescription =>
      'Der Zeitplan kommt pausiert zurück.';
  @override
  String get comingDoses => 'Nächste Einnahmen';
  @override
  String get daysOff => 'Tage Pause';
  @override
  String get daysOn => 'Tage mit Einnahme';
  @override
  String get draw => 'Aufziehen';
  @override
  String drawAmount({required Object draw}) => '${draw} aufziehen';
  @override
  String get drawHint =>
      'Zum Beispiel 50 Einheiten. Nikki zeigt es so, wie du es eintippst.';
  @override
  String emptyMeansAmount({required Object amount}) => 'Leer heißt ${amount}';
  @override
  String get endDate => 'Enddatum';
  @override
  String get endDateOpen => 'Offen';
  @override
  String endDatePassed({required Object date}) => 'Enddatum war am ${date}';
  @override
  String get endSchedule => 'Beenden';
  @override
  String get endScheduleDescription =>
      'Keine Einnahmen und Erinnerungen mehr. Du kannst den Zeitplan später zurückholen.';
  @override
  String endedOn({required Object date}) => 'Beendet am ${date}';
  @override
  String endsOn({required Object date}) => 'Bis ${date}';
  @override
  String get firstStepInWeekOne => 'Der erste Schritt beginnt in Woche 1.';
  @override
  String fromWeek({required Object week}) => 'Ab Woche ${week}';
  @override
  String get noComingDoses => 'Keine Einnahme steht an.';
  @override
  String get noPastDoses => 'Nein';
  @override
  String get pastDosesQuestion => 'Vergangene Einnahmen eintragen?';
  @override
  String get pauseSchedule => 'Pausieren';
  @override
  String get pauseScheduleDescription =>
      'Keine Einnahmen und Erinnerungen, bis du fortsetzt.';
  @override
  String pausedSince({required Object date}) => 'Pausiert seit ${date}';
  @override
  String phaseStarts({required Object date, required Object phase}) =>
      'Ab ${date}: ${phase}';
  @override
  String get realignSchedule => 'Neu ausrichten';
  @override
  String get realignScheduleDescription =>
      'Wähle den Tag, ab dem der Zeitplan zählt. Vergangene Tage bleiben, wie sie waren.';
  @override
  String get reason => 'Grund';
  @override
  String get reminderOnly => 'Nur erinnern';
  @override
  String get reminderOnlyDescription => 'Ohne Mengen und Vorrat';
  @override
  String get resumeSchedule => 'Fortsetzen';
  @override
  String get resumeScheduleDescription =>
      'Einnahmen und Erinnerungen gehen ab heute weiter.';
  @override
  String get scheduleChanged => 'Zeitplan geändert';
  @override
  String get scheduleChanges => 'Änderungen';
  @override
  String get scheduleFrequencyBlocks => 'Wochentag-Blöcke';
  @override
  String get scheduleFrequencyBlocksDescription =>
      'Wochentage mit eigenen Zeiten und Mengen';
  @override
  String get scheduleFrequencyCycle => 'Zyklus';
  @override
  String get scheduleFrequencyCycleDescription =>
      'Tage mit Einnahme, dann Tage Pause';
  @override
  String get scheduleFrequencyTitration => 'Titration';
  @override
  String get scheduleFrequencyTitrationDescription =>
      'Eine Menge, die sich über die Wochen ändert';
  @override
  String get scheduleResumed => 'Fortgesetzt';
  @override
  String get startWeek => 'Ab Woche';
  @override
  String get startWeekTaken => 'In dieser Woche beginnt schon ein Schritt.';
  @override
  String get steps => 'Schritte';
  @override
  String get symptoms => 'Symptome';
  @override
  String get timeTaken => 'Diese Uhrzeit steht schon in der Liste.';
  @override
  String get unitWeeks => 'Wochen';
  @override
  String get weeksOff => 'Wochen Pause';
  @override
  String get weeksOn => 'Wochen mit Einnahme';
  @override
  String get endDateBeforeStart => 'Vor dem Startdatum';
  @override
  String nextDose({required Object dose}) => 'Nächste Einnahme: ${dose}';
  @override
  String get schedulePaused => 'Pausiert';
  @override
  String get scheduleEnded => 'Beendet';
  @override
  String get nav_body => 'Körper';
  @override
  String get bodyOverview => 'Übersicht';
  @override
  String get bodyTape => 'Maßband';
  @override
  String get bodyProgress => 'Fortschritt';
  @override
  String get bodyEmpty =>
      'Noch keine Körperwerte. Tippe auf +, um Gewicht oder Maßband einzutragen.';
  @override
  String get bodyAddTitle => 'Messwert eintragen';
  @override
  String get bodyAddWeight => 'Gewicht und Waage';
  @override
  String get bodyAddWeightSubtitle => 'Gewicht und optionale Waagenwerte';
  @override
  String get bodyAddTape => 'Maßband';
  @override
  String get bodyAddTapeSubtitle => 'Körperumfänge';
  @override
  String get bodyEditTape => 'Maßband bearbeiten';
  @override
  String get bodySettings => 'Körpereinstellungen';
  @override
  String get bodyHistory => 'Einträge';
  @override
  String get bodyHistoryEmpty => 'Noch keine Messwerte eingetragen.';
  @override
  String get bodyWeight => 'Gewicht';
  @override
  String get bodyTrendWeight => 'Trend-Gewicht';
  @override
  String get bodyTrendSubtitle =>
      'Über etwa 10 Tage geglättet, damit sich das tägliche Auf und Ab ausgleicht';
  @override
  String bodyLastWeighed({required Object value}) =>
      'Zuletzt gewogen: ${value}';
  @override
  String bodyBelowPeak({required Object diff}) =>
      '${diff} unter dem höchsten Gewicht';
  @override
  String get bodyDiffToTrend => 'Abstand zum Trend';
  @override
  String get bodyChange7d => 'Änderung in 7 Tagen';
  @override
  String get bodyChange30d => 'Änderung in 30 Tagen';
  @override
  String bodyAvgLast8Weeks({required Object rate}) =>
      'Schnitt der letzten 8 Wochen: ${rate} pro Woche';
  @override
  String get bodyHighestWeight => 'Höchstes Gewicht';
  @override
  String get bodyWeeksMode => 'Wochen';
  @override
  String get bodyTrendMode => 'Trend';
  @override
  String get bodyRange4w => '4 W';
  @override
  String get bodyRange12w => '12 W';
  @override
  String get bodyRange6m => '6 M';
  @override
  String get bodyRange1y => '1 J';
  @override
  String get bodyGoalWeight => 'Zielgewicht';
  @override
  String bodyGoalLegend({required Object value}) => 'Ziel ${value}';
  @override
  String bodyGoalProgress({required Object pct, required Object remaining}) =>
      '${pct} % geschafft, noch ${remaining}';
  @override
  String bodyGoalStart({required Object value}) => 'Start ${value}';
  @override
  String bodyGoalTrend({required Object value}) => 'Trend ${value}';
  @override
  String bodyGoalTarget({required Object value}) => 'Ziel ${value}';
  @override
  String get bodyHeight => 'Körpergröße';
  @override
  String get bodyHeightMissing =>
      'Trag deine Größe in den Körpereinstellungen ein, um BMI und Maßband-Körperfett zu berechnen.';
  @override
  String get bodyBmi => 'BMI';
  @override
  String get bodyBmi25 => 'BMI 25';
  @override
  String bodyBmi25Legend({required Object value}) => 'BMI 25 = ${value}';
  @override
  String get bodyScaleValues => 'Waagenwerte';
  @override
  String get bodyComposition => 'Körperzusammensetzung';
  @override
  String get bodyCompositionMass => 'Masse';
  @override
  String get bodyCompositionPercent => 'Prozent';
  @override
  String get bodyFatPct => 'Körperfett';
  @override
  String get bodyFatMass => 'Fettmasse';
  @override
  String get bodyLeanMass => 'Magermasse';
  @override
  String get bodyMuscle => 'Muskel';
  @override
  String get bodyWaterPct => 'Wasser';
  @override
  String get bodyVisceralFat => 'Viszeralfett';
  @override
  String get bodyBone => 'Knochenmasse';
  @override
  String get bodyBust => 'Brust';
  @override
  String get bodyUnderBust => 'Unterbrust';
  @override
  String get bodyWaistNavel => 'Taille am Bauchnabel';
  @override
  String get bodyWaistNavelHint => 'Am Bauchnabel (US-Navy-Formel für Männer)';
  @override
  String get bodyWaistNarrowest => 'Schmalste Taille';
  @override
  String get bodyWaistNarrowestHint =>
      'An der schmalsten Stelle (US-Navy-Formel für Frauen)';
  @override
  String get bodyWaistWho => 'Taille (WHO)';
  @override
  String get bodyWaistWhoHint =>
      'Mittig zwischen unterster Rippe und Hüftknochen (WHO-Verhältnis)';
  @override
  String get bodyHip => 'Hüfte';
  @override
  String get bodyHipHint => 'An der breitesten Stelle des Gesäßes';
  @override
  String get bodyThigh => 'Oberschenkel';
  @override
  String get bodyArm => 'Arm';
  @override
  String get bodyNeck => 'Hals';
  @override
  String get bodyNeckHint => 'Direkt unter dem Kehlkopf';
  @override
  String get bodyWhr => 'Taille-Hüft-Verhältnis';
  @override
  String get bodyWhrMissing =>
      'Trag Taille (WHO) und Hüfte ein, um das Verhältnis zu berechnen.';
  @override
  String get bodyNavyTitle => 'Körperfett per Maßband (US Navy)';
  @override
  String get bodyNavyBoth => 'Beide';
  @override
  String get bodyNavyWomen => 'Frauen';
  @override
  String get bodyNavyMen => 'Männer';
  @override
  String get bodyNavyWomenLabel => 'Frauenformel (NHRC 84-29)';
  @override
  String get bodyNavyMenLabel => 'Männerformel (NHRC 84-11)';
  @override
  String bodyNavyRange({required Object low, required Object high}) =>
      '${low}–${high} %';
  @override
  String get bodyNavyInputError =>
      'Werte außerhalb des gültigen Bereichs (0–100 %). Prüfe deine Maße.';
  @override
  String bodyNavyMissing({required Object fields}) =>
      'Dafür fehlt noch: ${fields}';
  @override
  String get bodyTapeEmpty => 'Noch keine Maßband-Einträge.';
  @override
  String get bodyPhases => 'Abnehmphasen';
  @override
  String get bodyPhasesHint => 'Verlust ab dem jeweiligen Höchstwert';
  @override
  String get bodyPhaseCurrent => 'Aktuelle Phase';
  @override
  String get bodyPhasePrevious => 'Vorherige Phase';
  @override
  String bodyPhaseSummary({required Object weeks, required Object start}) =>
      '${weeks} Wo · ab ${start}';
  @override
  String bodyPhaseRange(
          {required Object weeks,
          required Object start,
          required Object end}) =>
      '${weeks} Wo · ${start} – ${end}';
  @override
  String bodyWeekTick({required Object week}) => 'Wo ${week}';
  @override
  String get bodyMilestones => 'Meilensteine';
  @override
  String bodyMilestoneReached({required Object date}) => 'Erreicht am ${date}';
  @override
  String bodyMilestoneRemaining({required Object remaining}) =>
      'noch ${remaining}';
  @override
  String get bodyCoverage => 'Tage mit Daten pro Jahr';
  @override
  String get bodyCoverageYear => 'Jahr';
  @override
  String get bodyCoverageWeight => 'Gewicht';
  @override
  String get bodyCoverageScale => 'Waage';
  @override
  String get bodyCoverageTape => 'Maßband';
  @override
  String get bodySingleMetric => 'Einzelwert';
  @override
  String bodyChartSummary(
          {required Object title,
          required Object start,
          required Object end,
          required Object first,
          required Object last}) =>
      '${title} von ${start} bis ${end}: von ${first} auf ${last}';
  @override
  String bodyChartSingleSummary(
          {required Object title,
          required Object date,
          required Object value}) =>
      '${title} am ${date}: ${value}';
  @override
  String bodyPhasesChartSummary(
          {required Object weeks, required Object loss}) =>
      'Abnehmphasen über ${weeks} Wochen: ${loss}';
  @override
  String get bodyWeightUnit => 'Gewichtseinheit';
  @override
  String get bodyLengthUnit => 'Längeneinheit';
  @override
  String get bodyUnitKg => 'kg';
  @override
  String get bodyUnitLb => 'lb';
  @override
  String get bodyUnitCm => 'cm';
  @override
  String get bodyUnitIn => 'in';
  @override
  String get bodyMaxPercent => 'Gib eine Zahl bis 100 ein';
  @override
  String get bodyDeleteMeasurement => 'Messwert löschen?';
  @override
  String get bodyDeleteMeasurementConfirm =>
      'Dieser Eintrag wird aus deinem Tagebuch entfernt.';
  @override
  String get measurementsCsv => 'Messwerte-CSV';
  @override
  String get exportMeasurementsCsv => 'Messwerte exportieren (CSV)';
  @override
  String get exportMeasurementsCsvDescription =>
      'Gewicht, Waagenwerte und Maßband als CSV speichern';
  @override
  String get exportMeasurementsCsvEmpty => 'Keine Messwerte zum Exportieren.';
  @override
  String get exportMeasurementsCsvDone => 'Messwerte exportiert';
  @override
  String get bodyValuesTable => 'Körperwerte';
  @override
  String get bodyColumnTime => 'Zeitpunkt';
  @override
  String get bodyColumnKind => 'Art';
  @override
  String get bodyColumnValue => 'Wert';
  @override
  String get bodyColumnUnit => 'Einheit';
  @override
  String get bodyColumnSource => 'Quelle';
  @override
  String get skipDose => 'Auslassen';
  @override
  String skipDoseOf({required Object name}) => '${name} auslassen';
  @override
  String skipDoseQuestion({required Object name}) => '${name} auslassen?';
  @override
  String get reasonOptional => 'Grund (optional)';
  @override
  String get doseSkipped => 'Ausgelassen';
  @override
  String get doseMissed => 'Verpasst';
  @override
  String get doseOpen => 'Offen';
  @override
  String get dosePlanned => 'Geplant';
  @override
  String get overdue => 'Überfällig';
  @override
  String get overdueDoses => 'Überfällige Dosen';
  @override
  String get overdueReviewHint =>
      'Eine nach der anderen: genommen, ausgelassen oder verpasst';
  @override
  String get overdueNone => 'Nichts ist überfällig.';
  @override
  String get overdueLaterLeft =>
      'Was du aufgeschoben hast, wartet auf der Startseite.';
  @override
  String plannedFor({required Object date}) => 'Geplant für ${date}';
  @override
  String get decideLater => 'Später entscheiden';
  @override
  String get takenOn => 'Genommen am';
  @override
  String get fillsPlannedDose => 'Das ist die geplante Dosis';
  @override
  String get extraDoseCounts => 'Zählt für die Regelmäßigkeit';
  @override
  String get extraDoseCountsHint => 'Sie füllt keine geplante Dosis.';
  @override
  String get today => 'heute';
  @override
  String get takenAfterAllHint =>
      'Wenn du sie doch genommen hast, trag sie hier ein.';
  @override
  String get adherence => 'Regelmäßigkeit';
  @override
  String lastDays({required Object count}) => 'Letzte ${count} Tage';
  @override
  String get sinceStart => 'Seit Beginn';
  @override
  String get noPastDosesYet => 'Noch keine vergangenen Dosen';
  @override
  String get extraDose => 'Zusätzliche Dosis';
  @override
  String enteredFor({required Object date}) => 'Genommen am ${date}';
  @override
  String get doseHistory => 'Verlauf';
  @override
  String get doseCalendar => 'Kalender';
  @override
  String get enterDose => 'Dosis eintragen';
  @override
  String get enterExtraDose => 'Zusätzliche Dosis eintragen';
  @override
  String get currentStep => 'aktuell';
  @override
  String get whatIsLeft => 'Was noch da ist';
  @override
  String get calendarMonth => 'Monat';
  @override
  String get calendarList => 'Liste';
  @override
  String get schedule => 'Zeitplan';
  @override
  String get allSchedules => 'Alle Zeitpläne';
  @override
  String get previousMonth => 'Voriger Monat';
  @override
  String get nextMonth => 'Nächster Monat';
  @override
  String get noDoses => 'Keine Dosen';
  @override
  String get thisWeek => 'Diese Woche';
  @override
  String get weekStart => 'Wochenbeginn';
  @override
  String get weekStartByLanguage => 'Wie in deiner Sprache üblich';
  @override
  String ruleBefore({required Object rule}) => 'Vorher: ${rule}';
  @override
  String fromDate({required Object date}) => 'Ab ${date}';
  @override
  String endDateDropped({required Object date}) =>
      'Das Enddatum ${date} entfällt.';
  @override
  String get ownAmountsKeepUnit =>
      'Einzelne Dosen oder Schritte haben Mengen in der alten Einheit. Entferne sie zuerst unter Zeitplanung und gib sie nach dieser Änderung neu ein.';
  @override
  String get syringeNone => 'Nicht gewählt';
  @override
  String get vial => 'Vial';
  @override
  String get vialHint => 'Gebrauchs­fertig oder noch Pulver';
  @override
  String get newVial => 'Neues Vial';
  @override
  String get vialReady => 'Gebrauchsfertig';
  @override
  String get vialPowder => 'Pulver';
  @override
  String get vialByTotal => 'Gesamtmenge';
  @override
  String get vialByStrength => 'Stärke';
  @override
  String get vialAmount => 'Menge insgesamt';
  @override
  String get vialVolume => 'Flüssigkeit insgesamt';
  @override
  String get vialStrength => 'Stärke';
  @override
  String get vialCount => 'Wie viele davon';
  @override
  String get vialReserveSwitch => 'In Reserve behalten';
  @override
  String get vialReserveHint => 'Nikki schlägt es beim Eintragen nicht vor.';
  @override
  String get blend => 'Mischung';
  @override
  String get blendHint => 'Zwei bis zehn Wirkstoffe in einem Vial';
  @override
  String get blendParts => 'Wirkstoffe im Vial';
  @override
  String get blendTotalAmount => 'Zusammen';
  @override
  String get stageInUse => 'In Gebrauch';
  @override
  String get stageReserve => 'In Reserve';
  @override
  String get stageEmpty => 'Leer';
  @override
  String get stageDiscarded => 'Entsorgt';
  @override
  String get stagePowder => 'Pulver';
  @override
  String get mixingLiquid => 'Misch­flüssigkeit';
  @override
  String get mixingLiquids => 'Mischflüssigkeiten';
  @override
  String get mixingLiquidHint => 'Zum Beispiel eine Flasche BAC-Wasser';
  @override
  String get bottleVolume => 'Flüssigkeit in der vollen Flasche';
  @override
  String get bottle => 'Flasche';
  @override
  String get bottleNone => 'Keine Flasche';
  @override
  String get bottleUsed => 'Bisher verwendet';
  @override
  String get brand => 'Marke';
  @override
  String get lotNumber => 'Chargennummer';
  @override
  String get pharmacy => 'Apotheke';
  @override
  String get mixedOn => 'Gemischt am';
  @override
  String get openedOn => 'Angebrochen am';
  @override
  String get expiresOn => 'Verfällt am';
  @override
  String get discardOn => 'Entsorgen am';
  @override
  String get clearDate => 'Datum entfernen';
  @override
  String get vialDetails => 'Angaben';
  @override
  String get editDetails => 'Angaben ändern';
  @override
  String get left => 'Übrig';
  @override
  String leftOf({required Object left}) => '${left} übrig';
  @override
  String leftOfTotal({required Object total}) => 'von ${total}';
  @override
  String get mixVial => 'Mischen';
  @override
  String get mixingLiquidAdded => 'Zugegebene Flüssigkeit';
  @override
  String get anotherBottle => 'Auch aus einer anderen Flasche';
  @override
  String get removeBottle => 'Diese Flüssigkeit entfernen';
  @override
  String get mixedResult => 'Danach darin';
  @override
  String get addLiquid => 'Flüssigkeit zugeben';
  @override
  String get addLiquidHint => 'Es wird schwächer, du ziehst mehr auf.';
  @override
  String get changeLiquid => 'Flüssigkeit ändern';
  @override
  String get liquidExplanation =>
      'Fülle eins aus. Nikki rechnet die anderen zwei aus.';
  @override
  String get liquidAdded => 'Zugegeben';
  @override
  String get before => 'Vorher';
  @override
  String get after => 'Nachher';
  @override
  String get strengthChanges => 'Was sich ändert';
  @override
  String get amountStays => 'Was übrig ist';
  @override
  String get checkYourself => 'Prüf das selbst';
  @override
  String checkYourselfHint({required Object draw}) =>
      'Die Aufziehmenge hast du eingetippt: ${draw}';
  @override
  String strengthChangeNotice({required Object name}) =>
      'Das ändert auch die Stärke von ${name} jetzt.';
  @override
  String get applyChange => 'Trotzdem speichern';
  @override
  String get doseQuestions => 'Was stimmt?';
  @override
  String doseQuestion(
          {required Object date,
          required Object typed,
          required Object real}) =>
      '${date}: eingetragen mit ${typed}, es waren aber ${real}.';
  @override
  String keepDrawnAnswer({required Object draw, required Object dose}) =>
      '${draw} aufgezogen, das waren ${dose}';
  @override
  String keepDoseAnswer({required Object dose, required Object draw}) =>
      '${dose} genommen, das waren ${draw}';
  @override
  String get doseHasQuestion => 'Welche Stärke war es?';
  @override
  String get doseHasQuestionHint =>
      'Die Stärke war da eine andere. Beantworte es auf der Seite des Vorrats.';
  @override
  String get adjustVial => 'Rest anpassen';
  @override
  String get adjustVialHint => 'Etwas ging daneben, oder du hast nachgemessen';
  @override
  String get leftInVialNow => 'Jetzt noch darin';
  @override
  String get adjustmentReason => 'Grund';
  @override
  String get reasonSpilled => 'Verschüttet';
  @override
  String get reasonCounted => 'Neu gemessen';
  @override
  String get reasonOther => 'Anderes';
  @override
  String get reasonEdited => 'Geändert';
  @override
  String get reasonImport => 'Import';
  @override
  String get deleteAdjustment => 'Diese Anpassung löschen?';
  @override
  String get deleteLiquid => 'Diese Flüssigkeit löschen?';
  @override
  String get putInReserve => 'In Reserve legen';
  @override
  String get putInUse => 'Dieses Vial verwenden';
  @override
  String get discardVial => 'Als entsorgt markieren';
  @override
  String get discardVialHint => 'Der Verlauf bleibt.';
  @override
  String get vialFilled => 'Am Anfang';
  @override
  String get correctStart => 'Anfang berichtigen';
  @override
  String get unitWouldChange =>
      'Mit einer anderen Einheit würden frühere Mengen zu anderen';
  @override
  String get vialMixed => 'Gemischt';
  @override
  String historyWaste({required Object amount}) => '${amount} verworfen';
  @override
  String get historyAdjustment => 'Geändert';
  @override
  String get historyLiquid => 'Flüssigkeit';
  @override
  String historyLeft({required Object left}) => 'danach ${left}';
  @override
  String historyNewStrength({required Object strength}) =>
      'neue Stärke ${strength}';
  @override
  String moreHistory({required Object count}) => 'Alle zeigen (${count})';
  @override
  String get undated => 'Ohne Datum';
  @override
  String get drawTitle => 'Aufziehen';
  @override
  String drawPair({required Object units, required Object volume}) =>
      '${units} (${volume})';
  @override
  String drawOnSyringe({required Object draw, required Object size}) =>
      '${draw} auf einer Spritze mit ${size}';
  @override
  String get inThisDraw => 'Darin enthalten';
  @override
  String get takeRestFrom => 'Den Rest aus einem anderen nehmen';
  @override
  String get onlyOneVial => 'Nur aus einem';
  @override
  String firstVial({required Object name}) => '1. ${name}';
  @override
  String secondVial({required Object name}) => '2. ${name}';
  @override
  String get splitVials => 'Aus zweien genommen';
  @override
  String get deletedVial => 'Gelöschter Vorrat';
  @override
  String get splitTooSmall => 'Kleiner als das, was aus dem anderen kam';
  @override
  String get strengthWrongTitle => 'Was ist mit der Stärke?';
  @override
  String get strengthWrongFromStart => 'Sie war von Anfang an falsch';
  @override
  String get strengthWrongFromStartHint =>
      'Die Flüssigkeit bleibt, die Menge wird neu ausgerechnet.';
  @override
  String get strengthLiquidAdded => 'Ich habe Flüssigkeit zugegeben';
  @override
  String get strengthLiquidAddedHint => 'Die Menge bleibt, es wird schwächer.';
  @override
  String get strengthInEntries =>
      'Hier kam Flüssigkeit dazu. Berichtige Volumen und Stärke in den Einträgen auf seiner Seite.';
  @override
  String get mixingCalculator => 'Mischrechner';
  @override
  String get calculatorNewVial => 'Neues Vial';
  @override
  String get calculatorInUse => 'Vial in Gebrauch';
  @override
  String get calculatorChooseVial => 'Vial wählen';
  @override
  String get calculatorDose => 'Dosis';
  @override
  String get calculatorNoVials => 'Kein Vial ist in Gebrauch.';
  @override
  String get calculatorArithmetic =>
      'Nikki rechnet mit dem, was du eingibst, und schlägt nichts vor.';
  @override
  String get problemNotMixed => 'Noch keine Flüssigkeit';
  @override
  String get problemNoStrength => 'Die Stärke fehlt';
  @override
  String get problemNoDose => 'Die Menge fehlt';
  @override
  String get problemEmptyWhenLiquidCame =>
      'Es war leer, als die Flüssigkeit hineinkam';
  @override
  String get problemEmpty => 'Es ist nichts mehr darin';
  @override
  String get problemNotPositive => 'Gib eine Zahl über 0 ein';
  @override
  String get problemTakesLiquidAway =>
      'Das nimmt Flüssigkeit weg. Fehlt etwas, passe den Rest an. War die Stärke von Anfang an falsch, berichtige sie dort.';
  @override
  String get problemBeforeMixing => 'Das liegt nicht nach dem Mischen';
  @override
  String get problemBottleTooEmpty => 'So viel ist nicht in der Flasche';
  @override
  String get problemVialTooEmpty => 'So viel ist nicht darin';
  @override
  String get problemMoreThanItHeld => 'Mehr, als je darin war';
  @override
  String get problemSyringeTooSmall => 'Passt nicht in diese Spritze';
  @override
  String get problemDifferentUnits =>
      'Die Wirkstoffe haben verschiedene Einheiten';
  @override
  String get problemDosesToAnswer =>
      'Beantworte zuerst die Fragen zu früheren Dosen';
  @override
  String deleteVialQuestion({required Object name}) => '${name} löschen?';
  @override
  String get deleteMixedVialHint =>
      'Die Flüssigkeit kommt zurück in ihre Flasche. Hast du das Vial benutzt, markiere es lieber als entsorgt: Dann bleibt sein Verlauf.';
  @override
  String get time => 'Zeit';
  @override
  String get syringeSize => 'Spritze';
  @override
  String get volumeAfterwards => 'Danach darin';
  @override
  String get strengthAfterwards => 'Stärke danach';
  @override
  String get compoundOptional => 'Wirkstoff (optional)';
  @override
  String get signIn => 'Anmelden';
  @override
  String get signInAgain => 'Wieder anmelden';
  @override
  String get signOut => 'Abmelden';
  @override
  String get energyEaten => 'Gegessene Energie';
  @override
  String get energyGoal => 'Kalorienziel';
  @override
  String get carbs => 'Kohlenhydrate';
  @override
  String get protein => 'Eiweiß';
  @override
  String get fat => 'Fett';
  @override
  String get water => 'Wasser';
  @override
  String get activeEnergy => 'Aktive Energie';
  @override
  String get meals => 'Mahlzeiten';
  @override
  String get meal => 'Mahlzeit';
  @override
  String get nutrients => 'Nährstoffe';
  @override
  String get linkedApps => 'Verknüpfte Apps';
  @override
  String get linkedAppsDescription => 'Mi Fit, YAZIO und Health Connect';
  @override
  String get linkedAppsUnofficial =>
      'Mi Fit und YAZIO bieten diesen Zugang nicht offiziell an. Er kann jederzeit ausfallen, dein Tagebuch bleibt dann, wie es ist.';
  @override
  String get miFitDescription =>
      'Gewicht und Körperwerte von deiner Xiaomi-Waage';
  @override
  String get yazioDescription =>
      'Mahlzeiten, Wasser, Schritte, Gewicht und dein Kalorienziel';
  @override
  String get signedInAs => 'Angemeldet als';
  @override
  String get fetchNow => 'Jetzt abgleichen';
  @override
  String get neverFetched => 'Noch nicht abgeglichen';
  @override
  String lastFetched({required Object date}) => 'Zuletzt abgeglichen: ${date}';
  @override
  String fetchProgress({required Object done, required Object total}) =>
      'Tag ${done} von ${total}';
  @override
  String appUnreachable({required Object app}) =>
      '${app} ist nicht erreichbar. Prüfe deine Verbindung.';
  @override
  String appBusy({required Object app}) =>
      '${app} hat zu viele Anfragen bekommen. Versuch es in ein paar Stunden wieder.';
  @override
  String appWrongPassword({required Object app}) =>
      '${app} hat diese Adresse oder dieses Passwort nicht angenommen. Prüf beides und versuch es noch einmal.';
  @override
  String get appNeedsBrowser =>
      'Xiaomi verlangt eine Prüfung, die Nikki nicht zeigen kann. Melde dich einmal im Browser auf account.xiaomi.com an und versuch es dann hier wieder.';
  @override
  String appSignedOut({required Object app}) =>
      '${app} nimmt diese Anmeldung nicht mehr an. Melde dich wieder an.';
  @override
  String appNonsense({required Object app}) =>
      '${app} hat etwas geschickt, das Nikki nicht lesen kann. Was in deinem Tagebuch steht, bleibt.';
  @override
  String appFailed({required Object app}) =>
      '${app} hat nicht wie erwartet geantwortet. Versuch es später wieder.';
  @override
  String get appNotStored =>
      'Dieses Handy konnte es nicht speichern. Prüfe den freien Speicher.';
  @override
  String get appUnreadable =>
      'Dieses Handy kann die gespeicherte Anmeldung nicht mehr lesen. Melde dich wieder an, dein Tagebuch ist noch da.';
  @override
  String signInToApp({required Object app}) => 'Bei ${app} anmelden';
  @override
  String get emailAddress => 'E-Mail-Adresse';
  @override
  String get xiaomiUser => 'Xiaomi-Konto';
  @override
  String get xiaomiUserHint => 'E-Mail, Telefonnummer oder ID';
  @override
  String get password => 'Passwort';
  @override
  String get showPassword => 'Passwort anzeigen';
  @override
  String get hidePassword => 'Passwort verbergen';
  @override
  String passwordUsedOnce({required Object app}) =>
      'Dein Passwort geht einmal an ${app} und wird nicht gespeichert. Die Anmeldung bleibt auf diesem Handy und steht in keinem Backup.';
  @override
  String get enterCode => 'Code eingeben';
  @override
  String get code => 'Code';
  @override
  String get codeSent => 'Xiaomi hat dir einen Code geschickt.';
  @override
  String codeSentTo({required Object target}) =>
      'Xiaomi hat einen Code an ${target} geschickt.';
  @override
  String get wrongCode =>
      'Dieser Code ist falsch oder abgelaufen. Brich ab und melde dich noch einmal an, dann kommt ein neuer.';
  @override
  String signOutOfApp({required Object app}) => 'Bei ${app} abmelden?';
  @override
  String signOutOfAppQuestion({required Object app}) =>
      'Was ${app} in dein Tagebuch gebracht hat, kann bleiben oder mit verschwinden. Werte, die du selbst eingetippt oder korrigiert hast, bleiben immer.';
  @override
  String get keepAppData => 'Daten behalten';
  @override
  String get deleteAppData => 'Daten löschen';
  @override
  String get signOutFailed =>
      'Das Abmelden hat nicht geklappt. Versuch es noch einmal.';
  @override
  String get takeIntoUse => 'In Gebrauch nehmen';
  @override
  String get openPart => 'Anbrechen';
  @override
  String get openPartHint => 'Trägt heute als Anbruch ein';
  @override
  String get markEmpty => 'Als leer markieren';
  @override
  String get markEmptyHint => 'Setzt den Rest auf null';
  @override
  String get bringBack => 'Zurückholen';
  @override
  String get batch => 'Packung';
  @override
  String get batches => 'Packungen';
  @override
  String get batchSwitch => 'Als Packung zusammenfassen';
  @override
  String get batchSwitchHint => 'Nikki zeigt, wie viele noch ungeöffnet sind.';
  @override
  String get boughtOn => 'Gekauft am';
  @override
  String get unopened => 'Ungeöffnet';
  @override
  String unopenedOf({required Object count, required Object total}) =>
      '${count} von ${total}';
  @override
  String unopenedOfSummary({required Object count, required Object total}) =>
      '${count} von ${total} ungeöffnet';
  @override
  String get batchContents => 'In dieser Packung';
  @override
  String get batchIsEmpty => 'In dieser Packung ist nichts mehr.';
  @override
  String get deleteBatchHint =>
      'Der Inhalt bleibt erhalten. Ihre Fotos und Zertifikate werden gelöscht.';
  @override
  String get photosAndCertificates => 'Fotos und Zertifikate';
  @override
  String get photosAndCertificatesHint =>
      'Sie bleiben auf diesem Handy und in deinen Backups.';
  @override
  String get takePhoto => 'Foto aufnehmen';
  @override
  String get chooseFile => 'Foto oder PDF wählen';
  @override
  String get fileMissing => 'Nicht auf diesem Handy';
  @override
  String get fileUnsupported => 'Nikki nimmt Fotos und PDF-Dateien.';
  @override
  String fileFailed({required Object error}) =>
      'Das hat nicht geklappt: ${error}';
  @override
  String get noAppForFile => 'Keine App auf diesem Handy öffnet diese Datei.';
  @override
  String get photoUnreadable => 'Nikki kann dieses Foto nicht zeigen.';
  @override
  String get lowStock => 'Geht zur Neige';
  @override
  String runsOutOn({required Object date}) =>
      'Reicht nicht für die Dosis am ${date}';
  @override
  String get expiredOn => 'Verfallen am';
  @override
  String get stockLimits => 'Niedriger Vorrat';
  @override
  String get stockLimitsDescription => 'Ab wann Nikki darauf hinweist';
  @override
  String get stockLimitsHint => 'Ein leeres Feld schaltet es ab.';
  @override
  String get limitVials => 'Vials, Pens und Ähnliches';
  @override
  String get limitBottles => 'Mischflüssigkeiten';
  @override
  String get limitPieces => 'Tabletten, Pflaster, Nadeln und Ähnliches';
  @override
  String get limitDays =>
      'Bevor etwas ausgeht, verfällt oder entsorgt werden soll';
  @override
  String limitVialsValue({required Object value}) => 'Ab ${value} % Rest';
  @override
  String limitBottlesValue({required Object value}) => 'Ab ${value} mL Rest';
  @override
  String get limitOff => 'Aus';
  @override
  String limitWhole({required Object max}) => 'Nur ganze Zahlen bis ${max}';
  @override
  String get siteGroups => 'Gruppen';
  @override
  String get newSiteGroup => 'Neue Gruppe';
  @override
  String get editSiteGroup => 'Gruppe bearbeiten';
  @override
  String get siteGroupsHint =>
      'Ein Zeitplan mit Gruppe wechselt nur zwischen ihren Stellen. Jede Dosis zählt, egal aus welchem Zeitplan.';
  @override
  String get siteGroupNoSite => 'Wähle mindestens eine Stelle.';
  @override
  String get siteGroupDeleteHint =>
      'Zeitpläne mit dieser Gruppe nehmen wieder alle Stellen. Vergangene Dosen bleiben.';
  @override
  String get siteGroupTaken => 'Eine Gruppe mit diesem Namen gibt es schon.';
  @override
  String get siteRotation => 'Stellen';
  @override
  String get siteRotationAll => 'Alle Stellen';
  @override
  String get siteRotationOther => 'Andere Stellen';
  @override
  String get siteSuggested => 'Vorschlag';
  @override
  String get siteNeverUsed => 'Nie benutzt';
  @override
  String siteLastUse({required Object when}) => 'Zuletzt: ${when}';
  @override
  String get siteRename => 'Stelle umbenennen';
  @override
  String get siteRenameHint =>
      'Auch vergangene Dosen bekommen den neuen Namen.';
  @override
  String get siteTaken => 'Eine Stelle mit diesem Namen gibt es schon.';
  @override
  String get siteDelete => 'Stelle löschen';
  @override
  String get siteDeleteHint =>
      'Sie wird nicht mehr vorgeschlagen. Vergangene Dosen behalten sie.';
  @override
  String get siteBringBack => 'Zurückholen';
  @override
  String get sitesEarlier => 'Gelöscht, aber in vergangenen Dosen';
  @override
  String get sitesTwelve => 'Mit zwölf Stellen beginnen';
  @override
  String get sitesTwelveHint =>
      'Wähle aus, welche du möchtest. Du kannst sie umbenennen und löschen.';
  @override
  String get siteUpperLeftAbdomen => 'Bauch oben links';
  @override
  String get siteUpperRightAbdomen => 'Bauch oben rechts';
  @override
  String get siteLowerLeftAbdomen => 'Bauch unten links';
  @override
  String get siteLowerRightAbdomen => 'Bauch unten rechts';
  @override
  String get siteLeftHip => 'Linke Hüfte';
  @override
  String get siteRightHip => 'Rechte Hüfte';
  @override
  String get bodyFood => 'Essen';
  @override
  String get foodEmpty =>
      'Noch kein Essen. Es kommt mit YAZIO in den Einstellungen oder aus dessen exportierten Dateien.';
  @override
  String get breakfast => 'Frühstück';
  @override
  String get lunch => 'Mittagessen';
  @override
  String get dinner => 'Abendessen';
  @override
  String get snacks => 'Snacks';
  @override
  String get otherMeals => 'Sonstiges';
  @override
  String get fiber => 'Ballaststoffe';
  @override
  String get sugar => 'Zucker';
  @override
  String get saturatedFat => 'Gesättigte Fettsäuren';
  @override
  String get salt => 'Salz';
  @override
  String get alcohol => 'Alkohol';
  @override
  String get unnamedFood => 'Ohne Namen';
  @override
  String get soFarToday => 'Heute bisher';
  @override
  String goalOfDay({required Object value}) => 'Ziel ${value}';
  @override
  String get upToGoal => 'Nicht mehr als das Kalorienziel';
  @override
  String upToGoalDays({required Object within, required Object days}) =>
      '${within} von ${days} Tagen';
  @override
  String get foodWeeks => 'Wochen';
  @override
  String get allWeeks => 'Alle Wochen';
  @override
  String get averagePerDay => 'Durchschnitt pro Tag';
  @override
  String get mealShares => 'Anteil jeder Mahlzeit';
  @override
  String get weekdayPattern => 'Wochentage';
  @override
  String get mostEnergyFrom => 'Meiste Energie aus';
  @override
  String get searchFoods => 'Lebensmittel suchen';
  @override
  String get noFoodFound => 'Nichts gefunden';
  @override
  String averageEachTime({required Object kcal}) =>
      '${kcal} im Schnitt pro Mal';
  @override
  String get trackingCalendar => '26 Wochen';
  @override
  String get trackedFood => 'Essen';
  @override
  String get trackedWeightOnly => 'Nur gewogen';
  @override
  String get trackedNothing => 'Kein Eintrag';
  @override
  String trackedSummary({required Object food, required Object weight}) =>
      'Tage mit Essen: ${food}, nur gewogen: ${weight}';
  @override
  String get allDays => 'Alle Tage';
  @override
  String get dayTitle => 'Tag';
  @override
  String get earlierDay => 'Früherer Tag';
  @override
  String get laterDay => 'Späterer Tag';
  @override
  String get dayEmpty => 'An diesem Tag ist nichts eingetragen.';
  @override
  String get doses => 'Dosen';
  @override
  String get noDayMatches => 'Kein Tag hat all das.';
  @override
  String get foodValues => 'Essenswerte im Verlauf';
  @override
  String get foodValue => 'Wert';
  @override
  String get onlyCompleteDays =>
      'Nur Tage, an denen jeder Eintrag diesen Wert hat';
  @override
  String get noValues => 'Keine Werte in dieser Zeit.';
  @override
  String get energy => 'Energie';
  @override
  String get energyOpen => 'Verbrauch und Bilanz';
  @override
  String get energyBalance => 'Bilanz';
  @override
  String get energyExpenditure => 'Verbrauch';
  @override
  String get energyIntake => 'Gegessen';
  @override
  String get energyResting => 'Ruheenergie';
  @override
  String perDay({required Object value}) => '${value} am Tag';
  @override
  String get energyEstimate => 'Schätzung aus Essen, Gewicht und Körperfett';
  @override
  String get energyMeaning =>
      'Aus deinen Einträgen gerechnet, nicht gemessen. Sie sagt nichts darüber, wie viel du essen sollst.';
  @override
  String get energyMissing => 'Für eine Schätzung fehlt noch';
  @override
  String energyNeedsFood(
          {required Object needed,
          required Object days,
          required Object have}) =>
      'Essen an ${needed} von ${days} Tagen, bisher an ${have}';
  @override
  String energyNeedsWeighIns(
          {required Object needed,
          required Object span,
          required Object have,
          required Object apart}) =>
      'Wiegungen an ${needed} Tagen, die erste und letzte ${span} Tage auseinander. Bisher an ${have}, ${apart} Tage auseinander';
  @override
  String energyNeedsBodyFat({required Object days}) =>
      'Körperfett, mindestens einmal in diesen ${days} Tagen';
  @override
  String get energyContradiction =>
      'Essen und Gewicht passen in diesen Tagen nicht zusammen. Prüfe die Einträge.';
  @override
  String get energyUnlogged =>
      'Essen, das nicht eingetragen ist, lässt den Verbrauch niedriger aussehen.';
  @override
  String get howCalculated => 'So wird gerechnet';
  @override
  String formulaIntake({required Object days, required Object kcal}) =>
      'Summe der Tage mit Einträgen ÷ ${days} Tage = ${kcal}. Tage ohne Einträge zählen nicht mit.';
  @override
  String formulaWeight(
          {required Object count,
          required Object change,
          required Object days,
          required Object start}) =>
      'Eine Gerade durch ${count} Wiegungen ergibt ${change} in ${days} Tagen, ab ${start}.';
  @override
  String formulaFat(
          {required Object pct, required Object start, required Object fat}) =>
      'Körperfett ${pct} von ${start} = ${fat}';
  @override
  String formulaSplit({required Object fat, required Object lean}) =>
      'Von der Änderung sind ${fat} Fett und ${lean} Magermasse.';
  @override
  String formulaExpenditure(
          {required Object intake,
          required Object balance,
          required Object expenditure}) =>
      'Gegessen ${intake} − Bilanz (${balance}) = ${expenditure}';
  @override
  String get shareSummary => 'Zusammenfassung teilen';
  @override
  String get summary => 'Zusammenfassung';
  @override
  String get summaryHint =>
      'Genau dieser Text wird geteilt. Mit wem, wählst du.';
  @override
  String get shareText => 'Text teilen';
  @override
  String get shareFailed => 'Der Text konnte nicht geteilt werden.';
  @override
  String summaryTrend({required Object value, required Object change}) =>
      'Trend ${value}, ${change} in 30 Tagen';
  @override
  String get summaryLastWeeks => 'Letzte Wochen';
  @override
  String get energyChartHint => 'Jeder Punkt umfasst die 28 Tage davor';
  @override
  String get sleep => 'Schlaf';
  @override
  String get heartRate => 'Puls';
  @override
  String get restingHeartRate => 'Ruhepuls';
  @override
  String get hrv => 'Herzfrequenzvariabilität';
  @override
  String get bloodPressure => 'Blutdruck';
  @override
  String get systolic => 'Systolisch';
  @override
  String get diastolic => 'Diastolisch';
  @override
  String hoursAndMinutes({required Object hours, required Object minutes}) =>
      '${hours} Std. ${minutes} Min.';
  @override
  String get healthConnectDescription =>
      'Schlaf, Puls, Blutdruck, Schritte und mehr aus anderen Apps auf diesem Handy';
  @override
  String get healthConnectChoose => 'Werte wählen';
  @override
  String get healthConnectChooseHint =>
      'Nikki liest nur, nur was du ankreuzt, und schickt es niemandem. Ein Wert aus Health Connect zählt nur an Tagen, an denen keine andere Quelle ihn hat.';
  @override
  String get healthConnectAllow => 'Erlauben und lesen';
  @override
  String get healthConnectOpen => 'Health Connect öffnen';
  @override
  String get healthConnectOpenHint =>
      'Dort siehst und änderst du, was jede App lesen darf';
  @override
  String get healthConnectMissing =>
      'Health Connect läuft auf diesem Handy nicht.';
  @override
  String get healthConnectOutdated =>
      'Health Connect fehlt oder ist zu alt. Installiere oder aktualisiere es und komm dann zurück.';
  @override
  String get healthConnectInstall => 'Health Connect holen';
  @override
  String get healthConnectNothingAllowed =>
      'Es wurde nichts erlaubt. Wenn Health Connect nicht mehr fragt, erlaube es dort selbst.';
  @override
  String get healthConnectInterrupted =>
      'Das Lesen brach ab, weil Nikki geschlossen wurde. Es geht weiter, wenn Nikki offen ist.';
  @override
  String get healthConnectHistory => 'Alles von früher';
  @override
  String get healthConnectHistoryHint =>
      'Ohne das gibt Health Connect nur die letzten 30 Tage heraus';
  @override
  String get healthNotAllowed => 'Im Moment nicht erlaubt';
  @override
  String get healthSleepDescription =>
      'Wie lange du geschlafen hast, am Tag des Aufwachens';
  @override
  String get healthAverageDescription => 'Der Durchschnitt jedes Tages';
  @override
  String get healthHrvDescription => 'RMSSD, der Durchschnitt jedes Tages';
  @override
  String get healthBloodPressureDescription =>
      'Beide Werte, der Durchschnitt jedes Tages';
  @override
  String get healthStepsDescription => 'Die Summe jedes Tages';
  @override
  String get healthActiveEnergyDescription =>
      'Was Health Connect als durch Bewegung verbraucht zählt';
  @override
  String get healthWeightDescription => 'Der Durchschnitt jedes Tages';
  @override
  String get healthFoodDescription =>
      'Energie, Kohlenhydrate, Eiweiß und Fett jedes Tages, nicht die einzelnen Mahlzeiten';
  @override
  String get healthWaterDescription => 'Was du jeden Tag getrunken hast';
  @override
  String appNotAllowed({required Object app}) =>
      '${app} lässt Nikki nicht mehr lesen. Erlaube es wieder. Dein Tagebuch bleibt, wie es ist.';
  @override
  String get disconnect => 'Trennen';
  @override
  String disconnectApp({required Object app}) => '${app} trennen?';
  @override
  String get disconnectFailed =>
      'Das Trennen hat nicht geklappt. Versuch es noch einmal.';
  @override
  String get dayValues => 'Werte';
  @override
  String get dayValuesOfDay => 'Werte eines Tages';
  @override
  String get dayValuesSubtitle =>
      'Schlaf, Puls, Blutdruck, Schritte, Essen und mehr';
  @override
  String get dayValuesHint =>
      'Was du hier einträgst, zählt statt der Werte aus Apps, und kein Abgleich ändert es. Leere ein Feld, um den Wert zu löschen.';
  @override
  String get dayValuesEmpty =>
      'Noch keine Werte. Tippe auf +, um welche einzutragen, oder verbinde Health Connect in den Einstellungen.';
  @override
  String get sleepHours => 'Schlaf, Stunden';
  @override
  String get sleepMinutes => 'Schlaf, Minuten';
  @override
  String valueTooHigh({required Object highest}) => 'Höchstens ${highest}';
  @override
  String lastOn({required Object date}) => 'Zuletzt am ${date}';
  @override
  String get healthConnectReasons =>
      'Nikki liest nur die Werte, die du ankreuzt, und zeigt sie in deinem Tagebuch. Sie werden Teil deines Tagebuchs und seiner Backups. Nikki schickt sie niemandem und schreibt nichts in Health Connect.';
  @override
  String appNeedsRestart({required Object app}) =>
      '${app} nimmt die Erlaubnis erst zurück, wenn Nikki geschlossen war. Schließ Nikki ganz, öffne es wieder und verbinde dann.';
  @override
  String get valueFromMeals =>
      'Das kommt aus deinen Mahlzeiten. Trag stattdessen einen anderen Wert ein.';
  @override
  String get deleteDayValues => 'Diese Werte löschen?';
  @override
  String get deleteDayValuesHint =>
      'Sie verschwinden von diesem Tag, egal woher sie kamen. Spätere Abgleiche holen sie nicht zurück.';
  @override
  String get typedByHand => 'von dir eingetragen';
  @override
  String get importedValue => 'importiert';
  @override
  String get addSymptom => 'Symptom hinzufügen';
  @override
  String get editSymptom => 'Symptom bearbeiten';
  @override
  String get edit => 'Bearbeiten';
  @override
  String get feltFine => 'Alles gut';
  @override
  String get noticedSomething => 'Mir ist etwas aufgefallen';
  @override
  String get symptomQuestion => 'Ist dir etwas aufgefallen?';
  @override
  String fromTo({required Object from, required Object to}) =>
      '${from} bis ${to}';
  @override
  String get asksForSymptoms => 'Einmal pro Woche fragen';
  @override
  String get asksForSymptomsHint =>
      'Die Frage steht auf der Startseite, eine Woche nach deiner letzten Antwort.';
  @override
  String get symptomName => 'Was ist dir aufgefallen?';
  @override
  String get symptomOwnWords => 'In eigenen Worten';
  @override
  String get symptomDays => 'An welchen Tagen?';
  @override
  String get beganEarlier => 'Begann früher';
  @override
  String get beganEarlierHint => 'Vor dem ersten gewählten Tag';
  @override
  String get symptomImpact => 'Wie sehr hat es gestört?';
  @override
  String get impactNoticed => 'Bemerkt';
  @override
  String get impactGotInTheWay => 'Hat gestört';
  @override
  String get impactStoppedTheDay => 'Tag fiel aus';
  @override
  String get suspectedCompound => 'Was hast du im Verdacht?';
  @override
  String get notSure => 'Nicht sicher';
  @override
  String get suspectedCompoundHint =>
      'Deine eigene Vermutung. Nikki prüft sie nicht.';
  @override
  String suspected({required Object compound}) =>
      'Deine Vermutung: ${compound}';
  @override
  String get sameTimeNote =>
      'Was hier steht, ist an denselben Tagen passiert, mehr nicht. Über eine Ursache sagt es nichts.';
  @override
  String get nothingOnDay => 'Für diesen Tag ist sonst nichts eingetragen.';
  @override
  String estradiolRange(
          {required Object low, required Object high, required Object unit}) =>
      '${low} bis ${high} ${unit}';
  @override
  String get noSymptoms => 'Hier erscheinen Symptome, die du einträgst';
  @override
  String get noSymptomsYet => 'Noch nichts eingetragen';
  @override
  String enteredWithChange({required Object schedule}) =>
      'Bei einer Änderung von ${schedule} eingetragen';
  @override
  String enteredOn({required Object date}) => 'Eingetragen am ${date}';
  @override
  String answeredOn({required Object date}) =>
      'Antwort auf die Wochenfrage vom ${date}';
  @override
  String get deleteAnswer => 'Diese Antwort löschen?';
  @override
  String get deleteAnswerHint =>
      'Nikki fragt vielleicht noch einmal nach diesen Tagen.';
  @override
  String get deleteSymptom => 'Dieses Symptom löschen?';
  @override
  String get symptomChecks => 'Wochenfragen';
  @override
  String get symptomColumnImpact => 'Wie sehr';
  @override
  String get symptomColumnCompound => 'Deine Vermutung';
  @override
  String get symptomNausea => 'Übelkeit';
  @override
  String get symptomVomiting => 'Erbrechen';
  @override
  String get symptomDiarrhea => 'Durchfall';
  @override
  String get symptomConstipation => 'Verstopfung';
  @override
  String get symptomStomachPain => 'Bauchschmerzen';
  @override
  String get symptomBloating => 'Blähbauch';
  @override
  String get symptomLessAppetite => 'Weniger Appetit';
  @override
  String get symptomHeadache => 'Kopfschmerzen';
  @override
  String get symptomDizziness => 'Schwindel';
  @override
  String get symptomTiredness => 'Müdigkeit';
  @override
  String get symptomPoorSleep => 'Schlechter Schlaf';
  @override
  String get symptomHotFlashes => 'Hitzewallungen';
  @override
  String get symptomSweating => 'Schwitzen';
  @override
  String get symptomPalpitations => 'Herzklopfen';
  @override
  String get symptomMoodSwings => 'Stimmung schwankt';
  @override
  String get symptomLowMood => 'Gedrückte Stimmung';
  @override
  String get symptomAnxiety => 'Angst';
  @override
  String get symptomBreastTenderness => 'Brustspannen';
  @override
  String get symptomJointPain => 'Gelenkschmerzen';
  @override
  String get symptomMuscleCramps => 'Muskelkrämpfe';
  @override
  String get symptomPimples => 'Pickel';
  @override
  String get symptomItching => 'Juckreiz';
  @override
  String get symptomSoreInjectionSite => 'Wunde Einstichstelle';
  @override
  String get symptomHairLoss => 'Haarausfall';
  @override
  String get forecast => 'Prognose';
  @override
  String get forecastSubtitle => 'Gewicht, Fett und Magermasse im Verlauf';
  @override
  String forecastBasis(
          {required Object date,
          required Object weight,
          required Object kcal}) =>
      'Beginnt am ${date} mit ${weight} und ${kcal} am Tag, aus Essen, Wiegungen und Körperfett der 28 Tage davor.';
  @override
  String get forecastRangeHint =>
      'Die Spanne ist dieselbe Rechnung mit mehr und mit weniger Verbrauch.';
  @override
  String get forecastMissing => 'Für eine Prognose fehlt noch';
  @override
  String get forecastNeedsHeight => 'Deine Größe';
  @override
  String forecastNeedsFood({required Object days}) =>
      'Essen aus den letzten ${days} Tagen';
  @override
  String get forecastNeedsHormoneStart =>
      'Der Tag, an dem deine Hormone begonnen haben';
  @override
  String get forecastNeedsActivity =>
      'Der geschätzte Verbrauch ist nicht höher als Ruhe und Verdauung nach den Formeln. Prüfe, ob alles Essen eingetragen ist.';
  @override
  String forecastLimit({required Object bmi}) =>
      'Nikki berechnet keine Gewichte unter einem BMI von ${bmi}.';
  @override
  String forecastEnds({required Object date}) =>
      'Die Rechnung endet am ${date}.';
  @override
  String get forecastPresent => 'Weiter wie jetzt';
  @override
  String get forecastPlan => 'Dein Plan';
  @override
  String get forecastFrom => 'Spanne von';
  @override
  String get forecastTo => 'Spanne bis';
  @override
  String get forecastMakePlan => 'Änderung durchrechnen';
  @override
  String get forecastMakePlanHint => 'Essen, Bewegung, Hormone';
  @override
  String get forecastEditPlan => 'Plan ändern';
  @override
  String get forecastGoalNow => 'Schon erreicht';
  @override
  String get forecastGoalNever => 'Nicht in der berechneten Zeit';
  @override
  String forecastGoalEarliest({required Object date}) => 'Frühestens ${date}';
  @override
  String get forecastStages => 'Abschnitte';
  @override
  String get forecastTransition => 'Übergang';
  @override
  String get forecastUpkeep => 'Gewicht halten';
  @override
  String forecastStageFood({required Object kcal}) => '${kcal} am Tag';
  @override
  String forecastStageUpkeep({required Object kcal}) =>
      'Verbrauch ${kcal} am Tag';
  @override
  String forecastStageWeight({required Object weight}) => 'etwa ${weight}';
  @override
  String get forecastPlanIntake => 'Essen in kcal am Tag';
  @override
  String forecastPlanIntakeHint({required Object kcal}) =>
      'Bisher im Schnitt: ${kcal}';
  @override
  String get forecastPlanActivity => 'Mehr Bewegung';
  @override
  String get forecastPlanActivityHint =>
      'Am Tag, zusätzlich zur Zeit vor dem Beginn';
  @override
  String get forecastPlanStart => 'Beginn';
  @override
  String get forecastPlanEnd => 'Ende des Plans';
  @override
  String get forecastEndAtGoal => 'Am Ziel';
  @override
  String get forecastEndOnDate => 'An einem Tag';
  @override
  String get forecastEndNever => 'Offen';
  @override
  String get forecastPlanEndDate => 'Endet am';
  @override
  String get forecastPlanEndBeforeStart => 'Muss nach dem Beginn liegen';
  @override
  String get forecastPlanWeeks => 'Wochen Übergang';
  @override
  String get forecastPlanWeeksHint => '0 = sofort';
  @override
  String get forecastPlanWeeksGoalHint =>
      '0 = sofort. Am Ende dieser Wochen ist das Ziel erreicht.';
  @override
  String get forecastPlanSurplus => 'Über dem Verbrauch';
  @override
  String get forecastPlanSurplusHint => 'Am Tag, nach dem Übergang';
  @override
  String forecastPlanTooHigh({required Object max}) =>
      'Gib eine Zahl bis ${max} ein';
  @override
  String get forecastHormones => 'Hormone';
  @override
  String get forecastHormonesNone => 'Nicht zählen';
  @override
  String get forecastHormonesTransWomen => 'Trans Frauen';
  @override
  String get forecastHormonesTransMen => 'Trans Männer';
  @override
  String get forecastHormonesHint =>
      'Zählt die mittlere Änderung mit, die Studien bei dieser Gruppe gemessen haben, ab deinem Startdatum.';
  @override
  String get forecastActivity => 'Bewegung';
  @override
  String get forecastDigestion => 'Verdauung';
  @override
  String get forecastTissue => 'Fett und Magermasse';
  @override
  String get forecastRange => 'Spanne';
  @override
  String get forecastLeftOut => 'Was nicht mitzählt';
  @override
  String get sourceFollows => 'Quelle folgt';
  @override
  String formulaActivity(
          {required Object kcal,
          required Object perKg,
          required Object unit}) =>
      'Was vom Verbrauch nach Ruhe und Verdauung übrig bleibt, zählt als Bewegung: ${kcal} am Tag, also ${perKg} für jedes ${unit}.';
  @override
  String get formulaActivityScales =>
      'Sie steigt und sinkt mit dem Gewicht. Mehr Bewegung zählt voll und tut dasselbe.';
  @override
  String get formulaActivityMeasured =>
      'Mehr Bewegung aus deinem Plan, die schon in den gemessenen Tagen steckt, kommt nicht noch einmal dazu.';
  @override
  String formulaDigestionShare({required Object share}) =>
      'Aus Kohlenhydraten, Eiweiß und Fett dieser Tage gerechnet: ${share} der gegessenen Energie.';
  @override
  String formulaDigestionMixed({required Object share}) =>
      'Kohlenhydrate, Eiweiß und Fett fehlen an zu vielen Tagen, darum zählt ein Anteil für gemischtes Essen: ${share} der gegessenen Energie.';
  @override
  String get formulaTissue =>
      'Jeden Tag: gegessen − verbraucht = Energie, die in Fett und Magermasse geht oder aus ihnen kommt.';
  @override
  String formulaTissueStart({required Object fat, required Object lean}) =>
      'Am Anfang: Fettmasse ${fat}, Magermasse ${lean}.';
  @override
  String get formulaHormones =>
      'Durch die gemessenen Punkte laufen gerade Linien. Nach dem letzten kommt nichts mehr dazu.';
  @override
  String get formulaHormonesMeasured =>
      'Was die Hormone in den gemessenen Tagen geändert haben, wird vorher aus dem Verbrauch gerechnet, damit es nicht doppelt zählt.';
  @override
  String get formulaHormonesWeight =>
      'Das Gewicht hat eine eigene Linie, weil es sich in den Studien um mehr geändert hat als Fett und Magermasse zusammen.';
  @override
  String get formulaRange =>
      'Alles wird dreimal gerechnet: mit deinem Verbrauch, mit mehr und mit weniger.';
  @override
  String formulaRangeShare({required Object share, required Object kcal}) =>
      'Mehr und weniger sind ${share}, hier ${kcal} am Tag.';
  @override
  String get formulaLeftOutWater =>
      'Nicht gezählt: Wasser, Salz und gespeicherte Kohlenhydrate.';
  @override
  String get formulaLeftOutAdaptation =>
      'Nicht gezählt: Verbrauch, der sich stärker ändert, als Gewicht, Fett und Magermasse erklären.';
  @override
  String get formulaLeftOutActivity =>
      'Nicht gezählt: weniger Bewegung zu anderen Zeiten wegen der zusätzlichen.';
  @override
  String get formulaLeftOutGain =>
      'Nicht gezählt: Energie, die der Aufbau von Fett und Magermasse kostet.';
  @override
  String get formulaLeftOutOther =>
      'Nicht gezählt: Krafttraining, Krankheit und Medikamente.';
  @override
  String get formulaDigestion =>
      'Verdauung zählt als Anteil der gegessenen Energie.';
  @override
  String forecastStageTransition({required Object kcal}) =>
      'Von ${kcal} am Tag bis zum Halten';
  @override
  String get curvesTitle => 'Übrig von den Dosen';
  @override
  String get curveLeft => 'Übrig';
  @override
  String get curveLeftNow => 'Jetzt noch übrig';
  @override
  String curveShare({required Object percent, required Object dose}) =>
      '${percent} der letzten Dosis (${dose})';
  @override
  String curveSourced({required Object halfLife}) =>
      'Schätzung. Halbwertszeit ${halfLife}, mit Quelle';
  @override
  String curveTyped({required Object halfLife}) =>
      'Schätzung. Halbwertszeit ${halfLife}, von dir eingetragen';
  @override
  String curveOtherSources({required Object halfLife}) =>
      'Andere Quellen: ${halfLife}';
  @override
  String get curveTypedBy =>
      'Diese Halbwertszeit hast du eingetragen. Nikki hat sie nicht geprüft.';
  @override
  String get curveLogged => 'Eingetragene Dosen';
  @override
  String get curvePlanned => 'Mit geplanten Dosen';
  @override
  String get curveNoMore => 'Ohne weitere Dosen';
  @override
  String get curveNow => 'Jetzt';
  @override
  String get curveBand =>
      'Das Band liegt zwischen der kürzeren und der längeren Halbwertszeit.';
  @override
  String get curveNoonDoses => 'Geplante Dosen ohne Uhrzeit zählen ab 12 Uhr.';
  @override
  String get curveGone => 'Von diesem Stoff gibt es keine Dosen mehr.';
  @override
  String get halfLifeMissingTitle => 'Ohne Halbwertszeit';
  @override
  String get halfLifeMissingHow =>
      'Ohne Halbwertszeit gibt es keine Kurve. Tippe auf einen Stoff und trage seine Halbwertszeit ein, zum Beispiel aus der Packungsbeilage.';
  @override
  String get halfLifeNoneMissing => 'Jeder Stoff hat eine Halbwertszeit';
  @override
  String get halfLifeType => 'Halbwertszeit eintragen';
  @override
  String get halfLifeHint =>
      'Die Zeit, in der die Hälfte verschwunden ist. Deine Zahl ersetzt eine aus einer Quelle. Löschst du sie, gilt wieder die Quelle.';
  @override
  String get curvePatches => 'Pflaster zählen nicht mit.';
  @override
  String curveRisesTo({required Object peak}) =>
      'Höchster Stand ${peak} nach einer Dosis, aus einer Quelle';
  @override
  String get curveRisingArithmetic =>
      'Reine Rechnung: Eine Dosis steigt bis zu dem Zeitpunkt, den eine Quelle nennt, danach verschwindet mit jeder Halbwertszeit die Hälfte des Rests. Nur Dosen, Zeiten, die Halbwertszeit und dieser Zeitpunkt gehen ein. Es ist kein Blutwert.';
  @override
  String get halfLifeForEverybody =>
      'Eine Halbwertszeit gilt für alle Personen in dieser App.';
  @override
  String halfLifeForEster({required Object compound}) =>
      'Deine Zahl gilt nur für ${compound}.';
  @override
  String get halfLifeForEsters =>
      'Deine Zahl gilt für jeden Ester ohne eigene Zahl. Ist sie nur für einen gedacht, lösch sie hier und trag sie bei der Kurve dieses Esters ein.';
  @override
  String get halfLifeLacksType =>
      'Bei diesen Dosen steht nicht, wie sie gespritzt wurden. Für Spritzen in den Muskel gibt es eine Halbwertszeit mit Quelle. Trag es im Zeitplan oder bei der Dosis ein.';
  @override
  String get halfLifeCalculator => 'Halbwertszeit-Rechner';
  @override
  String get halfLifeInterval => 'Dosisabstand';
  @override
  String get halfLifeLeftAtNext => 'Übrig, wenn die nächste Dosis kommt';
  @override
  String get halfLifeHighest => 'Höchstwert, direkt nach einer Dosis';
  @override
  String get halfLifeLowest => 'Tiefstwert, direkt vor einer Dosis';
  @override
  String halfLifeTimesDose({required Object amount}) =>
      '${amount} × eine Dosis';
  @override
  String get halfLifeNearlyLevel => 'Bis es fast gleich bleibt';
  @override
  String get halfLifeOnceLevel => 'Wenn es sich eingependelt hat';
  @override
  String get halfLifeDrawn => 'Übrig, in Dosen';
  @override
  String get halfLifeDrawing => 'Dosen im gleichen Abstand, ab der ersten';
  @override
  String halfLifeArithmetic({required Object count, required Object percent}) =>
      'Nach einer Halbwertszeit ist die Hälfte übrig, nach zwei ein Viertel. Was übrig ist, kommt zur nächsten Dosis dazu. Nach ${count} Halbwertszeiten sind ${percent} der endgültigen Menge erreicht.';
  @override
  String get halfLifeTooFar =>
      'Diese beiden Zeiten liegen zu weit auseinander, um damit zu rechnen.';
  @override
  String numberRange({required Object from, required Object to}) =>
      '${from} bis ${to}';
  @override
  String lessThan({required Object value}) => 'weniger als ${value}';
  @override
  String get intranasal => 'Nasal';
  @override
  String get otherRoute => 'Andere';
  @override
  String get intravenous => 'Intravenös';
  @override
  String thatIs({required Object count}) => 'das sind ${count}';
  @override
  String get takeTitle => 'Zu nehmen';
  @override
  String get pen => 'Pen';
  @override
  String get penHint => 'Nach Volumen, festen Dosen oder Klicks';
  @override
  String get newPen => 'Neuer Pen';
  @override
  String get penKind => 'Wie der Pen zählt';
  @override
  String get penByVolume => 'Nach Volumen';
  @override
  String get penByDoses => 'Feste Dosen';
  @override
  String get penByClicks => 'Klicks';
  @override
  String get penByVolumeHint =>
      'Du kennst Menge und Flüssigkeit im ganzen Pen.';
  @override
  String get penByDosesHint => 'Er gibt eine feste Zahl gleicher Dosen ab.';
  @override
  String get penByClicksHint => 'Du stellst die Dosis in Klicks ein.';
  @override
  String get penDoses => 'Dosen im vollen Pen';
  @override
  String get penClicks => 'Klicks im vollen Pen';
  @override
  String get penAmount => 'Menge im Pen';
  @override
  String get penVolume => 'Flüssigkeit im Pen';
  @override
  String get amountPerDose => 'Menge pro Dosis';
  @override
  String penAmountOptional({required Object unit}) =>
      'Ohne Angabe zählt Nikki nur Klicks. Dann passt der Pen zu keiner Dosis in ${unit}.';
  @override
  String get nasalSpray => 'Nasen­spray';
  @override
  String get nasalSprayHint => 'Zählt die Sprühstöße in der Flasche';
  @override
  String get newNasalSpray => 'Neues Nasenspray';
  @override
  String get spraysPerBottle => 'Sprühstöße in der vollen Flasche';
  @override
  String get amountPerSpray => 'Menge pro Sprühstoß';
  @override
  String get sprayVolume => 'Flüssigkeit pro Sprühstoß';
  @override
  String get sprayVolumeHint =>
      'Nur nötig, wenn du später Flüssigkeit zugibst.';
  @override
  String get tablets => 'Kapseln oder Tabletten';
  @override
  String get tabletsHint => 'Stückweise, mit Charge und Ablaufdatum';
  @override
  String get newTablets => 'Neue Kapseln oder Tabletten';
  @override
  String get piecesPerPack => 'Stück in der vollen Packung';
  @override
  String get amountPerPiece => 'Menge pro Stück';
  @override
  String get wholeHolds => 'Voll darin';
  @override
  String enterInstead({required Object unit}) => '${unit} eingeben';
  @override
  String get enterInsteadUnits => 'Einheiten';
  @override
  String penNeedsAmount({required Object unit}) =>
      'Er zählt nur Klicks, deine Dosis ist in ${unit}. Ergänze die Menge im Pen.';
  @override
  String supplyInOtherUnit({required Object entered, required Object unit}) =>
      'Es ist in ${entered} eingetragen, deine Dosis ist in ${unit}. Berichtige den Eintrag.';
  @override
  String contentsInStart({required Object start}) =>
      'Berichtige den Inhalt unter „${start}“ auf seiner Seite.';
  @override
  String get addSprayLiquidHint => 'Jeder Sprühstoß enthält dann weniger.';
  @override
  String get trackDetails => 'Status, Charge und Ablauf';
  @override
  String get trackDetailsHint =>
      'Öffnet eine Seite mit dem Verlauf dieses Vorrats';
  @override
  String get problemNoSprayVolume =>
      'Die Flüssigkeit pro Sprühstoß fehlt. Trage sie beim Anfang dieser Flasche ein.';
  @override
  String get problemTakesNoLiquid =>
      'Hier lässt sich keine Flüssigkeit zugeben';
  @override
  String get problemNotWhole =>
      'Das ist keine ganze Zahl. Genau so viel wird vom Rest abgezogen.';
  @override
  String get problemDifferentMeasures =>
      'Die beiden zählen verschieden. Sieh unten bei jedem nach.';
  @override
  String countsOnly({required Object unit}) => 'Zählt nur ${unit}';
  @override
  String keepCountAnswer({required Object count, required Object dose}) =>
      '${count} genommen, das waren ${dose}';
  @override
  String get unitStaysAfterDoses =>
      'Daraus wurden schon Dosen genommen, darum bleibt die Einheit. Trage es mit dem Rest neu ein und markiere dieses als entsorgt.';
  @override
  String get labMarkerLh => 'LH (luteinisierendes Hormon)';
  @override
  String get labMarkerFsh => 'FSH (follikelstimulierendes Hormon)';
  @override
  String get labMarkerProlactin => 'Prolaktin';
  @override
  String get labMarkerProgesterone => 'Progesteron';
  @override
  String get labMarkerEstrone => 'Estron (E1)';
  @override
  String get labMarkerShbg => 'SHBG (Sexualhormon-bindendes Globulin)';
  @override
  String get labMarkerFreeTestosterone => 'Freies Testosteron';
  @override
  String get labMarkerDihydrotestosterone => 'Dihydrotestosteron (DHT)';
  @override
  String get labMarkerDheaSulfate => 'DHEA-Sulfat (DHEA-S)';
  @override
  String get labMarkerIgf1 =>
      'IGF-I (insulinähnlicher Wachstumsfaktor 1, IGF-1)';
  @override
  String get labMarkerCortisol => 'Cortisol';
  @override
  String get labMarkerInsulin => 'Insulin';
  @override
  String get labMarkerTsh => 'TSH (Thyreoidea-stimulierendes Hormon)';
  @override
  String get labMarkerFreeT3 => 'Freies T3 (fT3)';
  @override
  String get labMarkerFreeT4 => 'Freies T4 (fT4)';
  @override
  String get labMarkerHba1c => 'HbA1c (glykiertes Hämoglobin)';
  @override
  String get labMarkerGlucose => 'Glukose';
  @override
  String get labMarkerTotalCholesterol => 'Gesamtcholesterin';
  @override
  String get labMarkerLdlCholesterol => 'LDL-Cholesterin (LDL)';
  @override
  String get labMarkerHdlCholesterol => 'HDL-Cholesterin (HDL)';
  @override
  String get labMarkerTriglycerides => 'Triglyceride';
  @override
  String get labMarkerLipoproteinA => 'Lipoprotein(a)';
  @override
  String get labMarkerApolipoproteinB => 'Apolipoprotein B (ApoB)';
  @override
  String get labMarkerAlt => 'ALT (Alanin-Aminotransferase, GPT)';
  @override
  String get labMarkerAst => 'AST (Aspartat-Aminotransferase, GOT)';
  @override
  String get labMarkerGgt => 'Gamma-GT (GGT, γ-GT)';
  @override
  String get labMarkerAlkalinePhosphatase => 'Alkalische Phosphatase (AP)';
  @override
  String get labMarkerLipase => 'Lipase';
  @override
  String get labMarkerCreatineKinase => 'Kreatinkinase (CK)';
  @override
  String get labMarkerBilirubin => 'Bilirubin';
  @override
  String get labMarkerAlbumin => 'Albumin';
  @override
  String get labMarkerCreatinine => 'Kreatinin';
  @override
  String get labMarkerCystatinC => 'Cystatin C';
  @override
  String get labMarkerEgfr => 'eGFR (geschätzte glomeruläre Filtrationsrate)';
  @override
  String get labMarkerUrea => 'Harnstoff';
  @override
  String get labMarkerUricAcid => 'Harnsäure';
  @override
  String get labMarkerSodium => 'Natrium';
  @override
  String get labMarkerPotassium => 'Kalium';
  @override
  String get labMarkerCalcium => 'Calcium';
  @override
  String get labMarkerMagnesium => 'Magnesium';
  @override
  String get labMarkerPhosphate => 'Phosphat';
  @override
  String get labMarkerHaemoglobin => 'Hämoglobin (Hb)';
  @override
  String get labMarkerHaematocrit => 'Hämatokrit (Hkt)';
  @override
  String get labMarkerRedCells => 'Erythrozyten';
  @override
  String get labMarkerMcv => 'MCV (mittleres Erythrozytenvolumen)';
  @override
  String get labMarkerWhiteCells => 'Leukozyten';
  @override
  String get labMarkerPlatelets => 'Thrombozyten';
  @override
  String get labMarkerFerritin => 'Ferritin';
  @override
  String get labMarkerIron => 'Eisen';
  @override
  String get labMarkerTransferrinSaturation => 'Transferrinsättigung';
  @override
  String get labMarkerVitaminD => 'Vitamin D (25-OH)';
  @override
  String get labMarkerParathyroidHormone => 'Parathormon (PTH)';
  @override
  String get labMarkerVitaminB12 => 'Vitamin B12';
  @override
  String get labMarkerHolotranscobalamin => 'Holotranscobalamin (Holo-TC)';
  @override
  String get labMarkerFolate => 'Folsäure';
  @override
  String get labMarkerZinc => 'Zink';
  @override
  String get labMarkerCrp => 'CRP (C-reaktives Protein)';
  @override
  String get labMarkerPsa => 'PSA (prostataspezifisches Antigen)';
  @override
  String get labOtherValues => 'Weitere Laborwerte';
  @override
  String get labAddValue => 'Laborwert hinzufügen';
  @override
  String get labChooseMarker => 'Laborwert wählen';
  @override
  String get labSearch => 'Name';
  @override
  String get labInDiary => 'Schon in deinem Tagebuch';
  @override
  String get labAllMarkers => 'Alle';
  @override
  String get labOwnField =>
      'Estradiol und Testosteron haben im Bluttest eigene Felder.';
  @override
  String get labValue => 'Wert';
  @override
  String labThousands({required Object separator}) =>
      'Schreib die Zahl ohne Tausendertrennzeichen und mit „${separator}“ vor den Nachkommastellen.';
  @override
  String get labOnlyNumber =>
      'Nur die Zahl, mit höchstens 15 Ziffern. Die Einheit hat ein eigenes Feld.';
  @override
  String get labUnit => 'Einheit';
  @override
  String get labOtherUnit => 'Andere Einheit';
  @override
  String get labUnitHint => 'Wie auf dem Befund. Nikki rechnet sie nicht um.';
  @override
  String get labReferenceRange => 'Referenzbereich';
  @override
  String get labReferenceRangeHint =>
      'Wie dort gedruckt. Nikki kennt keine eigenen Bereiche.';
  @override
  String labReferenceOf({required Object range}) =>
      'Referenzbereich auf diesem Befund: ${range}';
  @override
  String get labExact => 'Genau dieser Wert';
  @override
  String get labBelow => 'Unter dieser Zahl';
  @override
  String get labAbove => 'Über dieser Zahl';
  @override
  String get labBelowLegend => 'Befund sagt „<“: unter der gezeigten Zahl';
  @override
  String get labAboveLegend => 'Befund sagt „>“: über der gezeigten Zahl';
  @override
  String get labDone => 'Fertig';
  @override
  String get labUnitsApart =>
      'Werte in verschiedenen Einheiten sind nicht verbunden. Jede Einheit hat ihr eigenes Diagramm.';
  @override
  String get labWithoutUnit => 'Ohne Einheit';
  @override
  String get labReport => 'Befund';
  @override
  String get labAddReport => 'Speichern und Befund hinzufügen';
  @override
  String get labAddReportHint => 'Als Foto oder PDF';
  @override
  String get you => 'Du';
  @override
  String get household => 'Haushalt';
  @override
  String get householdDescription =>
      'Führe ein Tagebuch für mehr als eine Person';
  @override
  String get householdHint =>
      'Alle hier haben eigene Pläne, Dosen, Stellen und Kurven. Körperwerte, Essen und Fotos gibt es nur für dich.';
  @override
  String diaryOf({required Object name}) => 'Tagebuch: ${name}';
  @override
  String get switchPerson => 'Person wechseln';
  @override
  String get whoseDiary => 'Wessen Tagebuch?';
  @override
  String get addPerson => 'Person hinzufügen';
  @override
  String get archivedPeople => 'Archiviert';
  @override
  String get nameTaken => 'Diesen Namen hat hier schon jemand';
  @override
  String get newPersonHint =>
      'Hake an, was dieser Person gehört. Es zieht mit allen Dosen zu ihr um.';
  @override
  String get theirSchedules => 'Welche Pläne gehören dieser Person?';
  @override
  String schedulesOf({required Object name}) => 'Pläne: ${name}';
  @override
  String get goesAlong => 'Zieht mit um';
  @override
  String get goesAlongHint => 'Mit Verlauf, ausgelassenen Tagen und Stellen';
  @override
  String get keepSuppliesForThem => 'Vorrat nur für diese Person';
  @override
  String get onlyForThese => 'Nur hierfür benutzt';
  @override
  String get notUsedYet => 'Noch nicht benutzt';
  @override
  String get handOver => 'Übergeben';
  @override
  String get handOverDescription =>
      'Gib diesen Plan jemand anderem im Haushalt';
  @override
  String handOverTo({required Object name}) => 'Wer bekommt ${name}?';
  @override
  String handedOver({required Object name, required Object person}) =>
      '${name} gehört jetzt zu: ${person}';
  @override
  String get yourselfHint => 'Das bist du. Ohne Namen schreibt Nikki „Du“.';
  @override
  String get theirDiary => 'In diesem Tagebuch';
  @override
  String get archivePerson => 'Archivieren';
  @override
  String get archivePersonHint =>
      'Nikki blendet dieses Tagebuch aus und erinnert nicht mehr daran. Nichts wird gelöscht.';
  @override
  String get restorePerson => 'Zurückholen';
  @override
  String get restorePersonHint =>
      'Das Tagebuch und seine Erinnerungen kommen zurück.';
  @override
  String deletePersonQuestion({required Object name}) => '${name} löschen?';
  @override
  String get deletePersonHint =>
      'Das Tagebuch und die Einstellungen dieser Person werden gelöscht. Das lässt sich nicht rückgängig machen.';
  @override
  String get deletePersonSupplies =>
      'Gemeinsame Vorräte bleiben, mit dem, was noch drin ist.';
  @override
  String get everybody => 'Alle';
  @override
  String keptFor({required Object name}) => 'Nur für: ${name}';
  @override
  String get keptForEverybody => 'Für alle';
  @override
  String get keptForHint => 'Wer daraus Dosen nehmen kann';
  @override
  String usedBy({required Object name}) => 'Schon benutzt von: ${name}';
  @override
  String get importBodyOnlyYours =>
      'Diese Datei enthält Körperwerte oder Essen. Die führt Nikki nur für dich. Wechsle zum Import in dein eigenes Tagebuch.';
  @override
  String get importInFile => 'In der Datei';
  @override
  String importSectionRead({required Object read, required Object count}) =>
      '${read} von ${count} können importiert werden';
  @override
  String get importNotices => 'Gut zu wissen';
  @override
  String get importQuestions => 'Stimmt das?';
  @override
  String get importSimilar =>
      'So eine Dosis ist schon in Nikki. Kreuze sie nur an, wenn es eine andere ist.';
  @override
  String get importPeople => 'Personen';
  @override
  String get importPerson => 'Person';
  @override
  String get importScheduleStates => 'Details der Zeitpläne';
  @override
  String get importScheduleChanges => 'Änderungen der Zeitpläne';
  @override
  String get importSkippedDoses => 'Ausgelassene und verpasste Dosen';
  @override
  String get importIntakeDetails => 'Details der Dosen';
  @override
  String get importIntakeSupplies => 'Vials der Dosen';
  @override
  String get importVials => 'Details der Vials';
  @override
  String get importFiles => 'Fotos und PDFs';
  @override
  String get importNoPlace => 'Dafür hat Nikki keinen Platz';
  @override
  String get importUnknownShape =>
      'Diese Art von Eintrag kennt Nikki noch nicht';
  @override
  String get importUnknownWord => 'Dieses Wort kennt Nikki nicht';
  @override
  String get importPartUnreadable => 'Konnte nicht gelesen werden';
  @override
  String get importLeftOut => 'Das hast du weggelassen';
  @override
  String get importUnclear => 'Nikki kann nicht erkennen, wozu es gehört';
  @override
  String get importNoDose => 'Als genommen markiert, aber ohne Dosis dazu';
  @override
  String get importDoubled => 'Doppelt in der Datei';
  @override
  String get importUnanswered => 'Ohne Antwort';
  @override
  String importUnusedCount({required Object reason, required Object count}) =>
      '${reason} (${count})';
  @override
  String importUnknownZone({required Object zone}) =>
      'Nikki kennt die Zeitzone „${zone}“ aus dieser Datei nicht und weiß deshalb nicht, wann deine Dosen waren. Stell deine Zeitzone in Peptide Tracker ein und exportiere noch mal.';
  @override
  String get importNewerExport =>
      'Dieser Export ist neuer als die, die Nikki kennt. Nikki nimmt, was es versteht, und listet den Rest auf.';
  @override
  String importRhythmUnknown({required Object name}) =>
      'Den Rhythmus von ${name} kann Nikki nicht übernehmen. Der Zeitplan kommt als „Nach Bedarf“, die bisherigen Dosen bleiben, wie sie waren.';
  @override
  String importFromAccount({required Object email}) =>
      'Diese Datei ist aus dem Konto ${email}. Peptide Tracker schreibt ein Konto in eine Datei.';
  @override
  String get importNoSupplies => 'In dieser Datei sind keine Vorräte.';
  @override
  String get importStockAsInFile =>
      'Was in deinen Vials übrig ist, kommt aus der Datei. Importierte Dosen werden nicht noch mal abgezogen.';
  @override
  String get importEntryTimesUnused =>
      'Wann ein Eintrag gemacht oder zuletzt geändert wurde, speichert Nikki nicht.';
  @override
  String importTwoPeople({required Object name}) =>
      '„${name}“ hat dieselbe Stelle doppelt. Falls zwei Leute so heißen, kann Nikki sie nicht unterscheiden und hält sie für eine Person.';
  @override
  String importOtherZone({required Object other, required Object zone}) =>
      'Manche Uhrzeiten in der Datei sind mit ${other} markiert, was nicht zu ${zone} passt. Nikki liest sie als Zeiten in ${zone}.';
  @override
  String importNightMissing({required Object name, required Object date}) =>
      '${name}: An die erste Dosis in der Nacht zum ${date} erinnert Nikki nicht. Dosen vor 4:00 gehören in Nikki zum Vortag.';
  @override
  String importNightTooMany({required Object name, required Object date}) =>
      '${name} erinnert einmal zu viel, in der Nacht zum ${date}. Dosen vor 4:00 gehören in Nikki zum Vortag.';
  @override
  String get importNotNeeded => 'Braucht Nikki nicht';
  @override
  String importWhoIs({required Object name}) => 'Wer ist ${name}?';
  @override
  String get importWhoMe => 'Das bin ich';
  @override
  String get importWhoAdd => 'Jemand anderes, als Person hinzufügen';
  @override
  String get importWhoLeaveOut => 'Weglassen';
  @override
  String importWhichVial({required Object compound}) =>
      'Aus welchem Vial ist ${compound}?';
  @override
  String get importVialUnknown => 'Weiß ich nicht';
  @override
  String importVialMixedOn({required Object name, required Object date}) =>
      '${name}, gemischt am ${date}';
  @override
  String importVialLeft({required Object amount}) => 'noch ${amount}';
  @override
  String get importSectionAccount => 'Konto';
  @override
  String get importSectionPlannedDoseHistory => 'Geplante Dosen';
  @override
  String get importSectionDoseHistory => 'Eingetragene Dosen';
  @override
  String get importSectionVolumeAdjustments => 'Korrigierte Mengen';
  @override
  String get importSectionCoas => 'Analysezertifikate';
  @override
  String get importSectionHealthConnection => 'Verbundene Gesundheits-App';
  @override
  String get importSectionLabReports => 'Laborberichte';
  @override
  String get importSectionLabReportUploads => 'Hochgeladene Laborberichte';
  @override
  String get importSectionHealthExports => 'Gesundheits-Exporte';
  @override
  String get importSectionProfileAnswers => 'Antworten über dich';
  @override
  String get importSectionReminders => 'Einstellungen der Erinnerungen';
  @override
  String get importSectionLearningProgress => 'Kurse';
  @override
  String get importSectionCommunityQuestions => 'Fragen in der Community';
  @override
  String get importSectionCommunityReplies => 'Antworten in der Community';
  @override
  String get importSectionCommunityWins => 'Erfolge in der Community';
  @override
  String get importSectionCommunityIntro => 'Vorstellung in der Community';
  @override
  String get importSectionAssistantConversation => 'Chat mit dem Assistenten';
  @override
  String get importFieldEmail => 'E-Mail';
  @override
  String get importFieldPhone => 'Telefon';
  @override
  String get importFieldCountryAtSignup => 'Land bei der Anmeldung';
  @override
  String get importFieldLatestCountry => 'Letztes Land';
  @override
  String get importFieldPrivacyRegion => 'Datenschutz-Region';
  @override
  String get importFieldClockFormat => '12 oder 24 Stunden';
  @override
  String get importFieldGender => 'Geschlecht';
  @override
  String get importFieldHeight => 'Größe';
  @override
  String get importFieldGoalWeight => 'Zielgewicht';
  @override
  String get importFieldJoined => 'Dabei seit';
  @override
  String get importFieldMeasurementSystem => 'Einheiten';
  @override
  String get importFieldCalendarWeekStartsOn => 'Wochenstart';
  @override
  String get importFieldColor => 'Farbe';
  @override
  String get importFieldNotes => 'Notizen';
  @override
  String get importFieldDeliveryMethod => 'Art der Einnahme';
  @override
  String get importFieldRotationGroup => 'Gruppe von Stellen';
  @override
  String get importFieldDoseWhenNeeded => 'Dosis bei Bedarf';
  @override
  String get importFieldDosingSchedules => 'Tage und Uhrzeiten';
  @override
  String get importFieldDosingPattern => 'Rhythmus';
  @override
  String get importFieldWeekdays => 'Wochentage';
  @override
  String get importFieldDoseTimes => 'Uhrzeiten';
  @override
  String get importFieldRepeatEveryDays => 'Abstand in Tagen';
  @override
  String get importFieldDaysOn => 'Tage mit Dosis';
  @override
  String get importFieldDaysOff => 'Tage ohne Dosis';
  @override
  String get importFieldCountingFrom => 'Gezählt ab';
  @override
  String get importFieldSteps => 'Dosis-Stufen';
  @override
  String get importFieldWashouts => 'Pausen';
  @override
  String get importFieldPaused => 'Pausiert';
  @override
  String get importFieldStatus => 'Status';
  @override
  String get importFieldFrom => 'Alter Status';
  @override
  String get importFieldTo => 'Neuer Status';
  @override
  String get importFieldBy => 'Geändert von';
  @override
  String get importFieldTreatmentPlan => 'Zeitplan';
  @override
  String get importFieldDose => 'Dosis';
  @override
  String get importFieldAmount => 'Menge';
  @override
  String get importFieldUnit => 'Einheit';
  @override
  String get importFieldDrawAmount => 'Aufziehmenge';
  @override
  String get importFieldDrawVolumeMl => 'Aufgezogenes Volumen';
  @override
  String get importFieldSecondVialLabel => 'Zweites Vial';
  @override
  String get importFieldSecondVialDrawVolumeMl =>
      'Volumen aus dem zweiten Vial';
  @override
  String get importFieldQuantityUsed => 'Stückzahl';
  @override
  String get importFieldSyringeSizeMl => 'Spritze';
  @override
  String get importFieldDevice => 'Gerät';
  @override
  String get importFieldInventoryKind => 'Art des Vorrats';
  @override
  String get importFieldInventoryLabel => 'Name des Vials';
  @override
  String get importFieldInjectionLocation => 'Stelle';
  @override
  String get importFieldKind => 'Art';
  @override
  String get importFieldCompound => 'Wirkstoff';
  @override
  String get importFieldLabel => 'Name';
  @override
  String get importFieldName => 'Name';
  @override
  String get importFieldUsedFor => 'Person, für die es ist';
  @override
  String get importFieldFor => 'Person';
  @override
  String get importFieldPowder => 'Menge im Vial';
  @override
  String get importFieldComponents => 'Bestandteile';
  @override
  String get importFieldBrand => 'Marke';
  @override
  String get importFieldProductName => 'Produktname';
  @override
  String get importFieldPharmacy => 'Apotheke';
  @override
  String get importFieldLot => 'Chargennummer';
  @override
  String get importFieldBatch => 'Packungsnummer';
  @override
  String get importFieldMixingLiquidVolumeMl => 'Mischflüssigkeit';
  @override
  String get importFieldRemainingVolumeMl => 'Restmenge';
  @override
  String get importFieldMixingLiquidLabel => 'Name der Mischflüssigkeit';
  @override
  String get importFieldMixingLiquidContributions =>
      'Flüssigkeit aus mehreren Flaschen';
  @override
  String get importFieldBatchAdded => 'Packung';
  @override
  String get importFieldMixed => 'Gemischt am';
  @override
  String get importFieldOpened => 'Angebrochen am';
  @override
  String get importFieldExpires => 'Haltbar bis';
  @override
  String get importFieldPrintedExpiration => 'Aufgedrucktes Ablaufdatum';
  @override
  String get importFieldDiscardAfter => 'Wegwerfen am';
  @override
  String get importFieldFlagged => 'Markierung';
  @override
  String get importFieldWarnings => 'Warnungen';
  @override
  String get importFieldCountryOfOrigin => 'Herkunftsland';
  @override
  String get importFieldContainers => 'Anzahl der Behälter';
  @override
  String get importFieldVolumeMl => 'Volumen';
  @override
  String get importFieldContainer => 'Art des Vorrats';
  @override
  String get importFieldStarts => 'Beginn';
  @override
  String get importFieldEnds => 'Ende';
  @override
  String get importFieldTaken => 'Zeitpunkt';
  @override
  String get importFieldChanged => 'Zeitpunkt';
  @override
  String get importFieldScheduledFor => 'Zeitpunkt';
  @override
  String get importFieldAnswered => 'Antwort';
  @override
  String get importFieldAnswer => 'Antwort';
  @override
  String get importFieldAsked => 'Gefragt am';
  @override
  String get importFieldOptionsOffered => 'Angebotene Antworten';
  @override
  String get importFieldWeekFrom => 'Erster Tag';
  @override
  String get importFieldWeekTo => 'Letzter Tag';
  @override
  String get importFieldGoal => 'Ziel';
  @override
  String get importFieldExperienceLevel => 'Erfahrung';
  @override
  String get importFieldSourcing => 'Bezugsquelle';
  @override
  String get importFieldMonthlySpend => 'Monatliche Ausgaben';
  @override
  String get importFieldAgeRange => 'Alter';
  @override
  String get importFieldWearableType => 'Wearable';
  @override
  String get importFieldBloodTestingFrequency => 'Häufigkeit der Bluttests';
  @override
  String get importFieldReferralSource => 'Wie du die App gefunden hast';
  @override
  String get importFieldReferralDetail =>
      'Details, wie du die App gefunden hast';
  @override
  String get importFieldProviderInterest => 'Interesse an Behandlern';
  @override
  String get importFieldPeptideTestingInterests => 'Interesse an Peptid-Tests';
  @override
  String get importFieldPeptideTestingFrequency =>
      'Häufigkeit der Peptid-Tests';
  @override
  String get importFieldPeptideTestingBudget => 'Budget für Peptid-Tests';
  @override
  String get importFieldCompleted => 'Beantwortet am';
  @override
  String get importFieldType => 'Art der Erinnerung';
  @override
  String get importFieldEnabled => 'An oder aus';
  @override
  String get importFieldSkipReason => 'Grund';
  @override
  String get importFieldSkipReasonText => 'Grund';
  @override
  String get importLiquids => 'Flüssigkeiten';
  @override
  String get importSectionInjectionLocations => 'Stellen';
  @override
  String get allDoses => 'Alle Dosen';
  @override
  String get overviewTitle => 'Alles in einem Diagramm';
  @override
  String get overviewSubtitle =>
      'Dosen, Werte und Symptome auf einer Zeitachse';
  @override
  String get overviewRows => 'Zeilen wählen';
  @override
  String get overviewShown => 'Angezeigt';
  @override
  String get overviewOrderHint =>
      'Halte eine Zeile gedrückt und zieh sie an ihren Platz.';
  @override
  String get overviewSuggestion => 'Zurück zum Vorschlag';
  @override
  String get overviewNoRows => 'Keine Zeile ist ausgewählt.';
  @override
  String get overviewEmpty =>
      'Noch ist nichts eingetragen, das in ein Diagramm passt.';
  @override
  String get overviewAllTime => 'Alles';
  @override
  String showRow({required Object name}) => '${name} anzeigen';
  @override
  String hideRow({required Object name}) => '${name} ausblenden';
  @override
  String get moveUp => 'Nach oben';
  @override
  String get moveDown => 'Nach unten';
  @override
  String get shadeDays => 'Tage hinterlegen';
  @override
  String get shadeDaysHint =>
      'Hinterlegt die Tage, an denen ein Wirkstoff lief, ohne Pausen und ohne freie Tage oder Wochen.';
  @override
  String get shadeNothing => 'Nichts';
  @override
  String shadedCompound({required Object compound}) =>
      'Hinterlegt: ${compound}';
  @override
  String compoundRan({required Object compound}) => '${compound} lief';
  @override
  String get curvesAndHormones => 'Hormone und Kurven';
  @override
  String get bloodTest => 'Bluttest';
  @override
  String get nightSky => 'Nachthimmel';
  @override
  String get nightSkyHint => 'Ein Stern für jeden Tag mit allen Einnahmen';
  @override
  String get nightSkyEmpty =>
      'Hier erscheint ein Stern für jeden Tag, an dem du alles Fällige genommen hast.';
  @override
  String get nightSkyTap => 'Tippe auf einen Stern, um seinen Tag zu sehen';
  @override
  String get recap => 'Rückblick';
  @override
  String get recapHint => 'Drei Monate in Zahlen';
  @override
  String get recapEmpty => 'In diesen drei Monaten wurde nichts eingetragen.';
  @override
  String get recapRunning => 'Diese drei Monate laufen noch.';
  @override
  String get previousSeason => 'Vorige drei Monate';
  @override
  String get nextSeason => 'Nächste drei Monate';
  @override
  String get dosesTaken => 'Einnahmen';
  @override
  String get longestRun => 'Längste Serie';
  @override
  String get mostUsedSites => 'Meistgenutzte Stellen';
  @override
  String get showsNightSky => 'Nachthimmel und Rückblick';
  @override
  String get showsNightSkyHint => 'Beide stehen auf der Seite „Einnahmen“.';
  @override
  String get progressPhotos => 'Verlaufsfotos';
  @override
  String get addProgressPhoto => 'Foto hinzufügen';
  @override
  String get editProgressPhoto => 'Foto ändern';
  @override
  String get deleteProgressPhoto => 'Dieses Foto löschen?';
  @override
  String get deleteProgressPhotos => 'Alle Fotos löschen';
  @override
  String get deleteProgressPhotoHint =>
      'Das lässt sich nicht rückgängig machen. Backups, die es schon gibt, behalten, was darin ist.';
  @override
  String get noProgressPhotos =>
      'Noch keine Fotos. Sie bleiben in Nikki auf diesem Handy und tauchen nie in deiner Galerie auf.';
  @override
  String get pose => 'Pose';
  @override
  String get poseFront => 'Vorne';
  @override
  String get poseSide => 'Seite';
  @override
  String get poseBack => 'Hinten';
  @override
  String get poseFace => 'Gesicht';
  @override
  String get poseOther => 'Andere Pose';
  @override
  String get allPoses => 'Alle Posen';
  @override
  String get photoDate => 'Datum';
  @override
  String get choosePhoto => 'Foto wählen';
  @override
  String get photoStrippedHint =>
      'Nikki behält eine eigene Kopie ohne Ort, Gerät und Namen. Das Foto, das du wählst, bleibt, wo es ist.';
  @override
  String get notAPhoto => 'Nikki kann diese Datei nicht als Foto lesen.';
  @override
  String get photoMissing => 'Dieses Foto ist nicht auf diesem Handy.';
  @override
  String get comparePhotos => 'Vergleichen';
  @override
  String get compareNeedsTwo => 'Zum Vergleichen brauchst du zwei Fotos.';
  @override
  String get changePhoto => 'Anderes Foto wählen';
  @override
  String get noWeightThatDay => 'Kein Gewicht an dem Tag';
  @override
  String photoOf({required Object pose, required Object date}) =>
      '${pose}, ${date}';
  @override
  String get photoSettings => 'Foto-Einstellungen';
  @override
  String get photosInBackups => 'Verlaufsfotos in Backups';
  @override
  String get photosInBackupsHint =>
      'Wer ein Backup bekommt, kann sie ansehen. Ist das aus, fehlen sie in neuen Backups und sind weg, wenn du dieses Handy verlierst. Backups, die es schon gibt, behalten sie.';
  @override
  String get allowPhotoScreenshots => 'Screenshots erlauben';
  @override
  String get allowPhotoScreenshotsHint =>
      'Ist das aus, sperrt Android Screenshots der Seiten mit Fotos, auch deine. Die Liste der letzten Apps verbirgt sie. Vor Android 13 tut sie das nur, solange das hier aus ist.';
  @override
  String get camera => 'Kamera';
  @override
  String get cameraDenied =>
      'Nikki darf die Kamera nicht benutzen. Du kannst stattdessen ein Foto wählen oder die Kamera in den Einstellungen von Android erlauben.';
  @override
  String get cameraFailed =>
      'Die Kamera ist nicht gestartet. Du kannst stattdessen ein Foto wählen.';
  @override
  String get openAppSettings => 'Einstellungen öffnen';
  @override
  String get switchCamera => 'Kamera wechseln';
  @override
  String get showGuide => 'Letztes Foto zeigen';
  @override
  String get hideGuide => 'Letztes Foto ausblenden';
  @override
  String get guideStrength => 'Wie stark das letzte Foto zu sehen ist';
  @override
  String get restoreKeepsPhotos =>
      'Deine Verlaufsfotos sind nicht in diesem Backup. Sie bleiben auf diesem Handy.';
  @override
  String get besidesQuestion => 'Wo sind die Fotos?';
  @override
  String get restoreWithoutFiles => 'Ohne sie';
  @override
  String get injectionTypeNotChosen => 'Nicht gewählt';
  @override
  String get injectionTypeQuestion => 'Unter die Haut oder in den Muskel?';
  @override
  String get injectionIntoMuscle => 'In den Muskel';
  @override
  String get injectionUnderSkin => 'Unter die Haut';
  @override
  String get injectionIntoVein => 'In eine Vene';
  @override
  String get lessThanOneDoseLeft => 'Weniger als eine Dosis übrig';
  @override
  String missingInSupply({required Object amount}) => 'es fehlen ${amount}';
  @override
  String get keptForQuestion => 'Für wen';
  @override
  String get leftInStarted => 'Was noch darin ist';
  @override
  String get leftInStartedHint =>
      'Nur wenn schon angebrochen. Leer heißt voll.';
  @override
  String get anotherLikeThis => 'Noch eins davon hinzufügen';
  @override
  String get anotherLikeThisHint =>
      'Alles ausgefüllt, nur ohne Charge, Daten, Notizen und Dateien';
  @override
  String get schedulesUsingIt => 'Gebraucht für';
  @override
  String get addSupply => 'Vorrat hinzufügen';
  @override
  String startedOn({required Object date}) => 'Begonnen am ${date}';
  @override
  String get color => 'Farbe';
  @override
  String get colorRed => 'Rot';
  @override
  String get colorOrange => 'Orange';
  @override
  String get colorYellow => 'Gelb';
  @override
  String get colorGreen => 'Grün';
  @override
  String get colorTeal => 'Türkis';
  @override
  String get colorBlue => 'Blau';
  @override
  String get colorPurple => 'Lila';
  @override
  String get colorPink => 'Pink';
  @override
  String get allTaken => 'Alles genommen';
  @override
  String get skipAll => 'Alles auslassen';
  @override
  String enterAllAsTaken({required Object time}) =>
      'Alles für ${time} als genommen eintragen';
  @override
  String get everyDay => 'Jeden Tag';
  @override
  String takenInLastDays({required Object percent, required Object count}) =>
      '${percent} % in den letzten ${count} Tagen genommen';
  @override
  String get deleteScheduleHint => 'Die eingetragenen Dosen bleiben.';
  @override
  String countsFromDate({required Object date}) => 'Zählt ab ${date}';
  @override
  String get clearDays => 'Leeren';
  @override
  String everythingFor({required Object time}) => 'Alles für ${time}';
  @override
  String get library => 'Bibliothek';
  @override
  String get librarySearch => 'Name suchen';
  @override
  String get libraryInDiary => 'In deinem Tagebuch';
  @override
  String get libraryOwn => 'Eigene Wirkstoffe';
  @override
  String get libraryTopics => 'Nach Thema';
  @override
  String get libraryTopicsHint =>
      'Die Themen helfen dir, einen Namen zu finden. Sie sagen nicht, was ein Wirkstoff bewirkt.';
  @override
  String get libraryNoMatch => 'Kein Wirkstoff mit diesem Namen';
  @override
  String librarySearchFacts({required Object query}) =>
      'Alle Fakten nach „${query}“ durchsuchen';
  @override
  String get topicWeightAndBloodSugar => 'Gewicht und Blutzucker';
  @override
  String get topicHormones => 'Hormone';
  @override
  String get topicHormoneBlockers => 'Hormonblocker';
  @override
  String get topicGrowthHormoneAndMuscle => 'Wachstumshormon und Muskeln';
  @override
  String get topicTissueAndImmuneSystem => 'Gewebe und Immunsystem';
  @override
  String get topicSkinAndHair => 'Haut, Haare und Bräune';
  @override
  String get topicSexualityAndFertility => 'Sexualität und Fruchtbarkeit';
  @override
  String get topicBrainAndSleep => 'Gehirn und Schlaf';
  @override
  String get topicCellsAndAging => 'Zellen und Altern';
  @override
  String get topicVitamins => 'Vitamine';
  @override
  String get topicMineralsAndNutrients => 'Mineralstoffe und mehr';
  @override
  String get topicOtherMedicines => 'Andere Medikamente';
  @override
  String get noFacts => 'Keine Fakten in Nikki';
  @override
  String noFactsOn({required Object name}) =>
      'Nikki hat keine Fakten zu ${name}.';
  @override
  String onlyFactsOnParts({required Object name}) =>
      'Nikki hat keine Fakten zu ${name} als Kombination. Unten stehen die Fakten zu den Bestandteilen.';
  @override
  String aboutCompound({required Object name}) => 'Über ${name}';
  @override
  String get aspectStatus => 'Zulassung und Behörden';
  @override
  String get aspectMechanism => 'Was es ist';
  @override
  String get aspectStudied => 'An Menschen untersucht';
  @override
  String get aspectDose => 'Dosis in Fachinformation oder Studie';
  @override
  String get aspectTaking => 'Anwendung';
  @override
  String get aspectSideEffects => 'Nebenwirkungen';
  @override
  String get aspectWarnings => 'Warnhinweise';
  @override
  String get aspectStorage => 'Lagerung';
  @override
  String get aspectUnits => 'Einheiten';
  @override
  String get aspectLabs => 'Bluttests';
  @override
  String factsAboutSeveral({required Object names}) => 'Über mehrere: ${names}';
  @override
  String factsAbout({required Object names}) => 'Über ${names}';
  @override
  String factsOnPart({required Object names}) =>
      'Zu einem Bestandteil: ${names}';
  @override
  String factsTogetherWith({required Object names}) => 'Zusammen mit ${names}';
  @override
  String get swallowedMedicines => 'Medikamenten zum Schlucken';
  @override
  String namesJoined({required Object names, required Object last}) =>
      '${names} und ${last}';
  @override
  String get course => 'Kurs';
  @override
  String get courseDescription =>
      'Kurze Lektionen aus Fakten mit ihren Quellen';
  @override
  String get courseStart => 'Mit der ersten Lektion anfangen';
  @override
  String get courseContinue => 'Weitermachen';
  @override
  String get lessonDone => 'Erledigt';
  @override
  String get lessonMarkDone => 'Als erledigt markieren';
  @override
  String get lessonMarkOpen => 'Als nicht erledigt markieren';
  @override
  String get lessonNext => 'Nächste Lektion';
  @override
  String get courseExample => 'Beispiel mit erfundenen Zahlen';
  @override
  String get examplePowder => 'Pulver';
  @override
  String get exampleLiquid => 'Dazugegebene Flüssigkeit';
  @override
  String get exampleDose => 'Dosis';
  @override
  String exampleDraw({required Object liquid}) =>
      'Aufziehen mit ${liquid} Flüssigkeit';
  @override
  String exampleVitaminD({required Object amount}) => '${amount} Vitamin D';
  @override
  String get placeMixingCalculator => 'Mischrechner ausprobieren';
  @override
  String get placeHalfLifeCalculator => 'Halbwertszeit-Rechner ausprobieren';
  @override
  String get placeNewVial => 'Ein Vial eintragen';
  @override
  String get placeNewSchedule => 'Einen Zeitplan anlegen';
  @override
  String get placeDoseCalendar => 'Kalender öffnen';
  @override
  String get placeSites => 'Deine Anwendungsstellen verwalten';
  @override
  String get placeSymptoms => 'Symptome aufschreiben';
  @override
  String get placeNewBloodTest => 'Einen Bluttest eintragen';
  @override
  String get placeUnits => 'Deine Einheiten wählen';
  @override
  String get placeMeasurements => 'Deine Messwerte öffnen';
  @override
  String get placeOverview => 'Alles in einem Diagramm ansehen';
  @override
  String get placeFacts => 'Alle Fakten durchsuchen';
  @override
  String get newBlend => 'Neue Mischung';
  @override
  String get editBlend => 'Mischung bearbeiten';
  @override
  String get blendKeepsVials =>
      'Vials, die du schon hast, bleiben, wie sie sind.';
  @override
  String get blendNeedsTwo =>
      'Eine Mischung braucht mindestens zwei Wirkstoffe.';
  @override
  String calculatorMissing({required Object what}) => 'Es fehlt noch: ${what}';
  @override
  String calculatorAmountOf({required Object name}) => 'Menge von ${name}';
  @override
  String get calculatorFromSchedule =>
      'Wirkstoff und Dosis aus einem Plan nehmen';
  @override
  String get calculatorDoseOf => 'Die Dosis gilt für';
  @override
  String get calculatorFullDoses => 'Volle Dosen in diesem Vial';
  @override
  String get calculatorDosesLeft => 'Volle Dosen übrig';
  @override
  String get calculatorSave => 'Als Vorrat speichern';
  @override
  String get calculatorStartOver => 'Neu anfangen';
  @override
  String get everybodyHint =>
      'Heutige und überfällige Dosen von allen auf der Startseite';
  @override
  String otherPagesOf({required Object name}) => 'Andere Seiten: ${name}';
  @override
  String onlyOnePerson({required Object name}) =>
      'Diese Seite: ${name}. Die Startseite zeigt alle.';
  @override
  String dueForOthers({required Object names}) => 'Dosis fällig: ${names}';
  @override
  String get showEverybody => 'Alle zeigen';
  @override
  String importWhichUnit({required Object what, required Object value}) =>
      '${what} in der Datei: ${value}. Welche Einheit?';
  @override
  String get longestGoalRun => 'Längste Serie bis zum Ziel';
  @override
  String get currentGoalRun => 'Serie bis jetzt';
  @override
  String get importHeightOnlyYours =>
      'Größe und Zielgewicht führt Nikki nur für dich. Hier fehlen sie.';
  @override
  String get LevelsCalibration => 'Kurve an Bluttests anpassen';
  @override
  String get LevelsCalibrationDescription =>
      'Gleicht die geschätzte Kurve an deine gemessenen Werte an';
  @override
  String get addWastedAmount => 'Verworfene Menge hinzufügen';
  @override
  String get clear => 'Leeren';
  @override
  String get addDeadSpace => 'Totraum hinzufügen';
  @override
  String get suggested => 'Vorschlag';
  @override
  String get deadSpaceStandard => 'Standard';
  @override
  String get deadSpaceLowDeadSpaceSyringe => 'Spritze mit wenig Totraum';
  @override
  String get deadSpaceLowDeadSpaceNeedle => 'Nadel mit wenig Totraum';
  @override
  String get deadSpaceFixedNeedle => 'Spritze mit fester Nadel';
  @override
  String get deadSpaceCustom => 'Eigener Wert';
  @override
  String get enterDeadSpace => 'Totraum eintippen';
  @override
  String get syringeType => 'Art der Spritze';
  @override
  String get needleType => 'Art der Nadel';
  @override
  String get notSpecified => 'Nicht angegeben';
  @override
  String get syringeTypeStandard => 'Standard';
  @override
  String get syringeTypeLowDeadSpace => 'Wenig Totraum';
  @override
  String get syringeTypeFixedNeedle => 'Feste Nadel';
  @override
  String get needleTypeStandard => 'Standard';
  @override
  String get needleTypeLowDeadSpace => 'Wenig Totraum';
  @override
  String get ok => 'OK';
  @override
  String get halfLifeHighestToLowest => 'Höchster zu niedrigstem Stand';
  @override
  String halfLifeRatio({required Object number}) => '${number} zu 1';
  @override
  String halfLifeRatioAbove({required Object number}) => 'über ${number} zu 1';
  @override
  String energyCountedFrom({required Object days}) =>
      'Berechnet aus Wiegungen an ${days} Tagen.';
  @override
  String get curveOnlyArithmetic =>
      'Reine Rechnung: Eine Dosis zählt sofort und ganz. Mit jeder Halbwertszeit verschwindet die Hälfte des Rests. Nur Dosen, Zeiten und die Halbwertszeit gehen ein. Es ist kein Blutwert.';
  @override
  String get exportForMona => 'Für Mona speichern';
  @override
  String get exportForMonaDescription =>
      'Eine Datei, die Mona wiederherstellen kann, falls du Nikki verlässt';
  @override
  String get monaFileReplaces =>
      'Stellst du die Datei in Mona wieder her, ersetzt sie dort alles. In Nikki ändert sich nichts.';
  @override
  String get monaFileEmpty =>
      'In diesem Tagebuch ist nichts, was Mona lesen kann.';
  @override
  String get monaFileHolds => 'In der Datei';
  @override
  String monaFileHoldsDiaryOf({required Object name}) =>
      'In der Datei, nur aus diesem Tagebuch: ${name}';
  @override
  String get monaFileLeavesOut =>
      'Nicht in der Datei, Mona kann es nicht lesen';
  @override
  String get monaFileLacks => 'Nicht in der Datei, Mona hat keinen Platz dafür';
  @override
  String get monaFileLacksSettings => 'Monas Backups enthalten keine';
  @override
  String get monaFileLacksPeople => 'Nicht in der Datei, andere Personen';
  @override
  String get monaLacksScheduleRhythm =>
      'Zeitpläne mit freien Tagen, Dosisstufen oder Zeiten je nach Wochentag';
  @override
  String get monaLacksScheduleRoute =>
      'Zeitpläne mit der Anwendungs­art „Nasal“ oder „Andere“';
  @override
  String get monaLacksScheduleAmount => 'Zeitpläne ohne Menge';
  @override
  String get monaLacksDoseRoute =>
      'Dosen mit der Anwendungs­art „Nasal“ oder „Andere“';
  @override
  String get monaLacksDoseIntravenous => 'Intravenöse Dosen';
  @override
  String get monaLacksDoseAmount => 'Dosen ohne Menge';
  @override
  String get monaLacksDoseWaste => 'Dosen mit Verlust in Klicks oder Dosen';
  @override
  String get monaLacksSupplyRoute =>
      'Vorräte mit der Anwendungs­art „Nasal“ oder „Andere“';
  @override
  String get monaLacksSupplyMeasure => 'Pens, die Dosen oder Klicks zählen';
  @override
  String get monaLacksSupplyAmount => 'Vorräte ohne Menge';
  @override
  String get monaLacksScheduleChanges =>
      'Pausen, Enden und Änderungen der Zeitpläne';
  @override
  String get monaLacksScheduleNotes => 'Notizen der Zeitpläne';
  @override
  String get monaLacksScheduleColors => 'Farben der Zeitpläne';
  @override
  String get monaLacksScheduleDetails =>
      'Zeitpläne mit Enddatum, Mahlzeit, Aufzieh­menge, Stellengruppe oder Art der Injektion';
  @override
  String get monaLacksFurtherVials =>
      'Dosen aus zwei Vials, Mona bekommt nur das erste';
  @override
  String get monaLacksSiteGroups => 'Gruppen von Stellen';
  @override
  String get monaLacksPens => 'Details der Pens';
  @override
  String get monaLacksSprays => 'Details der Sprays';
  @override
  String get monaLacksPacks => 'Details der Tabletten und anderer Stücke';
  @override
  String get monaLacksPowders => 'Pulver';
  @override
  String get monaLacksSupplyNotes => 'Notizen der Vorräte und Packungen';
  @override
  String get monaLacksBodyValues => 'Gewicht und Körperwerte';
  @override
  String get monaLacksCompounds =>
      'Wirkstoffe, die du hinzugefügt oder geändert hast';
  @override
  String get monaLacksHalfLives => 'Eingetragene Halbwerts­zeiten';
  @override
  String daysAgoCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'vor einem Tag',
        other: 'vor ${count} Tagen',
      );
  @override
  String inDaysCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'in ${count} Tag',
        other: 'in ${count} Tagen',
      );
  @override
  String scheduleFrequencyEveryNDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Jeden Tag',
        other: 'Alle ${count} Tage',
      );
  @override
  String schedulesCreated({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} erstellt',
        other: '${count} erstellt',
      );
  @override
  String remaining({required num count, required Object unit}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} ${unit} verbleibend',
        other: '${count} ${unit} verbleibend',
      );
  @override
  String syringeRemaining({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '1 Spritze verbleibend',
        other: '${count} Spritzen verbleibend',
      );
  @override
  String wipeRemaining({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '1 Tupfer verbleibend',
        other: '${count} Tupfer verbleibend',
      );
  @override
  String needleRemaining({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '1 Nadel verbleibend',
        other: '${count} Nadeln verbleibend',
      );
  @override
  String glovesRemaining({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '1 Handschuh verbleibend',
        other: '${count} Handschuhe verbleibend',
      );
  @override
  String bandageRemaining({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '1 Pflaster verbleibend',
        other: '${count} Pflaster verbleibend',
      );
  @override
  String administrationRouteUnitMl({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'ml',
        other: 'ml',
      );
  @override
  String administrationRouteUnitPill({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Tablette',
        other: 'Tabletten',
      );
  @override
  String administrationRouteUnitPatch({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Pflaster',
        other: 'Pflaster',
      );
  @override
  String administrationRouteUnitPump({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Hub',
        other: 'Hübe',
      );
  @override
  String administrationRouteUnitImplant({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Implantat',
        other: 'Implantate',
      );
  @override
  String administrationRouteUnitSuppository({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Zäpfchen',
        other: 'Zäpfchen',
      );
  @override
  String administrationRouteUnitSpray({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Spray',
        other: 'Sprays',
      );
  @override
  String scheduleFrequencyOnDayEveryNMonths(
          {required num count, required Object day}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Tag ${day}, jeden Monat',
        other: 'Tag ${day}, alle ${count} Monate',
      );
  @override
  String onHrtForDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Seit 1 Tag auf HET',
        other: 'Seit ${count} Tagen auf HET',
      );
  @override
  String onHrtForWeeks({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Seit 1 Woche auf HET',
        other: 'Seit ${count} Wochen auf HET',
      );
  @override
  String onHrtForMonths({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Seit 1 Monat auf HET',
        other: 'Seit ${count} Monaten auf HET',
      );
  @override
  String onHrtForYears({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Seit 1 Jahr auf HET',
        other: 'Seit ${count} Jahren auf HET',
      );
  @override
  String intakesLoggedCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '1 Einnahme erfasst',
        other: '${count} Einnahmen erfasst',
      );
  @override
  String administrationRouteUnitGram({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Gramm',
        other: 'Gramm',
      );
  @override
  String administrationRouteUnitSachet({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Beutel',
        other: 'Beutel',
      );
  @override
  String importDone({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Eintrag importiert',
        other: '${count} Einträge importiert',
      );
  @override
  String importPresent({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Eintrag ist schon in Nikki',
        other: '${count} Einträge sind schon in Nikki',
      );
  @override
  String importSkippedLines({required num count, required Object lines}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '1 Zeile konnte nicht gelesen werden: ${lines}',
        other: '${count} Zeilen konnten nicht gelesen werden: ${lines}',
      );
  @override
  String moreFacts({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} weiterer Fakt',
        other: '${count} weitere Fakten',
      );
  @override
  String unitPieces({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Stück',
        other: 'Stück',
      );
  @override
  String daysOffCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Tag Pause',
        other: '${count} Tage Pause',
      );
  @override
  String daysOnCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Tag Einnahme',
        other: '${count} Tage Einnahme',
      );
  @override
  String pastDosesExplanation({required num count, required Object date}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one:
            '${count} Einnahme war zwischen dem ${date} und heute fällig. Nikki kann sie als pünktlich genommen eintragen. Deine Vorräte bleiben, wie sie sind.',
        other:
            '${count} Einnahmen waren zwischen dem ${date} und heute fällig. Nikki kann sie als pünktlich genommen eintragen. Deine Vorräte bleiben, wie sie sind.',
      );
  @override
  String titrationSteps({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Titration, ${count} Schritt',
        other: 'Titration, ${count} Schritte',
      );
  @override
  String weeksOffCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Woche Pause',
        other: '${count} Wochen Pause',
      );
  @override
  String weeksOnCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Woche Einnahme',
        other: '${count} Wochen Einnahme',
      );
  @override
  String overdueReview({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Dosis durchgehen',
        other: '${count} Dosen durchgehen',
      );
  @override
  String overdueLeft({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Noch ${count} Dosis',
        other: 'Noch ${count} Dosen',
      );
  @override
  String syringeUnits({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Einheit',
        other: 'Einheiten',
      );
  @override
  String dosesToAnswerLater({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Danach fragt Nikki nach ${count} Dosis.',
        other: 'Danach fragt Nikki nach ${count} Dosen.',
      );
  @override
  String appLeftOut({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Wert ergab keinen Sinn und wurde weggelassen',
        other: '${count} Werte ergaben keinen Sinn und wurden weggelassen',
      );
  @override
  String appSkippedDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Tag war nicht lesbar und bleibt, wie er war',
        other: '${count} Tage waren nicht lesbar und bleiben, wie sie waren',
      );
  @override
  String limitPiecesValue({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Ab ${count} Stück',
        other: 'Ab ${count} Stück',
      );
  @override
  String limitDaysValue({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Tag vorher, auf Home und als Erinnerung',
        other: '${count} Tage vorher, auf Home und als Erinnerung',
      );
  @override
  String siteUses({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Dosis',
        other: '${count} Dosen',
      );
  @override
  String portions({required num count, required Object amount}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${amount} Portion',
        other: '${amount} Portionen',
      );
  @override
  String foodWithoutValue({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Ohne 1 Eintrag, der dazu keinen Wert hat',
        other: 'Ohne ${count} Einträge, die dazu keinen Wert haben',
      );
  @override
  String averageOfDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Durchschnitt aus 1 Tag mit Einträgen',
        other: 'Durchschnitt aus ${count} Tagen mit Einträgen',
      );
  @override
  String averageOfValues({required num count, required Object name}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${name}, Durchschnitt aus 1 Tag mit Wert',
        other: '${name}, Durchschnitt aus ${count} Tagen mit Wert',
      );
  @override
  String valueOnDays({required num count, required Object value}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${value} an 1 Tag',
        other: '${value} an ${count} Tagen',
      );
  @override
  String loggedDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '1 Tag mit Einträgen',
        other: '${count} Tage mit Einträgen',
      );
  @override
  String mealAverage({required num count, required Object kcal}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${kcal} an 1 Tag',
        other: '${kcal} im Schnitt, an ${count} Tagen',
      );
  @override
  String timesEaten({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Einmal',
        other: '${count}-mal',
      );
  @override
  String doseCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '1 Dosis',
        other: '${count} Dosen',
      );
  @override
  String daysFound({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '1 Tag',
        other: '${count} Tage',
      );
  @override
  String halfLifeMissing({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Stoff ohne Halbwertszeit',
        other: '${count} Stoffe ohne Halbwertszeit',
      );
  @override
  String hoursName({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Stunde',
        other: 'Stunden',
      );
  @override
  String daysName({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Tag',
        other: 'Tage',
      );
  @override
  String weeksName({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Woche',
        other: 'Wochen',
      );
  @override
  String unitDoses({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Dosis',
        other: 'Dosen',
      );
  @override
  String unitClicks({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Klick',
        other: 'Klicks',
      );
  @override
  String unitSprays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Sprühstoß',
        other: 'Sprühstöße',
      );
  @override
  String labMoreValues({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} weiterer Wert',
        other: '${count} weitere Werte',
      );
  @override
  String countedDoses({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Dosis',
        other: '${count} Dosen',
      );
  @override
  String countedSchedules({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Plan',
        other: '${count} Pläne',
      );
  @override
  String countedSupplies({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Vorrat nur für diese Person',
        other: '${count} Vorräte nur für diese Person',
      );
  @override
  String countedSiteGroups({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Gruppe von Stellen',
        other: '${count} Gruppen von Stellen',
      );
  @override
  String countedBloodTests({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Bluttest',
        other: '${count} Bluttests',
      );
  @override
  String countedSymptoms({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Symptomeintrag',
        other: '${count} Symptomeinträge',
      );
  @override
  String importWhichVialHint({required num count, required Object days}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Dosis, ${days}',
        other: '${count} Dosen, ${days}',
      );
  @override
  String runOfDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Einnahmetag',
        other: '${count} Einnahmetage in Folge',
      );
  @override
  String starsInMonth({required num count, required Object month}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${month}, ${count} Stern',
        other: '${month}, ${count} Sterne',
      );
  @override
  String deleteProgressPhotosQuestion({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Dein Foto löschen?',
        other: 'Alle ${count} Fotos löschen?',
      );
  @override
  String besidesHint({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one:
            'Ein Foto oder Zertifikat liegt neben diesem Backup, im Ordner „nikki_files“. Wähle den Ordner, in dem das Backup liegt.',
        other:
            '${count} Fotos und Zertifikate liegen neben diesem Backup, im Ordner „nikki_files“. Wähle den Ordner, in dem das Backup liegt.',
      );
  @override
  String filesNotRestored({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one:
            'Backup wiederhergestellt. Ein Foto oder Zertifikat wurde nicht gefunden.',
        other:
            'Backup wiederhergestellt. ${count} Fotos und Zertifikate wurden nicht gefunden.',
      );
  @override
  String dosesLeft({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Noch ${count} Dosis',
        other: 'Noch ${count} Dosen',
      );
  @override
  String weekCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Woche',
        other: '${count} Wochen',
      );
  @override
  String factCount({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Fakt',
        other: '${count} Fakten',
      );
  @override
  String factCountOfParts({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Fakt zu den Bestandteilen',
        other: '${count} Fakten zu den Bestandteilen',
      );
  @override
  String jumpToWarnings({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Warnhinweis',
        other: '${count} Warnhinweise',
      );
  @override
  String exampleAfterHalfLives({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: 'Nach ${count} Halbwertszeit',
        other: 'Nach ${count} Halbwertszeiten',
      );
  @override
  String enteredDays({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} eingetragener Tag',
        other: '${count} eingetragene Tage',
      );
  @override
  String monaFileEndless({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one:
            '${count} Zeitplan ist pausiert oder hat ein Ende. Mona kennt beides nicht, dort läuft er weiter.',
        other:
            '${count} Zeitpläne sind pausiert oder haben ein Ende. Mona kennt beides nicht, dort laufen sie weiter.',
      );
  @override
  String monaFileDosesWithoutSchedule({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Dosis kommt ohne ihren Zeitplan mit',
        other: '${count} Dosen kommen ohne ihren Zeitplan mit',
      );
  @override
  String monaFileDosesWithoutSupply({required num count}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
        count,
        one: '${count} Dosis kommt ohne ihren Vorrat mit',
        other: '${count} Dosen kommen ohne ihren Vorrat mit',
      );
}

/// The flat map containing all translations for locale <de>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsDe {
  dynamic _flatMapFunction(String path) {
    return switch (path) {
          'appTitle' => 'Nikki',
          'nav_home' => 'Nikki',
          'nav_intakes' => 'Einnahmen',
          'nav_levels' => 'Werte',
          'nav_supplies' => 'Vorräte',
          'takeAnIntake' => 'Eine Einnahme erfassen',
          'addAnItem' => 'Eintrag hinzufügen',
          'empty_home' =>
            'Beginne, indem du einen Zeitplan in den Einstellungen erstellst',
          'allDone' => 'Alles erledigt!',
          'noIntakesDue' => 'Heute sind keine Einnahmen fällig',
          'upcoming' => 'Bevorstehend',
          'taken' => 'Genommen',
          'yesterday' => 'gestern',
          'tomorrow' => 'morgen',
          'lastTaken' => 'Zuletzt genommen',
          'neverTakenYet' => 'Noch nie genommen',
          'scheduleFrequencyDaily' => 'Täglich',
          'scheduleFrequencyInterval' => 'Intervall',
          'scheduleFrequencyWeekly' => 'Wöchentlich',
          'newUpdateAvailable' => 'Ein neues Update ist verfügbar!',
          'goToSettings' => 'Zu den Einstellungen',
          'settingsTitle' => 'Einstellungen',
          'notifications' => 'Benachrichtigungen',
          'schedulesAndNotifications' => 'Zeitpläne und Benachrichtigungen',
          'general' => 'Allgemein',
          'schedules' => 'Zeitpläne',
          'noSchedules' => 'Keine Zeitpläne',
          'language' => 'Sprache',
          'languageFollowDevice' => 'Gerätesprache verwenden',
          'enableNotifications' => 'Benachrichtigungen aktivieren',
          'enableNotificationsDescription' => 'Erinnerungen senden',
          'notificationsDisabledTitle' => 'Benachrichtigungen sind deaktiviert',
          'clickToOpenSettings' => 'Tippe, um die Einstellungen zu öffnen',
          'exactRemindersDisabled' =>
            'Exakte Erinnerungszeiten sind deaktiviert',
          'remindersDelayed' =>
            'Erinnerungen können sich leicht verzögern. Tippe, um die Einstellungen zu öffnen.',
          'autoUpdate' => 'Automatische Updates',
          'autoUpdateDescription' =>
            'Beim Start der App automatisch nach Updates suchen',
          'checkForUpdates' => 'Nach Updates suchen',
          'checkForUpdatesDescription' =>
            'Manuell nach der neuesten Version suchen\nDies stellt eine Internetverbindung her\n(Es werden keine Daten gesendet)',
          'appVersion' => ({required Object version}) =>
              'Nikki ${version}, eine veränderte Fassung von Mona',
          'exportFailed' => ({required Object error}) =>
              'Export fehlgeschlagen: ${error}',
          'importDataTitle' => 'Daten importieren',
          'importDataSubtitle' =>
            'Daten aus einer JSON-Sicherung wiederherstellen',
          'importDataOverwriteWarning' =>
            'Dadurch werden alle aktuellen Daten durch das Backup überschrieben. Diese Aktion kann nicht rückgängig gemacht werden. Möchtest du fortfahren?',
          'importConfirm' => 'Importieren',
          'importSuccessfulTitle' => 'Import erfolgreich',
          'importRestartRequired' =>
            'Bitte starte die App neu, um die wiederhergestellten Daten zu übernehmen.',
          'closeApp' => 'App schließen',
          'importFailed' => ({required Object error}) =>
              'Import fehlgeschlagen: ${error}',
          'updates' => 'Aktualisierungen',
          'dataManagement' => 'Datenverwaltung',
          'exportDataTitle' => 'Daten exportieren',
          'exportDataSubtitle' => 'Daten in einer JSON-Datei speichern',
          'units' => 'Einheiten',
          'updateNoCompatibleApk' =>
            'Keine kompatible Aktualisierung für dein Gerät gefunden.',
          'updateAppUpToDate' => 'Deine App ist auf dem neuesten Stand!',
          'updateCheckNetworkError' =>
            'Aktualisierungen konnten gerade nicht geprüft werden.',
          'updateDialogTitle' => 'Aktualisierung verfügbar',
          'updateDialogBody' => (
                  {required Object latest, required Object current}) =>
              'Version ${latest} ist verfügbar! (Aktuell: ${current})\n\nEine mit deinem Gerät kompatible Aktualisierung kann installiert werden.',
          'updateDownloadAndInstall' => 'Herunterladen & installieren',
          'updateInstallPermissionRequired' =>
            'Zum Installieren von Aktualisierungen ist eine Berechtigung erforderlich.',
          'updateDownloadingTitle' => 'Aktualisierung wird heruntergeladen …',
          'updateFailedOpenInstaller' => ({required Object message}) =>
              'Installer konnte nicht geöffnet werden: ${message}',
          'updateDownloadFailed' =>
            'Download fehlgeschlagen. Bitte prüfe deine Verbindung.',
          'notificationMedicationReminderTitle' => (
                  {required Object scheduleName}) =>
              'Zeit, ${scheduleName} einzunehmen',
          'notificationMedicationReminderBodyDate' =>
            ({required Object date}) => 'Geplant für den ${date}',
          'notificationMedicationReminderBodyTime' =>
            ({required Object time}) => 'Geplant für ${time}',
          'notificationMedicationReminderBodyWeekday' =>
            ({required Object weekday}) => 'Geplant für ${weekday}',
          'addSchedule' => 'Zeitplan hinzufügen',
          'addScheduleToGetStarted' =>
            'Füge einen Zeitplan hinzu, um zu beginnen.',
          'newSchedule' => 'Neuer Zeitplan',
          'every' => 'Alle',
          'days' => 'Tage',
          'startDate' => 'Startdatum',
          'pickATime' => 'Uhrzeit auswählen',
          'addIntakeTime' => 'Uhrzeit hinzufügen',
          'editScheduleInfo' => 'Zeitplaninformation bearbeiten',
          'scheduling' => 'Zeitplanung',
          'editSchedule' => 'Zeitplan bearbeiten',
          'deleteSchedule' => ({required Object name}) => '${name} löschen?',
          'addNotification' => 'Benachrichtigung hinzufügen',
          'empty_intakes' => 'Erfasste Einnahmen werden hier angezeigt',
          'chooseSchedule' => 'Zeitplan auswählen',
          'addSchedulesFirst' => 'Erstelle zuerst Zeitpläne.',
          'editIntake' => 'Einnahme bearbeiten',
          'date' => 'Datum',
          'amount' => 'Menge',
          'takenAmount' => 'Eingenommene Menge',
          'wastedAmount' => 'Verworfene Menge',
          'none' => 'Keine',
          'supplyItem' => 'Vorratselement',
          'injectionSide' => 'Injektionsseite',
          'deleteIntake' => 'Diese Einnahme löschen?',
          'takeMedication' => ({required Object scheduleName}) =>
              '${scheduleName} einnehmen',
          'takeIntake' => 'Einnahme erfassen',
          'intakeRecorded' => 'Einnahme erfasst',
          'deadSpace' => 'Totraum',
          'notes' => 'Notizen',
          'microliters' => 'μL',
          'milliliters' => 'mL',
          'bloodTestsTitle' => 'Bluttests',
          'empty_blood_tests' =>
            'Erfasste Bluttests werden hier angezeigt. Starte mit der Schaltfläche „Hinzufügen“!',
          'addBloodTest' => 'Bluttest hinzufügen',
          'editBloodTest' => 'Bluttest bearbeiten',
          'newBloodTest' => 'Neuer Bluttest',
          'deleteBloodTest' => 'Diesen Bluttest löschen?',
          'estradiolLevelLabel' => 'Östradiolspiegel',
          'testosteroneLevelLabel' => 'Testosteronspiegel',
          'bloodTestDateLabel' => 'Testdatum',
          'chartNowConcentration' => ({required Object value}) =>
              'Jetzt ${value}',
          'chartBloodTestLevelTooltip' => (
                  {required Object date, required Object level}) =>
              '${date}: ${level}',
          'chartLevelTooltip' => (
                  {required Object date, required Object level}) =>
              '${date}: ${level}',
          'empty_supplies' =>
            'Keine Vorräte. Füge einen Eintrag hinzu, um zu beginnen.',
          'newItem' => 'Neuer Eintrag',
          'adminRoute' => 'Anwendungsart',
          'totalAmount' => 'Gesamtmenge',
          'concentration' => 'Konzentration',
          'editItem' => 'Eintrag bearbeiten',
          'usedAmount' => 'Verwendete Menge',
          'deleteItem' => ({required Object name}) => '${name} löschen?',
          'supplyType' => 'Typ',
          'syringe' => 'Spritzen',
          'wipe' => 'Tupfer',
          'needle' => 'Nadeln',
          'gloves' => 'Handschuhe',
          'bandage' => 'Pflaster',
          'add' => 'Hinzufügen',
          'save' => 'Speichern',
          'cancel' => 'Abbrechen',
          'next' => 'Weiter',
          'delete' => 'Löschen',
          'deleteElement' => 'Diesen Eintrag löschen?',
          'irreversibleAction' =>
            'Diese Aktion kann nicht rückgängig gemacht werden.',
          'name' => 'Name',
          'molecule' => 'Wirkstoff',
          'ester' => 'Ester',
          'estradiol' => 'Estradiol',
          'progesterone' => 'Progesteron',
          'testosterone' => 'Testosteron',
          'nandrolone' => 'Nandrolon',
          'dihydrotestosterone' => 'Dihydrotestosteron',
          'spironolactone' => 'Spironolacton',
          'cyproteroneAcetate' => 'Cyproteronacetat',
          'leuprorelinAcetate' => 'Leuprorelinacetat',
          'bicalutamide' => 'Bicalutamid',
          'decapeptyl' => 'Decapeptyl',
          'raloxifene' => 'Raloxifen',
          'tamoxifen' => 'Tamoxifen',
          'finasteride' => 'Finasterid',
          'dutasteride' => 'Dutasterid',
          'minoxidil' => 'Minoxidil',
          'pioglitazone' => 'Pioglitazon',
          'enanthate' => 'Enanthat',
          'valerate' => 'Valerat',
          'cypionate' => 'Cypionat',
          'undecylate' => 'Undecylat',
          'benzoate' => 'Benzoat',
          'cypionateSuspension' => 'Cypionat-Suspension',
          'medicationEstradiolEnanthate' => 'Estradiolenantat',
          'medicationEstradiolValerate' => 'Estradiolvalerat',
          'medicationEstradiolCypionate' => 'Estradiolcypionat',
          'medicationEstradiolUndecylate' => 'Estradiolundecylat',
          'medicationEstradiolBenzoate' => 'Estradiolbenzoat',
          'medicationEstradiolCypionateSuspension' =>
            'Estradiolcypionat-Suspension',
          'medicationTestosteroneEnanthate' => 'Testosteronenantat',
          'medicationTestosteroneValerate' => 'Testosteronvalerat',
          'medicationTestosteroneCypionate' => 'Testosteroncypionat',
          'medicationTestosteroneUndecylate' => 'Testosteronundecanoat',
          'medicationTestosteroneBenzoate' => 'Testosteronbenzoat',
          'medicationTestosteroneCypionateSuspension' =>
            'Testosteroncypionat-Suspension',
          'injection' => 'Injektion',
          'oral' => 'Oral',
          'sublingual' => 'Sublingual',
          'patch' => 'Pflaster',
          'gel' => 'Gel',
          'implant' => 'Implantat',
          'suppository' => 'Zäpfchen',
          'transdermalSpray' => 'Transdermales Spray',
          'transdermalDrops' => 'Transdermale Tropfen',
          'unitMilligram' => 'mg',
          'unitPgPerMl' => 'pg/mL',
          'unitPmolPerL' => 'pmol/L',
          'unitNgPerDl' => 'ng/dL',
          'unitNmolPerL' => 'nmol/L',
          'injectionSideLeft' => 'Links',
          'injectionSideRight' => 'Rechts',
          'placementLeft' => 'Linke Seite',
          'placementRight' => 'Rechte Seite',
          'requiredField' => 'Pflichtfeld',
          'mustBePositiveNumber' => 'Muss eine positive Zahl sein',
          'invalidTotalAmount' => 'Ungültige Gesamtmenge',
          'cannotExceedTotalCapacity' =>
            'Darf die Gesamtkapazität nicht überschreiten',
          'allItemsFilter' => 'Alle',
          'medicationItemsFilter' => 'Medikamente',
          'genericItems' => 'Verbrauchsmaterialien',
          'medicationItemType' => 'Medikament',
          'genericItemType' => 'Verbrauchsmaterial',
          'medicalSettings' => 'Medizinische Einstellungen',
          'theme' => 'Design',
          'themeVariant' => 'Variante',
          'themeContrast' => 'Kontrast',
          'themeContrastStandard' => 'Standard',
          'themeContrastHigh' => 'Hoch',
          'themeGenerate' => 'Generieren',
          'themeContrastMedium' => 'Mittel',
          'themeCustomizeColors' => 'App-Farben anpassen',
          'customThemeEnabled' => 'Eigenes Design',
          'placementLeftThigh' => 'Linker Oberschenkel',
          'placementRightThigh' => 'Rechter Oberschenkel',
          'placementLeftArm' => 'Linker Arm',
          'placementRightArm' => 'Rechter Arm',
          'placementLeftAbdomen' => 'Linker Bauch',
          'placementRightAbdomen' => 'Rechter Bauch',
          'addApplicationSite' => 'Stelle hinzufügen',
          'customSiteLabel' => 'Eigener Stellenname',
          'noApplicationSitesYet' => 'Noch keine Stellen',
          'addSiteToGetStarted' => 'Füge eine Stelle hinzu, um zu beginnen.',
          'placementLeftButtock' => 'Linkes Gesäß',
          'placementRightButtock' => 'Rechtes Gesäß',
          'scheduleFrequencyMonthly' => 'Monatlich',
          'anchorToLastIntake' => 'Anhand der letzten Einnahme neu berechnen',
          'anchorToLastIntakeDescription' =>
            'Plant die nächste Einnahme ein volles Intervall nach der letzten Einnahme',
          'dayOfMonth' => 'Tag des Monats',
          'months' => 'Monate',
          'HrtCounter' => 'Zeit auf HET',
          'HrtCounterDescription' =>
            'Zeigt, wie lange du schon HET nimmst, sowie die Gesamtzahl deiner Einnahmen',
          'hrtWidgetPlaceholder' =>
            'Öffne Nikki, um deine erste Einnahme zu erfassen',
          'hrtWidgetPreviewSample' => 'Seit 8 Monaten auf HET',
          'hrtWidgetPreviewIntakeSample' => '16 Einnahmen erfasst',
          'startOfDay' => 'Tagesbeginn',
          'startOfDayDescription' => ({required Object time}) =>
              'Zeit vor ${time} zählt zum vorherigen Tag',
          'chooseItem' => 'Eintrag auswählen',
          'noItemsToAdd' => 'Keine Einträge verfügbar',
          'dosePerUnitLabel' => ({required Object unit}) => 'Dosis pro ${unit}',
          'applicationSitesDescription' =>
            'Verwalte die Stellen, zwischen denen du wechselst',
          'placementSuggestionPerScheduleTitle' => 'Zeitpläne einzeln',
          'placementSuggestionPerScheduleDescription' =>
            'Nächste Stelle nur anhand der Historie dieses Zeitplans vorschlagen. Bei Zeitplänen mit Gruppe zählt immer jede Dosis.',
          'mustBeBetween1And28' => 'Muss zwischen 1 und 28 liegen',
          'asNeeded' => 'Nach Bedarf',
          'scheduleFrequencyDailyDescription' =>
            'Täglich, zu bestimmten Zeiten',
          'scheduleFrequencyIntervalDescription' => 'Alle paar Tage',
          'scheduleFrequencyWeeklyDescription' => 'Bestimmte Tage der Woche',
          'scheduleFrequencyMonthlyDescription' => 'Jeden Monat am selben Tag',
          'scheduleFrequencyAsNeeded' => 'Nach Bedarf',
          'empty_levels' =>
            'Trage eine Blutuntersuchung oder Estradiol-Injektion ein, um loszulegen',
          'estradiolLevelsTitle' => 'Estradiol-Werte',
          'unitNgPerMl' => 'ng/mL',
          'scheduleFrequencyAsNeededDescription' =>
            'Kein festgelegter Zeitplan',
          'getInvolved' => 'Mach mit',
          'reportBug' => 'Melde Fehler',
          'reportBugDescription' => 'Öffne einen Fehler auf GitHub',
          'translateApp' => 'Die App übersetzen',
          'translateAppDescription' => 'Hilf Mona auf Weblate zu Übersetzen',
          'missingTranslation' => 'Fehlt eine Übersetzung?',
          'donate' => 'Spenden',
          'donateDescription' => 'Mona auf Ko-fi unterstützen',
          'backupSaved' => 'Backup gespeichert',
          'secretSettings' => 'Geheime Einstellungen',
          'slimeMode' => 'Schleim-Modus',
          'injectionType' => 'Injektionstyp',
          'intramuscular' => 'Intramuskulär',
          'subcutaneous' => 'Subkutan',
          'week' => 'W',
          'twoWeeks' => '2 W',
          'threeMonths' => '3 M',
          'sixMonths' => '6 M',
          'month' => 'M',
          'year' => 'J',
          'unitMicrogramPerDay' => 'µg/Tag',
          'unitNgPerL' => 'ng/L',
          'unitMicrogramPerL' => 'µg/L',
          'valueComparisonEqual' => 'Ist gleich',
          'valueComparisonBelow' => 'Kleiner oder gleich',
          'valueComparisonAbove' => 'Größer oder gleich',
          'applicationSites' => 'Anwendungsstellen',
          'applicationSitesInstructions' =>
            'Verwalte die Stellen, zwischen denen du wechselst. Stellen werden basierend auf deinen vorherigen Einnahmen vorgeschlagen. Gedrückt halten zum Umsortieren.',
          'mustBeAtMost' => ({required Object max}) =>
              'Darf maximal ${max} sein',
          'deliveryForm' => 'Anwendungsform',
          'deliveryFormPump' => 'Pumpe',
          'deliveryFormSachet' => 'Beutel',
          'deliveryFormGram' => 'Tube',
          'backUp' => 'Backup erstellen',
          'backUpDescription' =>
            'Dein ganzes Tagebuch in einer Datei speichern',
          'backupDamaged' => ({required Object error}) =>
              'Die Datei ist beschädigt: ${error}',
          'curveCalibration' =>
            'Nikki passt die Kurve an die Blutwerte an, die du einträgst.',
          'curveCalibrationOff' =>
            'Die Kalibrierung ist aus. Schalte sie in den Einstellungen ein, dann passt Nikki die Kurve an die Blutwerte an, die du einträgst.',
          'curveEstimate' =>
            'Schätzung. Modell von WHSAH, Injektionswerte für Mona erstellt',
          'dailyBackup' => 'Tägliches Backup',
          'dailyBackupChooseFolder' => 'Ordner auswählen',
          'dailyBackupFailed' => 'Das tägliche Backup ist fehlgeschlagen',
          'dailyBackupFailedHint' => ({required Object folder}) =>
              'Nikki kann nicht in „${folder}“ speichern. Tippe hier, um den Ordner neu auszuwählen.',
          'dailyBackupHint' =>
            'Einmal am Tag, wenn du Nikki öffnest, speichert die App dein Tagebuch in einem Ordner deiner Wahl. Die letzten sieben Backups bleiben. Fotos und Zertifikate liegen daneben in „nikki_files“, jedes nur einmal.\n\nWer diese Dateien bekommt, kann dein ganzes Tagebuch lesen.',
          'dailyBackupOff' =>
            'In einen Ordner deiner Wahl, wenn du Nikki öffnest',
          'dailyBackupOn' => ({required Object folder, required Object date}) =>
              'In „${folder}“, zuletzt am ${date}',
          'dailyBackupSaving' => ({required Object folder}) =>
              'Speichert in „${folder}“…',
          'dailyBackupWaiting' => ({required Object folder}) =>
              'In „${folder}“, noch kein Backup',
          'facts' => 'Fakten und Quellen',
          'factsDescription' => 'Alles, was Nikki behauptet, mit Quelle',
          'factsNoMatch' => 'Kein Eintrag passt',
          'factsOtherStudies' => 'Andere Studien fanden etwas anderes',
          'factsSearch' => 'Suchen',
          'hrtStartDate' => 'Beginn der HET',
          'hrtStartDateDefault' => 'Datum deiner ersten Einnahme',
          'importChanged' => 'Anders in der Datei',
          'importChangedHint' =>
            'Nur was du ankreuzt, ersetzt den Eintrag in Nikki.',
          'importDeleted' =>
            'In Nikki gelöscht. Kreuze es an, um es zurückzuholen.',
          'importFromApp' => 'Aus einer anderen App importieren',
          'importFromAppDescription' =>
            'Fügt ein Backup von Mona, den Export von Peptide Tracker, eine Messwerte-CSV oder die Dateien von mifit-exporter und yazio-exporter zu deinem Tagebuch hinzu',
          'importIsNikkiBackup' =>
            'Das ist ein Backup von Nikki. Nimm dafür „Wiederherstellen“.',
          'importMissing' => 'Fehlt in der Datei',
          'importNew' => 'Neu',
          'importNewerMona' =>
            'Dieses Backup kommt aus einer neueren Version von Mona. Aktualisiere zuerst Nikki.',
          'importNothingNew' => 'Alles aus dieser Datei ist schon in Nikki.',
          'importOlderMona' =>
            'Dieses Backup ist zu alt. Aktualisiere Mona, öffne die App einmal und exportiere noch mal.',
          'importSavedAt' => ({required Object date}) =>
              'Gespeichert am ${date}',
          'importSettingsSaved' => 'Einstellungen gespeichert',
          'importUnknown' => 'Wird nicht importiert',
          'importUnknownHint' => 'Diese Teile der Datei kennt Nikki nicht.',
          'importUnreadable' =>
            'Diese Datei kann Nikki nicht lesen. Nikki liest Backups von Mona, den JSON-Export von Peptide Tracker, Messwerte-CSV-Dateien und die CSV- und Zip-Dateien von mifit-exporter und yazio-exporter.',
          'openSource' => ({required Object source}) => '${source} öffnen',
          'quoteCheckedByHand' => ({required Object date}) =>
              'Zitat von Hand geprüft, ${date}',
          'quoteCompared' => (
                  {required Object service, required Object date}) =>
              'Zitat mit ${service} verglichen, ${date}',
          'restore' => 'Wiederherstellen',
          'restoreDescription' => 'Zu einem Backup von Nikki zurückkehren',
          'restoreDone' => 'Backup wiederhergestellt',
          'restoreFailed' => ({required Object error}) =>
              'Nichts wurde wiederhergestellt. ${error}',
          'restoreIsMonaBackup' =>
            'Das ist ein Backup von Mona. Nimm dafür „Aus einer anderen App importieren“.',
          'restoreNewerNikki' =>
            'Dieses Backup kommt aus einer neueren Version von Nikki. Aktualisiere zuerst Nikki.',
          'restoreNoBackup' => 'Diese Datei ist kein Backup von Nikki.',
          'restoreQuestion' => 'Tagebuch ersetzen?',
          'restoreWarning' => ({required Object date}) =>
              'Das Backup vom ${date} ersetzt alles in Nikki. Das lässt sich nicht rückgängig machen.',
          'sourceCommunityModel' => ({required Object name}) =>
              'Community-Modell, ${name}',
          'sourceGuideline' => ({required Object name}) => 'Leitlinie, ${name}',
          'sourceMedicineLabel' => ({required Object name}) =>
              'Fachinformation, ${name}',
          'sourceReport' => ({required Object name}) => 'Bericht, ${name}',
          'sourceReview' => 'Übersichtsarbeit',
          'sourceReviewOf' => ({required Object who}) =>
              'Übersichtsarbeit, ${who}',
          'sourceStudy' => ({required Object who}) => 'Studie, ${who}',
          'allFactsOn' => ({required Object name}) => 'Alle Fakten zu ${name}',
          'allFactsOnIngredients' => 'Alle Fakten zu den Bestandteilen',
          'unitMicrogram' => 'µg',
          'unitIu' => 'IE',
          'mealTiming' => 'Zu Mahlzeiten',
          'mealBefore' => 'Vor dem Essen',
          'mealWith' => 'Zum Essen',
          'mealAfter' => 'Nach dem Essen',
          'mealIndependent' => 'Unabhängig vom Essen',
          'justTaken' => 'Eben genommen',
          'enterAsTaken' => ({required Object name}) =>
              '${name} als genommen eintragen',
          'existingIntakeNotice' => ({required Object time}) =>
              'Du hast schon eine um ${time} eingetragen',
          'takenAt' => ({required Object name, required Object time}) =>
              '${name} um ${time} genommen',
          'undo' => 'Rückgängig',
          'filterAll' => 'Alle',
          'compounds' => 'Wirkstoffe',
          'compoundsDescription' =>
            'Eigene Wirkstoffe, Mischungen und Kombi-Tabletten',
          'chooseCompound' => 'Wirkstoff wählen',
          'searchCompounds' => 'Wirkstoffe suchen',
          'addCompound' => 'Wirkstoff hinzufügen',
          'newCompound' => 'Neuer Wirkstoff',
          'editCompound' => 'Wirkstoff bearbeiten',
          'newMultiNutrientTablet' => 'Neue Kombi-Tablette',
          'editMultiNutrientTablet' => 'Kombi-Tablette bearbeiten',
          'addAnotherIngredient' => 'Weiteren Bestandteil hinzufügen',
          'extraIngredients' => 'Weitere Bestandteile',
          'deleteCompound' => ({required Object name}) => '${name} löschen?',
          'compoundInUse' =>
            'Wird in einem Plan, einer Einnahme, einem Vorrat, einer Tablette, einer Mischung oder einem Symptom genutzt',
          'compoundDuplicate' =>
            'Ein Wirkstoff mit diesem Namen existiert schon',
          'compoundCategoryHormones' => 'Hormone',
          'compoundCategoryVitamins' => 'Vitamine',
          'compoundCategoryMedicines' => 'Medikamente',
          'compoundCategoryLibrary' => 'Peptide & mehr',
          'compoundCategoryCustom' => 'Eigene',
          'compoundSynonyms' => 'Synonyme',
          'compoundSynonymsHint' => 'mit Komma getrennt',
          'compoundUnit' => 'Einheit',
          'halfLife' => 'Halbwertszeit',
          'unitHours' => 'Std.',
          'noOwnCompounds' => 'Noch keine eigenen Wirkstoffe.',
          'addByName' => ({required Object name}) => '„${name}“ hinzufügen',
          'compoundVitaminD3' => 'Vitamin D3',
          'compoundVitaminA' => 'Vitamin A',
          'compoundBetaCarotene' => 'Beta-Carotin',
          'compoundVitaminB1' => 'Vitamin B1',
          'compoundVitaminB2' => 'Vitamin B2',
          'compoundVitaminB3' => 'Vitamin B3',
          'compoundVitaminB6' => 'Vitamin B6',
          'compoundBiotin' => 'Biotin',
          'compoundFolate' => 'Folat',
          'compoundVitaminB12' => 'Vitamin B12',
          'compoundPantothenicAcid' => 'Pantothensäure',
          'compoundVitaminC' => 'Vitamin C',
          'compoundVitaminE' => 'Vitamin E',
          'compoundVitaminK1' => 'Vitamin K1',
          'compoundVitaminK2' => 'Vitamin K2',
          'compoundIron' => 'Eisen',
          'compoundCalcium' => 'Calcium',
          'compoundMagnesium' => 'Magnesium',
          'compoundZinc' => 'Zink',
          'compoundCopper' => 'Kupfer',
          'compoundSelenium' => 'Selen',
          'compoundPotassium' => 'Kalium',
          'compoundChloride' => 'Chlorid',
          'compoundPhosphorus' => 'Phosphor',
          'compoundManganese' => 'Mangan',
          'compoundFluoride' => 'Fluorid',
          'compoundChromium' => 'Chrom',
          'compoundMolybdenum' => 'Molybdän',
          'compoundIodine' => 'Jod',
          'compoundOmega3' => 'Omega-3',
          'compoundMultivitamin' => 'Multivitamin (A–Z)',
          'compoundIsotretinoin' => 'Isotretinoin',
          'compoundWarfarin' => 'Warfarin',
          'compoundMetformin' => 'Metformin',
          'compoundLevothyroxine' => 'Levothyroxin',
          'compoundCiprofloxacin' => 'Ciprofloxacin',
          'compoundDoxycycline' => 'Doxycyclin',
          'compoundEthinylEstradiol' => 'Ethinylestradiol',
          'compoundLevonorgestrel' => 'Levonorgestrel',
          'compoundNorgestimate' => 'Norgestimat',
          'compoundGlimepiride' => 'Glimepirid',
          'compoundGlipizide' => 'Glipizid',
          'compoundGliclazide' => 'Gliclazid',
          'compoundGlibenclamide' => 'Glibenclamid',
          'addBlock' => 'Block hinzufügen',
          'addPastDoses' => 'Als genommen eintragen',
          'addStep' => 'Schritt hinzufügen',
          'amountIsInSteps' => 'Die Mengen stehen in den Schritten.',
          'blockNumber' => ({required Object number}) => 'Block ${number}',
          'blocksClash' =>
            'Zwei Blöcke haben denselben Tag und dieselbe Uhrzeit.',
          'breaks' => 'Mit Pausen',
          'breaksDescription' =>
            'Erst Wochen mit Einnahme, dann Wochen Pause, ab dem Startdatum gezählt',
          'bringBackSchedule' => 'Zurückholen',
          'bringBackScheduleDescription' =>
            'Der Zeitplan kommt pausiert zurück.',
          'comingDoses' => 'Nächste Einnahmen',
          'daysOff' => 'Tage Pause',
          'daysOn' => 'Tage mit Einnahme',
          'draw' => 'Aufziehen',
          'drawAmount' => ({required Object draw}) => '${draw} aufziehen',
          'drawHint' =>
            'Zum Beispiel 50 Einheiten. Nikki zeigt es so, wie du es eintippst.',
          'emptyMeansAmount' => ({required Object amount}) =>
              'Leer heißt ${amount}',
          'endDate' => 'Enddatum',
          'endDateOpen' => 'Offen',
          'endDatePassed' => ({required Object date}) =>
              'Enddatum war am ${date}',
          'endSchedule' => 'Beenden',
          'endScheduleDescription' =>
            'Keine Einnahmen und Erinnerungen mehr. Du kannst den Zeitplan später zurückholen.',
          'endedOn' => ({required Object date}) => 'Beendet am ${date}',
          'endsOn' => ({required Object date}) => 'Bis ${date}',
          'firstStepInWeekOne' => 'Der erste Schritt beginnt in Woche 1.',
          'fromWeek' => ({required Object week}) => 'Ab Woche ${week}',
          'noComingDoses' => 'Keine Einnahme steht an.',
          'noPastDoses' => 'Nein',
          'pastDosesQuestion' => 'Vergangene Einnahmen eintragen?',
          'pauseSchedule' => 'Pausieren',
          'pauseScheduleDescription' =>
            'Keine Einnahmen und Erinnerungen, bis du fortsetzt.',
          'pausedSince' => ({required Object date}) => 'Pausiert seit ${date}',
          'phaseStarts' => ({required Object date, required Object phase}) =>
              'Ab ${date}: ${phase}',
          'realignSchedule' => 'Neu ausrichten',
          'realignScheduleDescription' =>
            'Wähle den Tag, ab dem der Zeitplan zählt. Vergangene Tage bleiben, wie sie waren.',
          'reason' => 'Grund',
          'reminderOnly' => 'Nur erinnern',
          'reminderOnlyDescription' => 'Ohne Mengen und Vorrat',
          'resumeSchedule' => 'Fortsetzen',
          'resumeScheduleDescription' =>
            'Einnahmen und Erinnerungen gehen ab heute weiter.',
          'scheduleChanged' => 'Zeitplan geändert',
          'scheduleChanges' => 'Änderungen',
          'scheduleFrequencyBlocks' => 'Wochentag-Blöcke',
          'scheduleFrequencyBlocksDescription' =>
            'Wochentage mit eigenen Zeiten und Mengen',
          'scheduleFrequencyCycle' => 'Zyklus',
          'scheduleFrequencyCycleDescription' =>
            'Tage mit Einnahme, dann Tage Pause',
          'scheduleFrequencyTitration' => 'Titration',
          'scheduleFrequencyTitrationDescription' =>
            'Eine Menge, die sich über die Wochen ändert',
          'scheduleResumed' => 'Fortgesetzt',
          'startWeek' => 'Ab Woche',
          'startWeekTaken' => 'In dieser Woche beginnt schon ein Schritt.',
          'steps' => 'Schritte',
          'symptoms' => 'Symptome',
          'timeTaken' => 'Diese Uhrzeit steht schon in der Liste.',
          'unitWeeks' => 'Wochen',
          'weeksOff' => 'Wochen Pause',
          'weeksOn' => 'Wochen mit Einnahme',
          'endDateBeforeStart' => 'Vor dem Startdatum',
          'nextDose' => ({required Object dose}) => 'Nächste Einnahme: ${dose}',
          'schedulePaused' => 'Pausiert',
          'scheduleEnded' => 'Beendet',
          'nav_body' => 'Körper',
          'bodyOverview' => 'Übersicht',
          'bodyTape' => 'Maßband',
          'bodyProgress' => 'Fortschritt',
          'bodyEmpty' =>
            'Noch keine Körperwerte. Tippe auf +, um Gewicht oder Maßband einzutragen.',
          'bodyAddTitle' => 'Messwert eintragen',
          'bodyAddWeight' => 'Gewicht und Waage',
          'bodyAddWeightSubtitle' => 'Gewicht und optionale Waagenwerte',
          'bodyAddTape' => 'Maßband',
          'bodyAddTapeSubtitle' => 'Körperumfänge',
          'bodyEditTape' => 'Maßband bearbeiten',
          'bodySettings' => 'Körpereinstellungen',
          'bodyHistory' => 'Einträge',
          'bodyHistoryEmpty' => 'Noch keine Messwerte eingetragen.',
          'bodyWeight' => 'Gewicht',
          'bodyTrendWeight' => 'Trend-Gewicht',
          'bodyTrendSubtitle' =>
            'Über etwa 10 Tage geglättet, damit sich das tägliche Auf und Ab ausgleicht',
          'bodyLastWeighed' => ({required Object value}) =>
              'Zuletzt gewogen: ${value}',
          'bodyBelowPeak' => ({required Object diff}) =>
              '${diff} unter dem höchsten Gewicht',
          'bodyDiffToTrend' => 'Abstand zum Trend',
          'bodyChange7d' => 'Änderung in 7 Tagen',
          'bodyChange30d' => 'Änderung in 30 Tagen',
          'bodyAvgLast8Weeks' => ({required Object rate}) =>
              'Schnitt der letzten 8 Wochen: ${rate} pro Woche',
          'bodyHighestWeight' => 'Höchstes Gewicht',
          'bodyWeeksMode' => 'Wochen',
          'bodyTrendMode' => 'Trend',
          'bodyRange4w' => '4 W',
          'bodyRange12w' => '12 W',
          _ => null,
        } ??
        switch (path) {
          'bodyRange6m' => '6 M',
          'bodyRange1y' => '1 J',
          'bodyGoalWeight' => 'Zielgewicht',
          'bodyGoalLegend' => ({required Object value}) => 'Ziel ${value}',
          'bodyGoalProgress' => (
                  {required Object pct, required Object remaining}) =>
              '${pct} % geschafft, noch ${remaining}',
          'bodyGoalStart' => ({required Object value}) => 'Start ${value}',
          'bodyGoalTrend' => ({required Object value}) => 'Trend ${value}',
          'bodyGoalTarget' => ({required Object value}) => 'Ziel ${value}',
          'bodyHeight' => 'Körpergröße',
          'bodyHeightMissing' =>
            'Trag deine Größe in den Körpereinstellungen ein, um BMI und Maßband-Körperfett zu berechnen.',
          'bodyBmi' => 'BMI',
          'bodyBmi25' => 'BMI 25',
          'bodyBmi25Legend' => ({required Object value}) => 'BMI 25 = ${value}',
          'bodyScaleValues' => 'Waagenwerte',
          'bodyComposition' => 'Körperzusammensetzung',
          'bodyCompositionMass' => 'Masse',
          'bodyCompositionPercent' => 'Prozent',
          'bodyFatPct' => 'Körperfett',
          'bodyFatMass' => 'Fettmasse',
          'bodyLeanMass' => 'Magermasse',
          'bodyMuscle' => 'Muskel',
          'bodyWaterPct' => 'Wasser',
          'bodyVisceralFat' => 'Viszeralfett',
          'bodyBone' => 'Knochenmasse',
          'bodyBust' => 'Brust',
          'bodyUnderBust' => 'Unterbrust',
          'bodyWaistNavel' => 'Taille am Bauchnabel',
          'bodyWaistNavelHint' => 'Am Bauchnabel (US-Navy-Formel für Männer)',
          'bodyWaistNarrowest' => 'Schmalste Taille',
          'bodyWaistNarrowestHint' =>
            'An der schmalsten Stelle (US-Navy-Formel für Frauen)',
          'bodyWaistWho' => 'Taille (WHO)',
          'bodyWaistWhoHint' =>
            'Mittig zwischen unterster Rippe und Hüftknochen (WHO-Verhältnis)',
          'bodyHip' => 'Hüfte',
          'bodyHipHint' => 'An der breitesten Stelle des Gesäßes',
          'bodyThigh' => 'Oberschenkel',
          'bodyArm' => 'Arm',
          'bodyNeck' => 'Hals',
          'bodyNeckHint' => 'Direkt unter dem Kehlkopf',
          'bodyWhr' => 'Taille-Hüft-Verhältnis',
          'bodyWhrMissing' =>
            'Trag Taille (WHO) und Hüfte ein, um das Verhältnis zu berechnen.',
          'bodyNavyTitle' => 'Körperfett per Maßband (US Navy)',
          'bodyNavyBoth' => 'Beide',
          'bodyNavyWomen' => 'Frauen',
          'bodyNavyMen' => 'Männer',
          'bodyNavyWomenLabel' => 'Frauenformel (NHRC 84-29)',
          'bodyNavyMenLabel' => 'Männerformel (NHRC 84-11)',
          'bodyNavyRange' => ({required Object low, required Object high}) =>
              '${low}–${high} %',
          'bodyNavyInputError' =>
            'Werte außerhalb des gültigen Bereichs (0–100 %). Prüfe deine Maße.',
          'bodyNavyMissing' => ({required Object fields}) =>
              'Dafür fehlt noch: ${fields}',
          'bodyTapeEmpty' => 'Noch keine Maßband-Einträge.',
          'bodyPhases' => 'Abnehmphasen',
          'bodyPhasesHint' => 'Verlust ab dem jeweiligen Höchstwert',
          'bodyPhaseCurrent' => 'Aktuelle Phase',
          'bodyPhasePrevious' => 'Vorherige Phase',
          'bodyPhaseSummary' => (
                  {required Object weeks, required Object start}) =>
              '${weeks} Wo · ab ${start}',
          'bodyPhaseRange' => (
                  {required Object weeks,
                  required Object start,
                  required Object end}) =>
              '${weeks} Wo · ${start} – ${end}',
          'bodyWeekTick' => ({required Object week}) => 'Wo ${week}',
          'bodyMilestones' => 'Meilensteine',
          'bodyMilestoneReached' => ({required Object date}) =>
              'Erreicht am ${date}',
          'bodyMilestoneRemaining' => ({required Object remaining}) =>
              'noch ${remaining}',
          'bodyCoverage' => 'Tage mit Daten pro Jahr',
          'bodyCoverageYear' => 'Jahr',
          'bodyCoverageWeight' => 'Gewicht',
          'bodyCoverageScale' => 'Waage',
          'bodyCoverageTape' => 'Maßband',
          'bodySingleMetric' => 'Einzelwert',
          'bodyChartSummary' => (
                  {required Object title,
                  required Object start,
                  required Object end,
                  required Object first,
                  required Object last}) =>
              '${title} von ${start} bis ${end}: von ${first} auf ${last}',
          'bodyChartSingleSummary' => (
                  {required Object title,
                  required Object date,
                  required Object value}) =>
              '${title} am ${date}: ${value}',
          'bodyPhasesChartSummary' => (
                  {required Object weeks, required Object loss}) =>
              'Abnehmphasen über ${weeks} Wochen: ${loss}',
          'bodyWeightUnit' => 'Gewichtseinheit',
          'bodyLengthUnit' => 'Längeneinheit',
          'bodyUnitKg' => 'kg',
          'bodyUnitLb' => 'lb',
          'bodyUnitCm' => 'cm',
          'bodyUnitIn' => 'in',
          'bodyMaxPercent' => 'Gib eine Zahl bis 100 ein',
          'bodyDeleteMeasurement' => 'Messwert löschen?',
          'bodyDeleteMeasurementConfirm' =>
            'Dieser Eintrag wird aus deinem Tagebuch entfernt.',
          'measurementsCsv' => 'Messwerte-CSV',
          'exportMeasurementsCsv' => 'Messwerte exportieren (CSV)',
          'exportMeasurementsCsvDescription' =>
            'Gewicht, Waagenwerte und Maßband als CSV speichern',
          'exportMeasurementsCsvEmpty' => 'Keine Messwerte zum Exportieren.',
          'exportMeasurementsCsvDone' => 'Messwerte exportiert',
          'bodyValuesTable' => 'Körperwerte',
          'bodyColumnTime' => 'Zeitpunkt',
          'bodyColumnKind' => 'Art',
          'bodyColumnValue' => 'Wert',
          'bodyColumnUnit' => 'Einheit',
          'bodyColumnSource' => 'Quelle',
          'skipDose' => 'Auslassen',
          'skipDoseOf' => ({required Object name}) => '${name} auslassen',
          'skipDoseQuestion' => ({required Object name}) =>
              '${name} auslassen?',
          'reasonOptional' => 'Grund (optional)',
          'doseSkipped' => 'Ausgelassen',
          'doseMissed' => 'Verpasst',
          'doseOpen' => 'Offen',
          'dosePlanned' => 'Geplant',
          'overdue' => 'Überfällig',
          'overdueDoses' => 'Überfällige Dosen',
          'overdueReviewHint' =>
            'Eine nach der anderen: genommen, ausgelassen oder verpasst',
          'overdueNone' => 'Nichts ist überfällig.',
          'overdueLaterLeft' =>
            'Was du aufgeschoben hast, wartet auf der Startseite.',
          'plannedFor' => ({required Object date}) => 'Geplant für ${date}',
          'decideLater' => 'Später entscheiden',
          'takenOn' => 'Genommen am',
          'fillsPlannedDose' => 'Das ist die geplante Dosis',
          'extraDoseCounts' => 'Zählt für die Regelmäßigkeit',
          'extraDoseCountsHint' => 'Sie füllt keine geplante Dosis.',
          'today' => 'heute',
          'takenAfterAllHint' =>
            'Wenn du sie doch genommen hast, trag sie hier ein.',
          'adherence' => 'Regelmäßigkeit',
          'lastDays' => ({required Object count}) => 'Letzte ${count} Tage',
          'sinceStart' => 'Seit Beginn',
          'noPastDosesYet' => 'Noch keine vergangenen Dosen',
          'extraDose' => 'Zusätzliche Dosis',
          'enteredFor' => ({required Object date}) => 'Genommen am ${date}',
          'doseHistory' => 'Verlauf',
          'doseCalendar' => 'Kalender',
          'enterDose' => 'Dosis eintragen',
          'enterExtraDose' => 'Zusätzliche Dosis eintragen',
          'currentStep' => 'aktuell',
          'whatIsLeft' => 'Was noch da ist',
          'calendarMonth' => 'Monat',
          'calendarList' => 'Liste',
          'schedule' => 'Zeitplan',
          'allSchedules' => 'Alle Zeitpläne',
          'previousMonth' => 'Voriger Monat',
          'nextMonth' => 'Nächster Monat',
          'noDoses' => 'Keine Dosen',
          'thisWeek' => 'Diese Woche',
          'weekStart' => 'Wochenbeginn',
          'weekStartByLanguage' => 'Wie in deiner Sprache üblich',
          'ruleBefore' => ({required Object rule}) => 'Vorher: ${rule}',
          'fromDate' => ({required Object date}) => 'Ab ${date}',
          'endDateDropped' => ({required Object date}) =>
              'Das Enddatum ${date} entfällt.',
          'ownAmountsKeepUnit' =>
            'Einzelne Dosen oder Schritte haben Mengen in der alten Einheit. Entferne sie zuerst unter Zeitplanung und gib sie nach dieser Änderung neu ein.',
          'syringeNone' => 'Nicht gewählt',
          'vial' => 'Vial',
          'vialHint' => 'Gebrauchs­fertig oder noch Pulver',
          'newVial' => 'Neues Vial',
          'vialReady' => 'Gebrauchsfertig',
          'vialPowder' => 'Pulver',
          'vialByTotal' => 'Gesamtmenge',
          'vialByStrength' => 'Stärke',
          'vialAmount' => 'Menge insgesamt',
          'vialVolume' => 'Flüssigkeit insgesamt',
          'vialStrength' => 'Stärke',
          'vialCount' => 'Wie viele davon',
          'vialReserveSwitch' => 'In Reserve behalten',
          'vialReserveHint' => 'Nikki schlägt es beim Eintragen nicht vor.',
          'blend' => 'Mischung',
          'blendHint' => 'Zwei bis zehn Wirkstoffe in einem Vial',
          'blendParts' => 'Wirkstoffe im Vial',
          'blendTotalAmount' => 'Zusammen',
          'stageInUse' => 'In Gebrauch',
          'stageReserve' => 'In Reserve',
          'stageEmpty' => 'Leer',
          'stageDiscarded' => 'Entsorgt',
          'stagePowder' => 'Pulver',
          'mixingLiquid' => 'Misch­flüssigkeit',
          'mixingLiquids' => 'Mischflüssigkeiten',
          'mixingLiquidHint' => 'Zum Beispiel eine Flasche BAC-Wasser',
          'bottleVolume' => 'Flüssigkeit in der vollen Flasche',
          'bottle' => 'Flasche',
          'bottleNone' => 'Keine Flasche',
          'bottleUsed' => 'Bisher verwendet',
          'brand' => 'Marke',
          'lotNumber' => 'Chargennummer',
          'pharmacy' => 'Apotheke',
          'mixedOn' => 'Gemischt am',
          'openedOn' => 'Angebrochen am',
          'expiresOn' => 'Verfällt am',
          'discardOn' => 'Entsorgen am',
          'clearDate' => 'Datum entfernen',
          'vialDetails' => 'Angaben',
          'editDetails' => 'Angaben ändern',
          'left' => 'Übrig',
          'leftOf' => ({required Object left}) => '${left} übrig',
          'leftOfTotal' => ({required Object total}) => 'von ${total}',
          'mixVial' => 'Mischen',
          'mixingLiquidAdded' => 'Zugegebene Flüssigkeit',
          'anotherBottle' => 'Auch aus einer anderen Flasche',
          'removeBottle' => 'Diese Flüssigkeit entfernen',
          'mixedResult' => 'Danach darin',
          'addLiquid' => 'Flüssigkeit zugeben',
          'addLiquidHint' => 'Es wird schwächer, du ziehst mehr auf.',
          'changeLiquid' => 'Flüssigkeit ändern',
          'liquidExplanation' =>
            'Fülle eins aus. Nikki rechnet die anderen zwei aus.',
          'liquidAdded' => 'Zugegeben',
          'before' => 'Vorher',
          'after' => 'Nachher',
          'strengthChanges' => 'Was sich ändert',
          'amountStays' => 'Was übrig ist',
          'checkYourself' => 'Prüf das selbst',
          'checkYourselfHint' => ({required Object draw}) =>
              'Die Aufziehmenge hast du eingetippt: ${draw}',
          'strengthChangeNotice' => ({required Object name}) =>
              'Das ändert auch die Stärke von ${name} jetzt.',
          'applyChange' => 'Trotzdem speichern',
          'doseQuestions' => 'Was stimmt?',
          'doseQuestion' => (
                  {required Object date,
                  required Object typed,
                  required Object real}) =>
              '${date}: eingetragen mit ${typed}, es waren aber ${real}.',
          'keepDrawnAnswer' => ({required Object draw, required Object dose}) =>
              '${draw} aufgezogen, das waren ${dose}',
          'keepDoseAnswer' => ({required Object dose, required Object draw}) =>
              '${dose} genommen, das waren ${draw}',
          'doseHasQuestion' => 'Welche Stärke war es?',
          'doseHasQuestionHint' =>
            'Die Stärke war da eine andere. Beantworte es auf der Seite des Vorrats.',
          'adjustVial' => 'Rest anpassen',
          'adjustVialHint' => 'Etwas ging daneben, oder du hast nachgemessen',
          'leftInVialNow' => 'Jetzt noch darin',
          'adjustmentReason' => 'Grund',
          'reasonSpilled' => 'Verschüttet',
          'reasonCounted' => 'Neu gemessen',
          'reasonOther' => 'Anderes',
          'reasonEdited' => 'Geändert',
          'reasonImport' => 'Import',
          'deleteAdjustment' => 'Diese Anpassung löschen?',
          'deleteLiquid' => 'Diese Flüssigkeit löschen?',
          'putInReserve' => 'In Reserve legen',
          'putInUse' => 'Dieses Vial verwenden',
          'discardVial' => 'Als entsorgt markieren',
          'discardVialHint' => 'Der Verlauf bleibt.',
          'vialFilled' => 'Am Anfang',
          'correctStart' => 'Anfang berichtigen',
          'unitWouldChange' =>
            'Mit einer anderen Einheit würden frühere Mengen zu anderen',
          'vialMixed' => 'Gemischt',
          'historyWaste' => ({required Object amount}) => '${amount} verworfen',
          'historyAdjustment' => 'Geändert',
          'historyLiquid' => 'Flüssigkeit',
          'historyLeft' => ({required Object left}) => 'danach ${left}',
          'historyNewStrength' => ({required Object strength}) =>
              'neue Stärke ${strength}',
          'moreHistory' => ({required Object count}) =>
              'Alle zeigen (${count})',
          'undated' => 'Ohne Datum',
          'drawTitle' => 'Aufziehen',
          'drawPair' => ({required Object units, required Object volume}) =>
              '${units} (${volume})',
          'drawOnSyringe' => ({required Object draw, required Object size}) =>
              '${draw} auf einer Spritze mit ${size}',
          'inThisDraw' => 'Darin enthalten',
          'takeRestFrom' => 'Den Rest aus einem anderen nehmen',
          'onlyOneVial' => 'Nur aus einem',
          'firstVial' => ({required Object name}) => '1. ${name}',
          'secondVial' => ({required Object name}) => '2. ${name}',
          'splitVials' => 'Aus zweien genommen',
          'deletedVial' => 'Gelöschter Vorrat',
          'splitTooSmall' => 'Kleiner als das, was aus dem anderen kam',
          'strengthWrongTitle' => 'Was ist mit der Stärke?',
          'strengthWrongFromStart' => 'Sie war von Anfang an falsch',
          'strengthWrongFromStartHint' =>
            'Die Flüssigkeit bleibt, die Menge wird neu ausgerechnet.',
          'strengthLiquidAdded' => 'Ich habe Flüssigkeit zugegeben',
          'strengthLiquidAddedHint' => 'Die Menge bleibt, es wird schwächer.',
          'strengthInEntries' =>
            'Hier kam Flüssigkeit dazu. Berichtige Volumen und Stärke in den Einträgen auf seiner Seite.',
          'mixingCalculator' => 'Mischrechner',
          'calculatorNewVial' => 'Neues Vial',
          'calculatorInUse' => 'Vial in Gebrauch',
          'calculatorChooseVial' => 'Vial wählen',
          'calculatorDose' => 'Dosis',
          'calculatorNoVials' => 'Kein Vial ist in Gebrauch.',
          'calculatorArithmetic' =>
            'Nikki rechnet mit dem, was du eingibst, und schlägt nichts vor.',
          'problemNotMixed' => 'Noch keine Flüssigkeit',
          'problemNoStrength' => 'Die Stärke fehlt',
          'problemNoDose' => 'Die Menge fehlt',
          'problemEmptyWhenLiquidCame' =>
            'Es war leer, als die Flüssigkeit hineinkam',
          'problemEmpty' => 'Es ist nichts mehr darin',
          'problemNotPositive' => 'Gib eine Zahl über 0 ein',
          'problemTakesLiquidAway' =>
            'Das nimmt Flüssigkeit weg. Fehlt etwas, passe den Rest an. War die Stärke von Anfang an falsch, berichtige sie dort.',
          'problemBeforeMixing' => 'Das liegt nicht nach dem Mischen',
          'problemBottleTooEmpty' => 'So viel ist nicht in der Flasche',
          'problemVialTooEmpty' => 'So viel ist nicht darin',
          'problemMoreThanItHeld' => 'Mehr, als je darin war',
          'problemSyringeTooSmall' => 'Passt nicht in diese Spritze',
          'problemDifferentUnits' =>
            'Die Wirkstoffe haben verschiedene Einheiten',
          'problemDosesToAnswer' =>
            'Beantworte zuerst die Fragen zu früheren Dosen',
          'deleteVialQuestion' => ({required Object name}) =>
              '${name} löschen?',
          'deleteMixedVialHint' =>
            'Die Flüssigkeit kommt zurück in ihre Flasche. Hast du das Vial benutzt, markiere es lieber als entsorgt: Dann bleibt sein Verlauf.',
          'time' => 'Zeit',
          'syringeSize' => 'Spritze',
          'volumeAfterwards' => 'Danach darin',
          'strengthAfterwards' => 'Stärke danach',
          'compoundOptional' => 'Wirkstoff (optional)',
          'signIn' => 'Anmelden',
          'signInAgain' => 'Wieder anmelden',
          'signOut' => 'Abmelden',
          'energyEaten' => 'Gegessene Energie',
          'energyGoal' => 'Kalorienziel',
          'carbs' => 'Kohlenhydrate',
          'protein' => 'Eiweiß',
          'fat' => 'Fett',
          'water' => 'Wasser',
          'activeEnergy' => 'Aktive Energie',
          'meals' => 'Mahlzeiten',
          'meal' => 'Mahlzeit',
          'nutrients' => 'Nährstoffe',
          'linkedApps' => 'Verknüpfte Apps',
          'linkedAppsDescription' => 'Mi Fit, YAZIO und Health Connect',
          'linkedAppsUnofficial' =>
            'Mi Fit und YAZIO bieten diesen Zugang nicht offiziell an. Er kann jederzeit ausfallen, dein Tagebuch bleibt dann, wie es ist.',
          'miFitDescription' =>
            'Gewicht und Körperwerte von deiner Xiaomi-Waage',
          'yazioDescription' =>
            'Mahlzeiten, Wasser, Schritte, Gewicht und dein Kalorienziel',
          'signedInAs' => 'Angemeldet als',
          'fetchNow' => 'Jetzt abgleichen',
          'neverFetched' => 'Noch nicht abgeglichen',
          'lastFetched' => ({required Object date}) =>
              'Zuletzt abgeglichen: ${date}',
          'fetchProgress' => ({required Object done, required Object total}) =>
              'Tag ${done} von ${total}',
          'appUnreachable' => ({required Object app}) =>
              '${app} ist nicht erreichbar. Prüfe deine Verbindung.',
          'appBusy' => ({required Object app}) =>
              '${app} hat zu viele Anfragen bekommen. Versuch es in ein paar Stunden wieder.',
          'appWrongPassword' => ({required Object app}) =>
              '${app} hat diese Adresse oder dieses Passwort nicht angenommen. Prüf beides und versuch es noch einmal.',
          'appNeedsBrowser' =>
            'Xiaomi verlangt eine Prüfung, die Nikki nicht zeigen kann. Melde dich einmal im Browser auf account.xiaomi.com an und versuch es dann hier wieder.',
          'appSignedOut' => ({required Object app}) =>
              '${app} nimmt diese Anmeldung nicht mehr an. Melde dich wieder an.',
          'appNonsense' => ({required Object app}) =>
              '${app} hat etwas geschickt, das Nikki nicht lesen kann. Was in deinem Tagebuch steht, bleibt.',
          'appFailed' => ({required Object app}) =>
              '${app} hat nicht wie erwartet geantwortet. Versuch es später wieder.',
          'appNotStored' =>
            'Dieses Handy konnte es nicht speichern. Prüfe den freien Speicher.',
          'appUnreadable' =>
            'Dieses Handy kann die gespeicherte Anmeldung nicht mehr lesen. Melde dich wieder an, dein Tagebuch ist noch da.',
          'signInToApp' => ({required Object app}) => 'Bei ${app} anmelden',
          'emailAddress' => 'E-Mail-Adresse',
          'xiaomiUser' => 'Xiaomi-Konto',
          'xiaomiUserHint' => 'E-Mail, Telefonnummer oder ID',
          'password' => 'Passwort',
          'showPassword' => 'Passwort anzeigen',
          'hidePassword' => 'Passwort verbergen',
          'passwordUsedOnce' => ({required Object app}) =>
              'Dein Passwort geht einmal an ${app} und wird nicht gespeichert. Die Anmeldung bleibt auf diesem Handy und steht in keinem Backup.',
          'enterCode' => 'Code eingeben',
          'code' => 'Code',
          'codeSent' => 'Xiaomi hat dir einen Code geschickt.',
          'codeSentTo' => ({required Object target}) =>
              'Xiaomi hat einen Code an ${target} geschickt.',
          'wrongCode' =>
            'Dieser Code ist falsch oder abgelaufen. Brich ab und melde dich noch einmal an, dann kommt ein neuer.',
          'signOutOfApp' => ({required Object app}) => 'Bei ${app} abmelden?',
          'signOutOfAppQuestion' => ({required Object app}) =>
              'Was ${app} in dein Tagebuch gebracht hat, kann bleiben oder mit verschwinden. Werte, die du selbst eingetippt oder korrigiert hast, bleiben immer.',
          'keepAppData' => 'Daten behalten',
          'deleteAppData' => 'Daten löschen',
          'signOutFailed' =>
            'Das Abmelden hat nicht geklappt. Versuch es noch einmal.',
          'takeIntoUse' => 'In Gebrauch nehmen',
          'openPart' => 'Anbrechen',
          'openPartHint' => 'Trägt heute als Anbruch ein',
          'markEmpty' => 'Als leer markieren',
          'markEmptyHint' => 'Setzt den Rest auf null',
          'bringBack' => 'Zurückholen',
          'batch' => 'Packung',
          'batches' => 'Packungen',
          'batchSwitch' => 'Als Packung zusammenfassen',
          'batchSwitchHint' => 'Nikki zeigt, wie viele noch ungeöffnet sind.',
          'boughtOn' => 'Gekauft am',
          'unopened' => 'Ungeöffnet',
          'unopenedOf' => ({required Object count, required Object total}) =>
              '${count} von ${total}',
          'unopenedOfSummary' => (
                  {required Object count, required Object total}) =>
              '${count} von ${total} ungeöffnet',
          'batchContents' => 'In dieser Packung',
          'batchIsEmpty' => 'In dieser Packung ist nichts mehr.',
          'deleteBatchHint' =>
            'Der Inhalt bleibt erhalten. Ihre Fotos und Zertifikate werden gelöscht.',
          'photosAndCertificates' => 'Fotos und Zertifikate',
          'photosAndCertificatesHint' =>
            'Sie bleiben auf diesem Handy und in deinen Backups.',
          'takePhoto' => 'Foto aufnehmen',
          'chooseFile' => 'Foto oder PDF wählen',
          'fileMissing' => 'Nicht auf diesem Handy',
          'fileUnsupported' => 'Nikki nimmt Fotos und PDF-Dateien.',
          'fileFailed' => ({required Object error}) =>
              'Das hat nicht geklappt: ${error}',
          'noAppForFile' => 'Keine App auf diesem Handy öffnet diese Datei.',
          'photoUnreadable' => 'Nikki kann dieses Foto nicht zeigen.',
          'lowStock' => 'Geht zur Neige',
          'runsOutOn' => ({required Object date}) =>
              'Reicht nicht für die Dosis am ${date}',
          'expiredOn' => 'Verfallen am',
          'stockLimits' => 'Niedriger Vorrat',
          'stockLimitsDescription' => 'Ab wann Nikki darauf hinweist',
          'stockLimitsHint' => 'Ein leeres Feld schaltet es ab.',
          'limitVials' => 'Vials, Pens und Ähnliches',
          'limitBottles' => 'Mischflüssigkeiten',
          'limitPieces' => 'Tabletten, Pflaster, Nadeln und Ähnliches',
          'limitDays' =>
            'Bevor etwas ausgeht, verfällt oder entsorgt werden soll',
          'limitVialsValue' => ({required Object value}) =>
              'Ab ${value} % Rest',
          'limitBottlesValue' => ({required Object value}) =>
              'Ab ${value} mL Rest',
          'limitOff' => 'Aus',
          'limitWhole' => ({required Object max}) =>
              'Nur ganze Zahlen bis ${max}',
          'siteGroups' => 'Gruppen',
          'newSiteGroup' => 'Neue Gruppe',
          'editSiteGroup' => 'Gruppe bearbeiten',
          'siteGroupsHint' =>
            'Ein Zeitplan mit Gruppe wechselt nur zwischen ihren Stellen. Jede Dosis zählt, egal aus welchem Zeitplan.',
          'siteGroupNoSite' => 'Wähle mindestens eine Stelle.',
          'siteGroupDeleteHint' =>
            'Zeitpläne mit dieser Gruppe nehmen wieder alle Stellen. Vergangene Dosen bleiben.',
          'siteGroupTaken' => 'Eine Gruppe mit diesem Namen gibt es schon.',
          'siteRotation' => 'Stellen',
          'siteRotationAll' => 'Alle Stellen',
          'siteRotationOther' => 'Andere Stellen',
          'siteSuggested' => 'Vorschlag',
          'siteNeverUsed' => 'Nie benutzt',
          'siteLastUse' => ({required Object when}) => 'Zuletzt: ${when}',
          'siteRename' => 'Stelle umbenennen',
          'siteRenameHint' => 'Auch vergangene Dosen bekommen den neuen Namen.',
          'siteTaken' => 'Eine Stelle mit diesem Namen gibt es schon.',
          'siteDelete' => 'Stelle löschen',
          'siteDeleteHint' =>
            'Sie wird nicht mehr vorgeschlagen. Vergangene Dosen behalten sie.',
          'siteBringBack' => 'Zurückholen',
          'sitesEarlier' => 'Gelöscht, aber in vergangenen Dosen',
          'sitesTwelve' => 'Mit zwölf Stellen beginnen',
          'sitesTwelveHint' =>
            'Wähle aus, welche du möchtest. Du kannst sie umbenennen und löschen.',
          'siteUpperLeftAbdomen' => 'Bauch oben links',
          'siteUpperRightAbdomen' => 'Bauch oben rechts',
          'siteLowerLeftAbdomen' => 'Bauch unten links',
          'siteLowerRightAbdomen' => 'Bauch unten rechts',
          'siteLeftHip' => 'Linke Hüfte',
          'siteRightHip' => 'Rechte Hüfte',
          'bodyFood' => 'Essen',
          'foodEmpty' =>
            'Noch kein Essen. Es kommt mit YAZIO in den Einstellungen oder aus dessen exportierten Dateien.',
          'breakfast' => 'Frühstück',
          'lunch' => 'Mittagessen',
          'dinner' => 'Abendessen',
          'snacks' => 'Snacks',
          'otherMeals' => 'Sonstiges',
          'fiber' => 'Ballaststoffe',
          'sugar' => 'Zucker',
          'saturatedFat' => 'Gesättigte Fettsäuren',
          'salt' => 'Salz',
          'alcohol' => 'Alkohol',
          'unnamedFood' => 'Ohne Namen',
          'soFarToday' => 'Heute bisher',
          'goalOfDay' => ({required Object value}) => 'Ziel ${value}',
          'upToGoal' => 'Nicht mehr als das Kalorienziel',
          'upToGoalDays' => ({required Object within, required Object days}) =>
              '${within} von ${days} Tagen',
          'foodWeeks' => 'Wochen',
          'allWeeks' => 'Alle Wochen',
          'averagePerDay' => 'Durchschnitt pro Tag',
          'mealShares' => 'Anteil jeder Mahlzeit',
          'weekdayPattern' => 'Wochentage',
          'mostEnergyFrom' => 'Meiste Energie aus',
          'searchFoods' => 'Lebensmittel suchen',
          'noFoodFound' => 'Nichts gefunden',
          'averageEachTime' => ({required Object kcal}) =>
              '${kcal} im Schnitt pro Mal',
          'trackingCalendar' => '26 Wochen',
          'trackedFood' => 'Essen',
          'trackedWeightOnly' => 'Nur gewogen',
          'trackedNothing' => 'Kein Eintrag',
          'trackedSummary' => (
                  {required Object food, required Object weight}) =>
              'Tage mit Essen: ${food}, nur gewogen: ${weight}',
          'allDays' => 'Alle Tage',
          'dayTitle' => 'Tag',
          'earlierDay' => 'Früherer Tag',
          'laterDay' => 'Späterer Tag',
          'dayEmpty' => 'An diesem Tag ist nichts eingetragen.',
          'doses' => 'Dosen',
          'noDayMatches' => 'Kein Tag hat all das.',
          'foodValues' => 'Essenswerte im Verlauf',
          'foodValue' => 'Wert',
          'onlyCompleteDays' =>
            'Nur Tage, an denen jeder Eintrag diesen Wert hat',
          'noValues' => 'Keine Werte in dieser Zeit.',
          'energy' => 'Energie',
          'energyOpen' => 'Verbrauch und Bilanz',
          'energyBalance' => 'Bilanz',
          'energyExpenditure' => 'Verbrauch',
          'energyIntake' => 'Gegessen',
          'energyResting' => 'Ruheenergie',
          'perDay' => ({required Object value}) => '${value} am Tag',
          'energyEstimate' => 'Schätzung aus Essen, Gewicht und Körperfett',
          'energyMeaning' =>
            'Aus deinen Einträgen gerechnet, nicht gemessen. Sie sagt nichts darüber, wie viel du essen sollst.',
          'energyMissing' => 'Für eine Schätzung fehlt noch',
          'energyNeedsFood' => (
                  {required Object needed,
                  required Object days,
                  required Object have}) =>
              'Essen an ${needed} von ${days} Tagen, bisher an ${have}',
          'energyNeedsWeighIns' => (
                  {required Object needed,
                  required Object span,
                  required Object have,
                  required Object apart}) =>
              'Wiegungen an ${needed} Tagen, die erste und letzte ${span} Tage auseinander. Bisher an ${have}, ${apart} Tage auseinander',
          'energyNeedsBodyFat' => ({required Object days}) =>
              'Körperfett, mindestens einmal in diesen ${days} Tagen',
          'energyContradiction' =>
            'Essen und Gewicht passen in diesen Tagen nicht zusammen. Prüfe die Einträge.',
          'energyUnlogged' =>
            'Essen, das nicht eingetragen ist, lässt den Verbrauch niedriger aussehen.',
          'howCalculated' => 'So wird gerechnet',
          'formulaIntake' => ({required Object days, required Object kcal}) =>
              'Summe der Tage mit Einträgen ÷ ${days} Tage = ${kcal}. Tage ohne Einträge zählen nicht mit.',
          'formulaWeight' => (
                  {required Object count,
                  required Object change,
                  required Object days,
                  required Object start}) =>
              'Eine Gerade durch ${count} Wiegungen ergibt ${change} in ${days} Tagen, ab ${start}.',
          'formulaFat' => (
                  {required Object pct,
                  required Object start,
                  required Object fat}) =>
              'Körperfett ${pct} von ${start} = ${fat}',
          'formulaSplit' => ({required Object fat, required Object lean}) =>
              'Von der Änderung sind ${fat} Fett und ${lean} Magermasse.',
          'formulaExpenditure' => (
                  {required Object intake,
                  required Object balance,
                  required Object expenditure}) =>
              'Gegessen ${intake} − Bilanz (${balance}) = ${expenditure}',
          'shareSummary' => 'Zusammenfassung teilen',
          'summary' => 'Zusammenfassung',
          'summaryHint' =>
            'Genau dieser Text wird geteilt. Mit wem, wählst du.',
          'shareText' => 'Text teilen',
          'shareFailed' => 'Der Text konnte nicht geteilt werden.',
          'summaryTrend' => ({required Object value, required Object change}) =>
              'Trend ${value}, ${change} in 30 Tagen',
          'summaryLastWeeks' => 'Letzte Wochen',
          'energyChartHint' => 'Jeder Punkt umfasst die 28 Tage davor',
          'sleep' => 'Schlaf',
          'heartRate' => 'Puls',
          'restingHeartRate' => 'Ruhepuls',
          'hrv' => 'Herzfrequenzvariabilität',
          'bloodPressure' => 'Blutdruck',
          'systolic' => 'Systolisch',
          'diastolic' => 'Diastolisch',
          'hoursAndMinutes' => (
                  {required Object hours, required Object minutes}) =>
              '${hours} Std. ${minutes} Min.',
          'healthConnectDescription' =>
            'Schlaf, Puls, Blutdruck, Schritte und mehr aus anderen Apps auf diesem Handy',
          'healthConnectChoose' => 'Werte wählen',
          'healthConnectChooseHint' =>
            'Nikki liest nur, nur was du ankreuzt, und schickt es niemandem. Ein Wert aus Health Connect zählt nur an Tagen, an denen keine andere Quelle ihn hat.',
          'healthConnectAllow' => 'Erlauben und lesen',
          'healthConnectOpen' => 'Health Connect öffnen',
          'healthConnectOpenHint' =>
            'Dort siehst und änderst du, was jede App lesen darf',
          'healthConnectMissing' =>
            'Health Connect läuft auf diesem Handy nicht.',
          'healthConnectOutdated' =>
            'Health Connect fehlt oder ist zu alt. Installiere oder aktualisiere es und komm dann zurück.',
          'healthConnectInstall' => 'Health Connect holen',
          'healthConnectNothingAllowed' =>
            'Es wurde nichts erlaubt. Wenn Health Connect nicht mehr fragt, erlaube es dort selbst.',
          'healthConnectInterrupted' =>
            'Das Lesen brach ab, weil Nikki geschlossen wurde. Es geht weiter, wenn Nikki offen ist.',
          'healthConnectHistory' => 'Alles von früher',
          'healthConnectHistoryHint' =>
            'Ohne das gibt Health Connect nur die letzten 30 Tage heraus',
          'healthNotAllowed' => 'Im Moment nicht erlaubt',
          'healthSleepDescription' =>
            'Wie lange du geschlafen hast, am Tag des Aufwachens',
          'healthAverageDescription' => 'Der Durchschnitt jedes Tages',
          'healthHrvDescription' => 'RMSSD, der Durchschnitt jedes Tages',
          'healthBloodPressureDescription' =>
            'Beide Werte, der Durchschnitt jedes Tages',
          'healthStepsDescription' => 'Die Summe jedes Tages',
          'healthActiveEnergyDescription' =>
            'Was Health Connect als durch Bewegung verbraucht zählt',
          'healthWeightDescription' => 'Der Durchschnitt jedes Tages',
          'healthFoodDescription' =>
            'Energie, Kohlenhydrate, Eiweiß und Fett jedes Tages, nicht die einzelnen Mahlzeiten',
          'healthWaterDescription' => 'Was du jeden Tag getrunken hast',
          'appNotAllowed' => ({required Object app}) =>
              '${app} lässt Nikki nicht mehr lesen. Erlaube es wieder. Dein Tagebuch bleibt, wie es ist.',
          'disconnect' => 'Trennen',
          'disconnectApp' => ({required Object app}) => '${app} trennen?',
          'disconnectFailed' =>
            'Das Trennen hat nicht geklappt. Versuch es noch einmal.',
          'dayValues' => 'Werte',
          'dayValuesOfDay' => 'Werte eines Tages',
          'dayValuesSubtitle' =>
            'Schlaf, Puls, Blutdruck, Schritte, Essen und mehr',
          'dayValuesHint' =>
            'Was du hier einträgst, zählt statt der Werte aus Apps, und kein Abgleich ändert es. Leere ein Feld, um den Wert zu löschen.',
          'dayValuesEmpty' =>
            'Noch keine Werte. Tippe auf +, um welche einzutragen, oder verbinde Health Connect in den Einstellungen.',
          'sleepHours' => 'Schlaf, Stunden',
          'sleepMinutes' => 'Schlaf, Minuten',
          'valueTooHigh' => ({required Object highest}) =>
              'Höchstens ${highest}',
          'lastOn' => ({required Object date}) => 'Zuletzt am ${date}',
          'healthConnectReasons' =>
            'Nikki liest nur die Werte, die du ankreuzt, und zeigt sie in deinem Tagebuch. Sie werden Teil deines Tagebuchs und seiner Backups. Nikki schickt sie niemandem und schreibt nichts in Health Connect.',
          'appNeedsRestart' => ({required Object app}) =>
              '${app} nimmt die Erlaubnis erst zurück, wenn Nikki geschlossen war. Schließ Nikki ganz, öffne es wieder und verbinde dann.',
          'valueFromMeals' =>
            'Das kommt aus deinen Mahlzeiten. Trag stattdessen einen anderen Wert ein.',
          'deleteDayValues' => 'Diese Werte löschen?',
          'deleteDayValuesHint' =>
            'Sie verschwinden von diesem Tag, egal woher sie kamen. Spätere Abgleiche holen sie nicht zurück.',
          _ => null,
        } ??
        switch (path) {
          'typedByHand' => 'von dir eingetragen',
          'importedValue' => 'importiert',
          'addSymptom' => 'Symptom hinzufügen',
          'editSymptom' => 'Symptom bearbeiten',
          'edit' => 'Bearbeiten',
          'feltFine' => 'Alles gut',
          'noticedSomething' => 'Mir ist etwas aufgefallen',
          'symptomQuestion' => 'Ist dir etwas aufgefallen?',
          'fromTo' => ({required Object from, required Object to}) =>
              '${from} bis ${to}',
          'asksForSymptoms' => 'Einmal pro Woche fragen',
          'asksForSymptomsHint' =>
            'Die Frage steht auf der Startseite, eine Woche nach deiner letzten Antwort.',
          'symptomName' => 'Was ist dir aufgefallen?',
          'symptomOwnWords' => 'In eigenen Worten',
          'symptomDays' => 'An welchen Tagen?',
          'beganEarlier' => 'Begann früher',
          'beganEarlierHint' => 'Vor dem ersten gewählten Tag',
          'symptomImpact' => 'Wie sehr hat es gestört?',
          'impactNoticed' => 'Bemerkt',
          'impactGotInTheWay' => 'Hat gestört',
          'impactStoppedTheDay' => 'Tag fiel aus',
          'suspectedCompound' => 'Was hast du im Verdacht?',
          'notSure' => 'Nicht sicher',
          'suspectedCompoundHint' =>
            'Deine eigene Vermutung. Nikki prüft sie nicht.',
          'suspected' => ({required Object compound}) =>
              'Deine Vermutung: ${compound}',
          'sameTimeNote' =>
            'Was hier steht, ist an denselben Tagen passiert, mehr nicht. Über eine Ursache sagt es nichts.',
          'nothingOnDay' => 'Für diesen Tag ist sonst nichts eingetragen.',
          'estradiolRange' => (
                  {required Object low,
                  required Object high,
                  required Object unit}) =>
              '${low} bis ${high} ${unit}',
          'noSymptoms' => 'Hier erscheinen Symptome, die du einträgst',
          'noSymptomsYet' => 'Noch nichts eingetragen',
          'enteredWithChange' => ({required Object schedule}) =>
              'Bei einer Änderung von ${schedule} eingetragen',
          'enteredOn' => ({required Object date}) => 'Eingetragen am ${date}',
          'answeredOn' => ({required Object date}) =>
              'Antwort auf die Wochenfrage vom ${date}',
          'deleteAnswer' => 'Diese Antwort löschen?',
          'deleteAnswerHint' =>
            'Nikki fragt vielleicht noch einmal nach diesen Tagen.',
          'deleteSymptom' => 'Dieses Symptom löschen?',
          'symptomChecks' => 'Wochenfragen',
          'symptomColumnImpact' => 'Wie sehr',
          'symptomColumnCompound' => 'Deine Vermutung',
          'symptomNausea' => 'Übelkeit',
          'symptomVomiting' => 'Erbrechen',
          'symptomDiarrhea' => 'Durchfall',
          'symptomConstipation' => 'Verstopfung',
          'symptomStomachPain' => 'Bauchschmerzen',
          'symptomBloating' => 'Blähbauch',
          'symptomLessAppetite' => 'Weniger Appetit',
          'symptomHeadache' => 'Kopfschmerzen',
          'symptomDizziness' => 'Schwindel',
          'symptomTiredness' => 'Müdigkeit',
          'symptomPoorSleep' => 'Schlechter Schlaf',
          'symptomHotFlashes' => 'Hitzewallungen',
          'symptomSweating' => 'Schwitzen',
          'symptomPalpitations' => 'Herzklopfen',
          'symptomMoodSwings' => 'Stimmung schwankt',
          'symptomLowMood' => 'Gedrückte Stimmung',
          'symptomAnxiety' => 'Angst',
          'symptomBreastTenderness' => 'Brustspannen',
          'symptomJointPain' => 'Gelenkschmerzen',
          'symptomMuscleCramps' => 'Muskelkrämpfe',
          'symptomPimples' => 'Pickel',
          'symptomItching' => 'Juckreiz',
          'symptomSoreInjectionSite' => 'Wunde Einstichstelle',
          'symptomHairLoss' => 'Haarausfall',
          'forecast' => 'Prognose',
          'forecastSubtitle' => 'Gewicht, Fett und Magermasse im Verlauf',
          'forecastBasis' => (
                  {required Object date,
                  required Object weight,
                  required Object kcal}) =>
              'Beginnt am ${date} mit ${weight} und ${kcal} am Tag, aus Essen, Wiegungen und Körperfett der 28 Tage davor.',
          'forecastRangeHint' =>
            'Die Spanne ist dieselbe Rechnung mit mehr und mit weniger Verbrauch.',
          'forecastMissing' => 'Für eine Prognose fehlt noch',
          'forecastNeedsHeight' => 'Deine Größe',
          'forecastNeedsFood' => ({required Object days}) =>
              'Essen aus den letzten ${days} Tagen',
          'forecastNeedsHormoneStart' =>
            'Der Tag, an dem deine Hormone begonnen haben',
          'forecastNeedsActivity' =>
            'Der geschätzte Verbrauch ist nicht höher als Ruhe und Verdauung nach den Formeln. Prüfe, ob alles Essen eingetragen ist.',
          'forecastLimit' => ({required Object bmi}) =>
              'Nikki berechnet keine Gewichte unter einem BMI von ${bmi}.',
          'forecastEnds' => ({required Object date}) =>
              'Die Rechnung endet am ${date}.',
          'forecastPresent' => 'Weiter wie jetzt',
          'forecastPlan' => 'Dein Plan',
          'forecastFrom' => 'Spanne von',
          'forecastTo' => 'Spanne bis',
          'forecastMakePlan' => 'Änderung durchrechnen',
          'forecastMakePlanHint' => 'Essen, Bewegung, Hormone',
          'forecastEditPlan' => 'Plan ändern',
          'forecastGoalNow' => 'Schon erreicht',
          'forecastGoalNever' => 'Nicht in der berechneten Zeit',
          'forecastGoalEarliest' => ({required Object date}) =>
              'Frühestens ${date}',
          'forecastStages' => 'Abschnitte',
          'forecastTransition' => 'Übergang',
          'forecastUpkeep' => 'Gewicht halten',
          'forecastStageFood' => ({required Object kcal}) => '${kcal} am Tag',
          'forecastStageUpkeep' => ({required Object kcal}) =>
              'Verbrauch ${kcal} am Tag',
          'forecastStageWeight' => ({required Object weight}) =>
              'etwa ${weight}',
          'forecastPlanIntake' => 'Essen in kcal am Tag',
          'forecastPlanIntakeHint' => ({required Object kcal}) =>
              'Bisher im Schnitt: ${kcal}',
          'forecastPlanActivity' => 'Mehr Bewegung',
          'forecastPlanActivityHint' =>
            'Am Tag, zusätzlich zur Zeit vor dem Beginn',
          'forecastPlanStart' => 'Beginn',
          'forecastPlanEnd' => 'Ende des Plans',
          'forecastEndAtGoal' => 'Am Ziel',
          'forecastEndOnDate' => 'An einem Tag',
          'forecastEndNever' => 'Offen',
          'forecastPlanEndDate' => 'Endet am',
          'forecastPlanEndBeforeStart' => 'Muss nach dem Beginn liegen',
          'forecastPlanWeeks' => 'Wochen Übergang',
          'forecastPlanWeeksHint' => '0 = sofort',
          'forecastPlanWeeksGoalHint' =>
            '0 = sofort. Am Ende dieser Wochen ist das Ziel erreicht.',
          'forecastPlanSurplus' => 'Über dem Verbrauch',
          'forecastPlanSurplusHint' => 'Am Tag, nach dem Übergang',
          'forecastPlanTooHigh' => ({required Object max}) =>
              'Gib eine Zahl bis ${max} ein',
          'forecastHormones' => 'Hormone',
          'forecastHormonesNone' => 'Nicht zählen',
          'forecastHormonesTransWomen' => 'Trans Frauen',
          'forecastHormonesTransMen' => 'Trans Männer',
          'forecastHormonesHint' =>
            'Zählt die mittlere Änderung mit, die Studien bei dieser Gruppe gemessen haben, ab deinem Startdatum.',
          'forecastActivity' => 'Bewegung',
          'forecastDigestion' => 'Verdauung',
          'forecastTissue' => 'Fett und Magermasse',
          'forecastRange' => 'Spanne',
          'forecastLeftOut' => 'Was nicht mitzählt',
          'sourceFollows' => 'Quelle folgt',
          'formulaActivity' => (
                  {required Object kcal,
                  required Object perKg,
                  required Object unit}) =>
              'Was vom Verbrauch nach Ruhe und Verdauung übrig bleibt, zählt als Bewegung: ${kcal} am Tag, also ${perKg} für jedes ${unit}.',
          'formulaActivityScales' =>
            'Sie steigt und sinkt mit dem Gewicht. Mehr Bewegung zählt voll und tut dasselbe.',
          'formulaActivityMeasured' =>
            'Mehr Bewegung aus deinem Plan, die schon in den gemessenen Tagen steckt, kommt nicht noch einmal dazu.',
          'formulaDigestionShare' => ({required Object share}) =>
              'Aus Kohlenhydraten, Eiweiß und Fett dieser Tage gerechnet: ${share} der gegessenen Energie.',
          'formulaDigestionMixed' => ({required Object share}) =>
              'Kohlenhydrate, Eiweiß und Fett fehlen an zu vielen Tagen, darum zählt ein Anteil für gemischtes Essen: ${share} der gegessenen Energie.',
          'formulaTissue' =>
            'Jeden Tag: gegessen − verbraucht = Energie, die in Fett und Magermasse geht oder aus ihnen kommt.',
          'formulaTissueStart' => (
                  {required Object fat, required Object lean}) =>
              'Am Anfang: Fettmasse ${fat}, Magermasse ${lean}.',
          'formulaHormones' =>
            'Durch die gemessenen Punkte laufen gerade Linien. Nach dem letzten kommt nichts mehr dazu.',
          'formulaHormonesMeasured' =>
            'Was die Hormone in den gemessenen Tagen geändert haben, wird vorher aus dem Verbrauch gerechnet, damit es nicht doppelt zählt.',
          'formulaHormonesWeight' =>
            'Das Gewicht hat eine eigene Linie, weil es sich in den Studien um mehr geändert hat als Fett und Magermasse zusammen.',
          'formulaRange' =>
            'Alles wird dreimal gerechnet: mit deinem Verbrauch, mit mehr und mit weniger.',
          'formulaRangeShare' => (
                  {required Object share, required Object kcal}) =>
              'Mehr und weniger sind ${share}, hier ${kcal} am Tag.',
          'formulaLeftOutWater' =>
            'Nicht gezählt: Wasser, Salz und gespeicherte Kohlenhydrate.',
          'formulaLeftOutAdaptation' =>
            'Nicht gezählt: Verbrauch, der sich stärker ändert, als Gewicht, Fett und Magermasse erklären.',
          'formulaLeftOutActivity' =>
            'Nicht gezählt: weniger Bewegung zu anderen Zeiten wegen der zusätzlichen.',
          'formulaLeftOutGain' =>
            'Nicht gezählt: Energie, die der Aufbau von Fett und Magermasse kostet.',
          'formulaLeftOutOther' =>
            'Nicht gezählt: Krafttraining, Krankheit und Medikamente.',
          'formulaDigestion' =>
            'Verdauung zählt als Anteil der gegessenen Energie.',
          'forecastStageTransition' => ({required Object kcal}) =>
              'Von ${kcal} am Tag bis zum Halten',
          'curvesTitle' => 'Übrig von den Dosen',
          'curveLeft' => 'Übrig',
          'curveLeftNow' => 'Jetzt noch übrig',
          'curveShare' => ({required Object percent, required Object dose}) =>
              '${percent} der letzten Dosis (${dose})',
          'curveSourced' => ({required Object halfLife}) =>
              'Schätzung. Halbwertszeit ${halfLife}, mit Quelle',
          'curveTyped' => ({required Object halfLife}) =>
              'Schätzung. Halbwertszeit ${halfLife}, von dir eingetragen',
          'curveOtherSources' => ({required Object halfLife}) =>
              'Andere Quellen: ${halfLife}',
          'curveTypedBy' =>
            'Diese Halbwertszeit hast du eingetragen. Nikki hat sie nicht geprüft.',
          'curveLogged' => 'Eingetragene Dosen',
          'curvePlanned' => 'Mit geplanten Dosen',
          'curveNoMore' => 'Ohne weitere Dosen',
          'curveNow' => 'Jetzt',
          'curveBand' =>
            'Das Band liegt zwischen der kürzeren und der längeren Halbwertszeit.',
          'curveNoonDoses' => 'Geplante Dosen ohne Uhrzeit zählen ab 12 Uhr.',
          'curveGone' => 'Von diesem Stoff gibt es keine Dosen mehr.',
          'halfLifeMissingTitle' => 'Ohne Halbwertszeit',
          'halfLifeMissingHow' =>
            'Ohne Halbwertszeit gibt es keine Kurve. Tippe auf einen Stoff und trage seine Halbwertszeit ein, zum Beispiel aus der Packungsbeilage.',
          'halfLifeNoneMissing' => 'Jeder Stoff hat eine Halbwertszeit',
          'halfLifeType' => 'Halbwertszeit eintragen',
          'halfLifeHint' =>
            'Die Zeit, in der die Hälfte verschwunden ist. Deine Zahl ersetzt eine aus einer Quelle. Löschst du sie, gilt wieder die Quelle.',
          'curvePatches' => 'Pflaster zählen nicht mit.',
          'curveRisesTo' => ({required Object peak}) =>
              'Höchster Stand ${peak} nach einer Dosis, aus einer Quelle',
          'curveRisingArithmetic' =>
            'Reine Rechnung: Eine Dosis steigt bis zu dem Zeitpunkt, den eine Quelle nennt, danach verschwindet mit jeder Halbwertszeit die Hälfte des Rests. Nur Dosen, Zeiten, die Halbwertszeit und dieser Zeitpunkt gehen ein. Es ist kein Blutwert.',
          'halfLifeForEverybody' =>
            'Eine Halbwertszeit gilt für alle Personen in dieser App.',
          'halfLifeForEster' => ({required Object compound}) =>
              'Deine Zahl gilt nur für ${compound}.',
          'halfLifeForEsters' =>
            'Deine Zahl gilt für jeden Ester ohne eigene Zahl. Ist sie nur für einen gedacht, lösch sie hier und trag sie bei der Kurve dieses Esters ein.',
          'halfLifeLacksType' =>
            'Bei diesen Dosen steht nicht, wie sie gespritzt wurden. Für Spritzen in den Muskel gibt es eine Halbwertszeit mit Quelle. Trag es im Zeitplan oder bei der Dosis ein.',
          'halfLifeCalculator' => 'Halbwertszeit-Rechner',
          'halfLifeInterval' => 'Dosisabstand',
          'halfLifeLeftAtNext' => 'Übrig, wenn die nächste Dosis kommt',
          'halfLifeHighest' => 'Höchstwert, direkt nach einer Dosis',
          'halfLifeLowest' => 'Tiefstwert, direkt vor einer Dosis',
          'halfLifeTimesDose' => ({required Object amount}) =>
              '${amount} × eine Dosis',
          'halfLifeNearlyLevel' => 'Bis es fast gleich bleibt',
          'halfLifeOnceLevel' => 'Wenn es sich eingependelt hat',
          'halfLifeDrawn' => 'Übrig, in Dosen',
          'halfLifeDrawing' => 'Dosen im gleichen Abstand, ab der ersten',
          'halfLifeArithmetic' => (
                  {required Object count, required Object percent}) =>
              'Nach einer Halbwertszeit ist die Hälfte übrig, nach zwei ein Viertel. Was übrig ist, kommt zur nächsten Dosis dazu. Nach ${count} Halbwertszeiten sind ${percent} der endgültigen Menge erreicht.',
          'halfLifeTooFar' =>
            'Diese beiden Zeiten liegen zu weit auseinander, um damit zu rechnen.',
          'numberRange' => ({required Object from, required Object to}) =>
              '${from} bis ${to}',
          'lessThan' => ({required Object value}) => 'weniger als ${value}',
          'intranasal' => 'Nasal',
          'otherRoute' => 'Andere',
          'intravenous' => 'Intravenös',
          'thatIs' => ({required Object count}) => 'das sind ${count}',
          'takeTitle' => 'Zu nehmen',
          'pen' => 'Pen',
          'penHint' => 'Nach Volumen, festen Dosen oder Klicks',
          'newPen' => 'Neuer Pen',
          'penKind' => 'Wie der Pen zählt',
          'penByVolume' => 'Nach Volumen',
          'penByDoses' => 'Feste Dosen',
          'penByClicks' => 'Klicks',
          'penByVolumeHint' => 'Du kennst Menge und Flüssigkeit im ganzen Pen.',
          'penByDosesHint' => 'Er gibt eine feste Zahl gleicher Dosen ab.',
          'penByClicksHint' => 'Du stellst die Dosis in Klicks ein.',
          'penDoses' => 'Dosen im vollen Pen',
          'penClicks' => 'Klicks im vollen Pen',
          'penAmount' => 'Menge im Pen',
          'penVolume' => 'Flüssigkeit im Pen',
          'amountPerDose' => 'Menge pro Dosis',
          'penAmountOptional' => ({required Object unit}) =>
              'Ohne Angabe zählt Nikki nur Klicks. Dann passt der Pen zu keiner Dosis in ${unit}.',
          'nasalSpray' => 'Nasen­spray',
          'nasalSprayHint' => 'Zählt die Sprühstöße in der Flasche',
          'newNasalSpray' => 'Neues Nasenspray',
          'spraysPerBottle' => 'Sprühstöße in der vollen Flasche',
          'amountPerSpray' => 'Menge pro Sprühstoß',
          'sprayVolume' => 'Flüssigkeit pro Sprühstoß',
          'sprayVolumeHint' => 'Nur nötig, wenn du später Flüssigkeit zugibst.',
          'tablets' => 'Kapseln oder Tabletten',
          'tabletsHint' => 'Stückweise, mit Charge und Ablaufdatum',
          'newTablets' => 'Neue Kapseln oder Tabletten',
          'piecesPerPack' => 'Stück in der vollen Packung',
          'amountPerPiece' => 'Menge pro Stück',
          'wholeHolds' => 'Voll darin',
          'enterInstead' => ({required Object unit}) => '${unit} eingeben',
          'enterInsteadUnits' => 'Einheiten',
          'penNeedsAmount' => ({required Object unit}) =>
              'Er zählt nur Klicks, deine Dosis ist in ${unit}. Ergänze die Menge im Pen.',
          'supplyInOtherUnit' => (
                  {required Object entered, required Object unit}) =>
              'Es ist in ${entered} eingetragen, deine Dosis ist in ${unit}. Berichtige den Eintrag.',
          'contentsInStart' => ({required Object start}) =>
              'Berichtige den Inhalt unter „${start}“ auf seiner Seite.',
          'addSprayLiquidHint' => 'Jeder Sprühstoß enthält dann weniger.',
          'trackDetails' => 'Status, Charge und Ablauf',
          'trackDetailsHint' =>
            'Öffnet eine Seite mit dem Verlauf dieses Vorrats',
          'problemNoSprayVolume' =>
            'Die Flüssigkeit pro Sprühstoß fehlt. Trage sie beim Anfang dieser Flasche ein.',
          'problemTakesNoLiquid' => 'Hier lässt sich keine Flüssigkeit zugeben',
          'problemNotWhole' =>
            'Das ist keine ganze Zahl. Genau so viel wird vom Rest abgezogen.',
          'problemDifferentMeasures' =>
            'Die beiden zählen verschieden. Sieh unten bei jedem nach.',
          'countsOnly' => ({required Object unit}) => 'Zählt nur ${unit}',
          'keepCountAnswer' => (
                  {required Object count, required Object dose}) =>
              '${count} genommen, das waren ${dose}',
          'unitStaysAfterDoses' =>
            'Daraus wurden schon Dosen genommen, darum bleibt die Einheit. Trage es mit dem Rest neu ein und markiere dieses als entsorgt.',
          'labMarkerLh' => 'LH (luteinisierendes Hormon)',
          'labMarkerFsh' => 'FSH (follikelstimulierendes Hormon)',
          'labMarkerProlactin' => 'Prolaktin',
          'labMarkerProgesterone' => 'Progesteron',
          'labMarkerEstrone' => 'Estron (E1)',
          'labMarkerShbg' => 'SHBG (Sexualhormon-bindendes Globulin)',
          'labMarkerFreeTestosterone' => 'Freies Testosteron',
          'labMarkerDihydrotestosterone' => 'Dihydrotestosteron (DHT)',
          'labMarkerDheaSulfate' => 'DHEA-Sulfat (DHEA-S)',
          'labMarkerIgf1' =>
            'IGF-I (insulinähnlicher Wachstumsfaktor 1, IGF-1)',
          'labMarkerCortisol' => 'Cortisol',
          'labMarkerInsulin' => 'Insulin',
          'labMarkerTsh' => 'TSH (Thyreoidea-stimulierendes Hormon)',
          'labMarkerFreeT3' => 'Freies T3 (fT3)',
          'labMarkerFreeT4' => 'Freies T4 (fT4)',
          'labMarkerHba1c' => 'HbA1c (glykiertes Hämoglobin)',
          'labMarkerGlucose' => 'Glukose',
          'labMarkerTotalCholesterol' => 'Gesamtcholesterin',
          'labMarkerLdlCholesterol' => 'LDL-Cholesterin (LDL)',
          'labMarkerHdlCholesterol' => 'HDL-Cholesterin (HDL)',
          'labMarkerTriglycerides' => 'Triglyceride',
          'labMarkerLipoproteinA' => 'Lipoprotein(a)',
          'labMarkerApolipoproteinB' => 'Apolipoprotein B (ApoB)',
          'labMarkerAlt' => 'ALT (Alanin-Aminotransferase, GPT)',
          'labMarkerAst' => 'AST (Aspartat-Aminotransferase, GOT)',
          'labMarkerGgt' => 'Gamma-GT (GGT, γ-GT)',
          'labMarkerAlkalinePhosphatase' => 'Alkalische Phosphatase (AP)',
          'labMarkerLipase' => 'Lipase',
          'labMarkerCreatineKinase' => 'Kreatinkinase (CK)',
          'labMarkerBilirubin' => 'Bilirubin',
          'labMarkerAlbumin' => 'Albumin',
          'labMarkerCreatinine' => 'Kreatinin',
          'labMarkerCystatinC' => 'Cystatin C',
          'labMarkerEgfr' => 'eGFR (geschätzte glomeruläre Filtrationsrate)',
          'labMarkerUrea' => 'Harnstoff',
          'labMarkerUricAcid' => 'Harnsäure',
          'labMarkerSodium' => 'Natrium',
          'labMarkerPotassium' => 'Kalium',
          'labMarkerCalcium' => 'Calcium',
          'labMarkerMagnesium' => 'Magnesium',
          'labMarkerPhosphate' => 'Phosphat',
          'labMarkerHaemoglobin' => 'Hämoglobin (Hb)',
          'labMarkerHaematocrit' => 'Hämatokrit (Hkt)',
          'labMarkerRedCells' => 'Erythrozyten',
          'labMarkerMcv' => 'MCV (mittleres Erythrozytenvolumen)',
          'labMarkerWhiteCells' => 'Leukozyten',
          'labMarkerPlatelets' => 'Thrombozyten',
          'labMarkerFerritin' => 'Ferritin',
          'labMarkerIron' => 'Eisen',
          'labMarkerTransferrinSaturation' => 'Transferrinsättigung',
          'labMarkerVitaminD' => 'Vitamin D (25-OH)',
          'labMarkerParathyroidHormone' => 'Parathormon (PTH)',
          'labMarkerVitaminB12' => 'Vitamin B12',
          'labMarkerHolotranscobalamin' => 'Holotranscobalamin (Holo-TC)',
          'labMarkerFolate' => 'Folsäure',
          'labMarkerZinc' => 'Zink',
          'labMarkerCrp' => 'CRP (C-reaktives Protein)',
          'labMarkerPsa' => 'PSA (prostataspezifisches Antigen)',
          'labOtherValues' => 'Weitere Laborwerte',
          'labAddValue' => 'Laborwert hinzufügen',
          'labChooseMarker' => 'Laborwert wählen',
          'labSearch' => 'Name',
          'labInDiary' => 'Schon in deinem Tagebuch',
          'labAllMarkers' => 'Alle',
          'labOwnField' =>
            'Estradiol und Testosteron haben im Bluttest eigene Felder.',
          'labValue' => 'Wert',
          'labThousands' => ({required Object separator}) =>
              'Schreib die Zahl ohne Tausendertrennzeichen und mit „${separator}“ vor den Nachkommastellen.',
          'labOnlyNumber' =>
            'Nur die Zahl, mit höchstens 15 Ziffern. Die Einheit hat ein eigenes Feld.',
          'labUnit' => 'Einheit',
          'labOtherUnit' => 'Andere Einheit',
          'labUnitHint' => 'Wie auf dem Befund. Nikki rechnet sie nicht um.',
          'labReferenceRange' => 'Referenzbereich',
          'labReferenceRangeHint' =>
            'Wie dort gedruckt. Nikki kennt keine eigenen Bereiche.',
          'labReferenceOf' => ({required Object range}) =>
              'Referenzbereich auf diesem Befund: ${range}',
          'labExact' => 'Genau dieser Wert',
          'labBelow' => 'Unter dieser Zahl',
          'labAbove' => 'Über dieser Zahl',
          'labBelowLegend' => 'Befund sagt „<“: unter der gezeigten Zahl',
          'labAboveLegend' => 'Befund sagt „>“: über der gezeigten Zahl',
          'labDone' => 'Fertig',
          'labUnitsApart' =>
            'Werte in verschiedenen Einheiten sind nicht verbunden. Jede Einheit hat ihr eigenes Diagramm.',
          'labWithoutUnit' => 'Ohne Einheit',
          'labReport' => 'Befund',
          'labAddReport' => 'Speichern und Befund hinzufügen',
          'labAddReportHint' => 'Als Foto oder PDF',
          'you' => 'Du',
          'household' => 'Haushalt',
          'householdDescription' =>
            'Führe ein Tagebuch für mehr als eine Person',
          'householdHint' =>
            'Alle hier haben eigene Pläne, Dosen, Stellen und Kurven. Körperwerte, Essen und Fotos gibt es nur für dich.',
          'diaryOf' => ({required Object name}) => 'Tagebuch: ${name}',
          'switchPerson' => 'Person wechseln',
          'whoseDiary' => 'Wessen Tagebuch?',
          'addPerson' => 'Person hinzufügen',
          'archivedPeople' => 'Archiviert',
          'nameTaken' => 'Diesen Namen hat hier schon jemand',
          'newPersonHint' =>
            'Hake an, was dieser Person gehört. Es zieht mit allen Dosen zu ihr um.',
          'theirSchedules' => 'Welche Pläne gehören dieser Person?',
          'schedulesOf' => ({required Object name}) => 'Pläne: ${name}',
          'goesAlong' => 'Zieht mit um',
          'goesAlongHint' => 'Mit Verlauf, ausgelassenen Tagen und Stellen',
          'keepSuppliesForThem' => 'Vorrat nur für diese Person',
          'onlyForThese' => 'Nur hierfür benutzt',
          'notUsedYet' => 'Noch nicht benutzt',
          'handOver' => 'Übergeben',
          'handOverDescription' => 'Gib diesen Plan jemand anderem im Haushalt',
          'handOverTo' => ({required Object name}) => 'Wer bekommt ${name}?',
          'handedOver' => ({required Object name, required Object person}) =>
              '${name} gehört jetzt zu: ${person}',
          'yourselfHint' => 'Das bist du. Ohne Namen schreibt Nikki „Du“.',
          'theirDiary' => 'In diesem Tagebuch',
          'archivePerson' => 'Archivieren',
          'archivePersonHint' =>
            'Nikki blendet dieses Tagebuch aus und erinnert nicht mehr daran. Nichts wird gelöscht.',
          'restorePerson' => 'Zurückholen',
          'restorePersonHint' =>
            'Das Tagebuch und seine Erinnerungen kommen zurück.',
          'deletePersonQuestion' => ({required Object name}) =>
              '${name} löschen?',
          'deletePersonHint' =>
            'Das Tagebuch und die Einstellungen dieser Person werden gelöscht. Das lässt sich nicht rückgängig machen.',
          'deletePersonSupplies' =>
            'Gemeinsame Vorräte bleiben, mit dem, was noch drin ist.',
          'everybody' => 'Alle',
          'keptFor' => ({required Object name}) => 'Nur für: ${name}',
          'keptForEverybody' => 'Für alle',
          'keptForHint' => 'Wer daraus Dosen nehmen kann',
          'usedBy' => ({required Object name}) => 'Schon benutzt von: ${name}',
          'importBodyOnlyYours' =>
            'Diese Datei enthält Körperwerte oder Essen. Die führt Nikki nur für dich. Wechsle zum Import in dein eigenes Tagebuch.',
          'importInFile' => 'In der Datei',
          'importSectionRead' => (
                  {required Object read, required Object count}) =>
              '${read} von ${count} können importiert werden',
          'importNotices' => 'Gut zu wissen',
          'importQuestions' => 'Stimmt das?',
          'importSimilar' =>
            'So eine Dosis ist schon in Nikki. Kreuze sie nur an, wenn es eine andere ist.',
          'importPeople' => 'Personen',
          'importPerson' => 'Person',
          'importScheduleStates' => 'Details der Zeitpläne',
          'importScheduleChanges' => 'Änderungen der Zeitpläne',
          'importSkippedDoses' => 'Ausgelassene und verpasste Dosen',
          'importIntakeDetails' => 'Details der Dosen',
          'importIntakeSupplies' => 'Vials der Dosen',
          'importVials' => 'Details der Vials',
          'importFiles' => 'Fotos und PDFs',
          'importNoPlace' => 'Dafür hat Nikki keinen Platz',
          'importUnknownShape' =>
            'Diese Art von Eintrag kennt Nikki noch nicht',
          'importUnknownWord' => 'Dieses Wort kennt Nikki nicht',
          'importPartUnreadable' => 'Konnte nicht gelesen werden',
          'importLeftOut' => 'Das hast du weggelassen',
          'importUnclear' => 'Nikki kann nicht erkennen, wozu es gehört',
          'importNoDose' => 'Als genommen markiert, aber ohne Dosis dazu',
          'importDoubled' => 'Doppelt in der Datei',
          'importUnanswered' => 'Ohne Antwort',
          'importUnusedCount' => (
                  {required Object reason, required Object count}) =>
              '${reason} (${count})',
          'importUnknownZone' => ({required Object zone}) =>
              'Nikki kennt die Zeitzone „${zone}“ aus dieser Datei nicht und weiß deshalb nicht, wann deine Dosen waren. Stell deine Zeitzone in Peptide Tracker ein und exportiere noch mal.',
          'importNewerExport' =>
            'Dieser Export ist neuer als die, die Nikki kennt. Nikki nimmt, was es versteht, und listet den Rest auf.',
          'importRhythmUnknown' => ({required Object name}) =>
              'Den Rhythmus von ${name} kann Nikki nicht übernehmen. Der Zeitplan kommt als „Nach Bedarf“, die bisherigen Dosen bleiben, wie sie waren.',
          'importFromAccount' => ({required Object email}) =>
              'Diese Datei ist aus dem Konto ${email}. Peptide Tracker schreibt ein Konto in eine Datei.',
          'importNoSupplies' => 'In dieser Datei sind keine Vorräte.',
          'importStockAsInFile' =>
            'Was in deinen Vials übrig ist, kommt aus der Datei. Importierte Dosen werden nicht noch mal abgezogen.',
          'importEntryTimesUnused' =>
            'Wann ein Eintrag gemacht oder zuletzt geändert wurde, speichert Nikki nicht.',
          'importTwoPeople' => ({required Object name}) =>
              '„${name}“ hat dieselbe Stelle doppelt. Falls zwei Leute so heißen, kann Nikki sie nicht unterscheiden und hält sie für eine Person.',
          'importOtherZone' => (
                  {required Object other, required Object zone}) =>
              'Manche Uhrzeiten in der Datei sind mit ${other} markiert, was nicht zu ${zone} passt. Nikki liest sie als Zeiten in ${zone}.',
          'importNightMissing' => (
                  {required Object name, required Object date}) =>
              '${name}: An die erste Dosis in der Nacht zum ${date} erinnert Nikki nicht. Dosen vor 4:00 gehören in Nikki zum Vortag.',
          'importNightTooMany' => (
                  {required Object name, required Object date}) =>
              '${name} erinnert einmal zu viel, in der Nacht zum ${date}. Dosen vor 4:00 gehören in Nikki zum Vortag.',
          'importNotNeeded' => 'Braucht Nikki nicht',
          'importWhoIs' => ({required Object name}) => 'Wer ist ${name}?',
          'importWhoMe' => 'Das bin ich',
          'importWhoAdd' => 'Jemand anderes, als Person hinzufügen',
          'importWhoLeaveOut' => 'Weglassen',
          'importWhichVial' => ({required Object compound}) =>
              'Aus welchem Vial ist ${compound}?',
          'importVialUnknown' => 'Weiß ich nicht',
          'importVialMixedOn' => (
                  {required Object name, required Object date}) =>
              '${name}, gemischt am ${date}',
          'importVialLeft' => ({required Object amount}) => 'noch ${amount}',
          'importSectionAccount' => 'Konto',
          'importSectionPlannedDoseHistory' => 'Geplante Dosen',
          'importSectionDoseHistory' => 'Eingetragene Dosen',
          'importSectionVolumeAdjustments' => 'Korrigierte Mengen',
          'importSectionCoas' => 'Analysezertifikate',
          'importSectionHealthConnection' => 'Verbundene Gesundheits-App',
          'importSectionLabReports' => 'Laborberichte',
          'importSectionLabReportUploads' => 'Hochgeladene Laborberichte',
          'importSectionHealthExports' => 'Gesundheits-Exporte',
          'importSectionProfileAnswers' => 'Antworten über dich',
          'importSectionReminders' => 'Einstellungen der Erinnerungen',
          'importSectionLearningProgress' => 'Kurse',
          'importSectionCommunityQuestions' => 'Fragen in der Community',
          'importSectionCommunityReplies' => 'Antworten in der Community',
          'importSectionCommunityWins' => 'Erfolge in der Community',
          'importSectionCommunityIntro' => 'Vorstellung in der Community',
          'importSectionAssistantConversation' => 'Chat mit dem Assistenten',
          'importFieldEmail' => 'E-Mail',
          'importFieldPhone' => 'Telefon',
          'importFieldCountryAtSignup' => 'Land bei der Anmeldung',
          'importFieldLatestCountry' => 'Letztes Land',
          'importFieldPrivacyRegion' => 'Datenschutz-Region',
          'importFieldClockFormat' => '12 oder 24 Stunden',
          'importFieldGender' => 'Geschlecht',
          'importFieldHeight' => 'Größe',
          'importFieldGoalWeight' => 'Zielgewicht',
          'importFieldJoined' => 'Dabei seit',
          'importFieldMeasurementSystem' => 'Einheiten',
          'importFieldCalendarWeekStartsOn' => 'Wochenstart',
          'importFieldColor' => 'Farbe',
          'importFieldNotes' => 'Notizen',
          'importFieldDeliveryMethod' => 'Art der Einnahme',
          'importFieldRotationGroup' => 'Gruppe von Stellen',
          'importFieldDoseWhenNeeded' => 'Dosis bei Bedarf',
          'importFieldDosingSchedules' => 'Tage und Uhrzeiten',
          'importFieldDosingPattern' => 'Rhythmus',
          'importFieldWeekdays' => 'Wochentage',
          'importFieldDoseTimes' => 'Uhrzeiten',
          'importFieldRepeatEveryDays' => 'Abstand in Tagen',
          'importFieldDaysOn' => 'Tage mit Dosis',
          'importFieldDaysOff' => 'Tage ohne Dosis',
          'importFieldCountingFrom' => 'Gezählt ab',
          'importFieldSteps' => 'Dosis-Stufen',
          'importFieldWashouts' => 'Pausen',
          'importFieldPaused' => 'Pausiert',
          'importFieldStatus' => 'Status',
          'importFieldFrom' => 'Alter Status',
          'importFieldTo' => 'Neuer Status',
          'importFieldBy' => 'Geändert von',
          'importFieldTreatmentPlan' => 'Zeitplan',
          'importFieldDose' => 'Dosis',
          'importFieldAmount' => 'Menge',
          'importFieldUnit' => 'Einheit',
          'importFieldDrawAmount' => 'Aufziehmenge',
          'importFieldDrawVolumeMl' => 'Aufgezogenes Volumen',
          'importFieldSecondVialLabel' => 'Zweites Vial',
          'importFieldSecondVialDrawVolumeMl' => 'Volumen aus dem zweiten Vial',
          'importFieldQuantityUsed' => 'Stückzahl',
          'importFieldSyringeSizeMl' => 'Spritze',
          'importFieldDevice' => 'Gerät',
          'importFieldInventoryKind' => 'Art des Vorrats',
          'importFieldInventoryLabel' => 'Name des Vials',
          'importFieldInjectionLocation' => 'Stelle',
          'importFieldKind' => 'Art',
          'importFieldCompound' => 'Wirkstoff',
          'importFieldLabel' => 'Name',
          'importFieldName' => 'Name',
          'importFieldUsedFor' => 'Person, für die es ist',
          'importFieldFor' => 'Person',
          'importFieldPowder' => 'Menge im Vial',
          'importFieldComponents' => 'Bestandteile',
          'importFieldBrand' => 'Marke',
          'importFieldProductName' => 'Produktname',
          'importFieldPharmacy' => 'Apotheke',
          'importFieldLot' => 'Chargennummer',
          'importFieldBatch' => 'Packungsnummer',
          'importFieldMixingLiquidVolumeMl' => 'Mischflüssigkeit',
          'importFieldRemainingVolumeMl' => 'Restmenge',
          'importFieldMixingLiquidLabel' => 'Name der Mischflüssigkeit',
          'importFieldMixingLiquidContributions' =>
            'Flüssigkeit aus mehreren Flaschen',
          'importFieldBatchAdded' => 'Packung',
          'importFieldMixed' => 'Gemischt am',
          'importFieldOpened' => 'Angebrochen am',
          'importFieldExpires' => 'Haltbar bis',
          'importFieldPrintedExpiration' => 'Aufgedrucktes Ablaufdatum',
          'importFieldDiscardAfter' => 'Wegwerfen am',
          'importFieldFlagged' => 'Markierung',
          'importFieldWarnings' => 'Warnungen',
          'importFieldCountryOfOrigin' => 'Herkunftsland',
          'importFieldContainers' => 'Anzahl der Behälter',
          'importFieldVolumeMl' => 'Volumen',
          'importFieldContainer' => 'Art des Vorrats',
          'importFieldStarts' => 'Beginn',
          'importFieldEnds' => 'Ende',
          'importFieldTaken' => 'Zeitpunkt',
          'importFieldChanged' => 'Zeitpunkt',
          'importFieldScheduledFor' => 'Zeitpunkt',
          'importFieldAnswered' => 'Antwort',
          'importFieldAnswer' => 'Antwort',
          'importFieldAsked' => 'Gefragt am',
          'importFieldOptionsOffered' => 'Angebotene Antworten',
          'importFieldWeekFrom' => 'Erster Tag',
          'importFieldWeekTo' => 'Letzter Tag',
          'importFieldGoal' => 'Ziel',
          'importFieldExperienceLevel' => 'Erfahrung',
          'importFieldSourcing' => 'Bezugsquelle',
          'importFieldMonthlySpend' => 'Monatliche Ausgaben',
          'importFieldAgeRange' => 'Alter',
          'importFieldWearableType' => 'Wearable',
          'importFieldBloodTestingFrequency' => 'Häufigkeit der Bluttests',
          'importFieldReferralSource' => 'Wie du die App gefunden hast',
          'importFieldReferralDetail' =>
            'Details, wie du die App gefunden hast',
          'importFieldProviderInterest' => 'Interesse an Behandlern',
          'importFieldPeptideTestingInterests' => 'Interesse an Peptid-Tests',
          'importFieldPeptideTestingFrequency' => 'Häufigkeit der Peptid-Tests',
          'importFieldPeptideTestingBudget' => 'Budget für Peptid-Tests',
          'importFieldCompleted' => 'Beantwortet am',
          'importFieldType' => 'Art der Erinnerung',
          'importFieldEnabled' => 'An oder aus',
          'importFieldSkipReason' => 'Grund',
          _ => null,
        } ??
        switch (path) {
          'importFieldSkipReasonText' => 'Grund',
          'importLiquids' => 'Flüssigkeiten',
          'importSectionInjectionLocations' => 'Stellen',
          'allDoses' => 'Alle Dosen',
          'overviewTitle' => 'Alles in einem Diagramm',
          'overviewSubtitle' => 'Dosen, Werte und Symptome auf einer Zeitachse',
          'overviewRows' => 'Zeilen wählen',
          'overviewShown' => 'Angezeigt',
          'overviewOrderHint' =>
            'Halte eine Zeile gedrückt und zieh sie an ihren Platz.',
          'overviewSuggestion' => 'Zurück zum Vorschlag',
          'overviewNoRows' => 'Keine Zeile ist ausgewählt.',
          'overviewEmpty' =>
            'Noch ist nichts eingetragen, das in ein Diagramm passt.',
          'overviewAllTime' => 'Alles',
          'showRow' => ({required Object name}) => '${name} anzeigen',
          'hideRow' => ({required Object name}) => '${name} ausblenden',
          'moveUp' => 'Nach oben',
          'moveDown' => 'Nach unten',
          'shadeDays' => 'Tage hinterlegen',
          'shadeDaysHint' =>
            'Hinterlegt die Tage, an denen ein Wirkstoff lief, ohne Pausen und ohne freie Tage oder Wochen.',
          'shadeNothing' => 'Nichts',
          'shadedCompound' => ({required Object compound}) =>
              'Hinterlegt: ${compound}',
          'compoundRan' => ({required Object compound}) => '${compound} lief',
          'curvesAndHormones' => 'Hormone und Kurven',
          'bloodTest' => 'Bluttest',
          'nightSky' => 'Nachthimmel',
          'nightSkyHint' => 'Ein Stern für jeden Tag mit allen Einnahmen',
          'nightSkyEmpty' =>
            'Hier erscheint ein Stern für jeden Tag, an dem du alles Fällige genommen hast.',
          'nightSkyTap' => 'Tippe auf einen Stern, um seinen Tag zu sehen',
          'recap' => 'Rückblick',
          'recapHint' => 'Drei Monate in Zahlen',
          'recapEmpty' => 'In diesen drei Monaten wurde nichts eingetragen.',
          'recapRunning' => 'Diese drei Monate laufen noch.',
          'previousSeason' => 'Vorige drei Monate',
          'nextSeason' => 'Nächste drei Monate',
          'dosesTaken' => 'Einnahmen',
          'longestRun' => 'Längste Serie',
          'mostUsedSites' => 'Meistgenutzte Stellen',
          'showsNightSky' => 'Nachthimmel und Rückblick',
          'showsNightSkyHint' => 'Beide stehen auf der Seite „Einnahmen“.',
          'progressPhotos' => 'Verlaufsfotos',
          'addProgressPhoto' => 'Foto hinzufügen',
          'editProgressPhoto' => 'Foto ändern',
          'deleteProgressPhoto' => 'Dieses Foto löschen?',
          'deleteProgressPhotos' => 'Alle Fotos löschen',
          'deleteProgressPhotoHint' =>
            'Das lässt sich nicht rückgängig machen. Backups, die es schon gibt, behalten, was darin ist.',
          'noProgressPhotos' =>
            'Noch keine Fotos. Sie bleiben in Nikki auf diesem Handy und tauchen nie in deiner Galerie auf.',
          'pose' => 'Pose',
          'poseFront' => 'Vorne',
          'poseSide' => 'Seite',
          'poseBack' => 'Hinten',
          'poseFace' => 'Gesicht',
          'poseOther' => 'Andere Pose',
          'allPoses' => 'Alle Posen',
          'photoDate' => 'Datum',
          'choosePhoto' => 'Foto wählen',
          'photoStrippedHint' =>
            'Nikki behält eine eigene Kopie ohne Ort, Gerät und Namen. Das Foto, das du wählst, bleibt, wo es ist.',
          'notAPhoto' => 'Nikki kann diese Datei nicht als Foto lesen.',
          'photoMissing' => 'Dieses Foto ist nicht auf diesem Handy.',
          'comparePhotos' => 'Vergleichen',
          'compareNeedsTwo' => 'Zum Vergleichen brauchst du zwei Fotos.',
          'changePhoto' => 'Anderes Foto wählen',
          'noWeightThatDay' => 'Kein Gewicht an dem Tag',
          'photoOf' => ({required Object pose, required Object date}) =>
              '${pose}, ${date}',
          'photoSettings' => 'Foto-Einstellungen',
          'photosInBackups' => 'Verlaufsfotos in Backups',
          'photosInBackupsHint' =>
            'Wer ein Backup bekommt, kann sie ansehen. Ist das aus, fehlen sie in neuen Backups und sind weg, wenn du dieses Handy verlierst. Backups, die es schon gibt, behalten sie.',
          'allowPhotoScreenshots' => 'Screenshots erlauben',
          'allowPhotoScreenshotsHint' =>
            'Ist das aus, sperrt Android Screenshots der Seiten mit Fotos, auch deine. Die Liste der letzten Apps verbirgt sie. Vor Android 13 tut sie das nur, solange das hier aus ist.',
          'camera' => 'Kamera',
          'cameraDenied' =>
            'Nikki darf die Kamera nicht benutzen. Du kannst stattdessen ein Foto wählen oder die Kamera in den Einstellungen von Android erlauben.',
          'cameraFailed' =>
            'Die Kamera ist nicht gestartet. Du kannst stattdessen ein Foto wählen.',
          'openAppSettings' => 'Einstellungen öffnen',
          'switchCamera' => 'Kamera wechseln',
          'showGuide' => 'Letztes Foto zeigen',
          'hideGuide' => 'Letztes Foto ausblenden',
          'guideStrength' => 'Wie stark das letzte Foto zu sehen ist',
          'restoreKeepsPhotos' =>
            'Deine Verlaufsfotos sind nicht in diesem Backup. Sie bleiben auf diesem Handy.',
          'besidesQuestion' => 'Wo sind die Fotos?',
          'restoreWithoutFiles' => 'Ohne sie',
          'injectionTypeNotChosen' => 'Nicht gewählt',
          'injectionTypeQuestion' => 'Unter die Haut oder in den Muskel?',
          'injectionIntoMuscle' => 'In den Muskel',
          'injectionUnderSkin' => 'Unter die Haut',
          'injectionIntoVein' => 'In eine Vene',
          'lessThanOneDoseLeft' => 'Weniger als eine Dosis übrig',
          'missingInSupply' => ({required Object amount}) =>
              'es fehlen ${amount}',
          'keptForQuestion' => 'Für wen',
          'leftInStarted' => 'Was noch darin ist',
          'leftInStartedHint' => 'Nur wenn schon angebrochen. Leer heißt voll.',
          'anotherLikeThis' => 'Noch eins davon hinzufügen',
          'anotherLikeThisHint' =>
            'Alles ausgefüllt, nur ohne Charge, Daten, Notizen und Dateien',
          'schedulesUsingIt' => 'Gebraucht für',
          'addSupply' => 'Vorrat hinzufügen',
          'startedOn' => ({required Object date}) => 'Begonnen am ${date}',
          'color' => 'Farbe',
          'colorRed' => 'Rot',
          'colorOrange' => 'Orange',
          'colorYellow' => 'Gelb',
          'colorGreen' => 'Grün',
          'colorTeal' => 'Türkis',
          'colorBlue' => 'Blau',
          'colorPurple' => 'Lila',
          'colorPink' => 'Pink',
          'allTaken' => 'Alles genommen',
          'skipAll' => 'Alles auslassen',
          'enterAllAsTaken' => ({required Object time}) =>
              'Alles für ${time} als genommen eintragen',
          'everyDay' => 'Jeden Tag',
          'takenInLastDays' => (
                  {required Object percent, required Object count}) =>
              '${percent} % in den letzten ${count} Tagen genommen',
          'deleteScheduleHint' => 'Die eingetragenen Dosen bleiben.',
          'countsFromDate' => ({required Object date}) => 'Zählt ab ${date}',
          'clearDays' => 'Leeren',
          'everythingFor' => ({required Object time}) => 'Alles für ${time}',
          'library' => 'Bibliothek',
          'librarySearch' => 'Name suchen',
          'libraryInDiary' => 'In deinem Tagebuch',
          'libraryOwn' => 'Eigene Wirkstoffe',
          'libraryTopics' => 'Nach Thema',
          'libraryTopicsHint' =>
            'Die Themen helfen dir, einen Namen zu finden. Sie sagen nicht, was ein Wirkstoff bewirkt.',
          'libraryNoMatch' => 'Kein Wirkstoff mit diesem Namen',
          'librarySearchFacts' => ({required Object query}) =>
              'Alle Fakten nach „${query}“ durchsuchen',
          'topicWeightAndBloodSugar' => 'Gewicht und Blutzucker',
          'topicHormones' => 'Hormone',
          'topicHormoneBlockers' => 'Hormonblocker',
          'topicGrowthHormoneAndMuscle' => 'Wachstumshormon und Muskeln',
          'topicTissueAndImmuneSystem' => 'Gewebe und Immunsystem',
          'topicSkinAndHair' => 'Haut, Haare und Bräune',
          'topicSexualityAndFertility' => 'Sexualität und Fruchtbarkeit',
          'topicBrainAndSleep' => 'Gehirn und Schlaf',
          'topicCellsAndAging' => 'Zellen und Altern',
          'topicVitamins' => 'Vitamine',
          'topicMineralsAndNutrients' => 'Mineralstoffe und mehr',
          'topicOtherMedicines' => 'Andere Medikamente',
          'noFacts' => 'Keine Fakten in Nikki',
          'noFactsOn' => ({required Object name}) =>
              'Nikki hat keine Fakten zu ${name}.',
          'onlyFactsOnParts' => ({required Object name}) =>
              'Nikki hat keine Fakten zu ${name} als Kombination. Unten stehen die Fakten zu den Bestandteilen.',
          'aboutCompound' => ({required Object name}) => 'Über ${name}',
          'aspectStatus' => 'Zulassung und Behörden',
          'aspectMechanism' => 'Was es ist',
          'aspectStudied' => 'An Menschen untersucht',
          'aspectDose' => 'Dosis in Fachinformation oder Studie',
          'aspectTaking' => 'Anwendung',
          'aspectSideEffects' => 'Nebenwirkungen',
          'aspectWarnings' => 'Warnhinweise',
          'aspectStorage' => 'Lagerung',
          'aspectUnits' => 'Einheiten',
          'aspectLabs' => 'Bluttests',
          'factsAboutSeveral' => ({required Object names}) =>
              'Über mehrere: ${names}',
          'factsAbout' => ({required Object names}) => 'Über ${names}',
          'factsOnPart' => ({required Object names}) =>
              'Zu einem Bestandteil: ${names}',
          'factsTogetherWith' => ({required Object names}) =>
              'Zusammen mit ${names}',
          'swallowedMedicines' => 'Medikamenten zum Schlucken',
          'namesJoined' => ({required Object names, required Object last}) =>
              '${names} und ${last}',
          'course' => 'Kurs',
          'courseDescription' => 'Kurze Lektionen aus Fakten mit ihren Quellen',
          'courseStart' => 'Mit der ersten Lektion anfangen',
          'courseContinue' => 'Weitermachen',
          'lessonDone' => 'Erledigt',
          'lessonMarkDone' => 'Als erledigt markieren',
          'lessonMarkOpen' => 'Als nicht erledigt markieren',
          'lessonNext' => 'Nächste Lektion',
          'courseExample' => 'Beispiel mit erfundenen Zahlen',
          'examplePowder' => 'Pulver',
          'exampleLiquid' => 'Dazugegebene Flüssigkeit',
          'exampleDose' => 'Dosis',
          'exampleDraw' => ({required Object liquid}) =>
              'Aufziehen mit ${liquid} Flüssigkeit',
          'exampleVitaminD' => ({required Object amount}) =>
              '${amount} Vitamin D',
          'placeMixingCalculator' => 'Mischrechner ausprobieren',
          'placeHalfLifeCalculator' => 'Halbwertszeit-Rechner ausprobieren',
          'placeNewVial' => 'Ein Vial eintragen',
          'placeNewSchedule' => 'Einen Zeitplan anlegen',
          'placeDoseCalendar' => 'Kalender öffnen',
          'placeSites' => 'Deine Anwendungsstellen verwalten',
          'placeSymptoms' => 'Symptome aufschreiben',
          'placeNewBloodTest' => 'Einen Bluttest eintragen',
          'placeUnits' => 'Deine Einheiten wählen',
          'placeMeasurements' => 'Deine Messwerte öffnen',
          'placeOverview' => 'Alles in einem Diagramm ansehen',
          'placeFacts' => 'Alle Fakten durchsuchen',
          'newBlend' => 'Neue Mischung',
          'editBlend' => 'Mischung bearbeiten',
          'blendKeepsVials' =>
            'Vials, die du schon hast, bleiben, wie sie sind.',
          'blendNeedsTwo' =>
            'Eine Mischung braucht mindestens zwei Wirkstoffe.',
          'calculatorMissing' => ({required Object what}) =>
              'Es fehlt noch: ${what}',
          'calculatorAmountOf' => ({required Object name}) =>
              'Menge von ${name}',
          'calculatorFromSchedule' =>
            'Wirkstoff und Dosis aus einem Plan nehmen',
          'calculatorDoseOf' => 'Die Dosis gilt für',
          'calculatorFullDoses' => 'Volle Dosen in diesem Vial',
          'calculatorDosesLeft' => 'Volle Dosen übrig',
          'calculatorSave' => 'Als Vorrat speichern',
          'calculatorStartOver' => 'Neu anfangen',
          'everybodyHint' =>
            'Heutige und überfällige Dosen von allen auf der Startseite',
          'otherPagesOf' => ({required Object name}) =>
              'Andere Seiten: ${name}',
          'onlyOnePerson' => ({required Object name}) =>
              'Diese Seite: ${name}. Die Startseite zeigt alle.',
          'dueForOthers' => ({required Object names}) =>
              'Dosis fällig: ${names}',
          'showEverybody' => 'Alle zeigen',
          'importWhichUnit' => (
                  {required Object what, required Object value}) =>
              '${what} in der Datei: ${value}. Welche Einheit?',
          'longestGoalRun' => 'Längste Serie bis zum Ziel',
          'currentGoalRun' => 'Serie bis jetzt',
          'importHeightOnlyYours' =>
            'Größe und Zielgewicht führt Nikki nur für dich. Hier fehlen sie.',
          'LevelsCalibration' => 'Kurve an Bluttests anpassen',
          'LevelsCalibrationDescription' =>
            'Gleicht die geschätzte Kurve an deine gemessenen Werte an',
          'addWastedAmount' => 'Verworfene Menge hinzufügen',
          'clear' => 'Leeren',
          'addDeadSpace' => 'Totraum hinzufügen',
          'suggested' => 'Vorschlag',
          'deadSpaceStandard' => 'Standard',
          'deadSpaceLowDeadSpaceSyringe' => 'Spritze mit wenig Totraum',
          'deadSpaceLowDeadSpaceNeedle' => 'Nadel mit wenig Totraum',
          'deadSpaceFixedNeedle' => 'Spritze mit fester Nadel',
          'deadSpaceCustom' => 'Eigener Wert',
          'enterDeadSpace' => 'Totraum eintippen',
          'syringeType' => 'Art der Spritze',
          'needleType' => 'Art der Nadel',
          'notSpecified' => 'Nicht angegeben',
          'syringeTypeStandard' => 'Standard',
          'syringeTypeLowDeadSpace' => 'Wenig Totraum',
          'syringeTypeFixedNeedle' => 'Feste Nadel',
          'needleTypeStandard' => 'Standard',
          'needleTypeLowDeadSpace' => 'Wenig Totraum',
          'ok' => 'OK',
          'halfLifeHighestToLowest' => 'Höchster zu niedrigstem Stand',
          'halfLifeRatio' => ({required Object number}) => '${number} zu 1',
          'halfLifeRatioAbove' => ({required Object number}) =>
              'über ${number} zu 1',
          'energyCountedFrom' => ({required Object days}) =>
              'Berechnet aus Wiegungen an ${days} Tagen.',
          'curveOnlyArithmetic' =>
            'Reine Rechnung: Eine Dosis zählt sofort und ganz. Mit jeder Halbwertszeit verschwindet die Hälfte des Rests. Nur Dosen, Zeiten und die Halbwertszeit gehen ein. Es ist kein Blutwert.',
          'exportForMona' => 'Für Mona speichern',
          'exportForMonaDescription' =>
            'Eine Datei, die Mona wiederherstellen kann, falls du Nikki verlässt',
          'monaFileReplaces' =>
            'Stellst du die Datei in Mona wieder her, ersetzt sie dort alles. In Nikki ändert sich nichts.',
          'monaFileEmpty' =>
            'In diesem Tagebuch ist nichts, was Mona lesen kann.',
          'monaFileHolds' => 'In der Datei',
          'monaFileHoldsDiaryOf' => ({required Object name}) =>
              'In der Datei, nur aus diesem Tagebuch: ${name}',
          'monaFileLeavesOut' => 'Nicht in der Datei, Mona kann es nicht lesen',
          'monaFileLacks' => 'Nicht in der Datei, Mona hat keinen Platz dafür',
          'monaFileLacksSettings' => 'Monas Backups enthalten keine',
          'monaFileLacksPeople' => 'Nicht in der Datei, andere Personen',
          'monaLacksScheduleRhythm' =>
            'Zeitpläne mit freien Tagen, Dosisstufen oder Zeiten je nach Wochentag',
          'monaLacksScheduleRoute' =>
            'Zeitpläne mit der Anwendungs­art „Nasal“ oder „Andere“',
          'monaLacksScheduleAmount' => 'Zeitpläne ohne Menge',
          'monaLacksDoseRoute' =>
            'Dosen mit der Anwendungs­art „Nasal“ oder „Andere“',
          'monaLacksDoseIntravenous' => 'Intravenöse Dosen',
          'monaLacksDoseAmount' => 'Dosen ohne Menge',
          'monaLacksDoseWaste' => 'Dosen mit Verlust in Klicks oder Dosen',
          'monaLacksSupplyRoute' =>
            'Vorräte mit der Anwendungs­art „Nasal“ oder „Andere“',
          'monaLacksSupplyMeasure' => 'Pens, die Dosen oder Klicks zählen',
          'monaLacksSupplyAmount' => 'Vorräte ohne Menge',
          'monaLacksScheduleChanges' =>
            'Pausen, Enden und Änderungen der Zeitpläne',
          'monaLacksScheduleNotes' => 'Notizen der Zeitpläne',
          'monaLacksScheduleColors' => 'Farben der Zeitpläne',
          'monaLacksScheduleDetails' =>
            'Zeitpläne mit Enddatum, Mahlzeit, Aufzieh­menge, Stellengruppe oder Art der Injektion',
          'monaLacksFurtherVials' =>
            'Dosen aus zwei Vials, Mona bekommt nur das erste',
          'monaLacksSiteGroups' => 'Gruppen von Stellen',
          'monaLacksPens' => 'Details der Pens',
          'monaLacksSprays' => 'Details der Sprays',
          'monaLacksPacks' => 'Details der Tabletten und anderer Stücke',
          'monaLacksPowders' => 'Pulver',
          'monaLacksSupplyNotes' => 'Notizen der Vorräte und Packungen',
          'monaLacksBodyValues' => 'Gewicht und Körperwerte',
          'monaLacksCompounds' =>
            'Wirkstoffe, die du hinzugefügt oder geändert hast',
          'monaLacksHalfLives' => 'Eingetragene Halbwerts­zeiten',
          'daysAgoCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'vor einem Tag',
                other: 'vor ${count} Tagen',
              ),
          'inDaysCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'in ${count} Tag',
                other: 'in ${count} Tagen',
              ),
          'scheduleFrequencyEveryNDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Jeden Tag',
                other: 'Alle ${count} Tage',
              ),
          'schedulesCreated' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} erstellt',
                other: '${count} erstellt',
              ),
          'remaining' => ({required num count, required Object unit}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} ${unit} verbleibend',
                other: '${count} ${unit} verbleibend',
              ),
          'syringeRemaining' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '1 Spritze verbleibend',
                other: '${count} Spritzen verbleibend',
              ),
          'wipeRemaining' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '1 Tupfer verbleibend',
                other: '${count} Tupfer verbleibend',
              ),
          'needleRemaining' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '1 Nadel verbleibend',
                other: '${count} Nadeln verbleibend',
              ),
          'glovesRemaining' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '1 Handschuh verbleibend',
                other: '${count} Handschuhe verbleibend',
              ),
          'bandageRemaining' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '1 Pflaster verbleibend',
                other: '${count} Pflaster verbleibend',
              ),
          'administrationRouteUnitMl' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'ml',
                other: 'ml',
              ),
          'administrationRouteUnitPill' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Tablette',
                other: 'Tabletten',
              ),
          'administrationRouteUnitPatch' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Pflaster',
                other: 'Pflaster',
              ),
          'administrationRouteUnitPump' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Hub',
                other: 'Hübe',
              ),
          'administrationRouteUnitImplant' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Implantat',
                other: 'Implantate',
              ),
          'administrationRouteUnitSuppository' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Zäpfchen',
                other: 'Zäpfchen',
              ),
          'administrationRouteUnitSpray' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Spray',
                other: 'Sprays',
              ),
          'scheduleFrequencyOnDayEveryNMonths' => (
                  {required num count, required Object day}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Tag ${day}, jeden Monat',
                other: 'Tag ${day}, alle ${count} Monate',
              ),
          'onHrtForDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Seit 1 Tag auf HET',
                other: 'Seit ${count} Tagen auf HET',
              ),
          'onHrtForWeeks' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Seit 1 Woche auf HET',
                other: 'Seit ${count} Wochen auf HET',
              ),
          'onHrtForMonths' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Seit 1 Monat auf HET',
                other: 'Seit ${count} Monaten auf HET',
              ),
          'onHrtForYears' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Seit 1 Jahr auf HET',
                other: 'Seit ${count} Jahren auf HET',
              ),
          'intakesLoggedCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '1 Einnahme erfasst',
                other: '${count} Einnahmen erfasst',
              ),
          'administrationRouteUnitGram' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Gramm',
                other: 'Gramm',
              ),
          'administrationRouteUnitSachet' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Beutel',
                other: 'Beutel',
              ),
          'importDone' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Eintrag importiert',
                other: '${count} Einträge importiert',
              ),
          'importPresent' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Eintrag ist schon in Nikki',
                other: '${count} Einträge sind schon in Nikki',
              ),
          'importSkippedLines' => (
                  {required num count, required Object lines}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '1 Zeile konnte nicht gelesen werden: ${lines}',
                other: '${count} Zeilen konnten nicht gelesen werden: ${lines}',
              ),
          'moreFacts' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} weiterer Fakt',
                other: '${count} weitere Fakten',
              ),
          'unitPieces' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Stück',
                other: 'Stück',
              ),
          'daysOffCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Tag Pause',
                other: '${count} Tage Pause',
              ),
          'daysOnCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Tag Einnahme',
                other: '${count} Tage Einnahme',
              ),
          'pastDosesExplanation' => (
                  {required num count, required Object date}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one:
                    '${count} Einnahme war zwischen dem ${date} und heute fällig. Nikki kann sie als pünktlich genommen eintragen. Deine Vorräte bleiben, wie sie sind.',
                other:
                    '${count} Einnahmen waren zwischen dem ${date} und heute fällig. Nikki kann sie als pünktlich genommen eintragen. Deine Vorräte bleiben, wie sie sind.',
              ),
          'titrationSteps' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Titration, ${count} Schritt',
                other: 'Titration, ${count} Schritte',
              ),
          'weeksOffCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Woche Pause',
                other: '${count} Wochen Pause',
              ),
          'weeksOnCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Woche Einnahme',
                other: '${count} Wochen Einnahme',
              ),
          'overdueReview' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Dosis durchgehen',
                other: '${count} Dosen durchgehen',
              ),
          'overdueLeft' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Noch ${count} Dosis',
                other: 'Noch ${count} Dosen',
              ),
          'syringeUnits' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Einheit',
                other: 'Einheiten',
              ),
          'dosesToAnswerLater' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Danach fragt Nikki nach ${count} Dosis.',
                other: 'Danach fragt Nikki nach ${count} Dosen.',
              ),
          'appLeftOut' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Wert ergab keinen Sinn und wurde weggelassen',
                other:
                    '${count} Werte ergaben keinen Sinn und wurden weggelassen',
              ),
          'appSkippedDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Tag war nicht lesbar und bleibt, wie er war',
                other:
                    '${count} Tage waren nicht lesbar und bleiben, wie sie waren',
              ),
          'limitPiecesValue' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Ab ${count} Stück',
                other: 'Ab ${count} Stück',
              ),
          'limitDaysValue' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Tag vorher, auf Home und als Erinnerung',
                other: '${count} Tage vorher, auf Home und als Erinnerung',
              ),
          'siteUses' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Dosis',
                other: '${count} Dosen',
              ),
          'portions' => ({required num count, required Object amount}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${amount} Portion',
                other: '${amount} Portionen',
              ),
          'foodWithoutValue' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Ohne 1 Eintrag, der dazu keinen Wert hat',
                other: 'Ohne ${count} Einträge, die dazu keinen Wert haben',
              ),
          'averageOfDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Durchschnitt aus 1 Tag mit Einträgen',
                other: 'Durchschnitt aus ${count} Tagen mit Einträgen',
              ),
          'averageOfValues' => ({required num count, required Object name}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${name}, Durchschnitt aus 1 Tag mit Wert',
                other: '${name}, Durchschnitt aus ${count} Tagen mit Wert',
              ),
          'valueOnDays' => ({required num count, required Object value}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${value} an 1 Tag',
                other: '${value} an ${count} Tagen',
              ),
          'loggedDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '1 Tag mit Einträgen',
                other: '${count} Tage mit Einträgen',
              ),
          'mealAverage' => ({required num count, required Object kcal}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${kcal} an 1 Tag',
                other: '${kcal} im Schnitt, an ${count} Tagen',
              ),
          'timesEaten' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Einmal',
                other: '${count}-mal',
              ),
          'doseCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '1 Dosis',
                other: '${count} Dosen',
              ),
          'daysFound' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '1 Tag',
                other: '${count} Tage',
              ),
          'halfLifeMissing' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Stoff ohne Halbwertszeit',
                other: '${count} Stoffe ohne Halbwertszeit',
              ),
          'hoursName' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Stunde',
                other: 'Stunden',
              ),
          'daysName' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Tag',
                other: 'Tage',
              ),
          'weeksName' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Woche',
                other: 'Wochen',
              ),
          'unitDoses' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Dosis',
                other: 'Dosen',
              ),
          'unitClicks' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Klick',
                other: 'Klicks',
              ),
          'unitSprays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Sprühstoß',
                other: 'Sprühstöße',
              ),
          'labMoreValues' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} weiterer Wert',
                other: '${count} weitere Werte',
              ),
          'countedDoses' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Dosis',
                other: '${count} Dosen',
              ),
          'countedSchedules' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Plan',
                other: '${count} Pläne',
              ),
          'countedSupplies' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Vorrat nur für diese Person',
                other: '${count} Vorräte nur für diese Person',
              ),
          'countedSiteGroups' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Gruppe von Stellen',
                other: '${count} Gruppen von Stellen',
              ),
          'countedBloodTests' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Bluttest',
                other: '${count} Bluttests',
              ),
          'countedSymptoms' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Symptomeintrag',
                other: '${count} Symptomeinträge',
              ),
          'importWhichVialHint' => (
                  {required num count, required Object days}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Dosis, ${days}',
                other: '${count} Dosen, ${days}',
              ),
          'runOfDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Einnahmetag',
                other: '${count} Einnahmetage in Folge',
              ),
          'starsInMonth' => ({required num count, required Object month}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${month}, ${count} Stern',
                other: '${month}, ${count} Sterne',
              ),
          'deleteProgressPhotosQuestion' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Dein Foto löschen?',
                other: 'Alle ${count} Fotos löschen?',
              ),
          'besidesHint' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one:
                    'Ein Foto oder Zertifikat liegt neben diesem Backup, im Ordner „nikki_files“. Wähle den Ordner, in dem das Backup liegt.',
                other:
                    '${count} Fotos und Zertifikate liegen neben diesem Backup, im Ordner „nikki_files“. Wähle den Ordner, in dem das Backup liegt.',
              ),
          'filesNotRestored' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one:
                    'Backup wiederhergestellt. Ein Foto oder Zertifikat wurde nicht gefunden.',
                other:
                    'Backup wiederhergestellt. ${count} Fotos und Zertifikate wurden nicht gefunden.',
              ),
          'dosesLeft' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Noch ${count} Dosis',
                other: 'Noch ${count} Dosen',
              ),
          'weekCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Woche',
                other: '${count} Wochen',
              ),
          'factCount' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Fakt',
                other: '${count} Fakten',
              ),
          'factCountOfParts' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Fakt zu den Bestandteilen',
                other: '${count} Fakten zu den Bestandteilen',
              ),
          'jumpToWarnings' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Warnhinweis',
                other: '${count} Warnhinweise',
              ),
          'exampleAfterHalfLives' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: 'Nach ${count} Halbwertszeit',
                other: 'Nach ${count} Halbwertszeiten',
              ),
          'enteredDays' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} eingetragener Tag',
                other: '${count} eingetragene Tage',
              ),
          'monaFileEndless' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one:
                    '${count} Zeitplan ist pausiert oder hat ein Ende. Mona kennt beides nicht, dort läuft er weiter.',
                other:
                    '${count} Zeitpläne sind pausiert oder haben ein Ende. Mona kennt beides nicht, dort laufen sie weiter.',
              ),
          'monaFileDosesWithoutSchedule' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Dosis kommt ohne ihren Zeitplan mit',
                other: '${count} Dosen kommen ohne ihren Zeitplan mit',
              ),
          'monaFileDosesWithoutSupply' => ({required num count}) =>
              (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('de'))(
                count,
                one: '${count} Dosis kommt ohne ihren Vorrat mit',
                other: '${count} Dosen kommen ohne ihren Vorrat mit',
              ),
          _ => null,
        };
  }
}
