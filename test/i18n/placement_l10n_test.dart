// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../fixtures.dart';

void main() {
  group('PlacementL10n', () {
    test('preset placement is translated', () {
      // Arrange
      const placement = PresetPlacement(PlacementPreset.left);

      // Act
      final label = placement.localizedName;

      // Assert
      expect(label, t.placementLeft);
    });

    test('custom placement is shown verbatim', () {
      // Arrange
      const placement = CustomPlacement('belly button');

      // Act
      final label = placement.localizedName;

      // Assert
      expect(label, 'belly button');
    });

    test('a dose dated ahead was used today', () {
      tzdata.initializeTimeZones();
      final now = DateTime.utc(2026, 6, 20, 12);

      withClock(Clock.fixed(now), () {
        expect([
          for (final days in [2, 0, -1, -2])
            anInjection(takenDateTime: now.add(Duration(days: days)))
                .localizedLastUse,
        ], [
          'today',
          'today',
          'yesterday',
          '2 days ago'
        ]);
      });
    });
  });
}
