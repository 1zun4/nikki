import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/i18n/helpers/stock_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
typedef _Answer = ({int? person});

/// @agent claude-opus-5-6
class KeptForTile extends StatelessWidget {
  final Stocked part;
  final bool closesItself;

  const KeptForTile(this.part, {super.key, this.closesItself = false});

  Future<void> _choose(BuildContext context, Household household) async {
    final users =
        part is StockedItem ? await household.usersOf(part.id) : const <int>{};
    if (!context.mounted) return;
    final answer = await showDialog<_Answer>(
      context: context,
      builder: (_) =>
          _KeptForDialog(part: part, household: household, users: users),
    );
    if (answer == null || answer.person == part.owner || !context.mounted) {
      return;
    }
    final page = ModalRoute.of(context);
    final person = context.read<SupplyItemProvider>().repository.person;
    await household.keep(part, person: answer.person);
    final isGone = answer.person != null && answer.person != person;
    if (!isGone || closesItself || page == null || !page.isActive) return;
    if (page.isCurrent) {
      page.navigator?.pop();
    } else {
      page.navigator?.removeRoute(page);
    }
  }

  @override
  Widget build(BuildContext context) {
    final household = context.watchOrNull<Household>();
    if (household == null || !household.hasOthers) {
      return const SizedBox.shrink();
    }
    return TitledCard(
      children: [
        TappableListTile(
          key: const ValueKey('keptFor'),
          leading: Icon(part.owner == null
              ? Symbols.group_rounded
              : Symbols.person_rounded),
          title: switch (part.owner) {
            final owner? => t.keptFor(
                name: household.personOf(owner)?.localizedName ?? t.you),
            null => t.keptForEverybody,
          },
          subtitle: t.keptForHint,
          trailing: const Icon(Symbols.chevron_right_rounded),
          onTap: () => _choose(context, household),
        ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _KeptForDialog extends StatelessWidget {
  final Stocked part;
  final Household household;
  final Set<int> users;

  const _KeptForDialog({
    required this.part,
    required this.household,
    required this.users,
  });

  Widget _option(
    BuildContext context,
    int? person, {
    required String name,
    String? whyNot,
  }) =>
      Semantics(
        selected: person == part.owner,
        child: ListTile(
          key: ValueKey('keepFor_$person'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 24),
          leading: Icon(person == part.owner
              ? Symbols.radio_button_checked_rounded
              : Symbols.radio_button_unchecked_rounded),
          title: Text(name),
          subtitle: whyNot == null ? null : Text(whyNot),
          enabled: whyNot == null,
          onTap: () => Navigator.of(context).pop((person: person)),
        ),
      );

  @override
  Widget build(BuildContext context) => SimpleDialog(
        title: Text(part.localizedName),
        children: [
          _option(context, null, name: t.everybody),
          for (final person in household.present)
            _option(
              context,
              person.id,
              name: person.localizedName,
              whyNot: switch (users.where((it) => it != person.id)) {
                final others when others.isNotEmpty => t.usedBy(
                    name: [
                      for (final it in others)
                        household.personOf(it)?.localizedName ?? t.you,
                    ].join(', '),
                  ),
                _ => null,
              },
            ),
        ],
      );
}
