import 'package:flutter/material.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
bool isNameTaken(Household household, String name, {int? person}) =>
    household.people.any((it) =>
        it.id != person &&
        it.localizedName.toLowerCase() == name.trim().toLowerCase());

/// @agent claude-opus-5-6
class PersonNameField extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onChanged;
  final int? person;

  const PersonNameField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.person,
  });

  @override
  Widget build(BuildContext context) => FormTextField(
        controller: controller,
        label: t.name,
        fieldKey: const ValueKey('personName'),
        inputType: TextInputType.name,
        sensitive: true,
        onChanged: onChanged,
        errorText: isNameTaken(
          context.watch<Household>(),
          controller.text,
          person: person,
        )
            ? t.nameTaken
            : null,
      );
}
