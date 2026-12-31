import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/ui/constants/dimensions.dart';

/// @agent claude-opus-5-6
class TitledCard extends StatelessWidget {
  final String? title;
  final List<Widget> children;

  const TitledCard({super.key, this.title, required this.children});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title case final title?)
            Padding(
              padding: const EdgeInsets.only(
                  left: contentInset, right: contentInset, top: 8),
              child: Semantics(
                header: true,
                child:
                    Text(title, style: Theme.of(context).textTheme.titleSmall),
              ),
            ),
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(vertical: 8),
            children: children,
          ),
        ],
      );
}

/// @agent claude-opus-5-6
class LargeValue extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const LargeValue({
    super.key,
    required this.label,
    required this.value,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: theme.textTheme.labelLarge
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          FittingText(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

/// @agent claude-opus-5-6
class FittingText extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const FittingText(this.text, {super.key, this.style});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final style = DefaultTextStyle.of(context).style.merge(this.style);
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          final widest = painter.minIntrinsicWidth.ceilToDouble();
          painter.dispose();
          final factor = (constraints.maxWidth - 1) / widest;
          return Text(
            text,
            style: factor < 1
                ? style.apply(
                    fontSizeFactor: factor,
                    letterSpacingFactor: factor,
                  )
                : style,
          );
        },
      );
}

/// @agent claude-opus-5-6
class FittedTitle extends StatelessWidget {
  final String text;

  const FittedTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(text),
      );
}

/// @agent claude-opus-5-6
class ProblemText extends StatelessWidget {
  final String text;

  const ProblemText(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Symbols.error_rounded, color: theme.colorScheme.error),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyLarge
                ?.copyWith(color: theme.colorScheme.error),
          ),
        ),
      ],
    );
  }
}
