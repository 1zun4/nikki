import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/symptom.dart';
import 'package:mona/data/model/symptom_check.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/helpers/symptom_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/symptom_impact_icon.dart';
import 'package:mona/ui/widgets/days_picker.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class EditSymptomPage extends StatefulWidget {
  final Symptom? symptom;
  final SymptomCheck? check;

  const EditSymptomPage({super.key, this.symptom, this.check});

  @override
  State<EditSymptomPage> createState() => _EditSymptomPageState();
}

/// @agent claude-opus-5-6
class _EditSymptomPageState extends State<EditSymptomPage> {
  late final Symptom? _before = widget.symptom;
  late final _ownWords = TextEditingController(
    text: _before?.word == null ? _before?.name ?? '' : '',
  );
  late final _note = TextEditingController(text: _before?.note ?? '');
  late SymptomWord? _word = _before?.word;
  late Set<Date> _days = {...?_before?.days};
  late bool _beganEarlier = _before?.beganEarlier ?? false;
  late SymptomImpact? _impact = _before?.impact;
  late String? _compound = _before?.compound;
  bool _isSaving = false;

  @override
  void dispose() {
    _ownWords.dispose();
    _note.dispose();
    super.dispose();
  }

  String get _name {
    if (_word case final word?) return word.name;
    final text = _ownWords.text;
    return text == _before?.name ? text : symptomNameFrom(text);
  }

  String? get _enteredNote {
    final text = _note.text;
    if (text == (_before?.note ?? '')) return _before?.note;
    return text.trim().isEmpty ? null : text.trim();
  }

  bool get _isValid =>
      _name.isNotEmpty &&
      (_days.isNotEmpty || (_before?.days.isEmpty ?? false));

  Future<void> _write(
    Future<void> Function(SymptomProvider symptoms) write,
  ) async {
    if (_isSaving) return;
    _isSaving = true;
    try {
      await write(context.read<SymptomProvider>());
    } catch (_) {
      _isSaving = false;
      rethrow;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _save() => _write((symptoms) async {
        final entered = Symptom(
          id: _before?.id,
          name: _name,
          days: _days,
          beganEarlier: _beganEarlier,
          impact: _impact,
          note: _enteredNote,
          compound: _compound,
          checkId: _before?.checkId ?? widget.check?.id,
          enteredAt: _before?.enteredAt,
        );
        if (_before == null) {
          await symptoms.add(entered, check: widget.check);
        } else if (entered != _before) {
          await symptoms.update(entered);
        }
      });

  Future<void> _delete() async {
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deleteSymptom,
    );
    if (confirmed != true || !mounted) return;
    await _write((symptoms) => symptoms.delete(_before!));
  }

  List<String> _compounds(PreferencesService preferences) => {
        for (final schedule
            in context.watch<MedicationScheduleProvider>().schedules)
          schedule.molecule.normalizedName,
        for (final intake in context.watch<MedicationIntakeProvider>().intakes)
          if (_days.contains(intake.takenLocalDate))
            intake.molecule.normalizedName,
        if (_compound case final compound?) compound,
      }.toList()
        ..sort((a, b) => preferences
            .compoundNameOf(a)
            .compareTo(preferences.compoundNameOf(b)));

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    final today = context.watch<TodayProvider>().today;
    final compounds = _compounds(preferences);
    final check = widget.check;

    return ModelForm(
      title: _before == null ? t.addSymptom : t.editSymptom,
      isFormValid: _isValid,
      saveChanges: _save,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('saveSymptom'),
      deleteButtonKey: const ValueKey('deleteSymptom'),
      onDelete: _before == null ? null : _delete,
      fields: [
        _Title(t.symptomName),
        Wrap(
          spacing: 8,
          children: [
            for (final word in SymptomWord.values)
              ChoiceChip(
                key: ValueKey('word_${word.name}'),
                label: Text(word.localizedName),
                selected: _word == word,
                onSelected: (selected) => setState(() {
                  _word = selected ? word : null;
                  _ownWords.clear();
                }),
              ),
          ],
        ),
        FormTextField(
          controller: _ownWords,
          label: t.symptomOwnWords,
          fieldKey: const ValueKey('symptomOwnWords'),
          inputType: TextInputType.text,
          onChanged: () => setState(() => _word = null),
        ),
        _Title(t.symptomDays),
        if (check != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: contentInset),
            child: Text(context.localizedPeriod(check.firstDay, check.lastDay)),
          ),
        DaysPicker(
          days: _days,
          lastDay: today,
          onChanged: (days) => setState(() => _days = days),
        ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(vertical: 8),
          children: [
            SwitchTile(
              key: const ValueKey('beganEarlier'),
              title: t.beganEarlier,
              subtitle: t.beganEarlierHint,
              value: _beganEarlier,
              onChanged: (value) => setState(() => _beganEarlier = value),
            ),
          ],
        ),
        _Title(t.symptomImpact),
        Wrap(
          spacing: 8,
          children: [
            for (final impact in SymptomImpact.values)
              ChoiceChip(
                key: ValueKey('impact_${impact.name}'),
                avatar: Icon(impact.icon),
                showCheckmark: false,
                label: Text(impact.localizedName),
                selected: _impact == impact,
                onSelected: (selected) =>
                    setState(() => _impact = selected ? impact : null),
              ),
          ],
        ),
        if (compounds.length > 1 || _compound != null) ...[
          const SizedBox(height: 8),
          FormDropdownField<String?>(
            key: const ValueKey('suspectedCompound'),
            label: t.suspectedCompound,
            value: _compound,
            items: [
              DropdownMenuItem(child: Text(t.notSure)),
              for (final compound in compounds)
                DropdownMenuItem(
                  value: compound,
                  child: Text(
                    preferences.compoundNameOf(compound),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (compound) => setState(() => _compound = compound),
          ),
          FormInfoText(infoText: ' ${t.suspectedCompoundHint}'),
        ],
        FormTextField(
          controller: _note,
          label: t.notes,
          fieldKey: const ValueKey('symptomNote'),
          inputType: TextInputType.multiline,
          multiline: true,
          onChanged: () {},
        ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _Title extends StatelessWidget {
  final String text;

  const _Title(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(contentInset, 16, contentInset, 4),
        child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleSmall),
        ),
      );
}
