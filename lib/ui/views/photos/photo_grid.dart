import 'dart:math';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/model/photo.dart';
import 'package:mona/data/providers/photo_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/pose_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/photos/photo_image.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class PhotoGrid extends StatefulWidget {
  final ValueChanged<Photo> onTap;

  const PhotoGrid({super.key, required this.onTap});

  @override
  State<PhotoGrid> createState() => _PhotoGridState();
}

/// @agent claude-opus-5-6
class _PhotoGridState extends State<PhotoGrid> {
  String? _chosenPose;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PhotoProvider>();
    final poses = provider.poses;
    final pose = poses.contains(_chosenPose) ? _chosenPose : null;
    final photos = [
      for (final photo in provider.photos)
        if (pose == null || photo.pose == pose) photo,
    ];
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final columns =
        max(2, MediaQuery.sizeOf(context).width ~/ (120 * scale.clamp(1, 1.5)));
    final months =
        photos.groupListsBy((it) => (it.takenOn.year, it.takenOn.month));
    final entries = <Object>[
      for (final month in months.values) ...[
        month.first.takenOn,
        ...month.slices(columns),
      ],
    ];

    return CustomScrollView(
      slivers: [
        if (poses.length > 1)
          SliverPadding(
            padding: pagePadding,
            sliver: SliverToBoxAdapter(
              child: Wrap(
                spacing: 8,
                children: [
                  for (final it in [null, ...poses])
                    ChoiceChip(
                      key: ValueKey('showPose_${it ?? ''}'),
                      label: Text(it == null ? t.allPoses : localizedPose(it)),
                      selected: it == pose,
                      onSelected: (_) => setState(() => _chosenPose = it),
                    ),
                ],
              ),
            ),
          ),
        SliverPadding(
          padding: pagePadding,
          sliver: SliverList.builder(
            itemCount: entries.length,
            itemBuilder: (context, index) => switch (entries[index]) {
              final List<Photo> row => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    for (final photo in row)
                      Expanded(
                        child: _PhotoTile(
                          photo,
                          onTap: () => widget.onTap(photo),
                        ),
                      ),
                    for (var i = row.length; i < columns; i++)
                      const Expanded(child: SizedBox()),
                  ],
                ),
              _ => Padding(
                  padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
                  child: Semantics(
                    header: true,
                    child: Text(
                      (entries[index + 1] as List<Photo>)
                          .first
                          .takenOn
                          .format(DateFormat.yMMMM(context.intlLanguageTag)),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ),
            },
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _PhotoTile extends StatelessWidget {
  final Photo photo;
  final VoidCallback onTap;

  const _PhotoTile(this.photo, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          key: ValueKey('photo_${photo.id}'),
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: PhotoImage(
                      context.read<PhotoProvider>().fileOf(photo),
                      label: context.localizedPhoto(photo),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                ExcludeSemantics(
                  child: Text(
                    '${localizedPose(photo.pose)}\n${context.localizedDay(photo)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
