import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/household/handed_over.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class HandOverPage extends StatefulWidget {
  final MedicationSchedule schedule;
  final int from;

  const HandOverPage({super.key, required this.schedule, required this.from});

  @override
  State<HandOverPage> createState() => _HandOverPageState();
}

/// @agent claude-opus-5-6
class _HandOverPageState extends State<HandOverPage> {
  Set<int>? _supplies;
  int? _to;
  bool _isSaving = false;

  Future<void> _handOver(Household household, Person to) async {
    if (_isSaving) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSaving = true);
    try {
      await household.handOver({widget.schedule.id}, _supplies!, to: to.id);
    } catch (_) {
      if (mounted) setState(() => _isSaving = false);
      rethrow;
    }
    if (mounted) navigator.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          t.handedOver(name: widget.schedule.name, person: to.localizedName),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final household = context.watch<Household>();
    final others = [
      for (final person in household.present)
        if (person.id != widget.from) person,
    ];
    final to = others.where((it) => it.id == _to).firstOrNull ??
        (_to == null && others.length == 1 ? others.single : null);
    return PopScope(
      canPop: !_isSaving,
      child: ModelForm(
        title: t.handOver,
        submitButtonLabel: t.handOver,
        submitButtonKey: const ValueKey('confirmHandOver'),
        isFormValid: !_isSaving && to != null && _supplies != null,
        saveChanges: () => _handOver(household, to!),
        fields: [
          TitledCard(
            title: t.handOverTo(name: widget.schedule.name),
            children: [
              for (final person in others)
                Material(
                  type: MaterialType.transparency,
                  child: ListTile(
                    key: ValueKey('handTo_${person.id}'),
                    leading: Icon(person == to
                        ? Symbols.radio_button_checked_rounded
                        : Symbols.radio_button_unchecked_rounded),
                    title: Text(person.localizedName),
                    selected: person == to,
                    onTap: () => setState(() => _to = person.id),
                  ),
                ),
            ],
          ),
          HandedOverCard(
            schedules: [widget.schedule],
            onChanged: (supplies) => setState(() => _supplies = supplies),
          ),
        ],
      ),
    );
  }
}
