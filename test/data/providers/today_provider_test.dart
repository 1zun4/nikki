// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/providers/today_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('today is the current logical day at construction', () {
    // Arrange
    final now = DateTime(2026, 6, 1, 12, 0);
    withClock(Clock(() => now), () {
      // Act
      final provider = TodayProvider();
      // Assert
      expect(provider.today, Date(year: 2026, month: 6, day: 1));
      provider.dispose();
    });
  });

  group('on resume', () {
    final cases = [
      (
        name: 'updates today when the day has changed',
        resumeAt: DateTime(2026, 6, 2, 12, 0),
        expected: Date(year: 2026, month: 6, day: 2),
      ),
      (
        name: 'keeps today when still the same day',
        resumeAt: DateTime(2026, 6, 1, 18, 0),
        expected: Date(year: 2026, month: 6, day: 1),
      ),
    ];

    for (final c in cases) {
      test(c.name, () {
        // Arrange
        var now = DateTime(2026, 6, 1, 12, 0);
        withClock(Clock(() => now), () {
          final provider = TodayProvider();
          // Act
          now = c.resumeAt;
          provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
          // Assert
          expect(provider.today, c.expected);
          provider.dispose();
        });
      });
    }
  });

  test('pages are built anew for another start of day on the same day', () {
    final dayStart = ValueNotifier(240);
    addTearDown(dayStart.dispose);
    withClock(Clock.fixed(DateTime(2026, 6, 1, 12)), () {
      final provider = TodayProvider(dayStart: dayStart);
      var builds = 0;
      provider.addListener(() => builds++);
      dayStart.value = 540;
      expect(provider.today, Date(year: 2026, month: 6, day: 1));
      expect(builds, 1);
      provider.dispose();
    });
  });

  test('notifies listeners when the day changes on resume', () {
    // Arrange
    var now = DateTime(2026, 6, 1, 12, 0);
    withClock(Clock(() => now), () {
      final provider = TodayProvider();
      var notifications = 0;
      provider.addListener(() => notifications++);
      // Act
      now = DateTime(2026, 6, 2, 12, 0);
      provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
      // Assert
      expect(notifications, 1);
      provider.dispose();
    });
  });

  test('does not notify when the day is the same on resume', () {
    // Arrange
    var now = DateTime(2026, 6, 1, 12, 0);
    withClock(Clock(() => now), () {
      final provider = TodayProvider();
      var notifications = 0;
      provider.addListener(() => notifications++);
      // Act
      now = DateTime(2026, 6, 1, 18, 0);
      provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
      // Assert
      expect(notifications, 0);
      provider.dispose();
    });
  });

  /// @agent claude-opus-5-6
  test('follows a new start of the day at once, timer included', () {
    addTearDown(() => logicalDayStartMinutes = 240);
    fakeAsync((async) {
      final dayStart = ChangeNotifier();
      final provider = TodayProvider(dayStart: dayStart);
      expect(provider.today, Date(year: 2026, month: 1, day: 5));

      logicalDayStartMinutes = 360;
      dayStart.notifyListeners();
      expect(provider.today, Date(year: 2026, month: 1, day: 4));

      async.elapse(const Duration(hours: 1, seconds: 2));
      expect(provider.today, Date(year: 2026, month: 1, day: 5));
      provider.dispose();
    }, initialTime: DateTime(2026, 1, 5, 5));
  });

  /// @agent claude-opus-5-6
  test('of somebody with an own start of the day it changes at that time', () {
    fakeAsync((async) {
      final provider = TodayProvider(
        inOwnDay: <T>(body) => withDayStart(360, body),
      );
      expect(provider.today, Date(year: 2026, month: 1, day: 4));
      async.elapse(const Duration(hours: 1, seconds: 2));
      expect(provider.today, Date(year: 2026, month: 1, day: 5));
      provider.dispose();
    }, initialTime: DateTime(2026, 1, 5, 5));
  });
}
