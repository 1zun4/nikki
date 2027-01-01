import 'package:flutter/material.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/household/handed_over.dart';
import 'package:mona/ui/views/household/person_name_field.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class NewPersonPage extends StatefulWidget {
  const NewPersonPage({super.key});

  @override
  State<NewPersonPage> createState() => _NewPersonPageState();
}

/// @agent claude-opus-5-6
class _NewPersonPageState extends State<NewPersonPage> {
  final _name = TextEditingController();
  final Map<int, MedicationSchedule> _schedules = {};
  Set<int>? _supplies = const {};
  bool _isSaving = false;

  void _toggle(MedicationSchedule schedule) => setState(() {
        if (_schedules.remove(schedule.id) == null) {
          _schedules[schedule.id] = schedule;
        }
        _supplies = _schedules.isEmpty ? const {} : null;
      });

  Future<void> _save(Household household) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await household.add(
        _name.text.trim(),
        schedules: _schedules.keys.toSet(),
        supplies: _supplies!,
      );
    } catch (_) {
      if (mounted) setState(() => _isSaving = false);
      rethrow;
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final household = context.watch<Household>();
    return ModelForm(
      title: t.addPerson,
      submitButtonLabel: t.add,
      submitButtonKey: const ValueKey('savePerson'),
      isFormValid: !_isSaving &&
          _supplies != null &&
          _name.text.trim().isNotEmpty &&
          !isNameTaken(household, _name.text),
      saveChanges: () => _save(household),
      fields: [
        PersonNameField(
          controller: _name,
          onChanged: () => setState(() {}),
        ),
        FormInfoText(infoText: t.newPersonHint),
        for (final diary in household.diaries)
          if (diary.schedules.schedules case final schedules
              when schedules.isNotEmpty)
            TitledCard(
              title: household.hasOthers
                  ? t.schedulesOf(
                      name: household.personOf(diary.person)!.localizedName)
                  : t.theirSchedules,
              children: [
                for (final schedule in schedules)
                  Material(
                    type: MaterialType.transparency,
                    child: CheckboxListTile(
                      key: ValueKey('handSchedule_${schedule.id}'),
                      contentPadding: const EdgeInsets.only(left: 16, right: 4),
                      title: Text(schedule.name),
                      subtitle: Text(
                        diary.states.regimenOf(schedule).localizedSummary,
                      ),
                      value: _schedules.containsKey(schedule.id),
                      onChanged: (_) => _toggle(schedule),
                    ),
                  ),
              ],
            ),
        HandedOverCard(
          schedules: _schedules.values.toList(),
          onChanged: (supplies) => setState(() => _supplies = supplies),
        ),
      ],
    );
  }
}
