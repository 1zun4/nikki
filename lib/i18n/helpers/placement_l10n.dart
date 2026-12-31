// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:collection/collection.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/site_group.dart';
import 'package:mona/i18n/helpers/date_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

extension PlacementPresetL10n on PlacementPreset {
  String get localizedName => switch (this) {
        PlacementPreset.left => t.placementLeft,
        PlacementPreset.right => t.placementRight,
        PlacementPreset.leftThigh => t.placementLeftThigh,
        PlacementPreset.rightThigh => t.placementRightThigh,
        PlacementPreset.leftArm => t.placementLeftArm,
        PlacementPreset.rightArm => t.placementRightArm,
        PlacementPreset.leftButtock => t.placementLeftButtock,
        PlacementPreset.rightButtock => t.placementRightButtock,
        PlacementPreset.leftAbdomen => t.placementLeftAbdomen,
        PlacementPreset.rightAbdomen => t.placementRightAbdomen,
      };
}

extension PlacementL10n on Placement {
  String get localizedName => switch (this) {
        PresetPlacement(:final preset) => preset.localizedName,
        CustomPlacement(:final label) => label,
      };
}

/// @agent claude-opus-5-6
extension PlacementsL10n on Iterable<Placement> {
  String get localizedNames => map((it) => it.localizedName).join(', ');

  Placement? called(String name) => firstWhereOrNull((it) =>
      it.localizedName.trim().toLowerCase() == name.trim().toLowerCase());
}

/// @agent claude-opus-5-6
extension SiteGroupL10n on SiteGroup {
  String localizedSites(List<Placement> placements) =>
      switch (sitesIn(placements)) {
        [] => t.siteRotationAll,
        final sites => sites.localizedNames,
      };
}

/// @agent claude-opus-5-6
extension LastUseL10n on MedicationIntake? {
  String get localizedLastUse => switch (this?.takenLocalDate) {
        null => t.siteNeverUsed,
        final date when date.isAfterToday => t.today,
        final date => localizedDaysAgo(date.differenceInDays(Date.today())),
      };

  String get localizedLastUseLabel =>
      this == null ? localizedLastUse : t.siteLastUse(when: localizedLastUse);
}

/// @agent claude-opus-5-6
Placement placementNamed(String name) =>
    PlacementPreset.values
        .map<Placement>(PresetPlacement.new)
        .firstWhereOrNull((it) => it.localizedName == name.trim()) ??
    CustomPlacement(name.trim());

/// @agent claude-opus-5-6
List<Placement> get twelvePlacements => [
      for (final preset in const [
        PlacementPreset.leftThigh,
        PlacementPreset.rightThigh,
        PlacementPreset.leftButtock,
        PlacementPreset.rightButtock,
        PlacementPreset.leftArm,
        PlacementPreset.rightArm,
      ])
        PresetPlacement(preset),
      for (final name in [
        t.siteUpperLeftAbdomen,
        t.siteUpperRightAbdomen,
        t.siteLowerLeftAbdomen,
        t.siteLowerRightAbdomen,
        t.siteLeftHip,
        t.siteRightHip,
      ])
        CustomPlacement(name),
    ];
