import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/people_store.dart';
import 'package:mona/ui/views/home/settings/application_sites_page.dart';
import 'package:mona/ui/views/home/settings/schedules/schedules_page.dart';
import 'package:mona/ui/views/household/people_stack.dart';
import 'package:mona/ui/views/household/person_name_field.dart';
import 'package:mona/ui/views/intakes/intakes_page.dart';
import 'package:mona/ui/views/levels/blood_tests_page/blood_test_page.dart';
import 'package:mona/ui/views/supplies/pharmacy_page.dart';
import 'package:mona/ui/views/symptoms/symptoms_page.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
extension on Belongings {
  List<(String, Widget)> get counted => [
        for (final (count, text, page) in [
          (schedules, t.countedSchedules(count: schedules), SchedulesPage()),
          (
            doses,
            t.countedDoses(count: doses),
            _TabPage(title: t.nav_intakes, page: IntakesPage()),
          ),
          (
            supplies,
            t.countedSupplies(count: supplies),
            _TabPage(title: t.nav_supplies, page: const PharmacyPage()),
          ),
          (
            siteGroups,
            t.countedSiteGroups(count: siteGroups),
            const ApplicationSitesPage(),
          ),
          (
            bloodTests,
            t.countedBloodTests(count: bloodTests),
            BloodTestPage(),
          ),
          (
            symptoms,
            t.countedSymptoms(count: symptoms),
            const SymptomsPage(),
          ),
        ])
          if (count > 0) (text, page),
      ];
}

/// @agent claude-opus-5-6
class _TabPage extends StatelessWidget {
  final String title;
  final Widget page;

  const _TabPage({required this.title, required this.page});

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: Text(title)), body: page);
}

/// @agent claude-opus-5-6
class PersonPage extends StatefulWidget {
  final int id;

  const PersonPage({super.key, required this.id});

  @override
  State<PersonPage> createState() => _PersonPageState();
}

/// @agent claude-opus-5-6
class _PersonPageState extends State<PersonPage> {
  late final _name = TextEditingController(
    text: context.read<Household>().personOf(widget.id)?.name,
  );
  Belongings? _belongings;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _count();
  }

  Future<void> _count() async {
    final belongings = await context.read<Household>().belongingsOf(widget.id);
    if (mounted) setState(() => _belongings = belongings);
  }

  Future<void> _store(Future<void> Function() change) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await change();
    } catch (_) {
      if (mounted) setState(() => _isSaving = false);
      rethrow;
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete(Household household, Person person) async {
    final belongings = await household.belongingsOf(person.id);
    if (!mounted) return;
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deletePersonQuestion(name: person.localizedName),
      content: [
        t.deletePersonHint,
        belongings.counted.map((it) => '• ${it.$1}').join('\n'),
        t.deletePersonSupplies,
      ].where((it) => it.isNotEmpty).join('\n\n'),
    );
    if (confirmed == true && mounted) {
      await _store(() => household.delete(person.id));
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final household = context.watch<Household>();
    final person = household.personOf(widget.id);
    if (person == null) return const Scaffold();
    final name = _name.text.trim();
    return ModelForm(
      title: person.localizedName,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('savePerson'),
      deleteButtonKey: const ValueKey('deletePerson'),
      isFormValid: !_isSaving &&
          (person.isYourself || name.isNotEmpty) &&
          !isNameTaken(household, name, person: person.id),
      saveChanges: () => _store(() => household.rename(person.id, name)),
      onDelete: person.isYourself || _isSaving
          ? null
          : () => _delete(household, person),
      fields: [
        PersonNameField(
          controller: _name,
          person: person.id,
          onChanged: () => setState(() {}),
        ),
        if (person.isYourself) FormInfoText(infoText: t.yourselfHint),
        if (_belongings?.counted case final lines? when lines.isNotEmpty)
          TitledCard(
            title: t.theirDiary,
            children: [
              for (final (text, page) in lines)
                TappableListTile(
                  title: text,
                  trailing: person.isArchived
                      ? null
                      : const Icon(Symbols.chevron_right_rounded),
                  onTap: person.isArchived
                      ? null
                      : () => context.openFor(person.id, (_) => page),
                ),
            ],
          ),
        if (!person.isYourself)
          TitledCard(
            children: [
              if (person.isArchived)
                TappableListTile(
                  key: const ValueKey('restorePerson'),
                  leading: const Icon(Symbols.unarchive_rounded),
                  title: t.restorePerson,
                  subtitle: t.restorePersonHint,
                  onTap: () => _store(() => household.restore(person.id)),
                )
              else
                TappableListTile(
                  key: const ValueKey('archivePerson'),
                  leading: const Icon(Symbols.archive_rounded),
                  title: t.archivePerson,
                  subtitle: t.archivePersonHint,
                  onTap: () => _store(() => household.archive(person.id)),
                ),
            ],
          ),
      ],
    );
  }
}
