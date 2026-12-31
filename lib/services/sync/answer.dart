import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:http/http.dart' as http;
import 'package:mona/services/sync/linked_app.dart';
import 'package:mona/util/string_parsing.dart';

const _largestAnswer = 10 * 1024 * 1024;

/// @agent claude-opus-5-6
class Answer {
  final int status;
  final String? location;
  final List<String> cookies;
  final Uint8List _body;

  const Answer(this.status, this._body,
      {this.location, this.cookies = const []});

  bool get isEmpty => _body.isEmpty;

  Object? json({String prefix = ''}) {
    try {
      final text = utf8.decode(_body);
      return jsonDecode(
          text.startsWith(prefix) ? text.substring(prefix.length) : text);
    } on FormatException {
      throw SyncProblem.nonsense;
    }
  }

  void check() {
    if (status == 429) throw SyncProblem.busy;
    if (status == 408) throw SyncProblem.unreachable;
    if (status >= 300) throw SyncProblem.failed;
  }
}

/// @agent claude-opus-5-6
extension Answers on http.Client {
  Future<Answer> ask(
    String method,
    Uri address, {
    Map<String, String> headers = const {},
    Map<String, String>? form,
    Object? json,
    bool followRedirects = false,
  }) async {
    final request = http.Request(method, address)
      ..followRedirects = followRedirects
      ..headers.addAll(headers);
    if (form != null) request.bodyFields = form;
    if (json != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(json);
    }
    try {
      return await _answer(request).timeout(const Duration(seconds: 30));
    } on SyncProblem {
      rethrow;
    } on Exception {
      throw SyncProblem.unreachable;
    }
  }

  Future<Answer> _answer(http.Request request) async {
    final response = await send(request);
    final body = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      body.add(chunk);
      if (body.length > _largestAnswer) throw SyncProblem.nonsense;
    }
    return Answer(
      response.statusCode,
      body.takeBytes(),
      location: response.headers['location'],
      cookies: response.headersSplitValues['set-cookie'] ?? const [],
    );
  }
}

/// @agent claude-opus-5-6
class Sieve {
  int leftOut = 0;

  double? number(Object? raw, {double max = 1e7}) {
    if (raw == null) return null;
    final number = switch (raw) {
      num() => raw.toDouble(),
      String() => double.tryParse(raw.trim()),
      _ => null,
    };
    if (number != null && number >= 0 && number <= max) return number;
    leftOut++;
    return null;
  }

  double? positive(Object? raw, {double max = 1e7}) =>
      switch (number(raw, max: max)) {
        final number? when number > 0 => number,
        _ => null,
      };

  DateTime? time(Object? raw) => _plausible(switch (raw) {
        String() => wallTime(raw.trim()),
        DateTime() => raw,
        _ => null,
      });

  String? day(Object? raw) => switch (time(raw)) {
        final time? => dayOf(time),
        null => null,
      };

  DateTime? _plausible(DateTime? time) {
    final now = clock.now();
    if (time != null &&
        time.year >= 2000 &&
        time.isBefore(DateTime(now.year, now.month, now.day + 2))) {
      return time;
    }
    leftOut++;
    return null;
  }
}

/// @agent claude-opus-5-6
String dayOf(DateTime time) => time.toIso8601String().substring(0, 10);

/// @agent claude-opus-5-6
String? textIn(Object? raw) => switch (raw) {
      final String text when text.trim().isNotEmpty =>
        text.trim().length > 500 ? text.trim().substring(0, 500) : text.trim(),
      _ => null,
    };

/// @agent claude-opus-5-6
Map<String, Object?> mapIn(Object? raw) =>
    raw is Map<String, Object?> ? raw : throw SyncProblem.nonsense;

/// @agent claude-opus-5-6
List<Object?> listIn(Object? raw) =>
    raw is List<Object?> ? raw : throw SyncProblem.nonsense;
