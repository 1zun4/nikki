import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/ester.dart';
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
  final Ester? ester;

  const HalfLifePage({super.key, required this.molecule, this.ester});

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
    final compound =
        context.read<PreferencesService>().compoundFor(widget.molecule);
    _typed = switch (widget.ester) {
      final ester? => compound?.halfLivesOfEsters[ester],
      null => compound?.halfLifeHours,
    };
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
    await context.read<PreferencesService>().setHalfLife(
          widget.molecule,
          delete ? null : _controller.hours,
          ester: widget.ester,
        );
    if (mounted) Navigator.of(context).pop();
  }

  String get _name => widget.molecule.localizedNameWithEster(widget.ester);

  @override
  Widget build(BuildContext context) => ModelForm(
        title: _name,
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
          Text([
            t.halfLifeHint,
            if (widget.ester != null)
              t.halfLifeForEster(compound: _name)
            else if (context
                .read<PreferencesService>()
                .compoundOf(widget.molecule)
                .hasEsters)
              t.halfLifeForEsters,
            t.halfLifeForEverybody,
          ].join(' ')),
        ],
      );
}
