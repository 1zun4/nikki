import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/i18n/helpers/administration_route_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/compound_store.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/household/kept_for_field.dart';
import 'package:mona/ui/views/supplies/bought_together.dart';
import 'package:mona/ui/views/supplies/counted_entry.dart';
import 'package:mona/ui/views/supplies/saving.dart';
import 'package:mona/ui/views/supplies/vial_contents_card.dart';
import 'package:mona/ui/views/supplies/vial_details_page.dart';
import 'package:mona/ui/widgets/compound_picker_field.dart';
import 'package:mona/ui/widgets/dropdowns/ester_dropdown.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class NewCountedItemPage extends StatefulWidget {
  final String name;
  final AdministrationRoute route;
  final MedicationSchedule? schedule;
  final VialHistory? like;
  final int? keptFor;

  const NewCountedItemPage({
    super.key,
    this.name = '',
    required this.route,
    this.schedule,
    this.like,
    this.keptFor,
  });

  @override
  State<NewCountedItemPage> createState() => _NewCountedItemPageState();
}

/// @agent claude-opus-5-6
class _NewCountedItemPageState extends State<NewCountedItemPage>
    with Saving<NewCountedItemPage> {
  late final _name = TextEditingController(text: widget.name);
  late final _entry = switch (widget.like) {
    final like? =>
      CountedEntry.of(like, molecule: like.item.molecule.inKnownUnit),
    null => CountedEntry(switch (widget.route) {
        AdministrationRoute.injection => Measure.milliliters,
        AdministrationRoute.intranasal => Measure.sprays,
        _ => Measure.pieces,
      }),
  };
  final _left = TextEditingController();
  final _together = BoughtTogether();
  late final _details = VialDetails(widget.like?.another);
  late int? _keptFor = widget.keptFor;
  late AdministrationRoute _route = widget.route;
  late Ester? _ester = widget.like?.item.ester;

  bool get _isPen => widget.route == AdministrationRoute.injection;

  bool get _needsEster => _isPen && _entry.molecule == KnownMolecules.estradiol;

  @override
  void initState() {
    super.initState();
    if (widget.schedule case final schedule?) {
      _onMoleculeChanged(schedule.molecule);
      _ester = schedule.ester;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _left.dispose();
    _entry.dispose();
    _together.dispose();
    _details.dispose();
    super.dispose();
  }

  bool get _canBeStarted => _together.number == 1 && !_together.isReserve;

  Decimal? _leftIn(VialContents contents) =>
      !_canBeStarted || _left.text.isEmpty
          ? null
          : contents.amountIn(_left.text.toDecimal.toRational());

  String? _leftError(VialContents? contents) {
    if (!_canBeStarted || _left.text.isEmpty) return null;
    if (requiredStrictlyPositiveDecimal(_left.text) case final error?) {
      return error;
    }
    return contents != null &&
            (_leftIn(contents) ?? contents.amount) > contents.amount
        ? t.problemMoreThanItHeld
        : null;
  }

  bool get _isFormValid {
    final contents = _entry.contents;
    return !isSaving &&
        _leftError(contents) == null &&
        _name.text.trim().isNotEmpty &&
        (!_needsEster || _ester != null) &&
        _together.number != null &&
        contents != null &&
        contents.amount > Decimal.zero &&
        contents.strength.value != null;
  }

  void _refresh() => setState(() {});

  void _onMoleculeChanged(Molecule molecule) => setState(() {
        _entry.changeMolecule(molecule);
        if (!_needsEster) _ester = null;
        if (_name.text.trim().isEmpty) _name.text = molecule.localizedName;
      });

  Future<void> _save() async {
    final contents = _entry.contents!;
    final molecule = _entry.storedMolecule!;
    final unit = _entry.unit;
    final name = _name.text.trim();
    final preferences = context.read<PreferencesService>();
    final isSaved = await save((store) async {
      if (molecule.isConvertibleMass && unit != null) {
        await preferences.setCompoundDisplayUnit(molecule, unit);
      }
      return store.addVials(
        Vial(
          id: 0,
          stage: _together.isReserve ? VialStage.reserve : VialStage.inUse,
          name: name,
          molecule: molecule,
          administrationRoute: _route,
          ester: _ester,
          amount: contents.amount,
          startStrength: contents.strength.value,
          pen: _isPen ? _entry.pen : null,
          sprayVolume: _entry.sprayVolume,
        ).withColumns(_details.toColumns()),
        count: _together.number!,
        batch: _together.batchNamed(name),
        keptFor: _keptFor,
        left: _leftIn(contents),
      );
    }, closes: false);
    if (isSaved && mounted) Navigator.of(context, rootNavigator: true).pop();
  }

  @override
  Widget build(BuildContext context) {
    final contents = _entry.contents;
    return ModelForm(
      title: switch (widget.route) {
        AdministrationRoute.injection => t.newPen,
        AdministrationRoute.intranasal => t.newNasalSpray,
        _ => t.newTablets,
      },
      avatar: widget.route.icon,
      submitButtonLabel: t.add,
      submitButtonKey: const ValueKey('newCountedAdd'),
      isFormValid: _isFormValid,
      saveChanges: _save,
      fields: [
        CompoundPickerField(
          value: _entry.molecule,
          onChanged: _onMoleculeChanged,
          label: t.molecule,
        ),
        if (_needsEster)
          FormDropdownField<Ester>(
            value: _ester,
            items: esterDropdownMenuItems(),
            onChanged: (ester) => setState(() => _ester = ester),
            label: t.ester,
          ),
        if (_entry.measure == Measure.pieces)
          FormDropdownField<AdministrationRoute>(
            key: const ValueKey('countedRoute'),
            value: _route,
            label: t.adminRoute,
            items: [
              for (final route in {
                AdministrationRoute.oral,
                AdministrationRoute.sublingual,
                AdministrationRoute.suppository,
                AdministrationRoute.other,
                widget.route,
              })
                DropdownMenuItem(
                  value: route,
                  child: Text(route.localizedName),
                ),
            ],
            onChanged: (route) => setState(() => _route = route ?? _route),
          ),
        FormTextField(
          controller: _name,
          label: t.name,
          fieldKey: const ValueKey('newCountedName'),
          inputType: TextInputType.text,
          onChanged: _refresh,
        ),
        FormSpacer(),
        if (_isPen) ..._entry.penKinds(_refresh),
        ..._entry.fields(_refresh),
        if (contents != null)
          VialContentsCard(
            molecule: _entry.storedMolecule!,
            unit: _entry.unit,
            contents: contents,
          ),
        FormTextField(
          controller: _together.count,
          label: t.vialCount,
          fieldKey: const ValueKey('vialCount'),
          inputType: TextInputType.number,
          regexFormatter: RegexPatterns.intNumber,
          onChanged: _refresh,
        ),
        _together.switches(_refresh, reserveHint: t.vialReserveHint),
        if (_canBeStarted)
          FormTextField(
            controller: _left,
            label: t.leftInStarted,
            fieldKey: const ValueKey('countedLeft'),
            helperText: t.leftInStartedHint,
            suffixText: _entry.measure.localizedUnit(2),
            inputType: const TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
            errorText: _leftError(contents),
            onChanged: _refresh,
          ),
        KeptForField(
          person: _keptFor,
          onChanged: (person) => setState(() => _keptFor = person),
        ),
        ..._details.fields(_refresh, hasSyringe: false),
      ],
    );
  }
}
