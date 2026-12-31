import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/data/model/supply_batch.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:mona/util/ids.dart';

/// @agent claude-opus-5-6
class BoughtTogether {
  final count = TextEditingController(text: '1');
  bool? _isReserve;
  bool _isBatch = true;

  void dispose() => count.dispose();

  int? get number => switch (int.tryParse(count.text)) {
        final number? when number >= 1 && number <= 50 => number,
        _ => null,
      };

  bool get isReserve => _isReserve ?? (number ?? 1) > 1;

  SupplyBatch? batchNamed(String name) => _isBatch && (number ?? 1) > 1
      ? SupplyBatch(id: randomId(), name: name)
      : null;

  Widget switches(
    VoidCallback onChanged, {
    bool hasReserve = true,
    String? reserveHint,
    List<Widget> others = const [],
  }) {
    final children = [
      if (hasReserve)
        SwitchTile(
          key: const ValueKey('vialReserve'),
          title: t.vialReserveSwitch,
          subtitle: reserveHint,
          value: isReserve,
          onChanged: (value) {
            _isReserve = value;
            onChanged();
          },
        ),
      if ((number ?? 1) > 1)
        SwitchTile(
          key: const ValueKey('groupAsBatch'),
          title: t.batchSwitch,
          subtitle: t.batchSwitchHint,
          value: _isBatch,
          onChanged: (value) {
            _isBatch = value;
            onChanged();
          },
        ),
      ...others,
    ];
    return children.isEmpty
        ? const SizedBox.shrink()
        : M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            margin: const EdgeInsets.symmetric(vertical: 8),
            children: children,
          );
  }
}
