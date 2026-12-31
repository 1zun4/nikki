import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/account_secret.dart';
import 'package:mona/data/providers/account_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/home/settings/account/words_page.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class NewAccountPage extends StatefulWidget {
  final bool needsInvitation;

  const NewAccountPage({super.key, required this.needsInvitation});

  @override
  State<NewAccountPage> createState() => _NewAccountPageState();
}

/// @agent claude-opus-5-6
class _NewAccountPageState extends State<NewAccountPage> {
  final _nameController = TextEditingController(text: t.deviceNameDefault);
  final _invitationController = TextEditingController();
  AccountSecret? _secret;

  bool get _isFormValid =>
      requiredString(_nameController.text.trim()) == null &&
      (!widget.needsInvitation ||
          requiredString(_invitationController.text.trim()) == null);

  void _refresh() => setState(() {});

  Future<void> _next() async {
    final secret =
        _secret ??= await context.read<AccountProvider>().newSecret();
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => WordsPage(
        secret: secret,
        deviceName: _nameController.text.trim(),
        invitation:
            widget.needsInvitation ? _invitationController.text.trim() : null,
      ),
    ));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _invitationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ModelForm(
      title: t.createAccount,
      avatar: Symbols.person_add_rounded,
      submitButtonLabel: t.next,
      submitButtonKey: const ValueKey('newAccountNext'),
      isFormValid: _isFormValid,
      saveChanges: _next,
      closeAll: () => Navigator.of(context, rootNavigator: true).pop(),
      fields: [
        FormTextField(
          controller: _nameController,
          label: t.deviceName,
          fieldKey: const ValueKey('deviceName'),
          onChanged: _refresh,
          inputType: TextInputType.text,
          regexFormatter: RegexPatterns.deviceName,
        ),
        if (widget.needsInvitation)
          FormTextField(
            controller: _invitationController,
            label: t.invitation,
            fieldKey: const ValueKey('invitation'),
            onChanged: _refresh,
            inputType: TextInputType.text,
            sensitive: true,
          ),
      ],
    );
  }
}
