import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/symptom.dart';

/// @agent claude-opus-5-6
extension SymptomImpactIcon on SymptomImpact? {
  IconData get icon => switch (this) {
        null => Symbols.sick_rounded,
        SymptomImpact.noticed => Symbols.visibility_rounded,
        SymptomImpact.gotInTheWay => Symbols.trending_down_rounded,
        SymptomImpact.stoppedTheDay => Symbols.pause_circle_rounded,
      };
}
