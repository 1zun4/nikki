import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/household/new_person_page.dart';
import 'package:mona/ui/views/household/person_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class HouseholdPage extends StatelessWidget {
  const HouseholdPage({super.key});

  Widget _tile(BuildContext context, Person person, {String? subtitle}) =>
      TappableListTile(
        key: ValueKey('person_${person.id}'),
        leading: Icon(
          person.isArchived ? Symbols.archive_rounded : Symbols.person_rounded,
        ),
        title: person.localizedName,
        subtitle: subtitle,
        trailing: const Icon(Symbols.chevron_right_rounded),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => PersonPage(id: person.id)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final household = context.watch<Household>();
    return Scaffold(
      appBar: AppBar(title: Text(t.household)),
      body: ListView(
        padding: pagePadding +
            EdgeInsets.only(bottom: 88 + MediaQuery.paddingOf(context).bottom),
        children: [
          Padding(
            padding: const EdgeInsets.all(contentInset),
            child: Text(t.householdHint),
          ),
          TitledCard(
            children: [
              for (final person in household.present)
                _tile(
                  context,
                  person,
                  subtitle: switch (
                      household.diaryOf(person.id)?.schedules.schedules) {
                    final schedules? when schedules.isNotEmpty =>
                      schedules.map((it) => it.name).join(', '),
                    _ => t.noSchedules,
                  },
                ),
            ],
          ),
          if (household.archived.isNotEmpty)
            TitledCard(
              title: t.archivedPeople,
              children: [
                for (final person in household.archived) _tile(context, person),
              ],
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const ValueKey('addPerson'),
        tooltip: t.addPerson,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => const NewPersonPage(),
          ),
        ),
        child: const Icon(Symbols.add_rounded),
      ),
    );
  }
}
