import 'package:flutter/material.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/data/providers/personal_diary.dart';
import 'package:mona/i18n/helpers/stock_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
typedef HandedSupply = ({Stocked part, PersonalDiary diary, bool isOnlyTheirs});

/// @agent claude-opus-5-6
typedef Handed = ({int doses, List<HandedSupply> supplies});

/// @agent claude-opus-5-6
Future<Handed> readHandedOver(
  Household household,
  List<MedicationSchedule> schedules,
) async {
  final (:doses, :supplies, :used) =
      await household.handOverOf({for (final it in schedules) it.id});
  final medicines = {
    for (final it in schedules)
      (it.molecule, it.administrationRoute, it.ester, it.dosingBasis),
  };
  final owners = {
    for (final it in schedules) household.diaryOfSchedule(it.id),
  }.nonNulls;
  final found = <int>{};
  return (
    doses: doses,
    supplies: [
      for (final diary in owners)
        for (final part in diary.supplies.stock)
          if (part is! StockedBottle &&
              (supplies.contains(part.id) ||
                  part.isUsable &&
                      !used.contains(part.id) &&
                      medicines.contains(part.medicine)) &&
              found.add(part.id))
            (
              part: part,
              diary: diary,
              isOnlyTheirs: supplies.contains(part.id),
            ),
    ],
  );
}

/// @agent claude-opus-5-6
class HandedOverCard extends StatefulWidget {
  final List<MedicationSchedule> schedules;
  final ValueChanged<Set<int>?> onChanged;

  const HandedOverCard({
    super.key,
    required this.schedules,
    required this.onChanged,
  });

  @override
  State<HandedOverCard> createState() => _HandedOverCardState();
}

/// @agent claude-opus-5-6
class _HandedOverCardState extends State<HandedOverCard> {
  final Map<int, bool> _answers = {};
  Handed? _handed;

  Set<int> get _idsOfSchedules => {for (final it in widget.schedules) it.id};

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(HandedOverCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = {for (final it in oldWidget.schedules) it.id};
    if (before.length != widget.schedules.length ||
        !before.containsAll(_idsOfSchedules)) {
      _read();
    }
  }

  Future<void> _read() async {
    final ids = _idsOfSchedules;
    final handed =
        await readHandedOver(context.read<Household>(), widget.schedules);
    if (!mounted || !ids.containsAll(_idsOfSchedules)) return;
    setState(() => _handed = handed);
    _tell();
  }

  bool _isTaken(HandedSupply it) => _answers[it.part.id] ?? it.isOnlyTheirs;

  void _tell() => widget.onChanged({
        for (final it in _handed!.supplies)
          if (_isTaken(it)) it.part.id,
      });

  @override
  Widget build(BuildContext context) {
    final handed = _handed;
    if (handed == null || widget.schedules.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TitledCard(
          title: t.goesAlong,
          children: [
            ListTile(
              title: Text(t.countedDoses(count: handed.doses)),
              subtitle: Text(t.goesAlongHint),
            ),
          ],
        ),
        if (handed.supplies.isNotEmpty)
          TitledCard(
            title: t.keepSuppliesForThem,
            children: [
              for (final it in handed.supplies)
                Material(
                  type: MaterialType.transparency,
                  child: CheckboxListTile(
                    key: ValueKey('handSupply_${it.part.id}'),
                    contentPadding: const EdgeInsets.only(left: 16, right: 4),
                    title: Text(it.part.localizedName),
                    subtitle: Text([
                      it.part.localizedLeft(it.diary.supplies),
                      it.isOnlyTheirs ? t.onlyForThese : t.notUsedYet,
                    ].join('\n')),
                    value: _isTaken(it),
                    onChanged: (value) {
                      setState(() => _answers[it.part.id] = value!);
                      _tell();
                    },
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
