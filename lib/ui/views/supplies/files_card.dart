import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart' show ImagePicker, ImageSource;
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/stored_file.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/distribution.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/ui/views/supplies/photo_page.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class FilesCard extends StatefulWidget {
  final FileHolder holder;
  final int id;
  final String? title;

  const FilesCard({
    super.key,
    required this.holder,
    required this.id,
    this.title,
  });

  @override
  State<FilesCard> createState() => _FilesCardState();
}

/// @agent claude-opus-5-6
class _FilesCardState extends State<FilesCard> {
  bool _isBusy = false;

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _unlessBusy(Future<void> Function() action) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await action();
    } on PlatformException catch (error) {
      _say(error.code == 'camera_access_denied'
          ? t.cameraDenied
          : t.fileFailed(error: error));
    } catch (error) {
      _say(t.fileFailed(error: error));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _add(Future<XFile?> Function() pick) => _unlessBusy(() async {
        final supplies = context.read<SupplyItemProvider>();
        final picked = await pick();
        if (picked == null) return;
        try {
          final file = await supplies.addFile(
            widget.holder,
            widget.id,
            path: picked.path,
            name: picked.name,
          );
          if (file == null) _say(t.fileUnsupported);
        } finally {
          await FileStore.deletePicked(picked.path);
        }
      });

  Future<XFile?> _choose() => openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'PDF, JPG, PNG',
            extensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'gif', 'heic'],
            mimeTypes: ['image/*', 'application/pdf'],
            uniformTypeIdentifiers: ['public.image', 'com.adobe.pdf'],
          ),
        ],
      );

  Future<XFile?> _photograph() => ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 2400,
        maxHeight: 2400,
        imageQuality: 85,
      );

  Future<void> _show(StoredFile file, File content) => _unlessBusy(() async {
        if (file.type.isPhoto) {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => PhotoPage(name: file.name, photo: content),
            ),
          );
          return;
        }
        final result =
            await OpenFilex.open(content.path, type: file.type.mimeType);
        if (result.type != ResultType.done) _say(t.noAppForFile);
      });

  Future<void> _delete(StoredFile file) => _unlessBusy(() async {
        final supplies = context.read<SupplyItemProvider>();
        final isConfirmed = await Dialogs.confirmDeleteDialog(
          context: context,
          title: t.deleteItem(name: file.name),
        );
        if (isConfirmed == true) await supplies.deleteFile(file);
      });

  @override
  Widget build(BuildContext context) {
    final supplies = context.watch<SupplyItemProvider>();
    return TitledCard(
      title: widget.title ?? t.photosAndCertificates,
      children: [
        for (final file in supplies.filesOf(widget.holder, widget.id))
          _tile(file, supplies.contentOf(file)),
        if (isAndroid)
          TappableListTile(
            key: const ValueKey('takePhoto'),
            leading: const Icon(Symbols.photo_camera_rounded),
            title: t.takePhoto,
            onTap: _isBusy ? null : () => _add(_photograph),
          ),
        TappableListTile(
          key: const ValueKey('chooseFile'),
          leading: const Icon(Symbols.attach_file_rounded),
          title: t.chooseFile,
          subtitle: t.photosAndCertificatesHint,
          onTap: _isBusy ? null : () => _add(_choose),
        ),
      ],
    );
  }

  Widget _tile(StoredFile file, File? content) {
    final date = file.addedOn.format(DateFormat.yMMMd(context.intlLanguageTag));
    return TappableListTile(
      key: ValueKey('file_${file.id}'),
      leading: switch (content) {
        null => const Icon(Symbols.broken_image_rounded),
        final photo when file.type.isPhoto => ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              photo,
              width: 40,
              height: 40,
              cacheWidth: 120,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, __, ___) => const Icon(Symbols.image_rounded),
            ),
          ),
        _ => const Icon(Symbols.picture_as_pdf_rounded),
      },
      title: file.name,
      subtitle: content == null ? '$date\n${t.fileMissing}' : date,
      trailing: IconButton(
        key: ValueKey('deleteFile_${file.id}'),
        tooltip: '${t.delete}: ${file.name}',
        icon: const Icon(Symbols.delete_rounded),
        onPressed: _isBusy ? null : () => _delete(file),
      ),
      onTap: content == null || _isBusy ? null : () => _show(file, content),
    );
  }
}
