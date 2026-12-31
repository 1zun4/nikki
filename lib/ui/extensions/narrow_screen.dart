import 'package:flutter/material.dart';

/// @agent claude-opus-5-6
extension NarrowScreen on BuildContext {
  bool get isNarrow =>
      MediaQuery.sizeOf(this).width < MediaQuery.textScalerOf(this).scale(360);
}
