import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:mona/data/model/course.dart';

/// @agent claude-opus-5-6
class CourseProvider extends ChangeNotifier {
  static const asset = 'assets/course/course.json';

  Course? _course;

  CourseProvider({Course? course}) : _course = course {
    if (course == null) _load();
  }

  Course? get course => _course;

  Future<void> _load() async {
    _course = CourseMapper.fromJson(await rootBundle.loadString(asset));
    notifyListeners();
  }
}
