// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:mona/data/model/date.dart';

/// @agent claude-opus-5-6
class TodayProvider extends ChangeNotifier with WidgetsBindingObserver {
  Date _today = Date.today();
  Timer? _dayChangeTimer;

  final Listenable? _dayStart;

  TodayProvider({Listenable? dayStart}) : _dayStart = dayStart {
    WidgetsBinding.instance.addObserver(this);
    _dayStart?.addListener(_rebuild);
    _scheduleDayChange();
  }

  Date get today => _today;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _restart();
    } else if (state == AppLifecycleState.paused) {
      _dayChangeTimer?.cancel();
    }
  }

  void _restart() {
    _refresh();
    _scheduleDayChange();
  }

  void _rebuild() {
    _today = Date.today();
    _scheduleDayChange();
    notifyListeners();
  }

  void _refresh() {
    final current = Date.today();
    if (current != _today) {
      _today = current;
      notifyListeners();
    }
  }

  void _scheduleDayChange() {
    _dayChangeTimer?.cancel();
    final now = clock.now();
    final delay = _nextDayChange(now).difference(now) +
        const Duration(seconds: 1); // 1 second of slack to avoid race condition
    _dayChangeTimer = Timer(delay, _restart);
  }

  DateTime _nextDayChange(DateTime now) {
    final startHour = logicalDayStartMinutes ~/ 60;
    final startMinute = logicalDayStartMinutes % 60;
    final dayChange =
        DateTime(now.year, now.month, now.day, startHour, startMinute);
    return dayChange.isAfter(now)
        ? dayChange
        : dayChange.add(const Duration(days: 1));
  }

  @override
  void dispose() {
    _dayChangeTimer?.cancel();
    _dayStart?.removeListener(_rebuild);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
