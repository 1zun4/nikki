import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/i18n/helpers/compound_facts_l10n.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/library/compound_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class CompoundGroupPage extends StatelessWidget {
  final CompoundGroup group;

  const CompoundGroupPage({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    return Scaffold(
      appBar: AppBar(title: FittedTitle(group.localizedName)),
      body: SingleChildScrollView(
        padding: pagePadding.copyWith(
          bottom: 24 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          children: [
            for (final key in CompoundCatalogue.groups[group]!)
              if (preferences.compoundByKey(key) case final compound?)
                CompoundTile(compound, key: ValueKey('compound_$key')),
          ],
        ),
      ),
    );
  }
}
