import 'package:flutter/material.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/services/vial_store.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
mixin Saving<T extends StatefulWidget> on State<T> {
  bool _isSaving = false;

  bool get isSaving => _isSaving;

  Future<bool> save(
    Future<VialProblem?> Function(VialStore store) change, {
    bool closes = true,
  }) async {
    if (_isSaving) return false;
    setState(() => _isSaving = true);
    VialProblem? problem;
    var isSaved = false;
    try {
      problem = await context.read<SupplyItemProvider>().changeVials(change);
      isSaved = problem == null;
    } finally {
      if (mounted && !(isSaved && closes)) setState(() => _isSaving = false);
    }
    if (!mounted) return isSaved;
    if (problem != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(problem.localizedText)));
    } else if (closes) {
      Navigator.of(context).pop();
    }
    return isSaved;
  }
}
