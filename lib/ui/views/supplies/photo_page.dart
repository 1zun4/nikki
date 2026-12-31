import 'dart:io';

import 'package:flutter/material.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/titled_card.dart';

/// @agent claude-opus-5-6
class PhotoPage extends StatelessWidget {
  final String name;
  final File photo;

  const PhotoPage({super.key, required this.name, required this.photo});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(name)),
        body: SafeArea(
          child: InteractiveViewer(
            maxScale: 8,
            child: Center(
              child: Image(
                image: ResizeImage(
                  FileImage(photo),
                  width: 4096,
                  height: 4096,
                  policy: ResizeImagePolicy.fit,
                ),
                semanticLabel: name,
                errorBuilder: (_, __, ___) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: ProblemText(t.photoUnreadable),
                ),
              ),
            ),
          ),
        ),
      );
}
