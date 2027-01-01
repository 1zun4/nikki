// SPDX-FileCopyrightText: 2026 Thomas "Seremptos"
// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Frozzie "Frozzie89"
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/dead_space.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/supply_item_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/supplies/strength_change.dart';
import 'package:mona/ui/views/supplies/vial_page.dart';
import 'package:mona/ui/widgets/about_compound_tile.dart';
import 'package:mona/ui/widgets/count_entry_tile.dart';
import 'package:mona/ui/widgets/dead_space_picker.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/draw_card.dart';
import 'package:mona/ui/widgets/forms/form_datetime_field.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/injection_type_picker.dart';
import 'package:mona/ui/widgets/intake_supply_picker.dart';
import 'package:mona/ui/widgets/placement_picker.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/wasted_amount_tile.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:provider/provider.dart';
import 'package:rational/rational.dart';

class EditIntakePage extends StatefulWidget {
  final MedicationIntake intake;

  const EditIntakePage(this.intake, {super.key});

  @override
  State<EditIntakePage> createState() => _EditIntakePageState();
}

/// @agent claude-opus-5-6
class _EditIntakePageState extends State<EditIntakePage> {
  late DateTime _takenDate;
  bool _takenDateChanged = false;
  late TextEditingController _takenDoseController;
  late final DoseUnit? _displayUnit;
  late Decimal _takenDose;
  late Decimal _wastedAmount;
  Measure _wastedIn = Measure.milliliters;
  DeadSpace? _deadSpace;
  List<Placement> _selectedPlacements = [];
  bool _hasInitializedSide = false;
  SupplyItem? _selectedSupplyItem;
  List<ConsumableSupplyItem> _selectedConsumables = [];
  bool _hasInitializedSupplyItem = false;
  late TextEditingController _notesController;
  InjectionType? _injectionType;
  bool? _extraDoseCounts;
  bool _endsSplit = false;
  bool _isSaving = false;
  SyringeSize? _syringe;
  bool _hasChosenSyringe = false;

  VialHistory? _mainIn(SupplyItemProvider supplies) =>
      switch (_selectedSupplyItem) {
        MedicationSupplyItem(:final id) => supplies.historyOf(id),
        _ => null,
      };

  Measure _measureIn(SupplyItemProvider supplies) =>
      _mainIn(supplies)?.measure ??
      supplies.measureOfDeletedVial(widget.intake.id) ??
      Measure.milliliters;

  bool _hasSyringe(SupplyItemProvider supplies) =>
      _isInjection &&
      _measureIn(supplies) == Measure.milliliters &&
      _mainIn(supplies)?.pen == null;

  Decimal _wasted(SupplyItemProvider supplies) =>
      _wastedIn == _measureIn(supplies) ? _wastedAmount : Decimal.zero;

  Decimal _lost(SupplyItemProvider supplies) =>
      _wasted(supplies) +
      (_hasSyringe(supplies)
              ? _deadSpace?.value ?? Decimal.zero
              : Decimal.zero) *
          microlitersToMilliliters;

  DateTime get _takenAt => _takenDateChanged
      ? _takenDate
      : widget.intake.takenDateTime ?? _takenDate;

  SyringeSize? _syringeOf(SupplyItemProvider supplies, int vialId) =>
      !_hasSyringe(supplies)
          ? null
          : _hasChosenSyringe
              ? _syringe
              : context
                      .readOrNull<ScheduleStateProvider>()
                      ?.syringeOf(widget.intake.id) ??
                  supplies.historyOf(vialId)?.vial?.syringe;

  List<(MedicationSupplyItem, VialDose)> _otherVials(
          SupplyItemProvider supplies) =>
      [
        if (_keepsOtherVials(supplies))
          for (final (item, step) in supplies.vialsOfDose(widget.intake.id))
            if (step.dose!.id != widget.intake.id &&
                item.id != _selectedSupplyItem?.id)
              (item, step.dose!),
      ];

  List<IntakeSupply> _deletedVials(SupplyItemProvider supplies) =>
      _keepsOtherVials(supplies)
          ? supplies.deletedVialsOfDose(widget.intake.id)
          : const [];

  bool _keepsOtherVials(SupplyItemProvider supplies) =>
      !_endsSplit &&
      (_selectedSupplyItem is MedicationSupplyItem ||
          supplies.getItemById(widget.intake.medicationSupplyItemId) == null);

  Decimal _fromMain(SupplyItemProvider supplies) => [
        for (final (_, dose) in _otherVials(supplies)) dose.amount,
        for (final part in _deletedVials(supplies)) part.amount,
      ].fold(_takenDose, (left, amount) => left - amount);

  Map<int, VialDose> _dosesAfter(SupplyItemProvider supplies) {
    final time = _takenAt.toUtc();
    final isSameTime =
        widget.intake.takenDateTime?.isAtSameMomentAs(time) ?? false;
    VialDose dose(int vialId, int id, Decimal amount, {Decimal? lost}) =>
        VialDose(
          id: id,
          intakeId: widget.intake.id,
          time: time,
          amount: amount,
          lost: lost,
          strength: isSameTime
              ? supplies
                  .historyOf(vialId)
                  ?.stepOf(widget.intake.id)
                  ?.dose
                  ?.strength
              : null,
        );
    return {
      if (_selectedSupplyItem case MedicationSupplyItem(:final id))
        id: dose(id, widget.intake.id, _fromMain(supplies),
            lost: _lost(supplies)),
      for (final (item, part) in _otherVials(supplies))
        item.id: dose(item.id, part.id, part.amount),
    };
  }

  Future<bool> _confirms(
    SupplyItemProvider supplies,
    Map<int, VialDose> doses,
  ) =>
      confirmStrengthChange(context, [
        for (final id in {
          for (final (item, _) in supplies.vialsOfDose(widget.intake.id))
            item.id,
          ...doses.keys,
        })
          if (supplies.historyOf(id) case final history?)
            (
              before: history,
              after: history.withDose(widget.intake.id, doses[id]),
            ),
      ]);

  Widget _drawCard(SupplyItemProvider supplies, MedicationSupplyItem vial) {
    final syringe = _syringeOf(supplies, vial.id);
    final deleted = _deletedVials(supplies);
    final others = [
      for (final (item, dose) in _otherVials(supplies))
        (
          item.name,
          supplies
              .contentsAt(item, _takenAt, withoutIntake: widget.intake.id)
              .withAmount(dose.amount),
        ),
      for (final part in deleted)
        (
          t.deletedVial,
          VialContents.ofStrength(
              part.amount, part.strength?.toRational() ?? Rational.zero,
              count: (measure: part.measure, volume: null)),
        ),
    ];
    final fromMain = _fromMain(supplies);
    final contents =
        supplies.contentsAt(vial, _takenAt, withoutIntake: widget.intake.id);
    return DrawCard(
      molecule: vial.molecule,
      unit: _displayUnit,
      draw: switch (others) {
        [] =>
          contents.draw(_takenDose, lost: _lost(supplies), syringe: syringe),
        [(_, final first)] when fromMain > Decimal.zero => SplitDraw(
            _takenDose,
            first: first,
            second: contents,
            lost: _lost(supplies),
            syringe: syringe,
          ).draw,
        _ => null,
      },
      syringe: syringe,
      hasSyringe: _hasSyringe(supplies),
      onSyringeChanged: (size) => setState(() {
        _syringe = size;
        _hasChosenSyringe = true;
      }),
      sources: [
        if (others.isNotEmpty) ...[
          for (final (name, contents) in others)
            (
              name: name,
              amount: contents.amount,
              draw: contents.draw(contents.amount),
            ),
          if (fromMain > Decimal.zero)
            (
              name: vial.name,
              amount: fromMain,
              draw: contents.draw(fromMain, lost: _lost(supplies)),
            ),
        ],
      ],
      parts: partsOfDose([
        if (deleted.isEmpty) ...[
          if (fromMain > Decimal.zero)
            if (supplies.historyOf(vial.id) case final history?)
              (history, fromMain),
          for (final (item, dose) in _otherVials(supplies))
            if (supplies.historyOf(item.id) case final history?)
              (history, dose.amount),
        ],
      ]),
      actions: [
        if (others.isNotEmpty)
          TappableListTile(
            key: const ValueKey('onlyOneVial'),
            leading: const Icon(Symbols.close_rounded),
            title: t.onlyOneVial,
            onTap: () => setState(() => _endsSplit = true),
          )
        else if (contents.strength.value != null &&
            !contents.countsOnly(vial.molecule))
          CountEntryTile(contents: contents, onEntered: _onCountEntered),
      ],
    );
  }

  DoseRecord? get _extraDose {
    final intake = widget.intake;
    final scheduleId = intake.scheduleId;
    if (scheduleId == null) return null;
    final schedule = context
        .readOrNull<MedicationScheduleProvider>()
        ?.getScheduleById(scheduleId);
    final date = intake.scheduledDate ?? intake.takenLocalDate;
    if (schedule == null || date == null) return null;
    return context
        .historyOf(schedule)
        .between(date, date)
        .firstWhereOrNull((it) => it.isExtra && it.intake?.id == intake.id);
  }

  String? get _takenDoseError =>
      MedicationIntake.validateDose(_takenDoseController.text);

  bool get _isMeasured => widget.intake.takenDose > Decimal.zero;

  bool get _isFormValid =>
      !_isMeasured || _takenDoseError == null && _splitError == null;

  String? get _splitError =>
      _fromMain(context.read<SupplyItemProvider>()) < Decimal.zero
          ? t.splitTooSmall
          : null;

  bool get _isInjection =>
      widget.intake.administrationRoute == AdministrationRoute.injection;

  bool get _usesPlacements => widget.intake.administrationRoute.usesPlacements;

  void _editIntake(
    MedicationIntakeProvider medicationIntakeProvider,
    SupplyItemProvider supplyItemProvider,
    PreferencesService preferencesService,
    MedicationIntake intake,
  ) async {
    if (!_isFormValid || _isSaving) return;
    if (!mounted) return;
    if (!await _confirms(supplyItemProvider, _dosesAfter(supplyItemProvider)) ||
        !mounted ||
        _isSaving) {
      return;
    }
    setState(() => _isSaving = true);
    final states = context.readOrNull<ScheduleStateProvider>();

    String timezoneIdentifier = intake.takenTimeZone!;
    if (_takenDateChanged) {
      final TimezoneInfo timezone = await FlutterTimezone.getLocalTimezone();
      timezoneIdentifier = timezone.identifier;
    }

    final String? notes =
        _notesController.text.isEmpty ? null : _notesController.text;

    await MedicationIntakeManager(
            medicationIntakeProvider, supplyItemProvider, preferencesService)
        .editIntake(
      intake,
      takenDose: _takenDose,
      wastedAmount: intake.wastedAmount == null &&
              _wasted(supplyItemProvider) == Decimal.zero
          ? null
          : _wasted(supplyItemProvider),
      deadSpace: _hasSyringe(supplyItemProvider) ? _deadSpace : null,
      takenDateTime: _takenDate.toUtc(),
      takenTimeZone: timezoneIdentifier,
      placements: _selectedPlacements,
      medicationItem: _selectedSupplyItem is MedicationSupplyItem
          ? _selectedSupplyItem as MedicationSupplyItem
          : null,
      consumableItems: _selectedConsumables,
      injectionType: _injectionType,
      notes: notes,
      otherVials: _keepsOtherVials(supplyItemProvider) ? null : const {},
    );
    if (_hasChosenSyringe) await states?.setSyringe(intake.id, _syringe);
    if (_extraDoseCounts case final counts?) {
      await states?.setExtraDose(intake.id, counts: counts);
    }

    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.of(context).pop();
  }

  void _deleteIntake(
    MedicationIntakeProvider medicationIntakeProvider,
    SupplyItemProvider supplyItemProvider,
    PreferencesService preferencesService,
    MedicationIntake intake,
  ) async {
    if (!mounted || _isSaving) return;
    if (!await _confirms(supplyItemProvider, const {}) ||
        !mounted ||
        _isSaving) {
      return;
    }
    _isSaving = true;
    await MedicationIntakeManager(
            medicationIntakeProvider, supplyItemProvider, preferencesService)
        .deleteIntake(intake);
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.of(context).pop();
  }

  void _onPlacementChanged(List<Placement> placements) {
    setState(() {
      _selectedPlacements = placements;
    });
  }

  void _onTakenDateChanged(DateTime date) {
    setState(() {
      _takenDate = date;
      _takenDateChanged = true;
    });
  }

  void _onTakenDoseChanged() {
    final entered = _takenDoseController.text.toDecimalOrNull;

    if (entered != null) {
      setState(() {
        _takenDose = widget.intake.molecule.toStoredAmount(
          entered,
          widget.intake.dosingBasis,
          unit: _displayUnit,
        );
      });
    } else {
      setState(() {});
    }
  }

  void _onCountEntered(Decimal dose) => setState(() {
        _takenDose = dose;
        _takenDoseController.text = widget.intake.molecule
            .localizedAmountNumber(dose, widget.intake.dosingBasis,
                unit: _displayUnit);
      });

  void _onWastedAmountChanged(Decimal wastedAmount) {
    setState(() {
      _wastedAmount = wastedAmount;
      _wastedIn = _measureIn(context.read<SupplyItemProvider>());
    });
  }

  void _onDeadSpaceChanged(DeadSpace? deadSpace) {
    setState(() {
      _deadSpace = deadSpace;
    });
  }

  void _onConsumablesChanged(List<ConsumableSupplyItem> consumables) {
    setState(() {
      _selectedConsumables = consumables;
      _deadSpace = MedicationIntakeManager.updatedDeadSpaceWithConsumables(
          _deadSpace, consumables);
    });
  }

  void _onInjectionTypeChanged(InjectionType? type) {
    setState(() {
      _injectionType = type;
    });
  }

  void _refresh() => setState(() {});

  Future<bool?> confirmDeleteIntake(BuildContext context) {
    return Dialogs.confirmDeleteDialog(context: context, title: t.deleteIntake);
  }

  @override
  void initState() {
    super.initState();
    _displayUnit = widget.intake.molecule.displayDoseUnit();
    _takenDate = widget.intake.takenDateTime?.toLocal() ?? clock.now();
    _takenDose = widget.intake.takenDose;
    _wastedAmount = widget.intake.wastedAmount ?? Decimal.zero;
    _deadSpace = widget.intake.deadSpace;
    _injectionType = widget.intake.injectionType;
    _takenDoseController = TextEditingController(
      text: widget.intake.molecule.localizedAmountNumber(
        _takenDose,
        widget.intake.dosingBasis,
        unit: _displayUnit,
      ),
    );
    _notesController = TextEditingController(text: widget.intake.notes ?? '');
  }

  @override
  void dispose() {
    _takenDoseController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer3<MedicationIntakeProvider, SupplyItemProvider,
        PreferencesService>(
      builder: (context, medicationIntakeProvider, supplyItemProvider,
          preferencesService, child) {
        final bool isLoading =
            medicationIntakeProvider.isLoading || supplyItemProvider.isLoading;

        if (!isLoading && !_hasInitializedSide && _usesPlacements) {
          _selectedPlacements = widget.intake.placements;
          _hasInitializedSide = true;
        }

        if (!isLoading && !_hasInitializedSupplyItem) {
          _selectedSupplyItem = supplyItemProvider
              .getItemById(widget.intake.medicationSupplyItemId);
          _selectedConsumables = supplyItemProvider
              .getItemsByIds(widget.intake.consumableSupplyItemIds)
              .whereType<ConsumableSupplyItem>()
              .toList();
          _wastedIn = _measureIn(supplyItemProvider);
          _hasInitializedSupplyItem = true;
        }

        final supplyItemOptions = supplyItemProvider.getItemsForMedication(
          widget.intake.molecule,
          widget.intake.administrationRoute,
          widget.intake.ester,
        );

        final placementOptions = {
          ...preferencesService.placementsList,
          ...widget.intake.placements,
        }.toList();

        return ModelForm(
          title: t.editIntake,
          avatar: widget.intake.administrationRoute.icon,
          submitButtonLabel: t.save,
          submitButtonKey: const ValueKey('editIntakeSave'),
          deleteButtonKey: const ValueKey('editIntakeDelete'),
          isFormValid: _isFormValid,
          saveChanges: (!isLoading && _isFormValid)
              ? () => _editIntake(
                    medicationIntakeProvider,
                    supplyItemProvider,
                    preferencesService,
                    widget.intake,
                  )
              : () {},
          onDelete: () async {
            final confirmed = await confirmDeleteIntake(context);
            if (confirmed != true) return;
            _deleteIntake(
              medicationIntakeProvider,
              supplyItemProvider,
              preferencesService,
              widget.intake,
            );
          },
          fields: [
            FormDateTimeField(
              label: t.date,
              datetime: _takenDate,
              onChanged: _onTakenDateChanged,
            ),
            if (_extraDose case final dose?)
              M3ESegmentedColumn(
                padding: EdgeInsets.zero,
                margin: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  SwitchTile(
                    key: const ValueKey('extraDoseCounts'),
                    title: t.extraDoseCounts,
                    subtitle: t.extraDoseCountsHint,
                    value: _extraDoseCounts ?? dose.counts,
                    onChanged: (value) =>
                        setState(() => _extraDoseCounts = value),
                  ),
                ],
              ),
            if (_isMeasured)
              FormTextField(
                controller: _takenDoseController,
                label: t.takenAmount,
                onChanged: _onTakenDoseChanged,
                inputType: TextInputType.numberWithOptions(decimal: true),
                suffixText: widget.intake.molecule.localizedDisplayUnit(
                  widget.intake.dosingBasis,
                  unit: _displayUnit,
                ),
                errorText: _takenDoseError ?? _splitError,
                regexFormatter: RegexPatterns.floatNumber,
              ),
            if (supplyItemProvider.dosesToAnswer[widget.intake.id]
                case final vialId?)
              M3ESegmentedColumn(
                padding: EdgeInsets.zero,
                margin: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  TappableListTile(
                    key: const ValueKey('doseHasQuestion'),
                    leading: const Icon(Symbols.help_rounded),
                    title: t.doseHasQuestion,
                    subtitle: t.doseHasQuestionHint,
                    trailing: const Icon(Symbols.chevron_right_rounded),
                    onTap: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => VialPage(id: vialId),
                      ),
                    ),
                  ),
                ],
              ),
            if (_selectedSupplyItem case final MedicationSupplyItem supplyItem
                when _isInjection || _mainIn(supplyItemProvider) != null)
              _drawCard(supplyItemProvider, supplyItem)
            else if (_selectedSupplyItem
                case final MedicationSupplyItem supplyItem)
              FormInfoText(
                infoText: supplyItem.localizedSupplyAmount(_takenDose),
              ),
            FormSpacer(),
            if (_usesPlacements && placementOptions.isNotEmpty)
              PlacementPicker(
                options: placementOptions,
                selected: _selectedPlacements,
                onChanged: _onPlacementChanged,
              ),
            if (_isInjection)
              InjectionTypePicker(
                value: _injectionType,
                onChanged: _onInjectionTypeChanged,
              ),
            if (_isInjection ||
                (_usesPlacements && placementOptions.isNotEmpty))
              FormSpacer(),
            if (_isMeasured)
              IntakeSupplyPicker(
                medicationItem: _selectedSupplyItem is MedicationSupplyItem
                    ? _selectedSupplyItem as MedicationSupplyItem
                    : null,
                consumables: _selectedConsumables,
                medicationOptions: supplyItemOptions,
                consumableOptions: supplyItemProvider.consumableItems,
                molecule: widget.intake.molecule,
                schedule: switch (widget.intake.scheduleId) {
                  final id? => context
                      .read<MedicationScheduleProvider>()
                      .getScheduleById(id),
                  null => null,
                },
                inOtherUnit: supplyItemProvider.getItemsInOtherUnit(
                  widget.intake.molecule,
                  widget.intake.administrationRoute,
                  widget.intake.ester,
                ),
                onRemoveMedication: () =>
                    setState(() => _selectedSupplyItem = null),
                onRemoveConsumableAt: (index) => _onConsumablesChanged(
                    [..._selectedConsumables]..removeAt(index)),
                onAddMedication: (item) =>
                    setState(() => _selectedSupplyItem = item),
                onAddConsumable: (consumable) => _onConsumablesChanged(
                    [..._selectedConsumables, consumable]),
              ),
            FormSpacer(),
            if ((_isInjection || _mainIn(supplyItemProvider) != null) &&
                _isMeasured) ...[
              M3ESegmentedColumn(
                padding: EdgeInsets.zero,
                margin: EdgeInsets.symmetric(vertical: 8),
                children: [
                  if (_hasSyringe(supplyItemProvider))
                    DeadSpacePicker(
                      deadSpace: _deadSpace,
                      consumables: _selectedConsumables,
                      onChanged: _onDeadSpaceChanged,
                    ),
                  WastedAmountTile(
                    value: _wasted(supplyItemProvider),
                    measure: _measureIn(supplyItemProvider),
                    onChanged: _onWastedAmountChanged,
                  ),
                ],
              ),
              FormSpacer(),
            ],
            FormTextField(
              controller: _notesController,
              label: t.notes,
              fieldKey: const ValueKey('editIntakeNotes'),
              onChanged: _refresh,
              inputType: TextInputType.multiline,
              multiline: true,
            ),
            M3ESegmentedColumn(
              padding: EdgeInsets.zero,
              margin: const EdgeInsets.symmetric(vertical: 8),
              children: [AboutCompoundTile(widget.intake.molecule)],
            ),
          ],
        );
      },
    );
  }
}
