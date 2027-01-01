import 'package:flutter/material.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';

/// @agent claude-opus-5-6
class KeptForField extends StatelessWidget {
  final int? person;
  final ValueChanged<int?> onChanged;

  const KeptForField({
    super.key,
    required this.person,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final household = context.watchOrNull<Household>();
    if (household == null || !household.hasOthers) {
      return const SizedBox.shrink();
    }
    return FormDropdownField<int?>(
      key: const ValueKey('keptForField'),
      value: person,
      label: t.keptForQuestion,
      items: [
        DropdownMenuItem(child: Text(t.everybody)),
        for (final person in household.present)
          DropdownMenuItem(
            value: person.id,
            child: Text(person.localizedName),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
