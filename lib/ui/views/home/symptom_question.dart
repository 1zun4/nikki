import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/symptom_check.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/i18n/helpers/symptom_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/symptoms/edit_symptom_page.dart';
import 'package:mona/ui/views/symptoms/symptoms_page.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class SymptomQuestion extends StatelessWidget {
  final Date firstDay;
  final Date lastDay;

  const SymptomQuestion({
    super.key,
    required this.firstDay,
    required this.lastDay,
  });

  SymptomCheck _answer(BuildContext context, {required bool feltFine}) =>
      SymptomCheck(
        person: context.read<SymptomProvider>().person,
        firstDay: firstDay,
        lastDay: lastDay,
        feltFine: feltFine,
      );

  Future<void> _describe(BuildContext context) async {
    final navigator = Navigator.of(context);
    final check = _answer(context, feltFine: false);
    final added = await navigator.push(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => EditSymptomPage(check: check),
      ),
    );
    if (added != true || !navigator.mounted) return;
    await navigator.push(
      MaterialPageRoute<void>(builder: (_) => const SymptomsPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: theme.colorScheme.surface,
      children: [
        Padding(
          padding: const EdgeInsets.all(contentInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.symptomQuestion, style: theme.textTheme.titleMedium),
              Text(context.localizedPeriod(firstDay, lastDay)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    key: const ValueKey('feltFine'),
                    icon: const Icon(Symbols.sentiment_satisfied_rounded),
                    label: Text(t.feltFine),
                    onPressed: () => context
                        .read<SymptomProvider>()
                        .answerFeltFine(_answer(context, feltFine: true)),
                  ),
                  FilledButton.tonalIcon(
                    key: const ValueKey('noticedSomething'),
                    icon: const Icon(Symbols.edit_note_rounded),
                    label: Text(t.noticedSomething),
                    onPressed: () => _describe(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
