import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/time_list_card.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';

/// @agent claude-opus-5-6
class DoseListCard extends StatelessWidget {
  final List<TimedDose> doses;
  final MedicationSchedule schedule;
  final DoseUnit? unit;
  final bool hasAmounts;
  final ValueChanged<List<TimedDose>> onChanged;
  final List<Widget> trailingChildren;

  const DoseListCard({
    super.key,
    required this.doses,
    required this.schedule,
    required this.unit,
    required this.hasAmounts,
    required this.onChanged,
    this.trailingChildren = const [],
  });

  void _replace(TimedDose? before, TimedDose? after) => onChanged(
        [
          for (final dose in doses)
            if (dose != before) dose,
          if (after != null) after,
        ].byTime,
      );

  bool _isTaken(TimeOfDay time, {TimedDose? except}) =>
      doses.any((dose) => dose != except && dose.time == time);

  Future<void> _add(BuildContext context) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null || !context.mounted) return;
    _isTaken(time)
        ? showTimeTaken(context)
        : _replace(null, TimedDose(time: time));
  }

  Future<TimedDose?> _pickTime(BuildContext context, TimedDose dose) async {
    final time = await showTimePicker(context: context, initialTime: dose.time);
    if (time == null) return null;
    if (!_isTaken(time, except: dose)) return dose.copyWith(time: time);
    if (context.mounted) showTimeTaken(context);
    return null;
  }

  Future<void> _edit(BuildContext context, TimedDose dose) async {
    final edited = hasAmounts
        ? await showDialog<TimedDose>(
            context: context,
            builder: (_) => _DoseDialog(
              dose: dose,
              schedule: schedule,
              unit: unit,
              isTaken: (time) => _isTaken(time, except: dose),
            ),
          )
        : await _pickTime(context, dose);
    if (edited != null) _replace(dose, edited);
  }

  String? _detail(TimedDose dose) {
    if (!hasAmounts) return null;
    final own = dose.due(schedule.dose, null);
    return [
      schedule.molecule
          .localizedAmount(own.dose, schedule.dosingBasis, unit: unit),
      if (dose.draw case final draw?) t.drawAmount(draw: draw),
    ].join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    return TimeListCard(
      times: [for (final dose in doses) dose.time],
      details: [for (final dose in doses) _detail(dose)],
      rowIcon: schedule.administrationRoute.icon,
      addLabel: t.addIntakeTime,
      addTileKey: const ValueKey('addDoseTile'),
      onAdd: () => _add(context),
      onEdit: (index) => _edit(context, doses[index]),
      onDelete: (index) => _replace(doses[index], null),
      trailingChildren: trailingChildren,
    );
  }
}

/// @agent claude-opus-5-6
class _DoseDialog extends StatefulWidget {
  final TimedDose dose;
  final MedicationSchedule schedule;
  final DoseUnit? unit;
  final bool Function(TimeOfDay time) isTaken;

  const _DoseDialog({
    required this.dose,
    required this.schedule,
    required this.unit,
    required this.isTaken,
  });

  @override
  State<_DoseDialog> createState() => _DoseDialogState();
}

/// @agent claude-opus-5-6
class _DoseDialogState extends State<_DoseDialog> {
  late TimeOfDay _time = widget.dose.time;
  late final _amountController = TextEditingController(
    text: switch (widget.dose.dose) {
      final dose? => _schedule.molecule.localizedAmountNumber(
          dose,
          _schedule.dosingBasis,
          unit: widget.unit,
        ),
      null => '',
    },
  );
  late final _drawController =
      TextEditingController(text: widget.dose.draw ?? '');

  MedicationSchedule get _schedule => widget.schedule;

  String? get _amountError => strictlyPositiveDecimal(_amountController.text);

  bool get _isTimeTaken => widget.isTaken(_time);

  Future<void> _pickTime() async {
    final time = await showTimePicker(context: context, initialTime: _time);
    if (time != null) setState(() => _time = time);
  }

  void _submit() {
    final amount = _amountController.text.toDecimalOrNull;
    final draw = _drawController.text.trim();
    Navigator.of(context).pop(TimedDose(
      time: _time,
      dose: amount == null
          ? null
          : _schedule.molecule.toStoredAmount(
              amount,
              _schedule.dosingBasis,
              unit: widget.unit,
            ),
      draw: amount == null || draw.isEmpty ? null : draw,
    ));
  }

  @override
  void dispose() {
    _amountController.dispose();
    _drawController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return AlertDialog(
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TappableListTile(
            title: _time.format(context),
            leading: const Icon(Symbols.schedule_rounded),
            trailing: const Icon(Symbols.edit_rounded),
            onTap: _pickTime,
          ),
          if (_isTimeTaken) Text(t.timeTaken, style: TextStyle(color: error)),
          FormTextField(
            controller: _amountController,
            label: t.amount,
            fieldKey: const ValueKey('doseAmount'),
            suffixText: _schedule.molecule.localizedDisplayUnit(
              _schedule.dosingBasis,
              unit: widget.unit,
            ),
            errorText: _amountError,
            onChanged: () => setState(() {}),
            inputType: const TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
          ),
          Text(t.emptyMeansAmount(
            amount: _schedule.molecule.localizedAmount(
              _schedule.dose,
              _schedule.dosingBasis,
              unit: widget.unit,
            ),
          )),
          if (_schedule.administrationRoute == AdministrationRoute.injection &&
              _amountController.text.isNotEmpty)
            FormTextField(
              controller: _drawController,
              label: t.draw,
              onChanged: () => setState(() {}),
              inputType: TextInputType.text,
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        TextButton(
          key: const ValueKey('doseDialogOk'),
          onPressed: _amountError != null || _isTimeTaken ? null : _submit,
          child: Text(t.ok),
        ),
      ],
    );
  }
}
