import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';

/// @agent claude-opus-5-6
extension ScheduleColorLook on ScheduleColor {
  Color on(Brightness brightness) => switch ((this, brightness)) {
        (ScheduleColor.red, Brightness.light) => const Color(0xFFB3261E),
        (ScheduleColor.red, Brightness.dark) => const Color(0xFFFFB4AB),
        (ScheduleColor.orange, Brightness.light) => const Color(0xFF944A00),
        (ScheduleColor.orange, Brightness.dark) => const Color(0xFFFFB068),
        (ScheduleColor.yellow, Brightness.light) => const Color(0xFF6D5E00),
        (ScheduleColor.yellow, Brightness.dark) => const Color(0xFFE6D04A),
        (ScheduleColor.green, Brightness.light) => const Color(0xFF1B6C1F),
        (ScheduleColor.green, Brightness.dark) => const Color(0xFF88D97F),
        (ScheduleColor.teal, Brightness.light) => const Color(0xFF006A6A),
        (ScheduleColor.teal, Brightness.dark) => const Color(0xFF4CDADA),
        (ScheduleColor.blue, Brightness.light) => const Color(0xFF0B57D0),
        (ScheduleColor.blue, Brightness.dark) => const Color(0xFFA8C7FA),
        (ScheduleColor.purple, Brightness.light) => const Color(0xFF6F43C0),
        (ScheduleColor.purple, Brightness.dark) => const Color(0xFFD3BBFF),
        (ScheduleColor.pink, Brightness.light) => const Color(0xFFA8216F),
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
