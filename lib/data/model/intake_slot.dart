// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';

/// @agent claude-opus-5-6
@immutable
class IntakeSlot {
  final MedicationSchedule schedule;
  final TimeOfDay? time;
  final ScheduleStatus status;
  final MedicationIntake? intake;
  final SkippedDose? skipped;
  final Date date;
  final Decimal dose;
  final String? draw;

  IntakeSlot({
    required this.schedule,
    required this.status,
    required this.date,
    this.time,
    this.intake,
    this.skipped,
    Decimal? dose,
    this.draw,
  }) : dose = dose ?? schedule.dose;
}
