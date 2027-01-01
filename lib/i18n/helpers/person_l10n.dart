import 'package:mona/data/model/person.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension PersonL10n on Person {
  String get localizedName => name.isEmpty ? t.you : name;
}
