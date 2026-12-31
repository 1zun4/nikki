import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/model/supply_batch.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/stock_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/supplies/files_card.dart';
import 'package:mona/ui/views/supplies/saving.dart';
import 'package:mona/ui/views/supplies/stocked_page.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_date_field.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class BatchTile extends StatelessWidget {
  final int id;

  const BatchTile({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final supplies = context.watch<SupplyItemProvider>();
    final batch = supplies.batches.firstWhereOrNull((it) => it.id == id);
    final parts = supplies.membersOf(id);
    return TappableListTile(
      leading: const Icon(Symbols.package_2_rounded),
      title: batch?.name ?? t.batch,
      subtitle: t.unopenedOfSummary(
        count: parts.where((it) => it.isUnopened).length,
        total: parts.length,
      ),
      trailing: const Icon(Symbols.chevron_right_rounded),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => BatchPage(id: id),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class BatchPage extends StatefulWidget {
  final int id;

  const BatchPage({super.key, required this.id});

  @override
  State<BatchPage> createState() => _BatchPageState();
}

/// @agent claude-opus-5-6
class _BatchPageState extends State<BatchPage> {
  bool _isClosing = false;

  void _open(WidgetBuilder page) => Navigator.of(context).push(
        MaterialPageRoute<void>(fullscreenDialog: true, builder: page),
      );

  @override
  Widget build(BuildContext context) {
    final supplies = context.watch<SupplyItemProvider>();
    final batch = supplies.batches.firstWhereOrNull((it) => it.id == widget.id);
    if (batch == null) {
      if (!supplies.isLoading && !_isClosing) {
        _isClosing = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final route = mounted ? ModalRoute.of(context) : null;
          if (route != null) Navigator.of(context).removeRoute(route);
        });
      }
      return const Scaffold();
    }
    final parts = supplies.membersOf(batch.id);
    final stages = parts.groupListsBy((it) => it.stage);
    return Scaffold(
      appBar: AppBar(
        title: Text(batch.name),
        actions: [
          IconButton(
            key: const ValueKey('editBatch'),
            tooltip: t.editDetails,
            icon: const Icon(Symbols.edit_rounded),
            onPressed: () => _open((_) => EditBatchPage(batch: batch)),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TitledCard(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        LargeValue(
                          key: const ValueKey('batchUnopened'),
                          label: t.unopened,
                          value: t.unopenedOf(
                            count: parts.where((it) => it.isUnopened).length,
                            total: parts.length,
                          ),
                        ),
                        Text([
                          for (final stage in VialStage.values)
                            if (stages[stage] case final parts?)
                              '${stage.localizedName}: ${parts.length}',
                        ].join(' • ')),
                      ],
                    ),
                  ),
                  for (final (label, value) in [
                    (
                      t.boughtOn,
                      batch.boughtOn
                          ?.format(DateFormat.yMMMd(context.intlLanguageTag))
                    ),
                    (t.notes, batch.note),
                  ])
                    if (value != null)
                      TappableListTile(title: value, subtitle: label),
                ],
              ),
              TitledCard(
                title: t.batchContents,
                children: [
                  if (parts.isEmpty) TappableListTile(title: t.batchIsEmpty),
                  for (final (index, part) in parts.indexed)
                    TappableListTile(
                      key: ValueKey('batchPart_$index'),
                      leading: Icon(part.stageIcon),
                      title: '${index + 1}. ${part.localizedName}',
                      subtitle: [
                        part.stage.localizedName,
                        part.localizedLeft(supplies),
                        if (part.localizedDue(context.intlLanguageTag)
                            case final due?)
                          due,
                      ].join('\n'),
                      trailing: const Icon(Symbols.chevron_right_rounded),
                      onTap: switch (part.page) {
                        final page? => () => _open(page),
                        null => null,
                      },
                    ),
                ],
              ),
              FilesCard(holder: FileHolder.batch, id: batch.id),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
extension on Stocked {
  IconData get stageIcon => switch (stage) {
        VialStage.powder => Symbols.grain_rounded,
        VialStage.reserve => Symbols.inventory_2_rounded,
        VialStage.inUse => Symbols.play_arrow_rounded,
        VialStage.empty => Symbols.hourglass_empty_rounded,
        VialStage.discarded => Symbols.block_rounded,
      };
}

/// @agent claude-opus-5-6
class EditBatchPage extends StatefulWidget {
  final SupplyBatch batch;

  const EditBatchPage({super.key, required this.batch});

  @override
  State<EditBatchPage> createState() => _EditBatchPageState();
}

/// @agent claude-opus-5-6
class _EditBatchPageState extends State<EditBatchPage>
    with Saving<EditBatchPage> {
  late final _name = TextEditingController(text: widget.batch.name);
  late final _note = TextEditingController(text: widget.batch.note);
  late Date? _boughtOn = widget.batch.boughtOn;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() => save((store) async {
        final note = _note.text.trim();
        await store.saveBatch(SupplyBatch(
          id: widget.batch.id,
          name: _name.text.trim(),
          boughtOn: _boughtOn,
          note: note.isEmpty ? null : note,
        ));
        return null;
      });

  Future<void> _delete() async {
    final isConfirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deleteItem(name: widget.batch.name),
      content: t.deleteBatchHint,
    );
    if (isConfirmed != true) return;
    await save((store) async {
      await store.deleteBatch(widget.batch.id);
      return null;
    });
  }

  @override
  Widget build(BuildContext context) => ModelForm(
        title: widget.batch.name,
        avatar: Symbols.package_2_rounded,
        submitButtonLabel: t.save,
        submitButtonKey: const ValueKey('batchSave'),
        deleteButtonKey: const ValueKey('batchDelete'),
        isFormValid: !isSaving && _name.text.trim().isNotEmpty,
        saveChanges: _save,
        onDelete: _delete,
        fields: [
          FormTextField(
            controller: _name,
            label: t.name,
            fieldKey: const ValueKey('batchName'),
            inputType: TextInputType.text,
            onChanged: () => setState(() {}),
          ),
          FormDateField(
            date: _boughtOn,
            label: t.boughtOn,
            onChanged: (date) => setState(() => _boughtOn = date),
            onCleared: () => setState(() => _boughtOn = null),
          ),
          FormTextField(
            controller: _note,
            label: t.notes,
            fieldKey: const ValueKey('batchNote'),
            inputType: TextInputType.multiline,
            onChanged: () => setState(() {}),
          ),
        ],
      );
}
