import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/extensions/narrow_screen.dart';
import 'package:mona/ui/extensions/single_page.dart';
import 'package:mona/ui/views/home/settings/schedules/schedule_page.dart';
import 'package:mona/ui/views/levels/compound_curve_page/compound_curve_page.dart';
import 'package:mona/ui/views/levels/compound_curve_page/diary_curves.dart';
import 'package:mona/ui/views/levels/main_graph_page/chart_page.dart';
import 'package:mona/ui/views/supplies/stocked_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class CompoundDiaryCard extends StatefulWidget {
  final Compound compound;

  const CompoundDiaryCard({super.key, required this.compound});

  @override
  State<CompoundDiaryCard> createState() => _CompoundDiaryCardState();
}

/// @agent claude-opus-5-6
class _CompoundDiaryCardState extends State<CompoundDiaryCard>
    with DiaryCurves {
  bool _isIn(Molecule molecule) {
    final key = widget.compound.key;
    return molecule.normalizedName == key ||
        CompoundCatalogue.partsOf(
          context.read<PreferencesService>().compoundOf(molecule),
        ).contains(key);
  }

  bool _isInStock(Stocked part) =>
      part.hasSomethingLeft &&
      (part.molecule != null && _isIn(part.molecule!) ||
          part.parts.any((it) => it.normalizedCompound == widget.compound.key));

  @override
  Widget build(BuildContext context) {
    context.watchOrNull<ScheduleStateProvider>();
    final schedules = context.watch<MedicationScheduleProvider>().schedules;
    final supplies = context.watch<SupplyItemProvider>();
    final tiles = [
      for (final schedule in schedules)
        if (_isIn(schedule.molecule)) _scheduleTile(schedule),
      for (final part in supplies.stock)
        if (_isInStock(part)) _supplyTile(part, supplies),
      if (widget.compound.key == KnownMolecules.estradiol.normalizedName &&
          context.watch<MedicationIntakeProvider>().plottableIntakes.isNotEmpty)
        _tile(
          key: const ValueKey('libraryCurve'),
          icon: Symbols.show_chart_rounded,
          title: t.estradiolLevelsTitle,
          name: ChartPage,
          page: (_) => ChartPage(),
        ),
      for (final curve in curves)
        if (curve.key.compound == widget.compound.key)
          _tile(
            key: const ValueKey('libraryCurve'),
            icon: Symbols.show_chart_rounded,
            title: t.curvesTitle,
            subtitle: titleOf(curve),
            name: curve.key,
            page: (_) => CompoundCurvePage(curveKey: curve.key),
          ),
    ];
    return tiles.isEmpty
        ? const SizedBox.shrink()
        : TitledCard(title: t.libraryInDiary, children: tiles);
  }

  Widget _scheduleTile(MedicationSchedule schedule) {
    final regimen = context.regimenOf(schedule);
    return _tile(
      key: ValueKey('librarySchedule_${schedule.id}'),
      icon: schedule.administrationRoute.icon,
      title: schedule.name,
      subtitle: '${regimen.localizedSummary}\n${regimen.localizedFrequency}',
      name: (SchedulePage, schedule.id),
      page: (_) => SchedulePage(scheduleId: schedule.id),
    );
  }

  Widget _supplyTile(Stocked part, SupplyItemProvider supplies) => _tile(
        key: ValueKey('librarySupply_${part.id}'),
        icon: Symbols.inventory_2_rounded,
        title: part.name ?? widget.compound.localizedName,
        subtitle: switch (part) {
          StockedItem(:final SupplyItem item) =>
            supplies.localizedSummaryOf(item),
          StockedPowder(:final vial) => vial.localizedPowder,
          StockedBottle() => null,
        },
        name: (Stocked, part.holder, part.id),
        page: part.page,
      );

  Widget _tile({
    required Key key,
    required IconData icon,
    required String title,
    String? subtitle,
    required Object name,
    required WidgetBuilder? page,
  }) =>
      TappableListTile(
        key: key,
        leading: Icon(icon),
        title: title,
        subtitle: subtitle,
        trailing:
            context.isNarrow ? null : const Icon(Symbols.chevron_right_rounded),
        onTap:
            page == null ? null : () => Navigator.of(context).goTo(name, page),
      );
}
