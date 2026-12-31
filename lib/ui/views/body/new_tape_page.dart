import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_date_field.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
class NewTapePage extends StatefulWidget {
  final Date? initialDate;
  final Map<MeasurementKind, double>? initialValuesCm;

  const NewTapePage({
    super.key,
    this.initialDate,
    this.initialValuesCm,
  });

  @override
  State<NewTapePage> createState() => _NewTapePageState();
}

/// @agent gemini-4-neon
class _NewTapePageState extends State<NewTapePage> {
  late Date _date;
  late final LengthUnit _lengthUnit;
  late final Map<MeasurementKind, TextEditingController> _controllers;

  bool get _isEditing => widget.initialDate != null;

  @override
  void initState() {
    super.initState();
    final now = clock.now();
    _date = widget.initialDate ??
        Date(year: now.year, month: now.month, day: now.day);
    _lengthUnit = context.read<PreferencesService>().lengthUnit;
    _controllers = {
      for (final kind in MeasurementKind.tapeKinds)
        kind: TextEditingController(
          text: switch (widget.initialValuesCm?[kind]) {
            final cm? => _formatInput(_lengthUnit.fromCm(cm)),
            null => '',
          },
        ),
    };
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _formatInput(double value) {
    final rounded = (value * 10).round() / 10;
    if ((rounded - rounded.roundToDouble()).abs() < 1e-9) {
      return rounded.round().toString();
    }
    return rounded.toStringAsFixed(1);
  }

  double? _parse(MeasurementKind kind) {
    final raw = _controllers[kind]!.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    final parsed = double.tryParse(raw);
    if (parsed == null || !parsed.isFinite || parsed <= 0) return double.nan;
    return parsed;
  }

  String? _error(MeasurementKind kind) {
    final v = _parse(kind);
    if (v == null) return null;
    if (v.isNaN) return t.bodyInvalidNumber;
    return null;
  }

  bool get _hasAny => _controllers.values.any((c) => c.text.trim().isNotEmpty);

  bool get _isValid =>
      _hasAny &&
      MeasurementKind.tapeKinds.every((kind) => _error(kind) == null);

  void _refresh() => setState(() {});

  Future<void> _save() async {
    final provider = context.read<MeasurementProvider>();
    final time = DateTime(_date.year, _date.month, _date.day, 12, 0);
    final items = <Measurement>[];
    for (final kind in MeasurementKind.tapeKinds) {
      final v = _parse(kind);
      if (v != null && !v.isNaN) {
        items.add(Measurement(
          time: time,
          kind: kind,
          value: v,
          unit: _lengthUnit.symbol,
        ));
      }
    }
    if (_isEditing) {
      if (widget.initialDate != _date) {
        await provider.deleteByDayAndKinds(
            widget.initialDate!, MeasurementKind.tapeKinds);
      }
      await provider.replaceTapeForDay(_date, items);
    } else {
      await provider.addAll(items);
    }
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    if (widget.initialDate == null) return;
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.bodyDeleteMeasurement,
      content: t.bodyDeleteMeasurementConfirm,
    );
    if (confirmed != true || !mounted) return;
    await context
        .read<MeasurementProvider>()
        .deleteByDayAndKinds(widget.initialDate!, MeasurementKind.tapeKinds);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final suffix = _lengthUnit.localizedName;
    return ModelForm(
      title: _isEditing ? t.bodyEditTape : t.bodyAddTape,
      avatar: Symbols.straighten_rounded,
      submitButtonLabel: _isEditing ? t.save : t.add,
      submitButtonKey: const ValueKey('saveTapeButton'),
      deleteButtonKey: const ValueKey('deleteTapeButton'),
      onDelete: _isEditing ? _delete : null,
      isFormValid: _isValid,
      saveChanges: _save,
      fields: [
        FormDateField(
          date: _date,
          label: t.date,
          onChanged: (d) => setState(() => _date = d),
        ),
        for (final kind in MeasurementKind.tapeKinds) ...[
          FormTextField(
            fieldKey: ValueKey('tapeField_${kind.dbName}'),
            controller: _controllers[kind]!,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: _refresh,
            label: kind.localizedName,
            suffixText: suffix,
            errorText: _error(kind),
          ),
          if (kind.landmarkHint case final hint?)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FormInfoText(infoText: ' $hint'),
            ),
        ],
      ],
    );
  }
}
