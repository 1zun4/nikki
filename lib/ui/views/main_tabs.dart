// SPDX-FileCopyrightText: 2026 Alice Lorido "yakissa" <alice@lori.do>
// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Thomas "Seremptos"
//
// SPDX-License-Identifier: AGPL-3.0-only

// main_tabs.dart
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/body_page.dart';
import 'package:mona/ui/views/body/body_settings_page.dart';
import 'package:mona/ui/views/body/measurements_page.dart';
import 'package:mona/ui/views/body/new_day_values_page.dart';
import 'package:mona/ui/views/body/new_tape_page.dart';
import 'package:mona/ui/views/body/new_weight_page.dart';
import 'package:mona/ui/views/levels/blood_tests_page/blood_test_page.dart';
import 'package:mona/ui/views/levels/blood_tests_page/new_blood_test_page.dart';
import 'package:mona/ui/views/levels/half_life_calculator_page.dart';
import 'package:mona/ui/views/levels/levels_page/levels_page.dart';
import 'package:mona/ui/views/library/library_page.dart';
import 'package:mona/ui/views/photos/photos_page.dart';
import 'package:mona/ui/widgets/nested_navigator.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';
import 'home/home_page.dart';
import 'home/settings/settings_page.dart';
import 'intakes/choose_schedule_page.dart';
import 'intakes/intakes_page.dart';
import 'main_tab_config.dart';
import 'supplies/mixing_calculator_page.dart';
import 'supplies/new_item_page.dart';
import 'supplies/pharmacy_page.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
List<MainTabConfig> getMainTabs(BuildContext context) {
  return [
    MainTabConfig(
      title: t.nav_home,
      page: const HomePage(),
      icon: Symbols.home_rounded,
      navKey: const ValueKey('navTabHome'),
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      buildActions: (context) => [
        IconButton(
          key: const ValueKey('openLibrary'),
          tooltip: t.library,
          icon: const Icon(Symbols.local_library_rounded),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const LibraryPage()),
          ),
        ),
        IconButton(
          icon: const Icon(Symbols.settings_rounded),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => SettingsPage()),
            );
          },
        ),
      ],
    ),
    MainTabConfig(
      title: t.nav_intakes,
      page: IntakesPage(),
      icon: Symbols.event_rounded,
      navKey: const ValueKey('navTabIntakes'),
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      buildFab: (context) => FloatingActionButton(
        tooltip: t.takeAnIntake,
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => ChooseSchedulePage(),
            ),
          );
        },
        child: const Icon(Symbols.add_rounded),
      ),
    ),
    MainTabConfig(
      title: t.nav_levels,
      page: const LevelsPage(),
      icon: Symbols.labs_rounded,
      navKey: const ValueKey('navTabLevels'),
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      buildActions: (context) => [
        IconButton(
          key: const ValueKey('halfLifeCalculator'),
          tooltip: t.halfLifeCalculator,
          icon: const Icon(Symbols.calculate_rounded),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => const HalfLifeCalculatorPage(),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Symbols.lab_profile_rounded),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => BloodTestPage()),
            );
          },
        ),
      ],
      buildFab: (context) => FloatingActionButton(
        tooltip: t.addBloodTest,
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (context) => NewBloodTestPage(),
            ),
          );
        },
        child: const Icon(Symbols.add_rounded),
      ),
    ),
    MainTabConfig(
      title: t.nav_supplies,
      page: const PharmacyPage(),
      icon: Symbols.medication_rounded,
      navKey: const ValueKey('navTabSupplies'),
      buildActions: (context) => [
        IconButton(
          key: const ValueKey('openMixingCalculator'),
          tooltip: t.mixingCalculator,
          icon: const Icon(Symbols.calculate_rounded),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => const MixingCalculatorPage(),
            ),
          ),
        ),
      ],
      buildFab: (context) => FloatingActionButton(
        tooltip: t.addAnItem,
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (context) => NestedNavigator(initialPage: NewItemPage()),
            ),
          );
        },
        child: const Icon(Symbols.add_rounded),
      ),
    ),
    if (context.read<PreferencesService>().person == yourself)
      MainTabConfig(
        title: t.nav_body,
        page: const BodyPage(),
        icon: Symbols.monitor_weight_rounded,
        navKey: const ValueKey('navTabBody'),
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        buildActions: (context) => [
          IconButton(
            key: const ValueKey('progressPhotosButton'),
            tooltip: t.progressPhotos,
            icon: const Icon(Symbols.photo_library_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PhotosPage()),
              );
            },
          ),
          IconButton(
            key: const ValueKey('bodyHistoryButton'),
            tooltip: t.bodyHistory,
            icon: const Icon(Symbols.list_alt_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => const MeasurementsPage(),
                ),
              );
            },
          ),
          IconButton(
            key: const ValueKey('bodySettingsButton'),
            tooltip: t.bodySettings,
            icon: const Icon(Symbols.tune_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => const BodySettingsPage(),
                ),
              );
            },
          ),
        ],
        buildFab: (context) => FloatingActionButton(
          key: const ValueKey('bodyAddFab'),
          tooltip: t.bodyAddTitle,
          onPressed: () => _showAddBodySheet(context),
          child: const Icon(Symbols.add_rounded),
        ),
      ),
  ];
}

/// @agent gemini-4-neon
void _showAddBodySheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: pagePadding.copyWith(bottom: 24),
        child: M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          children: [
            TappableListTile(
              key: const ValueKey('addWeightOption'),
              leading: const Icon(Symbols.monitor_weight_rounded),
              title: t.bodyAddWeight,
              subtitle: t.bodyAddWeightSubtitle,
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => const NewWeightPage(),
                  ),
                );
              },
            ),
            TappableListTile(
              key: const ValueKey('addTapeOption'),
              leading: const Icon(Symbols.straighten_rounded),
              title: t.bodyAddTape,
              subtitle: t.bodyAddTapeSubtitle,
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => const NewTapePage(),
                  ),
                );
              },
            ),
            TappableListTile(
              key: const ValueKey('addDayValuesOption'),
              leading: const Icon(Symbols.monitor_heart_rounded),
              title: t.dayValuesOfDay,
              subtitle: t.dayValuesSubtitle,
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => const NewDayValuesPage(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}
