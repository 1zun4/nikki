// SPDX-FileCopyrightText: 2026 Frozzie "Frozzie89"
// SPDX-FileContributor: Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only

// Shared helpers for the Patrol E2E suite: app launch and per-feature
// navigation, reused across the *_test.dart files.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/main.dart' as app;
import 'package:mona/ui/views/household/person_bar.dart';
import 'package:patrol/patrol.dart';

/// Confirm button in the shared delete-confirmation dialog (see dialogs.dart).
const confirmDeleteButton = ValueKey('confirmDeleteConfirmButton');

// Keyed navigation entry points (see main_tabs.dart / settings_page.dart).
const _settingsSchedulesTile = ValueKey('settingsSchedulesTile');
const _navTabIntakes = ValueKey('navTabIntakes');
const _navTabSupplies = ValueKey('navTabSupplies');

const _importFromApp = ValueKey('importFromAppTile');
const importConfirm = ValueKey('importConfirm');

const deviceStorage = '/storage/emulated/0';

/// @agent claude-opus-5-6
String download(List<int> content, {String extension = 'json'}) {
  final name = 'import_${DateTime.now().millisecondsSinceEpoch}.$extension';
  File('$deviceStorage/Download/$name').writeAsBytesSync(content);
  return name;
}

/// @agent claude-opus-5-6
extension FilePicker on PatrolIntegrationTester {
  Future<void> pick(String text, {required List<AndroidSelector> way}) async {
    final android = platform.android;
    try {
      await android.tap(AndroidSelector(text: text),
          timeout: const Duration(seconds: 5));
    } on PatrolActionException {
      for (final selector in [...way, AndroidSelector(text: text)]) {
        await android.tap(selector);
      }
    }
  }

  Future<void> openImport(String file) async {
    if (!this(_importFromApp).exists) {
      await this(Symbols.settings_rounded).tap();
    }
    await this(_importFromApp)
        .scrollTo()
        .tap(settlePolicy: SettlePolicy.noSettle);
    await pick(file, way: [
      AndroidSelector(contentDescription: 'Show roots'),
      AndroidSelector(text: 'Downloads'),
    ]);
    await this(importConfirm).waitUntilVisible();
  }
}

extension MonaHelper on PatrolIntegrationTester {
  /// Launches the real app and waits for the home screen to be interactive.
  Future<void> launchApp() async {
    app.main();
    await pumpAndSettle();
    // main() initialises asynchronously (timezone data, preferences) before
    // runApp; poll until the home AppBar's settings button is on screen.
    await this(Symbols.settings_rounded).waitUntilVisible();
  }

  /// Home -> Settings -> Schedules.
  Future<void> openSchedules() async {
    await this(Symbols.settings_rounded).tap();
    await this(_settingsSchedulesTile).scrollTo().tap();
  }

  /// @agent claude-opus-5-6
  Future<void> goBack() async {
    await pumpAndSettle();
    await this(find.byTooltip('Back')).tap();
    await pumpAndSettle();
  }

  /// @agent claude-opus-5-6
  Future<void> pickCompound(String name) async {
    await this(const ValueKey('moleculeField')).tap();
    await this(const ValueKey('compoundSearch')).enterText(name);
    await this(ListTile).containing(name).first.tap();
  }

  /// @agent claude-opus-5-6
  Future<void> waitUntilGone(PatrolFinder finder) async {
    final end = DateTime.now().add(const Duration(seconds: 10));
    while (finder.exists && DateTime.now().isBefore(end)) {
      await pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsNothing);
  }

  /// @agent claude-opus-5-6
  Future<void> showDiaryOf(String name) async {
    await this(PersonBar).$(Symbols.unfold_more_rounded).tap();
    await this(SimpleDialog).$(name).tap();
    await waitUntilGone(this(SimpleDialog));
    await this(PersonBar).$(name).waitUntilVisible();
  }

  /// Switches to the Intakes tab via the bottom navigation bar.
  Future<void> openIntakes() async {
    await this(_navTabIntakes).tap(); // keyed NavigationDestination
  }

  /// Switches to the Supplies tab via the bottom navigation bar.
  Future<void> openSupplies() async {
    await this(_navTabSupplies).tap(); // keyed NavigationDestination
  }
}
