// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'dart:convert';

import 'package:dart_mappable/dart_mappable.dart';

part 'placement.mapper.dart';

@MappableEnum()
enum PlacementPreset {
  left,
  right,
  leftThigh,
  rightThigh,
  leftArm,
  rightArm,
  leftButtock,
  rightButtock,
  leftAbdomen,
  rightAbdomen,
}

@MappableClass(
    discriminatorKey: 'kind',
    includeSubClasses: [PresetPlacement, CustomPlacement])
sealed class Placement with PlacementMappable {
  const Placement();
}

@MappableClass(discriminatorValue: 'preset')
class PresetPlacement extends Placement with PresetPlacementMappable {
  final PlacementPreset preset;

  const PresetPlacement(this.preset);
}

@MappableClass(discriminatorValue: 'custom')
class CustomPlacement extends Placement with CustomPlacementMappable {
  final String label;

  const CustomPlacement(this.label);
}

/// @agent claude-opus-5-6
List<Placement> placementsFromJson(String json) => [
      for (final placement in jsonDecode(json) as List<Object?>)
        PlacementMapper.fromMap(placement as Map<String, Object?>),
    ];

/// @agent claude-opus-5-6
String placementsToJson(Iterable<Placement> placements) =>
    jsonEncode([for (final placement in placements) placement.toMap()]);

/// @agent claude-opus-5-6
extension Renaming on Iterable<Placement> {
  List<Placement> renamed(Placement before, Placement after) =>
      {for (final it in this) it == before ? after : it}.toList();
}
