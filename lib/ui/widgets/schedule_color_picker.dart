import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/i18n/helpers/schedule_color_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/schedule_dot.dart';
import 'package:mona/ui/widgets/titled_card.dart';

/// @agent claude-opus-5-6
class ScheduleColorPicker extends StatelessWidget {
  final ScheduleColor? value;
  final ValueChanged<ScheduleColor?> onChanged;

  const ScheduleColorPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TitledCard(
      title: '${t.color}: ${value?.localizedName ?? t.none}',
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (final color in [null, ...ScheduleColor.values])
                IconButton(
                  key: ValueKey('scheduleColor_${color?.name ?? 'none'}'),
                  tooltip: color?.localizedName ?? t.none,
                  isSelected: color == value,
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(48),
                    side: BorderSide(
                      color: color == value
                          ? scheme.onSurface
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  icon: color == null
                      ? Icon(
                          Symbols.format_color_reset_rounded,
                          color: scheme.onSurfaceVariant,
                        )
                      : Stack(
                          alignment: Alignment.center,
                          children: [
                            ScheduleDot(color, size: 32),
                            if (color == value)
                              Icon(
                                Symbols.check_rounded,
                                size: 20,
                                color: scheme.surface,
                              ),
                          ],
                        ),
                  onPressed: () => onChanged(color),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
