import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
class ComingDosesCard extends StatelessWidget {
  final Regimen regimen;
  final DoseUnit? unit;

  final Draw? Function(Decimal dose)? drawOf;

  const ComingDosesCard({
    super.key,
    required this.regimen,
    this.unit,
    this.drawOf,
  });

  List<(Date, DueDose)> _comingDoses() {
    final now = clock.now();
    final today = Date.today();
    final first = regimen.nextDateFrom(today);
    if (first == null) return const [];
    return regimen
        .dosesBetween(first, first.add(const Duration(days: 400)))
        .where((it) =>
            it.$2.time == null || it.$1.toDateTimeAt(it.$2.time!).isAfter(now))
        .take(6)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    if (regimen.schedule.scheduling
        case AsNeededSchedule() || DynamicIntervalSchedule()) {
      return const SizedBox.shrink();
    }
    final format = DateFormat.MMMEd(context.intlLanguageTag);
    final doses = _comingDoses();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: contentInset, vertical: 4),
          child: Text(
            t.comingDoses,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            if (doses.isEmpty) TappableListTile(title: t.noComingDoses),
            for (final (date, due) in doses)
              TappableListTile(
                leading: const Icon(Symbols.event_rounded),
                title: [
                  date.format(format),
                  if (due.time case final time?) time.format(context),
                ].join(', '),
                subtitle: [
                  if (regimen.schedule.localizedDose(due, unit: unit)
                      case final amount?)
                    amount,
                  if (drawOf?.call(due.dose) case final draw?)
                    draw.localizedHint
                  else if (due.draw case final draw?)
                    t.drawAmount(draw: draw),
                ].join(' • '),
              ),
          ],
        ),
      ],
    );
  }
}
