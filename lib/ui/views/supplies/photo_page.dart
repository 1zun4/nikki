import 'dart:io';

import 'package:flutter/material.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/titled_card.dart';

/// @agent claude-opus-5-6
class PhotoPage extends StatelessWidget {
  final String name;
  final File? photo;
  final List<Widget> actions;

  const PhotoPage({
    super.key,
    required this.name,
    required this.photo,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(name), actions: actions),
        body: SafeArea(
          child: switch (photo) {
            null => _problem(t.photoMissing),
            final photo => InteractiveViewer(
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
                    errorBuilder: (_, __, ___) => _problem(t.photoUnreadable),
                  ),
                ),
              ),
          },
        ),
      );

  Widget _problem(String text) => Padding(
        padding: const EdgeInsets.all(24),
        child: ProblemText(text),
      );
}
