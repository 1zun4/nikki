import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/season.dart';
import 'package:mona/data/providers/blood_test_provider.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/night_sky_l10n.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';
import 'package:mona/i18n/helpers/symptom_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/widgets/period_switcher.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class RecapPage extends StatelessWidget {
  const RecapPage({super.key});

  @override
  Widget build(BuildContext context) => _Recap(Seasons(
        sky: context.watchNightSky(),
        intakes:
            context.watch<MedicationIntakeProvider>().takenIntakesSortedDesc,
        bodyDays: context.watchBodyReport().days,
        symptoms: context.watchOrNull<SymptomProvider>()?.symptoms ?? const [],
        bloodTests: context.watch<BloodTestProvider>().bloodTestsSortedDesc,
      ));
}

class _Recap extends StatefulWidget {
  final Seasons seasons;

  const _Recap(this.seasons);

  @override
  State<_Recap> createState() => _RecapState();
}

class _RecapState extends State<_Recap> {
  late Season _season = widget.seasons.running;

  @override
  Widget build(BuildContext context) {
    final recap = widget.seasons.recapOf(_season);
    final isRunning = _season == widget.seasons.running;
    return Scaffold(
      appBar: AppBar(title: Text(t.recap)),
      body: SafeArea(
        child: ListView(
          padding: pagePadding + const EdgeInsets.only(bottom: borderPadding),
          children: [
            PeriodSwitcher(
              title: context.seasonName(_season),
              previousKey: const ValueKey('previousSeason'),
              previousTooltip: t.previousSeason,
              onPrevious:
                  _season.firstDay.isAfter(widget.seasons.first.firstDay)
                      ? () => setState(() => _season = _season.previous)
                      : null,
              nextKey: const ValueKey('nextSeason'),
              nextTooltip: t.nextSeason,
              onNext: isRunning
                  ? null
                  : () => setState(() => _season = _season.next),
            ),
            if (isRunning)
              Padding(
                padding: const EdgeInsets.all(contentInset),
                child: Text(t.recapRunning, textAlign: TextAlign.center),
              ),
            if (recap.isEmpty)
              Padding(
                padding: const EdgeInsets.all(contentInset),
                child: Text(t.recapEmpty, textAlign: TextAlign.center),
              )
            else
              M3ESegmentedColumn(
                padding: EdgeInsets.zero,
                margin: const EdgeInsets.symmetric(vertical: 8),
                children: _tiles(context, recap),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _tiles(BuildContext context, Recap recap) {
    final tag = context.intlLanguageTag;
    final unit = context.watch<PreferencesService>().weightUnit;
    final weighIns = {
      if (recap.firstWeighIn case final day?) day,
      if (recap.lastWeighIn case final day?) day,
    };
    return [
      if (recap.dosesTaken > 0)
        _RecapTile(
          key: const ValueKey('recapDoses'),
          icon: Symbols.pill_rounded,
          title: t.dosesTaken,
          lines: ['${recap.dosesTaken}'],
        ),
      if (recap.compounds.isNotEmpty)
        _RecapTile(
          key: const ValueKey('recapCompounds'),
          icon: Symbols.science_rounded,
          title: t.compounds,
          lines: [
            for (final (compound, count) in recap.compounds)
              '${compound.localizedName}: $count',
          ],
        ),
      if (recap.longestRun case final star?)
        _RecapTile(
          key: const ValueKey('recapRun'),
          icon: Symbols.nights_stay_rounded,
          title: t.longestRun,
          lines: [
            star.localizedRun,
            t.endsOn(date: star.date.localizedShort(tag)),
          ],
        ),
      if (recap.sites.isNotEmpty)
        _RecapTile(
          key: const ValueKey('recapSites'),
          icon: Symbols.location_on_rounded,
          title: t.mostUsedSites,
          lines: [
            for (final (site, count) in recap.sites)
              '${site.localizedName}: $count',
          ],
        ),
      if (weighIns.isNotEmpty)
        _RecapTile(
          key: const ValueKey('recapWeight'),
          icon: Symbols.monitor_weight_rounded,
          title: t.bodyWeight,
          lines: [
            for (final day in weighIns)
              '${day.date.localizedShort(tag)}: '
                  '${unit.format(day.weightKg!, tag)}',
          ],
        ),
      if (recap.symptoms.isNotEmpty)
        _RecapTile(
          key: const ValueKey('recapSymptoms'),
          icon: Symbols.sick_rounded,
          title: t.symptoms,
          lines: [
            for (final (symptom, count) in recap.symptoms)
              '${symptom.localizedName}: $count',
          ],
        ),
      if (recap.bloodTests.isNotEmpty)
        _RecapTile(
          key: const ValueKey('recapBloodTests'),
          icon: Symbols.labs_rounded,
          title: t.bloodTestsTitle,
          lines: [
            for (final test in recap.bloodTests)
              test.localDate.localizedShort(tag),
          ],
        ),
    ];
  }
}

class _RecapTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<String> lines;

  const _RecapTile({
    super.key,
    required this.icon,
    required this.title,
    required this.lines,
  });

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(lines.join('\n')),
      );
}
