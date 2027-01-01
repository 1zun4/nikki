import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/model/photo.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension PoseL10n on Pose {
  String get localizedName => switch (this) {
        Pose.front => t.poseFront,
        Pose.side => t.poseSide,
        Pose.back => t.poseBack,
        Pose.face => t.poseFace,
      };
}

/// @agent claude-opus-5-6
String localizedPose(String pose) =>
    Pose.values.asNameMap()[pose]?.localizedName ?? pose;

/// @agent claude-opus-5-6
String poseFrom(String text) {
  final name = text.trim();
  return Pose.values
          .firstWhereOrNull(
              (it) => it.localizedName.toLowerCase() == name.toLowerCase())
          ?.name ??
      name;
}

/// @agent claude-opus-5-6
extension PhotoL10n on BuildContext {
  String localizedDay(Photo photo) =>
      photo.takenOn.format(DateFormat.yMMMd(intlLanguageTag));

  String localizedPhoto(Photo photo) => t.photoOf(
        pose: localizedPose(photo.pose),
        date: localizedDay(photo),
      );
}
