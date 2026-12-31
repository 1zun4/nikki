import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/util/ids.dart';

/// @agent claude-opus-5-6
enum Pose { front, side, back, face }

/// @agent claude-opus-5-6
@immutable
class Photo {
  final int id;
  final String pose;
  final Date takenOn;
  final DateTime enteredAt;

  Photo({
    int? id,
    required this.pose,
    required this.takenOn,
    DateTime? enteredAt,
  })  : id = id ?? randomId(),
        enteredAt = (enteredAt ?? clock.now()).toUtc();

  Photo.fromMap(Map<String, Object?> map)
      : this(
          id: map['id'] as int,
          pose: map['pose'] as String,
          takenOn: Date.fromString(map['takenOn'] as String),
          enteredAt: DateTime.parse(map['enteredAt'] as String),
        );

  Map<String, Object?> toMap() => {
        'id': id,
        'pose': pose,
        'takenOn': '$takenOn',
        'enteredAt': enteredAt.toIso8601String(),
      };

  int compareTo(Photo other) =>
      switch (takenOn.value.compareTo(other.takenOn.value)) {
        0 => enteredAt.compareTo(other.enteredAt),
        final order => order,
      };
}
