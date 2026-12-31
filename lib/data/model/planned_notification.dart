// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:flutter/material.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_schedule.dart';

/// @agent gemini-4-neon
@immutable
class PlannedNotification {
  final MedicationSchedule schedule;
  final DateTime dateTime;
  final Date? scheduledDate;
  final TimeOfDay? scheduledTime;

  const PlannedNotification(
    this.schedule, {
    required this.dateTime,
    this.scheduledDate,
    this.scheduledTime,
  });
}
