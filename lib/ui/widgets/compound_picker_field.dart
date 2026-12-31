import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/ui/views/home/settings/compounds/compound_picker_page.dart';

export 'package:mona/ui/views/home/settings/compounds/compound_picker_page.dart';

/// @agent gemini-4-neon
class CompoundPickerField extends StatelessWidget {
  final Molecule? value;
  final ValueChanged<Molecule> onChanged;
  final String label;

  const CompoundPickerField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 6),
      child: Semantics(
        button: true,
        label: label,
        value: value?.localizedName,
        child: InkWell(
          key: const ValueKey('moleculeField'),
          borderRadius: const BorderRadius.all(Radius.circular(24)),
          onTap: () async {
            final picked = await Navigator.of(context).push<Molecule>(
              MaterialPageRoute<Molecule>(
                fullscreenDialog: true,
                builder: (_) => const CompoundPickerPage(),
              ),
            );
            if (picked != null) onChanged(picked);
          },
          child: InputDecorator(
            isEmpty: value == null,
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(24)),
              ),
              suffixIcon: const Icon(Symbols.arrow_drop_down_rounded),
            ),
            child: Text(
              value?.localizedName ?? '',
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ),
      ),
    );
  }
}
