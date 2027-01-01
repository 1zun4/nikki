import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/providers/household.dart';
import 'package:mona/i18n/helpers/merge_row_l10n.dart';
import 'package:mona/i18n/helpers/mona_diary_l10n.dart';
import 'package:mona/i18n/helpers/person_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/backup_service.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/mona_diary.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class ExportForMonaPage extends StatefulWidget {
  const ExportForMonaPage({super.key});

  @override
  State<ExportForMonaPage> createState() => _ExportForMonaPageState();
}

/// @agent claude-opus-5-6
class _ExportForMonaPageState extends State<ExportForMonaPage> {
  late final PreferencesService _preferences =
      context.read<PreferencesService>();
  MonaDiary? _diary;
  Object? _error;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    try {
      final diary = await MonaDiary.of(
        await AppDatabase.getInstance().database,
        person: _preferences.person,
      );
      if (mounted) setState(() => _diary = diary);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _save(MonaDiary diary) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box != null ? box.localToGlobal(Offset.zero) & box.size : null;
    try {
      final isSaved = await BackupService(_preferences)
          .exportForMona(diary, sharePositionOrigin: origin);
      if (!isSaved || !mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(t.backupSaved)));
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(t.exportFailed(error: e))));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _counted(String title, int count,
          {IconData? icon, List<String> names = const []}) =>
      TappableListTile(
        leading: icon == null || MediaQuery.textScalerOf(context).scale(10) > 14
            ? null
            : Icon(icon),
        title: title,
        subtitle: names.isEmpty ? null : names.join(', '),
        trailing: Text(
          '$count',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      );

  Widget _notice(String text) => TappableListTile(
        leading: const Icon(Symbols.info_rounded),
        title: text,
      );

  List<Widget> _cards(MonaDiary diary) {
    final household = context.watch<Household?>();
    final people = household?.people ?? const [];
    final others = [
      for (final person in people)
        if (person.id != _preferences.person) person.localizedName,
    ];
    final own = others.isEmpty
        ? null
        : household?.personOf(_preferences.person)?.localizedName;
    return [
      TitledCard(
        title:
            own == null ? t.monaFileHolds : t.monaFileHoldsDiaryOf(name: own),
        children: [
          for (final table in mergeTables)
            if (diary.tables[table.table] case final rows?)
              _counted(table.label(), rows.length, icon: table.icon),
          if (diary.endlessInMona case final names when names.isNotEmpty)
            TappableListTile(
              key: const ValueKey('endlessInMona'),
              leading: const Icon(Symbols.info_rounded),
              title: t.monaFileEndless(count: names.length),
              subtitle: names.join(', '),
            ),
          if (diary.dosesWithoutSchedule > 0)
            _notice(t.monaFileDosesWithoutSchedule(
                count: diary.dosesWithoutSchedule)),
          if (diary.dosesWithoutSupply > 0)
            _notice(
                t.monaFileDosesWithoutSupply(count: diary.dosesWithoutSupply)),
        ],
      ),
      if (diary.unreadable.isNotEmpty)
        TitledCard(
          title: t.monaFileLeavesOut,
          children: [
            for (final reason in Unreadable.values)
              if (diary.unreadable[reason] case final rows?)
                _counted(
                  reason.localizedName,
                  rows.length,
                  names: [
                    for (final row in rows)
                      if (row['name'] case final String name) name,
                  ],
                ),
          ],
        ),
      TitledCard(
        title: t.monaFileLacks,
        children: [
          for (final part in NikkisPart.values)
            if (diary.staying[part] case final count?)
              _counted(part.localizedName, count),
          TappableListTile(
            title: t.settingsTitle,
            subtitle: t.monaFileLacksSettings,
          ),
        ],
      ),
      if (others.isNotEmpty)
        TitledCard(
          title: t.monaFileLacksPeople,
          children: [
            for (final name in others)
              TappableListTile(
                leading: const Icon(Symbols.person_rounded),
                title: name,
              ),
          ],
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final diary = _diary;
    final error = _error;
    return LiquidGlassBottomClamp(
      child: Scaffold(
        appBar: AppBar(title: FittedTitle(t.exportForMona)),
        body: SafeArea(
          child: MainPageWrapper(
            isLoading: diary == null && error == null,
            isEmpty: diary == null,
            emptyMessage: error == null ? '' : t.exportFailed(error: error),
            child: diary == null
                ? const SizedBox.shrink()
                : SingleChildScrollView(
                    padding: pagePadding.add(const EdgeInsets.only(bottom: 24)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FormInfoText(
                          infoText:
                              ' ${diary.isEmpty ? t.monaFileEmpty : t.monaFileReplaces}',
                        ),
                        ..._cards(diary),
                      ],
                    ),
                  ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: M3EButton.icon(
              key: const ValueKey('exportForMonaConfirm'),
              onPressed: diary == null || diary.isEmpty || _isSaving
                  ? null
                  : () => _save(diary),
              icon: const Icon(Symbols.upload_rounded),
              label: Text(t.exportDataTitle),
              style: M3EButtonStyle.filled,
              size: M3EButtonSize.md,
            ),
          ),
        ),
      ),
    );
  }
}
