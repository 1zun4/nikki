import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';

/// @agent claude-opus-5-6
Future<({int person, bool isEverybody})?> choosePerson(
  BuildContext context, {
  required List<Person> people,
  required int selected,
  required bool isEverybody,
}) =>
    showDialog<({int person, bool isEverybody})>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(t.whoseDiary),
        children: [
          for (final person in people)
            if (!isEverybody && person.id == selected case final isSelected)
              Semantics(
                selected: isSelected,
                child: ListTile(
                  key: ValueKey('showPerson_${person.id}'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  leading: Icon(
                    Symbols.person_rounded,
                    fill: isSelected ? 1 : 0,
                  ),
                  title: Text(person.localizedName),
                  trailing:
                      isSelected ? const Icon(Symbols.check_rounded) : null,
                  onTap: () => Navigator.of(context)
                      .pop((person: person.id, isEverybody: false)),
                ),
              ),
          Semantics(
            selected: isEverybody,
            child: ListTile(
              key: const ValueKey('showEverybody'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: Icon(Symbols.group_rounded, fill: isEverybody ? 1 : 0),
              title: Text(t.everybody),
              subtitle: Text(t.everybodyHint),
              trailing: isEverybody ? const Icon(Symbols.check_rounded) : null,
              onTap: () => Navigator.of(context)
                  .pop((person: selected, isEverybody: true)),
            ),
          ),
        ],
      ),
    );

/// @agent claude-opus-5-6
class PersonBar extends StatelessWidget {
  final Person person;
  final bool isEverybody;
  final VoidCallback onTap;

  const PersonBar({
    super.key,
    required this.person,
    this.isEverybody = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final others = t.otherPagesOf(name: person.localizedName);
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
            label: isEverybody
                ? '${t.everybody}, $others'
                : t.diaryOf(name: person.localizedName),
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
                        isEverybody
                            ? Symbols.group_rounded
                            : Symbols.person_rounded,
                        fill: 1,
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isEverybody ? t.everybody : person.localizedName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onSecondaryContainer,
                              ),
                            ),
                            if (isEverybody)
                              Text(
                                others,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSecondaryContainer,
                                ),
                              ),
                          ],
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
