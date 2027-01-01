import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/photo.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/i18n/helpers/pose_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/photos/compare_photos_page.dart';
import 'package:mona/ui/views/photos/edit_photo_page.dart';
import 'package:mona/ui/views/photos/photo_grid.dart';
import 'package:mona/ui/views/photos/photo_settings_page.dart';
import 'package:mona/ui/views/supplies/photo_page.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/private_screen.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class PhotosPage extends StatelessWidget {
  const PhotosPage({super.key});

  void _open(BuildContext context, Widget page, {bool isDialog = false}) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: isDialog,
          builder: (_) => page,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PhotoProvider>();
    final photos = provider.photos;
    return PrivateScreen(
      child: Scaffold(
        appBar: AppBar(
          title: Text(t.progressPhotos),
          actions: [
            IconButton(
              key: const ValueKey('comparePhotos'),
              tooltip: photos.length < 2 ? t.compareNeedsTwo : t.comparePhotos,
              icon: const Icon(Symbols.compare_rounded),
              onPressed: photos.length < 2
                  ? null
                  : () => _open(context, const ComparePhotosPage()),
            ),
            IconButton(
              key: const ValueKey('photoSettings'),
              tooltip: t.photoSettings,
              icon: const Icon(Symbols.tune_rounded),
              onPressed: () => _open(context, const PhotoSettingsPage()),
            ),
          ],
        ),
        body: SafeArea(
          child: provider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : photos.isEmpty
                  ? Center(
                      child: SingleChildScrollView(
                        padding: pagePadding,
                        child: Text(
                          t.noProgressPhotos,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : PhotoGrid(
                      onTap: (photo) =>
                          _open(context, _ShownPhoto(photo.id), isDialog: true),
                    ),
        ),
        floatingActionButton: FloatingActionButton(
          key: const ValueKey('addPhoto'),
          tooltip: t.addProgressPhoto,
          onPressed: () =>
              _open(context, const EditPhotoPage(), isDialog: true),
          child: const Icon(Symbols.add_rounded),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _ShownPhoto extends StatelessWidget {
  final int id;

  const _ShownPhoto(this.id);

  Future<void> _delete(BuildContext context, Photo photo) async {
    final photos = context.read<PhotoProvider>();
    final navigator = Navigator.of(context);
    final isConfirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deleteProgressPhoto,
      content: t.deleteProgressPhotoHint,
    );
    if (isConfirmed != true) return;
    navigator.pop();
    await photos.delete(photo);
  }

  @override
  Widget build(BuildContext context) {
    final photos = context.watch<PhotoProvider>();
    final photo = photos.photoById(id);
    if (photo == null) return const PrivateScreen(child: Scaffold());
    return PrivateScreen(
      child: PhotoPage(
        name: context.localizedPhoto(photo),
        photo: photos.fileOf(photo),
        actions: [
          IconButton(
            key: const ValueKey('editPhoto'),
            tooltip: t.editProgressPhoto,
            icon: const Icon(Symbols.edit_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => EditPhotoPage(photo: photo),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('deletePhoto'),
            tooltip: t.delete,
            icon: const Icon(Symbols.delete_rounded),
            onPressed: () => _delete(context, photo),
          ),
        ],
      ),
    );
  }
}
