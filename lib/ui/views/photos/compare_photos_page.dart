import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/photo.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/pose_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/views/photos/photo_grid.dart';
import 'package:mona/ui/views/photos/photo_image.dart';
import 'package:mona/ui/widgets/private_screen.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class ComparePhotosPage extends StatefulWidget {
  const ComparePhotosPage({super.key});

  @override
  State<ComparePhotosPage> createState() => _ComparePhotosPageState();
}

/// @agent claude-opus-5-6
class _ComparePhotosPageState extends State<ComparePhotosPage> {
  late final List<int?> _ids;

  @override
  void initState() {
    super.initState();
    final photos = context.read<PhotoProvider>().photos;
    final (first, last) = _firstAndLast(photos);
    _ids = [first?.id, last?.id];
  }

  static (Photo?, Photo?) _firstAndLast(List<Photo> photos) {
    final pose = photos.map((it) => it.pose).firstWhereOrNull(
        (pose) => photos.where((it) => it.pose == pose).length > 1);
    final compared =
        pose == null ? photos : photos.where((it) => it.pose == pose).toList();
    return (compared.lastOrNull, compared.firstOrNull);
  }

  Future<void> _change(int side) async {
    final photo = await Navigator.of(context).push(
      MaterialPageRoute<Photo>(
        fullscreenDialog: true,
        builder: (context) => PrivateScreen(
          child: Scaffold(
            appBar: AppBar(title: Text(t.choosePhoto)),
            body: SafeArea(
              child: PhotoGrid(onTap: Navigator.of(context).pop),
            ),
          ),
        ),
      ),
    );
    if (photo != null) setState(() => _ids[side] = photo.id);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PhotoProvider>();
    final photos = [
      for (final id in _ids) id == null ? null : provider.photoById(id),
    ];
    return PrivateScreen(
      child: Scaffold(
        appBar: AppBar(title: Text(t.comparePhotos)),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Row(
                  spacing: 2,
                  children: [
                    for (final photo in photos)
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 9 / 16,
                          child: photo == null
                              ? const SizedBox()
                              : PhotoImage(
                                  provider.fileOf(photo),
                                  label: context.localizedPhoto(photo),
                                  fit: BoxFit.contain,
                                ),
                        ),
                      ),
                  ],
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (side, photo) in photos.indexed)
                      Expanded(child: _caption(side, photo)),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _caption(int side, Photo? photo) {
    final text = Theme.of(context).textTheme;
    final unit = context.select((PreferencesService p) => p.weightUnit);
    final weight = context
        .watchBodyReport()
        .days
        .firstWhereOrNull((it) => it.date == photo?.takenOn)
        ?.weightKg;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          if (photo != null) ...[
            Text(
              context.localizedDay(photo),
              style: text.titleMedium,
              textAlign: TextAlign.center,
            ),
            Text(
              weight == null
                  ? t.noWeightThatDay
                  : unit.format(weight, context.intlLanguageTag),
              key: ValueKey('comparedWeight_$side'),
              style: text.bodyMedium,
              textAlign: TextAlign.center,
            ),
            Text(
              localizedPose(photo.pose),
              style: text.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
          IconButton(
            key: ValueKey('changePhoto_$side'),
            tooltip: t.changePhoto,
            icon: const Icon(Symbols.photo_library_rounded),
            onPressed: () => _change(side),
          ),
        ],
      ),
    );
  }
}
