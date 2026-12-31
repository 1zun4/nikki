import 'dart:io';

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
class PhotoImage extends StatelessWidget {
  final File? photo;
  final String label;
  final BoxFit fit;

  const PhotoImage(
    this.photo, {
    super.key,
    required this.label,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final photo = this.photo;
          if (photo == null) {
            return _Broken(
              icon: Symbols.broken_image_rounded,
              label: '$label. ${t.photoMissing}',
            );
          }
          final width =
              constraints.maxWidth * MediaQuery.devicePixelRatioOf(context);
          return Image.file(
            photo,
            width: constraints.maxWidth,
            height: constraints.hasBoundedHeight ? constraints.maxHeight : null,
            cacheWidth: (width * (fit == BoxFit.cover ? 1.5 : 1)).ceil(),
            fit: fit,
            semanticLabel: label,
            errorBuilder: (_, __, ___) => _Broken(
              icon: Symbols.image_not_supported_rounded,
              label: '$label. ${t.photoUnreadable}',
            ),
          );
        },
      );
}

/// @agent claude-opus-5-6
class _Broken extends StatelessWidget {
  final IconData icon;
  final String label;

  const _Broken({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Center(child: Icon(icon, semanticLabel: label)),
      );
}
