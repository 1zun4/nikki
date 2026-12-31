import 'package:flutter/material.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/server.dart';

/// @agent claude-opus-5-6
class ServerAddressDialog extends StatefulWidget {
  final Uri address;

  const ServerAddressDialog({super.key, required this.address});

  @override
  State<ServerAddressDialog> createState() => _ServerAddressDialogState();
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class _ServerAddressDialogState extends State<ServerAddressDialog> {
  late final _controller =
      TextEditingController(text: widget.address.toString());

  Uri? get _address => Server.addressIn(_controller.text);

  String? get _errorText {
    if (_address != null) return null;
    if (Server.hasNonAscii(_controller.text)) return t.serverAddressNoUmlauts;
    return t.serverAddressInvalid;
  }

  void _submit() {
    final address = _address;
    if (address != null) Navigator.of(context).pop(address);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(t.serverAddress),
      content: TextField(
        key: const ValueKey('serverAddressField'),
        controller: _controller,
        autofocus: true,
        autocorrect: false,
        keyboardType: TextInputType.url,
        decoration: InputDecoration(
          errorText: _errorText,
          errorMaxLines: 2,
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        TextButton(
          key: const ValueKey('serverAddressSave'),
          onPressed: _address == null ? null : _submit,
          child: Text(t.save),
        ),
      ],
    );
  }
}
