import 'dart:convert';
import 'dart:io';

const _textsAboutMona = {'donateDescription', 'translateAppDescription'};

/// @agent claude-opus-5-6
Map<String, dynamic> nikkiTexts(File monaFile) {
  final mona = jsonDecode(monaFile.readAsStringSync()) as Map<String, dynamic>;
  final own =
      File('${monaFile.parent.path}/nikki/${monaFile.uri.pathSegments.last}');
  return {
    for (final MapEntry(:key, :value) in mona.entries)
      key: _textsAboutMona.contains(key) ? value : _renamed(value as String),
    if (own.existsSync())
      ...jsonDecode(own.readAsStringSync()) as Map<String, dynamic>,
  };
}

String _renamed(String text) => text.replaceAll(RegExp(r'\bMona\b'), 'Nikki');
