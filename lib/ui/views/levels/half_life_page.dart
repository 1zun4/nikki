import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/half_life.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/levels/half_life_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class HalfLifePage extends StatefulWidget {
  final Molecule molecule;

  const HalfLifePage({super.key, required this.molecule});

  @override
  State<HalfLifePage> createState() => _HalfLifePageState();
}

/// @agent claude-opus-5-6
class _HalfLifePageState extends State<HalfLifePage> {
  late final Decimal? _typed;
  late final HoursController _controller;

  @override
  void initState() {
    super.initState();
    _typed = context
        .read<PreferencesService>()
        .compoundFor(widget.molecule)
        ?.halfLifeHours;
    _controller = HoursController(
      text: _typed?.localizedInput ?? '',
      unit: _typed == null ? TimeUnit.days : TimeUnit.hours,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save({bool delete = false}) async {
    await context
        .read<PreferencesService>()
        .setHalfLife(widget.molecule, delete ? null : _controller.hours);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => ModelForm(
        title: widget.molecule.localizedName,
        submitButtonLabel: t.save,
        submitButtonKey: const ValueKey('saveHalfLife'),
        deleteButtonKey: const ValueKey('deleteHalfLife'),
        isFormValid: _controller.hours != null,
        saveChanges: _save,
        onDelete: _typed == null ? null : () => _save(delete: true),
        fields: [
          HoursField(
            controller: _controller,
            label: t.halfLife,
            name: 'halfLife',
            onChanged: () => setState(() {}),
          ),
          Text('${t.halfLifeHint} ${t.halfLifeForEverybody}'),
        ],
      );
}
