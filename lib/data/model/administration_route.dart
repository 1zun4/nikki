// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:dart_mappable/dart_mappable.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/injection_type.dart';

part 'administration_route.mapper.dart';

/// @agent claude-opus-5-6
@MappableEnum()
enum AdministrationRoute {
  injection(unit: 'mL', icon: Symbols.syringe_rounded),
  oral(unit: 'pill', icon: Symbols.pill_rounded),
  sublingual(unit: 'pill', icon: Symbols.pill_rounded),
  patch(unit: 'patch', icon: Symbols.sticker_rounded),
  gel(unit: 'pump', icon: Symbols.sanitizer_rounded),
  implant(unit: 'implant', icon: Symbols.syringe_rounded),
  suppository(unit: 'suppository', icon: Symbols.pill_rounded),
  transdermalSpray(unit: 'spray', icon: Symbols.fragrance_rounded),
  transdermalDrops(unit: 'mL', icon: Symbols.colorize_rounded),
  intranasal(unit: 'spray', icon: Symbols.ent_rounded),
  other(unit: 'piece', icon: Symbols.medication_rounded);

  const AdministrationRoute({
    required this.unit,
    required this.icon,
  });

  final String unit;
  final IconData icon;

  bool get usesPlacements =>
      this == AdministrationRoute.injection ||
      this == AdministrationRoute.patch;

  String nameInFacts({required bool isIntravenous}) =>
      this == injection && isIntravenous
          ? InjectionType.intravenous.name
          : name;

  bool get usesContainers =>
      this == AdministrationRoute.injection ||
      this == AdministrationRoute.intranasal;
}
