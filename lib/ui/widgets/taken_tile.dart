import 'package:flutter/material.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/i18n/helpers/medication_intake_l10n.dart';
import 'package:mona/ui/views/intakes/edit_intake_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

/// @agent claude-opus-5-6
class TakenTile extends StatelessWidget {
  final MedicationIntake intake;

  const TakenTile(this.intake, {super.key});

  @override
  Widget build(BuildContext context) => TappableListTile(
        key: ValueKey('taken_${intake.id}'),
        leading: Icon(intake.administrationRoute.icon),
        title:
            TimeOfDay.fromDateTime(intake.takenLocalDateTime!).format(context),
        subtitle: intake.localizedSummary,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => EditIntakePage(intake),
          ),
        ),
      );
}
