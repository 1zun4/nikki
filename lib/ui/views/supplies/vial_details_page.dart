import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/supplies/saving.dart';
import 'package:mona/ui/widgets/forms/form_date_field.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';

/// @agent claude-opus-5-6
class VialDetails {
  final TextEditingController brand;
  final TextEditingController lot;
  final TextEditingController pharmacy;
  final TextEditingController note;
  Date? openedOn;
  Date? expiresOn;
  Date? discardOn;
  SyringeSize? syringe;

  VialDetails([Vial? vial])
      : brand = TextEditingController(text: vial?.brand),
        lot = TextEditingController(text: vial?.lot),
        pharmacy = TextEditingController(text: vial?.pharmacy),
        note = TextEditingController(text: vial?.note),
        openedOn = vial?.openedOn,
        expiresOn = vial?.expiresOn,
        discardOn = vial?.discardOn,
        syringe = vial?.syringe;

  void dispose() {
    brand.dispose();
    lot.dispose();
    pharmacy.dispose();
    note.dispose();
  }

  Map<String, Object?> toColumns() => {
        'brand': _text(brand),
        'lot': _text(lot),
        'pharmacy': _text(pharmacy),
        'note': _text(note),
        'openedOn': openedOn?.toString(),
        'expiresOn': expiresOn?.toString(),
        'discardOn': discardOn?.toString(),
        'syringe': syringe?.name,
      };

  static String? _text(TextEditingController controller) =>
      switch (controller.text.trim()) {
        '' => null,
        final text => text,
      };

  List<Widget> fields(VoidCallback onChanged, {bool hasSyringe = true}) => [
        if (hasSyringe)
          FormDropdownField<SyringeSize?>(
            key: const ValueKey('vialSyringe'),
            value: syringe,
            label: t.syringeSize,
            items: [
              DropdownMenuItem(child: Text(t.syringeNone)),
              for (final size in SyringeSize.values)
                DropdownMenuItem(value: size, child: Text(size.localizedName)),
            ],
            onChanged: (size) {
              syringe = size;
              onChanged();
            },
          ),
        FormDateField(
          date: openedOn,
          label: t.openedOn,
          onChanged: (date) {
            openedOn = date;
            onChanged();
          },
          onCleared: () {
            openedOn = null;
            onChanged();
          },
        ),
        FormDateField(
          date: expiresOn,
          label: t.expiresOn,
          onChanged: (date) {
            expiresOn = date;
            onChanged();
          },
          onCleared: () {
            expiresOn = null;
            onChanged();
          },
        ),
        FormDateField(
          date: discardOn,
          label: t.discardOn,
          onChanged: (date) {
            discardOn = date;
            onChanged();
          },
          onCleared: () {
            discardOn = null;
            onChanged();
          },
        ),
        for (final (controller, label, key) in [
          (brand, t.brand, 'vialBrand'),
          (lot, t.lotNumber, 'vialLot'),
          (pharmacy, t.pharmacy, 'vialPharmacy'),
        ])
          FormTextField(
            controller: controller,
            label: label,
            fieldKey: ValueKey(key),
            inputType: TextInputType.text,
            onChanged: onChanged,
          ),
        FormTextField(
          controller: note,
          label: t.notes,
          fieldKey: const ValueKey('vialNote'),
          inputType: TextInputType.multiline,
          multiline: true,
          onChanged: onChanged,
        ),
      ];
}

/// @agent claude-opus-5-6
class VialDetailsPage extends StatefulWidget {
  final Vial vial;
  final String name;
  final bool hasSyringe;

  const VialDetailsPage({
    super.key,
    required this.vial,
    required this.name,
    this.hasSyringe = true,
  });

  @override
  State<VialDetailsPage> createState() => _VialDetailsPageState();
}

/// @agent claude-opus-5-6
class _VialDetailsPageState extends State<VialDetailsPage>
    with Saving<VialDetailsPage> {
  late final _details = VialDetails(widget.vial);

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _save() => save((store) async {
        final before = (await store.vials())
                .where((vial) => vial.id == widget.vial.id)
                .firstOrNull ??
            widget.vial;
        await store.saveVial(before.withColumns(_details.toColumns()));
        return null;
      });

  @override
  Widget build(BuildContext context) => ModelForm(
        title: widget.name,
        avatar: Symbols.vaccines_rounded,
        submitButtonLabel: t.save,
        submitButtonKey: const ValueKey('vialDetailsSave'),
        isFormValid: !isSaving,
        saveChanges: _save,
        fields: _details.fields(
          () => setState(() {}),
          hasSyringe: widget.hasSyringe,
        ),
      );
}
