import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';

/// @agent claude-opus-5-6
Future<int?> choosePerson(
  BuildContext context, {
  required List<Person> people,
  required int selected,
}) =>
    showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(t.whoseDiary),
        children: [
          for (final person in people)
            Semantics(
              selected: person.id == selected,
              child: ListTile(
                key: ValueKey('showPerson_${person.id}'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: Icon(
                  Symbols.person_rounded,
                  fill: person.id == selected ? 1 : 0,
                ),
                title: Text(person.localizedName),
                trailing: person.id == selected
                    ? const Icon(Symbols.check_rounded)
                    : null,
                onTap: () => Navigator.of(context).pop(person.id),
              ),
            ),
        ],
      ),
    );

/// @agent claude-opus-5-6
class PersonBar extends StatelessWidget {
  final Person person;
  final VoidCallback onTap;

  const PersonBar({super.key, required this.person, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarBrightness: theme.brightness,
        statusBarIconBrightness: theme.brightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Material(
        color: theme.colorScheme.secondaryContainer,
        child: SafeArea(
          bottom: false,
          child: Semantics(
            button: true,
            label: t.diaryOf(name: person.localizedName),
            hint: t.switchPerson,
            excludeSemantics: true,
            onTap: onTap,
            child: InkWell(
              key: const ValueKey('personBar'),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: borderPadding,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Symbols.person_rounded,
                        fill: 1,
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          person.localizedName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                      Icon(
                        Symbols.unfold_more_rounded,
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
