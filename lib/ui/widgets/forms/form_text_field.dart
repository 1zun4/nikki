// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

/// @agent claude-opus-5-6
class FormTextField extends StatelessWidget {
  final TextEditingController controller;
  final TextInputType inputType;
  final VoidCallback onChanged;
  final bool readonly;
  final bool multiline;
  final bool sensitive;
  final bool obscure;
  final String label;
  final String? helperText;
  final String? suffixText;
  final Widget? suffixIcon;
  final String? errorText;
  final String? regexFormatter;
  final Iterable<String> autofillHints;
  final TextInputAction? textInputAction;

  /// Key applied to the inner [TextField] (not the outer widget), so e2e tests
  /// can target the input without depending on its (localized) label.
  final Key? fieldKey;

  const FormTextField({
    super.key,
    required this.controller,
    required this.inputType,
    required this.onChanged,
    required this.label,
    this.helperText,
    this.suffixText,
    this.suffixIcon,
    this.errorText,
    this.regexFormatter,
    this.autofillHints = const [],
    this.textInputAction,
    this.readonly = false,
    this.multiline = false,
    this.sensitive = false,
    this.obscure = false,
    this.fieldKey,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextField(
        key: fieldKey,
        controller: controller,
        textInputAction: textInputAction,
        keyboardType: multiline ? TextInputType.multiline : inputType,
        inputFormatters: regexFormatter != null
            ? <TextInputFormatter>[
                FilteringTextInputFormatter.allow(
                  RegExp(regexFormatter!),
                )
              ]
            : null,
        decoration: InputDecoration(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(24)),
          ),
          labelText: label,
          helperText: helperText,
          helperMaxLines: 3,
          suffixText: suffixText,
          errorText: errorText,
          errorMaxLines: 10,
          suffixIcon:
              errorText != null ? Icon(Symbols.error_rounded) : suffixIcon,
        ),
        onChanged: (value) => onChanged(),
        readOnly: readonly,
        obscureText: obscure,
        autofillHints: autofillHints,
        autocorrect: !sensitive,
        enableSuggestions: !sensitive,
        enableIMEPersonalizedLearning: !sensitive,
        maxLines: multiline ? null : 1,
        minLines: multiline ? 3 : null,
      ),
    );
  }
}
