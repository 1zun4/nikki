import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';

/// @agent claude-opus-5-6
class ToggleRow extends StatefulWidget {
  final Key toggleKey;
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  const ToggleRow({
    super.key,
    required this.toggleKey,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  @override
  State<ToggleRow> createState() => _ToggleRowState();
}

/// @agent claude-opus-5-6
class _ToggleRowState extends State<ToggleRow> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _showSelected();
  }

  @override
  void didUpdateWidget(ToggleRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _showSelected();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double get _padding => MediaQuery.sizeOf(context).width < 360 ? 8 : 16;

  void _showSelected() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        final widths = [
          for (final label in widget.labels) _widthOf(label) + 2 * _padding,
        ];
        final before = widths.take(widget.selected).sum;
        final middle = (before + widths[widget.selected] / 2) / widths.sum;
        final position = _scroll.position;
        final whole = position.maxScrollExtent + position.viewportDimension;
        _scroll.jumpTo((middle * whole - position.viewportDimension / 2)
            .clamp(0, position.maxScrollExtent));
      });

  double _widthOf(String label) {
    final painter = TextPainter(
      text:
          TextSpan(text: label, style: Theme.of(context).textTheme.labelLarge),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final toggle = M3EToggleButtonGroup(
      key: widget.toggleKey,
      type: M3EButtonGroupType.connected,
      size: M3EButtonSize.custom(
        height: 48,
        hPadding: _padding,
      ),
      selectedIndex: widget.selected,
      onSelectedIndexChanged: (index) {
        if (index != null) widget.onChanged(index);
      },
      actions: [
        for (final label in widget.labels)
          M3EToggleButtonGroupAction(label: Text(label)),
      ],
    );
    final isLarge = MediaQuery.textScalerOf(context).scale(10) > 10;
    return Center(
      heightFactor: 1,
      child: isLarge
          ? SingleChildScrollView(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              child: toggle,
            )
          : FittedBox(fit: BoxFit.scaleDown, child: toggle),
    );
  }
}
