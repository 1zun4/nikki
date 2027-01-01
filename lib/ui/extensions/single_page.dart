import 'package:flutter/material.dart';

final _openPages = Expando<Map<Object, Route<void>>>();

/// @agent claude-opus-5-6
extension SinglePage on NavigatorState {
  Future<void> goTo(Object page, WidgetBuilder builder) async {
    if (_openRoute(page) case final open?) {
      popUntil((it) => it == open);
    } else {
      await _push(page, builder);
    }
  }

  Future<void> bringToTop(Object page, WidgetBuilder builder) {
    if (_openRoute(page) case final open?) removeRoute(open);
    return _push(page, builder);
  }

  Route<void>? _openRoute(Object page) => switch (_openPages[this]?[page]) {
        final route? when route.isActive => route,
        _ => null,
      };

  Future<void> _push(Object page, WidgetBuilder builder) {
    final route = MaterialPageRoute<void>(builder: builder);
    (_openPages[this] ??= {})[page] = route;
    return push(route);
  }
}
