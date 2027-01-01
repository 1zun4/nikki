// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:mona/data/model/injection_type.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension InjectionTypeL10n on InjectionType {
  String get localizedName => switch (this) {
        InjectionType.intramuscular => t.intramuscular,
        InjectionType.subcutaneous => t.subcutaneous,
        InjectionType.intravenous => t.intravenous,
      };

  String get localizedWhere => switch (this) {
        InjectionType.intramuscular => t.injectionIntoMuscle,
        InjectionType.subcutaneous => t.injectionUnderSkin,
        InjectionType.intravenous => t.injectionIntoVein,
      };
}
