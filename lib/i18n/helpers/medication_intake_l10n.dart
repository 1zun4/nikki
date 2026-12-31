// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:decimal/decimal.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/i18n/helpers/administration_route_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
extension MedicationIntakeL10n on MedicationIntake {
  String get localizedSummary {
    final amount = takenDose == Decimal.zero
        ? ''
        : '${molecule.localizedAmount(takenDose, dosingBasis)} • ';
    final intakeString = '$amount'
        '${molecule.localizedNameWithEster(ester)} • '
        '${administrationRoute.localizedName}';
    if (placements.isEmpty) return intakeString;

    final placementsString = placements.map((p) => p.localizedName).join(', ');
    return '$intakeString • $placementsString';
  }
}
