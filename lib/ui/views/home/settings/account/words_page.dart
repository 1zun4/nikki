import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/account_secret.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/device_privacy.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/settings/account/enter_words_page.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class WordsPage extends StatefulWidget {
  final AccountSecret secret;
  final String deviceName;
  final String? invitation;

  const WordsPage({
    super.key,
    required this.secret,
    required this.deviceName,
    this.invitation,
  });

  @override
  State<WordsPage> createState() => _WordsPageState();
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class _WordsPageState extends State<WordsPage> {
  @override
  void initState() {
    super.initState();
    DevicePrivacy.acquireSecure();
  }

  @override
  void dispose() {
    DevicePrivacy.releaseSecure();
    super.dispose();
  }

  Future<void> _copy(BuildContext context) async {
    await DevicePrivacy.copySensitive(widget.secret.words.join(' '));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t.wordsCopied)));
  }

  @override
  Widget build(BuildContext context) {
    return ModelForm(
      title: t.yourWords,
      submitButtonLabel: t.next,
      submitButtonKey: const ValueKey('wordsNext'),
      isFormValid: true,
      saveChanges: () => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (context) => EnterWordsPage(
          newSecret: widget.secret,
          deviceName: widget.deviceName,
          invitation: widget.invitation,
        ),
      )),
      closeAll: () => Navigator.of(context, rootNavigator: true).pop(),
      fields: [
        Text(t.yourWordsIntroduction),
        FormSpacer(),
        LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(1);
            if (constraints.maxWidth / scale < 360) {
              return M3ESegmentedColumn(
                padding: EdgeInsets.zero,
                children: [
                  for (final (index, word) in widget.secret.words.indexed)
                    _Word(index + 1, word),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                for (final column in widget.secret.words.indexed.slices(12))
                  Expanded(
                    child: M3ESegmentedColumn(
                      padding: EdgeInsets.zero,
                      children: [
                        for (final (index, word) in column)
                          _Word(index + 1, word),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            key: const ValueKey('copyWords'),
            onPressed: () => _copy(context),
            icon: const Icon(Symbols.content_copy_rounded),
            label: Text(t.copyWords),
          ),
        ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _Word extends StatelessWidget {
  final int number;
  final String word;

  const _Word(this.number, this.word);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: contentInset, vertical: 10),
      child: Row(
        spacing: 12,
        children: [
          Text(
            '$number',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          Expanded(
            child: Text(
              word,
              key: ValueKey('word_$number'),
              style: theme.textTheme.titleMedium,
            ),
          ),
        ],
      ),
    );
  }
}
