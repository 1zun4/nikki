# Nikki

Fork of [Mona](https://github.com/mona-hrt/mona) (Flutter, Android): a diary for hormones, peptides, vitamins and weight. The Dart package is still called `mona` and the Kotlin namespace `com.deliacheminot.mona`, so Mona's releases merge cleanly. The app id is `net.ccbluex.nikki`.

## Offline

The diary stays on the phone. No account, no server, no sync, nothing social, no AI service. Nikki only goes online for what somebody switched on: looking for updates, and fetching their own data from Mi Fit and YAZIO after a sign-in. Passwords are never stored, tokens lie only in `secureStorage`, never in a table, the preferences, a backup or a log.

## Facts

A text by Nikki that says something about a body, a medicine, a nutrient or a lab value is a fact. Everything else is a label.

- No fact without a source that was read: a paper on PubMed, a medicine label with an approval number, a guideline, a report of a public research centre, or a collective that documents its method.
- State only what was measured, in whom, with its numbers. Name studies that disagree. No source, no sentence, also not "no evidence found".
- Nikki never suggests a dose. It shows what was entered and does arithmetic with it.
- Facts are entries in `assets/facts/`, and only `FactTile` shows them. The quote carries the statement: every number of the text and of the people studied stands in it, `[…]` marks words left out. `[…]` leaves words out, it never joins two places into something the source doesn't say; only a person can check that.
- `checkedBy` is `pubMed` for abstracts and `openFda` for FDA labels, which the checker compares. Quotes from full texts, EMA, guidelines, reports and WHSAH are `hand`, with the day somebody read them.
- `halfLife` is the number a curve is drawn with and stands in the quote; an entry of `disagreeing` can carry its own. `routes` are the routes a fact holds for, none means every route. A fact with a `halfLife` names the routes it was measured for; by any other route the compound has no sourced half-life. `intramuscular` is a route of facts too and holds for no injection under the skin. `ester` names the ester it was measured for, and a half-life without one holds for no ester. A typed half-life is kept for its ester (`Compound.halfLivesOfEsters`); one typed without an ester (`halfLifeHours`) holds for every ester without its own. A dose takes its kind of injection from itself, then from its schedule; without one no half-life measured in a muscle holds for it.
- `compounds` and `alongside` decide at which schedule a fact stands (`fact_provider.dart`); `"alongside": ["swallowed"]` means every oral medicine. A fact that can stand at a schedule or a blood test needs a `label` of at most 40 characters. The aspects `units` and `labs` stand only beside the unit toggle and at a blood test. `markers` binds a `labs` fact to the lab values it is about.
- `CompoundPage` (`ui/views/library/`) is the page of a compound: all its facts by `CompoundFacts`, and its schedules, supplies and curve. Other screens lead there with `AboutCompoundTile` instead of listing facts again.
- Pages that lead to each other in a circle are opened with `goTo` or `bringToTop` (`ui/extensions/single_page.dart`), so none lies in the stack twice.
- The course is `assets/course/course.json`: lessons out of fact ids, `CoursePlace`s and `CourseExample`s. Titles and questions say nothing about a body or a medicine. A place that shows something only yours says so in `CoursePlace.isFor`. `text` is for sentences the owner writes and is empty until then. An example is calculated by the code of the app and has made-up numbers.

## Look

Use Mona's own parts: `M3ESegmentedColumn` cards on `surfaceContainer`, `ModelForm` and the `form_*` fields, `M3EToggleButtonGroup`, `fl_chart` in the style of the Levels page, Material Symbols rounded, `ui/constants/dimensions.dart`. For something Mona lacks, look at how a good app solves it and build it from these parts. Never draw icons, logos or artwork. Shapes tell states apart, not only colors.

Never put a text field into an `M3ESegmentedColumn`: its item is rebuilt on focus and the keyboard loses the field.

## Data

- Mona's tables and its version chain (`services/db`) stay exactly as Mona has them. Nikki's tables start with `nikki_` and have their own steps, applied in `AppDatabase._onOpen` before foreign keys are switched on: afterwards, rebuilding a table deletes the rows linked to it.
- A new table is a step in `nikkiSteps` (`services/db/nikki_schema.dart`). A released step never changes. Backups hold every table that isn't in `_notInBackups`.
- Mona's models take the current millisecond as id, and `Repository.insert` replaces a row with the same id. Rows made in a loop need ids of their own, from `util/ids.dart`: `idFor` for what exists once, `randomId` for the rest. Never SQLite's counter, never `<<`: a browser cuts it to 32 bits.
- Settings that belong to a person are in `nikki_settings`, behind `PreferencesService`. The preferences keep only what belongs to the device.
- `Household` (`data/providers/household.dart`) holds a `PersonalDiary` for everybody who is not archived: providers and a navigator of their own, kept alive. A page, a save or an import stays with the person it began with, so never look for "the selected person" in one; only `app.dart` and `PeopleStack` ask who is shown. Neither who is shown nor "Everybody" is stored.
- "Everybody" is a view of Home only. Each dose there stands inside the providers of its diary (`DoseOfPerson`), is worked out in the day of its person (`inOwnDay`), and its form opens in the navigator of its person (`PeopleStack.openFor`). What one person has due together is one tile too (`DosesOfPersonTogether`), never that of two people. Doses of two people can share a supply, so a tap takes them through `Household.inTurn`.
- `Repository`, `PreferencesService` and the providers take their `person`. A row written past a `Repository` needs `setOwner`. A row without an owner is yours, a supply without one is everybody's.
- Of one person: schedules with states, history and skipped doses; doses; sites and their groups; blood tests with lab values; symptoms; curves; the settings in `nikki_settings`.
- Only yours: body values, food, linked apps, the forecast, the home screen widget. Nobody else sees the Body tab. Measurements, meals and photos are still read through the `PersonalDiary`, so a page of somebody else finds none.
- Of everybody: compounds with typed half-lives, batches, stock limits, and supplies, powders and bottles unless they are kept for one person.
- A dose with a schedule belongs to the person of the schedule (`batchSetOwner`). A supply that two people took from belongs to everybody (`shareCommonSupplies`).
- People are added, archived and deleted and schedules handed over only through `Household`, each in one transaction of `PeopleStore`. `archived` is a row in `nikki_settings`.
- Reminders are planned for everybody who is not archived, in their own start of day, and name the person as soon as there are two.
- Without a second person nothing but the tile in the settings mentions a household.
- Triggers on Mona's tables are `TEMP` and made in `_onOpen`: they end with the connection, so Mona's upgrades never run under them.
- What is left of a supply is what it started with plus its `nikki_supply_adjustments` minus its doses (`controllers/draws.dart`: `drawnFrom`, `recordUnexplainedStock`, `settleStock`).
- `VialHistory` (`data/model/vial_history.dart`) is the only place that works out mg, mL and strength of a vial, at any time. mg are `Decimal`, mL and strength `Rational`; `Rational.stored` turns a strength into the text of a row. Added liquid (`nikki_vial_liquids`) never touches `totalDose` and `usedDose`. `dosePerUnit` is written by `settleStock`.
- `MedicationIntakeManager` takes, changes and deletes a dose in one transaction that also settles its supplies.
- `nikki_intake_supplies` holds the strength a dose was drawn with. The row with the id of the dose is the vial in `medicationSupplyItemId`; waste and dead space come out of that one. A supply without liquid counts waste with today's `dosePerUnit`, as Mona does. A part without a supply is from a deleted vial and stays as it is.
- A pen, a nasal spray and tablets are rows of `nikki_vials` too. `Measure` (`data/model/vial.dart`) says what a container counts: mL, doses, clicks, sprays or pieces. `VialContents.volume` and the strength are in that measure, and so are `wastedAmount` and a part of a dose (`nikki_intake_supplies.measure`, empty means mL).
- A pen that counts clicks only has the unit `pieces` and fits no dose in mg. It is offered for repair (`getItemsInOtherUnit`), never hidden.
- An intravenous dose is an injection by route. Facts and curves ask `nameInFacts(isIntravenous:)`, so it never gets a half-life measured under the skin.
- The kind of injection is what the schedule says (`nikki_schedule_states.injectionType`), then what its last dose had. Otherwise it is null and the form asks: never fall back to one.
- A schedule can have a `ScheduleColor`. `ScheduleDot` shows it, always beside the name.
- `nikki_vials` has the id of its supply. A powder has no supply until `VialStore.mix`.
- Everything shown about a vial comes from its `VialHistory` (`SupplyItemProvider.historyOf`, `contentsAt`), never from `dosePerUnit` or a number on the screen. Vials, bottles and liquids change only through `SupplyItemProvider.changeVials`. Nothing stores that a vial ran empty: `stageOf` works it out.
- Everything that can lie in a cupboard is a `Stocked` (`SupplyItemProvider.stock`): a supply, a powder or a bottle, with its stage. `stockNotices` (`controllers/stock.dart`) is the only place that says what is low, when it runs out and how many doses are left, for the cards, Home, the pickers and the reminders. It counts the schedules of everybody, and says nothing about doses left when it can't know.
- Photos, certificates and lab reports are rows in `nikki_files`, their content is `files/<id>.<type>` in the app's own folder. Only `FileStore` touches it: a file without a row is deleted by `sweep`, a row without a file says so on the screen. A photo loses the place where it was taken (`eraseLocation`).
- Lab values beside Mona's two are `LabResult`s in `nikki_lab_results`. They belong to a blood test and with it to its person, and change only through `BloodTestProvider`. The value and the reference range stay as typed. A value with `<` or `>` is never drawn or joined as a number. Two units are the same only when they differ in spelling (`unitKey`); no value is converted and each unit has its own chart.
- A backup is a zip with `nikki.json` and `files/`. A bare JSON is an older backup and is still restored. The daily backup keeps the files once, beside its zips, as `nikki_files/nikki_<install>_<sha256>`; `metadata.files` names them.
- "Save for Mona" writes a file that Mona itself restores: `MonaDiary` (`services/mona_diary.dart`) holds the rows of one person, what Mona can't read and what stays in Nikki. A row stays out whole or goes in as it is, only a link to a row that stays is emptied. A new kind of row, route, rhythm or measure needs its place there and on `ExportForMonaPage`. `monaVersion` and what Mona reads are checked again with each of Mona's releases.
- Progress photos (`nikki_photos`) lose all metadata but the orientation (`util/photo_location.dart`) and are in a backup only for the people who switched it on. Every page that shows one is wrapped in `PrivateScreen`. Copies that the camera, a picker or the share sheet left in the cache go in `FileStore.deleteCopies` when Nikki starts.
- An app to import from is a `Source` in `services/import/sources.dart`. It returns null for a file of another app, lists a row after the rows it links to, and its id never changes. `Merge` compares and writes; it knows no source.
- Equal rows of a file share a `key` and get a `twin`, never a place in the file. A name that the other app lets somebody change is not part of a `key`, as long as the row says when it was made. `owner` says whose a row is, and no `owner` means the person the import began with; `isKept` keeps a supply for that person only, without it a supply is everybody's. What somebody did in Nikki stays (handed over, shared, renamed, deleted) until the file itself names another owner. `part` names a row that belongs to another. Settings are rows of `nikki_settings`. What a source cannot decide is a `SourceQuestion`, what it cannot use an `UnusedPart`; nothing is left out without one.
- What is left of an imported supply is what the file says, its doses are never subtracted again.
- A row's `massUnit` is the unit of its amount, and no migration or import converts it. Only `mg` is shown and typed in other units, through `compound_l10n.dart`; IU only for vitamin D. A compound's key never changes, renaming changes `name`.
- A blend is a compound with `parts` and a unit of mass, a tablet one in `pieces`. A part with the amount 0 is one nobody typed yet. A vial keeps its own parts and never reads those of the blend.
- `Regimen` (a schedule with its state and its history, from `ScheduleStateProvider.regimenOf`) says which doses are due on a date, each with its amount and draw. Never take `schedule.dose` for a dose. An amount of zero means "reminder only": no amount on any screen, no supply.
- The `note` of a schedule (`nikki_schedule_states`), a supply or powder (`nikki_vials`) and a bottle (`nikki_mixing_liquids`) stands on its own page and nowhere else.
- Amount, start, end, rule and pause change only through `ScheduleManager.change`. It keeps the old rule in `nikki_schedule_changes`, so past days are judged by the rule of their day; the newest line says whether a schedule is paused or ended. Only `undoRealigning` takes a line away again, and only while nothing was changed since.
- A new kind of schedule is a `DatedSchedule` and a case in `test/schedule_table.dart`, which runs through the rule, Home and the reminders.
- The button in a reminder runs in a second Flutter engine that must never open the database: sqflite would roll back what the app is writing. It leaves a note (`services/reminder_notes.dart`), and the app takes it in. The app goes from person to person and waits for `Household.settled()` before each, because two notes can share a supply. A note that needs a form stays until the form was closed by hand.
- Doses of one person that are due at the same minute and need no form share one reminder and one tap on Home. The payload names the others in `together`, and the button leaves one note for each.
- Whatever replaces rows under the providers runs inside `reloadDiary(after: …)`, so no note is taken in while the lists are old.
- Only `DoseHistory` (`data/model/dose_history.dart`) says what happened to a dose: taken, skipped, missed, open, planned or extra. An unanswered dose is open for seven days and until the next one is due, then missed without a row.
- `NightSky` (`data/model/night_sky.dart`) is the only place that gives a day its star, from `DoseHistory`. A skipped dose or a day without one leaves the run whole, a missed or unanswered one ends it. A taken dose of a deleted schedule keeps its star.
- `logicalDayStartMinutes`: a dose or a blood test before 04:00 belongs to the day before. Measurements and food use the calendar day.
- Everything with a date can be a row of the page "Everything on one chart": a `Track` in `overview_page/diary_tracks.dart`. Its time axis counts the days of the wall clock (`dayX`, `wallClockX`), so a clock change shifts nothing. The chosen rows are kept as keys; a key without a track is not shown, but stays (`rowsWith`).
- Real health data never enters the repository, screenshots or logs. Fixtures are invented.

## Texts

Mona's texts are in `lib/i18n/*.i18next.json`; leave them alone. Nikki's texts are in `lib/i18n/nikki/`, always in English and German (short, „du“), and win over Mona's. `scripts/i18n.sh` generates the rest and writes "Nikki" for "Mona".

## Commands

```sh
flutter pub get
scripts/i18n.sh
dart run build_runner build
dart format .
flutter analyze
TZ=Europe/Paris flutter test
dart run tool/facts/check.dart
flutter build apk --debug --flavor standalone
dart run patrol_cli:main test --flavor standalone --target integration_test/<file>
```

- Every feature gets unit tests and an `integration_test/<feature>_test.dart` that drives the real app on an Android emulator. Run it before the PR.
- Start an emulator with `-gpu swiftshader_indirect`; with `-gpu software` it dies at Flutter's first frame.
- `flutter test` needs `TZ=Europe/Paris` for the clock change tests.
- `TaskClosingRunner` closes the app after every emulator test. Without it, `pm clear` kills the process of the next test now and then, and that test is lost without a failure.

## Mona's releases

```sh
git remote add mona https://github.com/mona-hrt/mona
git config remote.mona.tagOpt --no-tags
git config --add remote.mona.fetch '+refs/tags/*:refs/tags/mona/*'
git config merge.ours.driver true
git fetch mona && git merge mona/v<version>
```

- The remote is never called `upstream`: `gh` would then work on Mona's repository. Nothing is sent to Mona, it does not take AI-written code.
- Always a merge commit. Afterwards, also when it was clean: take Mona's generated texts, run `scripts/i18n.sh`, commit the result. Switch off workflows Mona added (`gh workflow disable`).
- `version:` in `pubspec.yaml`, the store listings in `fastlane/`, `ios_source.json` and the iOS files stay Mona's.
- When Mona ships something Nikki already has, Nikki's data moves to Mona's version and ours is deleted.

## Code

- No code comments. The licence of new files is in `REUSE.toml`, not in a header; headers that exist stay.
- Match Mona's code. Put code where its maintainer would look for it; no feature-glued role names, no helper beside one that exists.
- Never use the word "resolve" in names.
- Every class, enum, extension or top-level function written by an AI model carries `/// @agent <model>` as the last line of its doc comment. A model that later changes the logic adds its own line, oldest first.

## Commits and PRs

- `type(scope): subject`, lowercase, 2 to 6 words, no body. `feat` `fix` `refactor` `chore` `docs` `test` `perf` `release`.
- Large features are PRs, squash-merged. Small fixes, docs and chores go straight to `main`. Whoever merges second merges `main` into the branch; never force-push an open PR.
- A PR says in one or two sentences what changed for the user, at most five more points, shows every new screen in light and dark from the emulator with invented data, and ends with `Agent: <tool> (<model>)`.
- Every commit made with an AI model adds its own file to `.agent-usage/`. Never edit an existing one.

```sh
curl -fsSLo /tmp/agent-usage https://raw.githubusercontent.com/1zun4/agent-usage/v1.2.0/agent-usage
echo "4dd8f5dbac6dc84c3552d038f9311061e4216a77e79c843cf68511aa76be7011  /tmp/agent-usage" | sha256sum -c -
python3 /tmp/agent-usage record <session log> --from <first call> --change "<commit subject>"
python3 /tmp/agent-usage check --base origin/main --style '*.dart=rust'
```

Without `--style` the check skips Dart and passes.

## Releases

Push a tag `v<x.y.z>` with the notes as its message. The tag sets the version (code = x × 10000 + y × 100 + z) and the APK is signed with the key from the secrets. Before publishing, the workflow updates the last release with the invented diary in `scripts/update_test/` and compares every row; a new table gets its `<table>.sql` there, which is only read when the last release has the table, so rows in the form of the new version belong into it too. A column added to a released table is filled in the file of a table that is new with it, otherwise the last release refuses it. Without a new table it gets a file of its own, `<table>.<column>.sql`, read when the last release has the column. Never replace the key. Then add the version to `metadata/net.ccbluex.nikki.yml` and its changelogs in 1zun4/fdroid.
