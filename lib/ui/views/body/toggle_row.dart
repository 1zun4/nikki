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

  void _showSelected() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients || widget.labels.length < 2) return;
        _scroll.jumpTo(_scroll.position.maxScrollExtent *
            widget.selected /
            (widget.labels.length - 1));
      });

  @override
  Widget build(BuildContext context) {
    final toggle = M3EToggleButtonGroup(
      key: widget.toggleKey,
      type: M3EButtonGroupType.connected,
      size: M3EButtonSize.custom(
        height: 48,
        hPadding: MediaQuery.sizeOf(context).width < 360 ? 8 : 16,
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
