import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/body_report.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
class ScaleValues extends StatelessWidget {
  final BodyReport report;
  final WeightUnit unit;
  final String locale;
  final VoidCallback? onTap;

  const ScaleValues({
    super.key,
    required this.report,
    required this.unit,
    required this.locale,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    String? percent(double? value) =>
        value == null ? null : '${formatDecimal(value, locale)} %';
    String? mass(double? kg) => kg == null ? null : unit.format(kg, locale);
    final values = <(IconData, String, String? Function(BodyDay))>[
      (Symbols.percent_rounded, t.bodyFatPct, (day) => percent(day.fatPct)),
      (Symbols.scale_rounded, t.bodyFatMass, (day) => mass(day.fatMassKg)),
      (
        Symbols.fitness_center_rounded,
        t.bodyLeanMass,
        (day) => mass(day.leanMassKg)
      ),
      (
        Symbols.accessibility_new_rounded,
        t.bodyMuscle,
        (day) => mass(day.muscleKg)
      ),
      (
        Symbols.accessibility_new_rounded,
        t.bodyMuscle,
        (day) => percent(day.musclePct)
      ),
      (
        Symbols.water_drop_rounded,
        t.bodyWaterPct,
        (day) => percent(day.waterPct)
      ),
      (
        Symbols.vital_signs_rounded,
        t.bodyVisceralFat,
        (day) => day.visceralFat == null
            ? null
            : formatDecimal(day.visceralFat!, locale, decimals: 0)
      ),
      (Symbols.skeleton_rounded, t.bodyBone, (day) => mass(day.boneKg)),
    ];
    final onTap = this.onTap;

    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: theme.colorScheme.surface,
      onTap: onTap == null ? null : (_) => onTap(),
      children: [
        for (final (icon, label, value) in values)
          if (report.days.lastWhereOrNull((day) => value(day) != null)
              case final day?)
            TappableListTile(
              leading: Icon(icon),
              title: label,
              subtitle: day.date == report.days.last.date
                  ? null
                  : day.date.format(DateFormat.yMMMd(locale)),
              trailing: Text(value(day)!, style: theme.textTheme.titleMedium),
            ),
      ],
    );
  }
}
