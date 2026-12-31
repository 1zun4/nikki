import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/fact.dart';

/// @agent claude-opus-5-6
extension SourceKindIcon on SourceKind {
  IconData get icon => switch (this) {
        SourceKind.study => Symbols.biotech_rounded,
        SourceKind.review => Symbols.library_books_rounded,
        SourceKind.medicineLabel => Symbols.pill_rounded,
        SourceKind.guideline => Symbols.checklist_rounded,
        SourceKind.report => Symbols.description_rounded,
        SourceKind.communityModel => Symbols.groups_rounded,
      };
}
