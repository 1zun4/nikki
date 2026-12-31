import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/account_secret.dart';
import 'package:mona/data/providers/account_provider.dart';
import 'package:mona/i18n/helpers/server_problem_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/device_privacy.dart';
import 'package:mona/services/server.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class EnterWordsPage extends StatefulWidget {
  final AccountSecret? newSecret;
  final String? deviceName;
  final String? invitation;

  const EnterWordsPage({
    super.key,
    this.newSecret,
    this.deviceName,
    this.invitation,
  });

  @override
  State<EnterWordsPage> createState() => _EnterWordsPageState();
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class _EnterWordsPageState extends State<EnterWordsPage> {
  final _wordsController = TextEditingController();
  late final _nameController =
      TextEditingController(text: widget.deviceName ?? t.deviceNameDefault);
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    DevicePrivacy.acquireSecure();
  }

  bool get _isNew => widget.newSecret != null;

  List<String> get _words => AccountSecret.wordsIn(_wordsController.text);

  AccountSecret? get _secret => AccountSecret.fromWords(_words);

  String? get _wordsError {
    final words = _words;
    final endsWithLetter =
        RegExp(r'\p{L}$', unicode: true).hasMatch(_wordsController.text);
    final isTyping = endsWithLetter &&
        words.isNotEmpty &&
        words.length <= AccountSecret.wordCount &&
        AccountSecret.isWordStart(words.last) &&
        !(words.length == AccountSecret.wordCount &&
            AccountSecret.isWord(words.last));
    final finished = isTyping ? words.take(words.length - 1) : words;
    final unknown =
        finished.firstWhereOrNull((word) => !AccountSecret.isWord(word));
    if (unknown != null) return t.wordUnknown(word: unknown);
    if (words.length < AccountSecret.wordCount || isTyping) return null;
    if (_secret == null) return t.wordsWrong;
    if (_isNew && !_isExpected) return t.wordsDiffer;
    return null;
  }

  bool get _isExpected =>
      const ListEquality<int>().equals(_secret?.bytes, widget.newSecret?.bytes);

  bool get _isFormValid =>
      _secret != null &&
      _wordsError == null &&
      requiredString(_nameController.text.trim()) == null &&
      !_isBusy;

  void _refresh() => setState(() {});

  Future<void> _submit() async {
    final provider = context.read<AccountProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    final address = provider.server.address;
    final deviceName = _nameController.text.trim();
    setState(() => _isBusy = true);
    String message;
    try {
      if (_isNew) {
        await provider.create(_secret!,
            deviceName: deviceName, invitation: widget.invitation);
      } else {
        await provider.signIn(_secret!, deviceName: deviceName);
      }
      message = _isNew ? t.accountCreated : t.signedIn;
      if (mounted) navigator.pop();
    } on ServerProblem catch (problem) {
      message = problem.localizedText(address);
    } on Exception {
      message = t.accountFailed;
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
    if (mounted) setState(() => _isBusy = false);
  }

  @override
  void dispose() {
    DevicePrivacy.releaseSecure();
    _wordsController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isBusy,
      child: ModelForm(
        title: t.enterWords,
        submitButtonLabel: _isNew ? t.createAccount : t.signIn,
        submitButtonKey: const ValueKey('enterWordsSubmit'),
        isFormValid: _isFormValid,
        saveChanges: _submit,
        closeAll: _isNew && !_isBusy
            ? () => Navigator.of(context, rootNavigator: true).pop()
            : null,
        fields: [
          Text(_isNew ? t.enterWordsAgain : t.enterWordsToSignIn),
          FormSpacer(),
          FormTextField(
            controller: _wordsController,
            label: t.wordsField,
            fieldKey: const ValueKey('wordsField'),
            onChanged: _refresh,
            inputType: TextInputType.text,
            multiline: true,
            sensitive: true,
            errorText: _wordsError,
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(t.wordCount(count: _words.length)),
          ),
          if (!_isNew)
            FormTextField(
              controller: _nameController,
              label: t.deviceName,
              fieldKey: const ValueKey('deviceName'),
              onChanged: _refresh,
              inputType: TextInputType.text,
              regexFormatter: RegexPatterns.deviceName,
            ),
          if (_isBusy) ...[
            FormSpacer(),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }
}
