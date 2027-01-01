import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';

/// @agent claude-opus-5-6
extension ScheduleColorLook on ScheduleColor {
  Color on(Brightness brightness) => switch ((this, brightness)) {
        (ScheduleColor.red, Brightness.light) => const Color(0xFFC62828),
        (ScheduleColor.red, Brightness.dark) => const Color(0xFFFFB4AB),
        (ScheduleColor.orange, Brightness.light) => const Color(0xFFC75300),
        (ScheduleColor.orange, Brightness.dark) => const Color(0xFFFFB068),
        (ScheduleColor.yellow, Brightness.light) => const Color(0xFF927400),
        (ScheduleColor.yellow, Brightness.dark) => const Color(0xFFE6D04A),
        (ScheduleColor.green, Brightness.light) => const Color(0xFF2E7D32),
        (ScheduleColor.green, Brightness.dark) => const Color(0xFF88D97F),
        (ScheduleColor.teal, Brightness.light) => const Color(0xFF00767A),
        (ScheduleColor.teal, Brightness.dark) => const Color(0xFF4CDADA),
        (ScheduleColor.blue, Brightness.light) => const Color(0xFF1A66D6),
        (ScheduleColor.blue, Brightness.dark) => const Color(0xFFA8C7FA),
        (ScheduleColor.purple, Brightness.light) => const Color(0xFF7B4BC9),
        (ScheduleColor.purple, Brightness.dark) => const Color(0xFFD3BBFF),
        (ScheduleColor.pink, Brightness.light) => const Color(0xFFBE2A7F),
        (ScheduleColor.pink, Brightness.dark) => const Color(0xFFFFAFD3),
      };
}

/// @agent claude-opus-5-6
class ScheduleDot extends StatelessWidget {
  final ScheduleColor color;
  final double size;

  const ScheduleDot(this.color, {super.key, this.size = 12});

  @override
  Widget build(BuildContext context) => Icon(
        Symbols.circle_rounded,
        fill: 1,
        size: size,
        color: color.on(Theme.of(context).brightness),
      );
}

/// @agent claude-opus-5-6
class DottedText extends StatelessWidget {
  final List<ScheduleColor> colors;
  final Widget child;

  const DottedText({super.key, required this.colors, required this.child});

  @override
  Widget build(BuildContext context) => colors.isEmpty
      ? child
      : Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            for (final color in colors) ScheduleDot(color),
            Flexible(child: child),
          ],
        );
}

/// @agent claude-opus-5-6
extension ScheduleColors on BuildContext {
  List<ScheduleColor> colorsOf(int scheduleId) => [
        if (watchOrNull<ScheduleStateProvider>()?.colorOf(scheduleId)
            case final color?)
          color,
      ];
}
