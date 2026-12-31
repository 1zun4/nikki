import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/i18n/helpers/linked_app_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/linked_apps/linked_app.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class AppSignInPage extends StatefulWidget {
  final AppLink link;

  const AppSignInPage(this.link, {super.key});

  @override
  State<AppSignInPage> createState() => _AppSignInPageState();
}

/// @agent claude-opus-5-6
class _AppSignInPageState extends State<AppSignInPage> {
  late final _user = TextEditingController(text: widget.link.user);
  final _password = TextEditingController();
  bool _isBusy = false;
  bool _isPasswordShown = false;
  AppProblem? _problem;

  @override
  void dispose() {
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isBusy = true;
      _problem = null;
    });
    AppProblem? problem;
    var isSignedIn = false;
    try {
      isSignedIn = await context.read<LinkedAppProvider>().signIn(
            widget.link,
            _user.text.trim(),
            _password.text,
            askCode: _askCode,
            isWanted: () => mounted,
          );
    } on AppProblem catch (caught) {
      problem = caught;
    } on Object {
      problem = AppProblem.failed;
    }
    if (!mounted) return;
    if (isSignedIn) {
      TextInput.finishAutofillContext();
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isBusy = false;
      _problem = problem;
    });
  }

  Future<String?> _askCode(String sentTo, {required bool again}) async {
    if (!mounted) return null;
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CodeDialog(sentTo: sentTo, again: again),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.link.app;
    final problem = _problem;
    final isMiFit = app.source == 'scale';
    return ModelForm(
      title: t.signInToApp(app: app.name),
      submitButtonLabel: t.signIn,
      submitButtonKey: const ValueKey('appSignInButton'),
      isFormValid:
          !_isBusy && _user.text.trim().isNotEmpty && _password.text.isNotEmpty,
      saveChanges: _signIn,
      fields: [
        AutofillGroup(
          onDisposeAction: AutofillContextAction.cancel,
          child: Column(
            children: [
              FormTextField(
                fieldKey: const ValueKey('appUserField'),
                controller: _user,
                inputType: TextInputType.emailAddress,
                onChanged: () => setState(() {}),
                label: isMiFit ? t.xiaomiUser : t.emailAddress,
                helperText: isMiFit ? t.xiaomiUserHint : null,
                autofillHints: const [
                  AutofillHints.username,
                  AutofillHints.email,
                ],
                readonly: _isBusy,
                sensitive: true,
              ),
              FormTextField(
                fieldKey: const ValueKey('appPasswordField'),
                controller: _password,
                inputType: TextInputType.visiblePassword,
                onChanged: () => setState(() {}),
                label: t.password,
                autofillHints: const [AutofillHints.password],
                readonly: _isBusy,
                sensitive: true,
                obscure: !_isPasswordShown,
                suffixIcon: IconButton(
                  tooltip: _isPasswordShown ? t.hidePassword : t.showPassword,
                  icon: Icon(_isPasswordShown
                      ? Symbols.visibility_off_rounded
                      : Symbols.visibility_rounded),
                  onPressed: () =>
                      setState(() => _isPasswordShown = !_isPasswordShown),
                ),
              ),
            ],
          ),
        ),
        const FormSpacer(),
        if (_isBusy) const LinearProgressIndicator(),
        if (problem != null)
          ListTile(
            key: const ValueKey('appSignInProblem'),
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Symbols.error_rounded,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(problem.localizedText(app)),
          ),
        const FormSpacer(),
        FormInfoText(infoText: ' ${t.passwordUsedOnce(app: app.name)}'),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _CodeDialog extends StatefulWidget {
  final String sentTo;
  final bool again;

  const _CodeDialog({required this.sentTo, required this.again});

  @override
  State<_CodeDialog> createState() => _CodeDialogState();
}

/// @agent claude-opus-5-6
class _CodeDialogState extends State<_CodeDialog> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(t.enterCode),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.sentTo.isEmpty
              ? t.codeSent
              : t.codeSentTo(target: widget.sentTo)),
          const FormSpacer(),
          FormTextField(
            fieldKey: const ValueKey('codeField'),
            controller: _code,
            inputType: TextInputType.number,
            onChanged: () => setState(() {}),
            label: t.code,
            errorText: widget.again && _code.text.isEmpty ? t.wrongCode : null,
            autofillHints: const [AutofillHints.oneTimeCode],
            sensitive: true,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        TextButton(
          key: const ValueKey('codeConfirm'),
          onPressed: _code.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(_code.text),
          child: Text(t.signIn),
        ),
      ],
    );
  }
}
