import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/util/ids.dart';

/// @agent claude-opus-5-6
@immutable
class SiteGroup {
  final int id;
  final String name;
  final List<Placement> sites;

  SiteGroup({int? id, required this.name, required this.sites})
      : id = id ?? randomId();

  SiteGroup.fromMap(Map<String, Object?> map)
      : id = map['id'] as int,
        name = map['name'] as String,
        sites = placementsFromJson(map['sites'] as String);

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'sites': placementsToJson(sites),
      };

  List<Placement> sitesIn(List<Placement> placements) =>
      placements.where(sites.contains).toList();

  @override
  bool operator ==(Object other) =>
      other is SiteGroup &&
      other.id == id &&
      other.name == name &&
      const ListEquality<Placement>().equals(other.sites, sites);

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(sites));
}
