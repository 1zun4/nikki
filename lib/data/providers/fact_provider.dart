import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:mona/data/model/fact.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class FactProvider extends ChangeNotifier {
  List<FactTopic> _topics = [];
  bool _isLoading = true;

  FactProvider() {
    _init();
  }

  bool get isLoading => _isLoading;
  List<FactTopic> get topics => _topics;

  Fact? factById(String id) => _topics
      .expand((topic) => topic.facts)
      .firstWhereOrNull((fact) => fact.id == id);

  Future<void> _init() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    _topics = [
      for (final asset in manifest.listAssets())
        if (asset.startsWith('assets/facts/') && asset.endsWith('.json'))
          FactTopicMapper.fromJson(await rootBundle.loadString(asset)),
    ];
    _isLoading = false;
    notifyListeners();
  }
}
