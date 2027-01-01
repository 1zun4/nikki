// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Alice Lorido "yakissa" <alice@lori.do>
// SPDX-FileContributor: Thomas "Seremptos"
// SPDX-FileContributor: Frozzie "Frozzie89"
// SPDX-FileContributor: Lesley Caramella "vani11agirl"
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dead_space.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/injection_type.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/placement.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/dose_history_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';
import 'package:mona/i18n/helpers/stock_l10n.dart';
import 'package:mona/i18n/helpers/supply_item_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/extensions/dose_state_look.dart';
import 'package:mona/ui/views/home/dose_answers.dart';
import 'package:mona/ui/views/supplies/strength_change.dart';
import 'package:mona/ui/widgets/about_compound_tile.dart';
import 'package:mona/ui/widgets/count_entry_tile.dart';
import 'package:mona/ui/widgets/dead_space_picker.dart';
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
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:mona/ui/widgets/wasted_amount_tile.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class TakeMedicationPage extends StatefulWidget {
  final MedicationSchedule schedule;
  final TimeOfDay? scheduledTime;
  final Date? scheduledDate;
  final DateTime? takenDateTime;
  final bool isExtra;
  final String? existingIntakeNotice;

  TakeMedicationPage(
    this.schedule, {
    this.scheduledTime,
    this.scheduledDate,
    this.takenDateTime,
    this.isExtra = false,
    this.existingIntakeNotice,
  });

  @override
  State<TakeMedicationPage> createState() => _TakeMedicationPageState();
}

/// @agent claude-opus-5-6
class _TakeMedicationPageState extends State<TakeMedicationPage> {
  late DateTime _takenDate;
  late TextEditingController _takenDoseController;
  late final DoseUnit? _displayUnit;
  late final Regimen _regimen;
  late DueDose _due;
  late Decimal _takenDose;
  bool _doseEdited = false;
  Decimal _wastedAmount = Decimal.zero;
  Measure _wastedIn = Measure.milliliters;
  List<Placement> _selectedPlacements = [];
  List<Placement> _orderedPlacements = [];
  List<Placement> _otherPlacements = [];
  Map<Placement, MedicationIntake> _lastIntakes = const {};
  bool _showsOtherPlacements = false;
  bool _hasInitializedSide = false;
  SupplyItem? _selectedSupplyItem;
  List<ConsumableSupplyItem> _selectedConsumables = [];
  bool _hasInitializedSupplyItem = false;
  DeadSpace? _deadSpace;
  late TextEditingController _notesController;
  bool _isTaken = false;
  InjectionType? _injectionType;
  bool _hasInitializedInjectionType = false;
  late bool _fillsDose = !widget.isExtra;
  bool _extraDoseCounts = false;
  int? _secondVialId;
  SyringeSize? _syringe;
  bool _hasChosenSyringe = false;

  bool get _hasSlot => widget.scheduledDate != null;

  bool get _isAsNeeded => widget.schedule.scheduling is AsNeededSchedule;

  DoseRecord? get _plannedDose => _hasSlot
      ? context
          .historyOf(widget.schedule)
          .doseAt(widget.scheduledDate!, widget.scheduledTime)
      : context.historyOf(widget.schedule).doseFor(_takenDate);

  bool get _isExtraDose =>
      !_hasSlot && !_isAsNeeded && !(_fillsDose && _plannedDose != null);

  String? get _takenDoseError =>
      MedicationIntake.validateDose(_takenDoseController.text);

  bool get _isMeasured =>
      !_regimen.ruleOn(widget.scheduledDate ?? _takenDate.toDate).reminderOnly;

  bool get _isFormValid => !_isMeasured || _takenDoseError == null;

  DueDose _dueDose() =>
      (_fillsDose ? _plannedDose?.due : null) ??
      _regimen.doseOn(
        widget.scheduledDate ?? _takenDate.toDate,
        time: _hasSlot
            ? widget.scheduledTime
            : TimeOfDay.fromDateTime(_takenDate),
      );

  String _amountText(Decimal dose) =>
      widget.schedule.molecule.localizedAmountNumber(
        dose,
        widget.schedule.dosingBasis,
        unit: _displayUnit,
      );

  void _takeIntake(
    MedicationIntakeProvider medicationIntakeProvider,
    SupplyItemProvider supplyItemProvider,
    PreferencesService preferencesService,
  ) async {
    if (!_isFormValid || !mounted || _isTaken) return;

    final String? notes =
        _notesController.text.isEmpty ? null : _notesController.text;
    final bool isInjection =
        widget.schedule.administrationRoute == AdministrationRoute.injection;

    final item = _selectedSupplyItem;
    final vial = _isMeasured && item is MedicationSupplyItem ? item : null;
    final split = vial == null ? null : _split(supplyItemProvider);
    final syringe = vial == null || !isInjection ? null : _syringeOf(vial);
    if (!await _confirmsLateDose(supplyItemProvider, vial, split) ||
        !mounted ||
        _isTaken) {
      return;
    }

    final states = context.readOrNull<ScheduleStateProvider>();
    final isExtraDose = _isExtraDose;
    final planned = _hasSlot || isExtraDose ? null : _plannedDose;

    setState(() {
      _isTaken = true;
    });

    final saving = MedicationIntakeManager(
            medicationIntakeProvider, supplyItemProvider, preferencesService)
        .takeMedication(
      takenDose: _takenDose,
      scheduledDate: planned?.date ?? widget.scheduledDate,
      scheduledTime: planned?.due.time ?? widget.scheduledTime,
      takenDateTime: _takenDate.toUtc(),
      medicationItem: split?.second ?? vial,
      otherVials: {
        if (split != null) vial!.id: split.amounts.fromFirst,
      },
      consumableItems: _isMeasured ? _selectedConsumables : const [],
      schedule: widget.schedule,
      placements: _selectedPlacements,
      deadSpace: _hasSyringe ? _deadSpace : null,
      notes: notes,
      wastedAmount: isInjection || _main != null ? _wasted : null,
      injectionType: _injectionType,
    );
    if (isExtraDose || syringe != null) {
      final intake = await saving;
      if (isExtraDose) {
        await states?.setExtraDose(intake.id, counts: _extraDoseCounts);
      }
      if (syringe != null) await states?.setSyringe(intake.id, syringe);
    }

    HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 120));
    HapticFeedback.lightImpact();

    await Future.delayed(const Duration(milliseconds: 880));

    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.of(context).pop();
  }

  VialHistory? get _main {
    final supplies = context.read<SupplyItemProvider>();
    final first = _selectedSupplyItem;
    if (first is! MedicationSupplyItem) return null;
    final second = supplies.getItemById(_secondVialId);
    final takesRest = second is MedicationSupplyItem &&
        _takenDose > supplies.contentsAt(first, _takenDate).amount;
    return supplies.historyOf(takesRest ? second.id : first.id);
  }

  bool get _hasSyringe =>
      widget.schedule.administrationRoute == AdministrationRoute.injection &&
      !(_main?.isCounted ?? false);

  Measure get _measure => _main?.measure ?? Measure.milliliters;

  Decimal get _wasted => _wastedIn == _measure ? _wastedAmount : Decimal.zero;

  Decimal get _lost =>
      _wasted +
      (_hasSyringe ? _deadSpace?.value ?? Decimal.zero : Decimal.zero) *
          microlitersToMilliliters;

  SyringeSize? _syringeOf(MedicationSupplyItem vial) {
    if (!_hasSyringe) return null;
    if (_hasChosenSyringe) return _syringe;
    final last = context
        .read<MedicationIntakeProvider>()
        .getLastTakenIntakeForSchedule(widget.schedule.id);
    return context
            .read<SupplyItemProvider>()
            .historyOf(vial.id)
            ?.vial
            ?.syringe ??
        (last == null
            ? null
            : context.readOrNull<ScheduleStateProvider>()?.syringeOf(last.id));
  }

  ({MedicationSupplyItem second, SplitDraw amounts})? _split(
      SupplyItemProvider supplies) {
    final first = _selectedSupplyItem;
    final second = supplies.getItemById(_secondVialId);
    if (first is! MedicationSupplyItem || second is! MedicationSupplyItem) {
      return null;
    }
    final contents = supplies.contentsAt(first, _takenDate);
    if (_takenDose <= contents.amount) return null;
    return (
      second: second,
      amounts: SplitDraw(
        _takenDose,
        first: contents,
        second: supplies.contentsAt(second, _takenDate),
        lost: _lost,
        syringe: _syringeOf(first),
      ),
    );
  }

  Future<bool> _confirmsLateDose(
    SupplyItemProvider supplies,
    MedicationSupplyItem? vial,
    ({MedicationSupplyItem second, SplitDraw amounts})? split,
  ) {
    VialDose dose(Decimal amount, {Decimal? lost}) => VialDose(
          id: 0,
          intakeId: 0,
          time: _takenDate.toUtc(),
          amount: amount,
          lost: lost,
        );
    return confirmStrengthChange(context, [
      for (final (id, dose) in [
        if (vial != null)
          (
            vial.id,
            split == null
                ? dose(_takenDose, lost: _lost)
                : dose(split.amounts.fromFirst),
          ),
        if (split != null)
          (split.second.id, dose(split.amounts.fromSecond, lost: _lost)),
      ])
        if (supplies.historyOf(id) case final history?)
          (before: history, after: history.withDose(0, dose)),
    ]);
  }

  Widget _drawCard(
    SupplyItemProvider supplies,
    MedicationSupplyItem vial,
    List<MedicationSupplyItem> options,
  ) {
    final contents = supplies.contentsAt(vial, _takenDate);
    final split = _split(supplies);
    final syringe = _syringeOf(vial);
    final others = [
      for (final option in options)
        if (option.id != vial.id) option,
    ];
    return DrawCard(
      molecule: vial.molecule,
      unit: _displayUnit,
      draw: split?.amounts.draw ??
          contents.draw(_takenDose, lost: _lost, syringe: syringe),
      syringe: syringe,
      hasSyringe: _hasSyringe,
      onSyringeChanged: (size) => setState(() {
        _syringe = size;
        _hasChosenSyringe = true;
      }),
      sources: [
        if (split case (:final second, :final amounts)) ...[
          (
            name: vial.name,
            amount: amounts.fromFirst,
            draw: contents.draw(amounts.fromFirst),
          ),
          (
            name: second.name,
            amount: amounts.fromSecond,
            draw: supplies
                .contentsAt(second, _takenDate)
                .draw(amounts.fromSecond),
          ),
        ],
      ],
      parts: partsOfDose([
        for (final (id, amount) in [
          (vial.id, split?.amounts.fromFirst ?? _takenDose),
          if (split != null) (split.second.id, split.amounts.fromSecond),
        ])
          if (supplies.historyOf(id) case final history?) (history, amount),
      ]),
      actions: [
        if (split != null)
          TappableListTile(
            key: const ValueKey('onlyOneVial'),
            leading: const Icon(Symbols.close_rounded),
            title: t.onlyOneVial,
            onTap: () => setState(() => _secondVialId = null),
          )
        else if (_takenDose > contents.amount && others.isNotEmpty)
          TappableListTile(
            key: const ValueKey('takeRestFrom'),
            leading: const Icon(Symbols.call_split_rounded),
            title: t.takeRestFrom,
            onTap: () => _chooseSecondVial(supplies, others),
          ),
        if (split == null &&
            contents.strength.value != null &&
            !contents.countsOnly(vial.molecule))
          CountEntryTile(contents: contents, onEntered: _onCountEntered),
      ],
    );
  }

  Future<void> _chooseSecondVial(
    SupplyItemProvider supplies,
    List<MedicationSupplyItem> options,
  ) async {
    final notices = context.supplyNotices();
    final chosen = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final option in options)
              ListTile(
                key: ValueKey('secondVial_${option.id}'),
                leading:
                    CircleAvatar(child: Icon(option.administrationRoute.icon)),
                title: Text(option.name),
                subtitle: Text([
                  supplies.localizedVial(option),
                  if (notices.ofItem(option.id)?.localizedDosesLeft
                      case final doses?)
                    doses,
                ].join(' • ')),
                onTap: () => Navigator.of(sheetContext).pop(option.id),
              ),
          ],
        ),
      ),
    );
    if (chosen != null && mounted) setState(() => _secondVialId = chosen);
  }

  void _onPlacementChanged(List<Placement> placements) {
    setState(() {
      _selectedPlacements = placements;
    });
  }

  void _onTakenDateChanged(DateTime date) {
    setState(() {
      _takenDate = date;
      _due = _dueDose();
      if (!_doseEdited) {
        _takenDose = _due.dose;
        _takenDoseController.text = _amountText(_takenDose);
      }
    });
  }

  void _onTakenDoseChanged() {
    _doseEdited = true;
    final entered = _takenDoseController.text.toDecimalOrNull;

    if (entered != null) {
      setState(() {
        _takenDose = widget.schedule.molecule.toStoredAmount(
          entered,
          widget.schedule.dosingBasis,
          unit: _displayUnit,
        );
      });
    } else {
      setState(() {});
    }
  }

  void _onCountEntered(Decimal dose) => setState(() {
        _doseEdited = true;
        _takenDose = dose;
        _takenDoseController.text = _amountText(dose);
      });

  void _onWastedAmountChanged(Decimal wastedAmount) {
    setState(() {
      _wastedAmount = wastedAmount;
      _wastedIn = _measure;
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

  void _onFillsDoseChanged(bool fillsDose) {
    _fillsDose = fillsDose;
    _onTakenDateChanged(_takenDate);
  }

  Future<void> _skip() async {
    final hasSkipped = await context.skipDose(
      widget.schedule,
      date: widget.scheduledDate!,
      time: widget.scheduledTime,
      reason: _plannedDose?.skipped?.reason,
    );
    if (hasSkipped && mounted) Navigator.of(context).pop();
  }

  bool get _canSkip {
    final date = widget.scheduledDate;
    if (date == null || _isAsNeeded || _isTaken) return false;
    return _plannedDose?.state != DoseState.taken &&
        !(widget.schedule.scheduling is DynamicIntervalSchedule &&
            date.isAfterToday);
  }

  Widget? _answerTile() {
    final dose = _hasSlot && !_isTaken ? _plannedDose : null;
    if (dose == null) return null;
    final skipped = dose.skipped;
    if (skipped == null && dose.state != DoseState.missed) return null;
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      children: [
        TappableListTile(
          key: const ValueKey('doseAnswer'),
          leading: DoseStateAvatar(dose.state),
          title: skipped?.localizedSummary ?? dose.state.localizedName,
          subtitle: t.takenAfterAllHint,
        ),
        if (skipped != null)
          TappableListTile(
            key: const ValueKey('undoSkip'),
            leading: const Icon(Symbols.undo_rounded),
            title: t.undo,
            onTap: () =>
                context.read<ScheduleStateProvider>().undoSkip(skipped),
          ),
      ],
    );
  }

  Widget? _plannedDoseTile() {
    if (_hasSlot ||
        _isAsNeeded ||
        _isTaken ||
        context.readOrNull<ScheduleStateProvider>() == null) {
      return null;
    }
    final dose = _plannedDose;
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      children: [
        if (dose != null)
          SwitchTile(
            key: const ValueKey('fillsPlannedDose'),
            title: t.fillsPlannedDose,
            subtitle: t.plannedFor(
              date: context.doseDate(dose.date, dose.due.time),
            ),
            value: _fillsDose,
            onChanged: _onFillsDoseChanged,
          ),
        if (_isExtraDose)
          SwitchTile(
            key: const ValueKey('extraDoseCounts'),
            title: t.extraDoseCounts,
            subtitle: t.extraDoseCountsHint,
            value: _extraDoseCounts,
            onChanged: (value) => setState(() => _extraDoseCounts = value),
          ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _displayUnit = widget.schedule.molecule.displayDoseUnit();
    _takenDate = widget.takenDateTime?.toLocal() ?? clock.now();
    _regimen = context.regimenOf(widget.schedule);
    _due = _dueDose();
    _takenDose = _due.dose;
    _takenDoseController = TextEditingController(
      text: _amountText(_takenDose),
    );
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _takenDoseController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AdministrationRoute route = widget.schedule.administrationRoute;
    final bool isInjection = route == AdministrationRoute.injection;
    final bool usesPlacements = route.usesPlacements;
    context.watchOrNull<ScheduleStateProvider>();

    return Consumer3<MedicationIntakeProvider, SupplyItemProvider,
        PreferencesService>(
      builder: (context, medicationIntakeProvider, supplyItemProvider,
          preferencesService, child) {
        final bool isLoading =
            medicationIntakeProvider.isLoading || supplyItemProvider.isLoading;

        if (!isLoading && !_hasInitializedSide && usesPlacements) {
          final manager = MedicationIntakeManager(
              medicationIntakeProvider, supplyItemProvider, preferencesService);
          _orderedPlacements = manager.getOrderedPlacements(
            scheduleId: widget.schedule.id,
            group: _regimen.siteGroup,
          );
          _otherPlacements = manager
              .getOrderedPlacements(scheduleId: widget.schedule.id)
              .whereNot(_orderedPlacements.contains)
              .toList();
          _lastIntakes =
              medicationIntakeProvider.takenIntakesSortedDesc.lastByPlacement;
          if (_orderedPlacements.isNotEmpty) {
            _selectedPlacements = [_orderedPlacements.first];
          }
          _hasInitializedSide = true;
        }

        if (!isLoading && !_hasInitializedSupplyItem) {
          final manager = MedicationIntakeManager(
              medicationIntakeProvider, supplyItemProvider, preferencesService);
          _hasInitializedSupplyItem = true;
          if (_isMeasured) {
            _selectedSupplyItem =
                manager.suggestMedicationItem(schedule: widget.schedule);
            _selectedConsumables =
                manager.suggestConsumableItems(schedule: widget.schedule);
            _deadSpace =
                manager.suggestDeadSpace(scheduleId: widget.schedule.id);
          }
        }

        final supplyItemOptions = supplyItemProvider.getItemsForMedication(
          widget.schedule.molecule,
          widget.schedule.administrationRoute,
          widget.schedule.ester,
        );

        if (_selectedSupplyItem != null) {
          final selectedId = _selectedSupplyItem!.id;
          _selectedSupplyItem = supplyItemProvider.getItemById(selectedId);
        }

        if (!isLoading && !_hasInitializedInjectionType) {
          final manager = MedicationIntakeManager(
              medicationIntakeProvider, supplyItemProvider, preferencesService);
          _injectionType = _regimen.state.injectionType ??
              manager.suggestInjectionType(scheduleId: widget.schedule.id);
          _hasInitializedInjectionType = true;
        }

        return ModelForm(
          title: t.takeMedication(scheduleName: widget.schedule.name),
          avatar: widget.schedule.administrationRoute.icon,
          submitButtonLabel: _isTaken ? t.intakeRecorded : t.takeIntake,
          submitButtonIcon: _isTaken ? Symbols.check_circle_rounded : null,
          submitButtonKey: const ValueKey('takeIntakeSubmit'),
          isFormValid: _isFormValid,
          saveChanges: (!isLoading && _isFormValid && !_isTaken)
              ? () => _takeIntake(medicationIntakeProvider, supplyItemProvider,
                  preferencesService)
              : () {},
          fields: [
            if (_answerTile() case final tile?) tile,
            if (widget.existingIntakeNotice case final notice?)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    leading: Icon(
                      Symbols.info_rounded,
                      color: Theme.of(context).colorScheme.onSecondaryContainer,
                    ),
                    title: Text(
                      notice,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSecondaryContainer,
                          ),
                    ),
                  ),
                ),
              ),
            if (widget.scheduledDate case final date? when !_isAsNeeded)
              FormInfoText(
                infoText: t.plannedFor(
                  date: context.doseDate(date, widget.scheduledTime),
                ),
              ),
            if (_canSkip && context.readOrNull<ScheduleStateProvider>() != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: FilledButton.tonalIcon(
                  key: const ValueKey('skipDose'),
                  icon: const Icon(Symbols.skip_next_rounded),
                  label: Text(t.skipDose),
                  onPressed: _skip,
                ),
              ),
            FormDateTimeField(
              label: t.date,
              datetime: _takenDate,
              onChanged: _onTakenDateChanged,
            ),
            if (_plannedDoseTile() case final tile?) tile,
            if (_isMeasured)
              FormTextField(
                  controller: _takenDoseController,
                  label: t.takenAmount,
                  fieldKey: const ValueKey('takenAmount'),
                  onChanged: _onTakenDoseChanged,
                  inputType: TextInputType.numberWithOptions(decimal: true),
                  suffixText: widget.schedule.molecule.localizedDisplayUnit(
                    widget.schedule.dosingBasis,
                    unit: _displayUnit,
                  ),
                  errorText: _takenDoseError,
                  regexFormatter: RegexPatterns.floatNumber),
            if (_selectedSupplyItem case final MedicationSupplyItem supplyItem
                when isInjection || _main != null)
              _drawCard(supplyItemProvider, supplyItem, supplyItemOptions)
            else if (_selectedSupplyItem
                case final MedicationSupplyItem supplyItem) ...[
              FormInfoText(
                infoText: supplyItem.localizedSupplyAmount(_takenDose),
              ),
              if (supplyItem.localizedMissingFor(_takenDose)
                  case final missing?)
                ProblemText(missing),
            ] else if (_due.draw case final draw? when _takenDose == _due.dose)
              FormInfoText(infoText: t.drawAmount(draw: draw)),
            FormSpacer(),
            if (usesPlacements && _orderedPlacements.isNotEmpty) ...[
              if (_regimen.siteGroup case final group?
                  when _orderedPlacements.any(group.sites.contains))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    group.name,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              PlacementPicker(
                options: [
                  ..._orderedPlacements,
                  if (_showsOtherPlacements) ..._otherPlacements,
                ],
                selected: _selectedPlacements,
                onChanged: _onPlacementChanged,
                suggested: _orderedPlacements.first,
                lastUse: (placement) =>
                    _lastIntakes[placement].localizedLastUse,
              ),
              if (_otherPlacements.isNotEmpty && !_showsOtherPlacements)
                Align(
                  child: TextButton(
                    key: const ValueKey('otherSites'),
                    onPressed: () =>
                        setState(() => _showsOtherPlacements = true),
                    child: Text(t.siteRotationOther),
                  ),
                ),
            ],
            if (isInjection)
              InjectionTypePicker(
                value: _injectionType,
                onChanged: _onInjectionTypeChanged,
              ),
            if (isInjection ||
                (usesPlacements && _orderedPlacements.isNotEmpty))
              FormSpacer(),
            if (_isMeasured)
              IntakeSupplyPicker(
                medicationItem: _selectedSupplyItem is MedicationSupplyItem
                    ? _selectedSupplyItem as MedicationSupplyItem
                    : null,
                consumables: _selectedConsumables,
                medicationOptions: supplyItemOptions,
                consumableOptions: supplyItemProvider.consumableItems,
                molecule: widget.schedule.molecule,
                schedule: widget.schedule,
                inOtherUnit: supplyItemProvider.getItemsInOtherUnit(
                  widget.schedule.molecule,
                  widget.schedule.administrationRoute,
                  widget.schedule.ester,
                ),
                onRemoveMedication: () =>
                    setState(() => _selectedSupplyItem = null),
                onRemoveConsumableAt: (index) => _onConsumablesChanged(
                    [..._selectedConsumables]..removeAt(index)),
                onAddMedication: (item) => setState(() {
                  _selectedSupplyItem = item;
                  _secondVialId = null;
                }),
                onAddConsumable: (consumable) => _onConsumablesChanged(
                    [..._selectedConsumables, consumable]),
              ),
            FormSpacer(),
            if ((isInjection || _main != null) && _isMeasured) ...[
              M3ESegmentedColumn(
                padding: EdgeInsets.zero,
                margin: EdgeInsets.symmetric(vertical: 8),
                children: [
                  if (_hasSyringe)
                    DeadSpacePicker(
                      deadSpace: _deadSpace,
                      consumables: _selectedConsumables,
                      onChanged: _onDeadSpaceChanged,
                    ),
                  WastedAmountTile(
                    value: _wasted,
                    measure: _measure,
                    onChanged: _onWastedAmountChanged,
                  ),
                ],
              ),
              FormSpacer(),
            ],
            FormTextField(
              controller: _notesController,
              label: t.notes,
              onChanged: _refresh,
              inputType: TextInputType.multiline,
              multiline: true,
            ),
            M3ESegmentedColumn(
              padding: EdgeInsets.zero,
              margin: const EdgeInsets.symmetric(vertical: 8),
              children: [AboutCompoundTile(widget.schedule.molecule)],
            ),
          ],
        );
      },
    );
  }
}
