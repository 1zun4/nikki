import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/photos_in_backups_tile.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class PhotoSettingsPage extends StatelessWidget {
  const PhotoSettingsPage({super.key});

  Future<void> _deleteAll(BuildContext context, int count) async {
    final photos = context.read<PhotoProvider>();
    final isConfirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deleteProgressPhotosQuestion(count: count),
      content: t.deleteProgressPhotoHint,
    );
    if (isConfirmed == true) await photos.deleteAll();
  }

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    final count = context.watch<PhotoProvider>().photos.length;
    return Scaffold(
      appBar: AppBar(title: Text(t.photoSettings)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: pagePadding,
          child: TitledCard(
            children: [
              const PhotosInBackupsTile(),
              SwitchTile(
                key: const ValueKey('allowPhotoScreenshots'),
                title: t.allowPhotoScreenshots,
                subtitle: t.allowPhotoScreenshotsHint,
                value: preferences.allowsPhotoScreenshots,
                onChanged: preferences.setAllowsPhotoScreenshots,
              ),
              if (count > 0)
                TappableListTile(
                  key: const ValueKey('deleteAllPhotos'),
                  leading: Icon(
                    Symbols.delete_rounded,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: t.deleteProgressPhotos,
                  onTap: () => _deleteAll(context, count),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
