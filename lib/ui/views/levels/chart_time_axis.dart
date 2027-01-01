// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:mona/data/model/date.dart';
import 'package:mona/util/fractional_days.dart';

final _axisOrigin = DateTime(2000);

double chartX(DateTime instant) =>
    instant.difference(_axisOrigin).inFractionalDays; // limitation: ignores DST

DateTime chartDate(double x) => _axisOrigin.add(durationFromDays(x));

/// @agent claude-opus-5-6
double dayX(Date day) =>
    day.value.millisecondsSinceEpoch / Duration.millisecondsPerDay;

/// @agent claude-opus-5-6
double wallClockX(DateTime local) =>
    DateTime.utc(local.year, local.month, local.day, local.hour, local.minute)
        .millisecondsSinceEpoch /
    Duration.millisecondsPerDay;

/// @agent claude-opus-5-6
Date dayAt(double x) => Date.fromUtc(DateTime.fromMillisecondsSinceEpoch(
    x.floor() * Duration.millisecondsPerDay,
    isUtc: true));
