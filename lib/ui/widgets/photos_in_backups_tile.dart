import 'package:flutter/material.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/widgets/switch_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class PhotosInBackupsTile extends StatelessWidget {
  const PhotosInBackupsTile({super.key});

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesService>();
    return SwitchTile(
      key: const ValueKey('photosInBackups'),
      title: t.photosInBackups,
      subtitle: t.photosInBackupsHint,
      value: preferences.photosInBackups,
      onChanged: preferences.setPhotosInBackups,
    );
  }
}
