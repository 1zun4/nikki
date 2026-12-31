import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/vial_store.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
List<Widget> stageTiles(
  Stocked part,
  void Function(Future<void> Function(VialStore store) change) onChange,
) {
  Widget tile(
    String key,
    IconData icon,
    String title,
    Future<void> Function(VialStore store) change, {
    String? subtitle,
  }) =>
      TappableListTile(
        key: ValueKey(key),
        leading: Icon(icon),
        title: title,
        subtitle: subtitle,
        onTap: () => onChange(change),
      );

  final stage = part.stage;
  return [
    if (stage == VialStage.reserve)
      tile(
        'putInUse',
        Symbols.play_arrow_rounded,
        part.isUntouched ? t.openPart : t.takeIntoUse,
        (store) => store.setStage(part, VialStage.inUse),
        subtitle: part.isUntouched ? t.openPartHint : null,
      ),
    if (stage == VialStage.inUse)
      tile(
        'putInReserve',
        Symbols.inventory_2_rounded,
        t.putInReserve,
        (store) => store.setStage(part, VialStage.reserve),
        subtitle: part is StockedItem ? t.vialReserveHint : null,
      ),
    if (stage == VialStage.inUse || stage == VialStage.reserve)
      tile(
        'markEmpty',
        Symbols.hourglass_empty_rounded,
        t.markEmpty,
        (store) => store.markEmpty(part),
        subtitle: part is StockedItem ? t.markEmptyHint : null,
      ),
    if (stage != VialStage.discarded)
      tile(
        'discardVial',
        Symbols.block_rounded,
        t.discardVial,
        (store) => store.setStage(part, VialStage.discarded),
        subtitle: t.discardVialHint,
      ),
    if (part.canComeBack)
      tile(
        'bringBack',
        Symbols.undo_rounded,
        t.bringBack,
        (store) => store.bringBack(part),
      ),
  ];
}
