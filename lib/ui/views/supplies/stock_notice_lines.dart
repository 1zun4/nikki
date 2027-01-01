import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/stock_limits.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/stock_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/widgets/titled_card.dart';

/// @agent claude-opus-5-6
class StockNoticeLines extends StatelessWidget {
  final StockNotice notice;
  final StockLimits limits;
  final bool showsLaterRunOut;

  const StockNoticeLines(
    this.notice, {
    super.key,
    required this.limits,
    this.showsLaterRunOut = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.intlLanguageTag;
    final runsOutSoon = notice.isSoon(notice.runsOutOn, limits);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (icon, text, isUrgent) in [
          if (notice.localizedDosesLeft case final text?)
            (Symbols.medication_rounded, text, false),
          if (notice.isLow) (Symbols.battery_low_rounded, t.lowStock, true),
          if (notice.localizedRunOut(locale) case final text?
              when runsOutSoon || showsLaterRunOut)
            (Symbols.event_busy_rounded, text, runsOutSoon),
          if (notice.part.localizedDue(locale) case final text?)
            (
              notice.part.isToDiscard
                  ? Symbols.auto_delete_rounded
                  : Symbols.event_rounded,
              text,
              notice.isSoon(notice.dueOn, limits),
            ),
        ])
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isUrgent ? Symbols.warning_rounded : icon,
                  size: 18,
                  color: isUrgent
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isUrgent ? theme.colorScheme.error : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class StockNoticeCard extends StatelessWidget {
  final Stocked part;

  const StockNoticeCard(this.part, {super.key});

  @override
  Widget build(BuildContext context) {
    final notice =
        context.watchSupplyNotices().firstWhereOrNull((it) => it.part == part);
    if (notice == null) return const SizedBox.shrink();
    return TitledCard(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: StockNoticeLines(
            notice,
            limits: context.readOrNull<PreferencesService>()?.stockLimits ??
                const StockLimits(),
            showsLaterRunOut: true,
          ),
        ),
      ],
    );
  }
}
