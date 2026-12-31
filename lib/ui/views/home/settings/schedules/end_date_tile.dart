import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
class EndDateTile extends StatelessWidget {
  final Date? endDate;
  final Date startDate;
  final ValueChanged<Date?> onChanged;

  const EndDateTile({
    super.key,
    required this.endDate,
    required this.startDate,
    required this.onChanged,
  });

  bool get _isBeforeStart => endDate?.isBefore(startDate) ?? false;

  Future<void> _pick(BuildContext context) async {
    final first = startDate.toDateTime();
    final picked = await showDatePicker(
      context: context,
      initialDate: _isBeforeStart ? first : (endDate ?? startDate).toDateTime(),
      firstDate: first,
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      onChanged(Date(year: picked.year, month: picked.month, day: picked.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      children: [
        TappableListTile(
          key: const ValueKey('endDateTile'),
          leading: const Icon(Symbols.event_busy_rounded),
          title: t.endDate,
          subtitle: [
            endDate?.format(DateFormat.yMMMd(context.intlLanguageTag)) ??
                t.endDateOpen,
            if (_isBeforeStart) t.endDateBeforeStart,
          ].join('\n'),
          trailing: endDate == null
              ? null
              : IconButton(
                  tooltip: t.delete,
                  icon: const Icon(Symbols.close_rounded),
                  onPressed: () => onChanged(null),
                ),
          onTap: () => _pick(context),
        ),
      ],
    );
  }
}
