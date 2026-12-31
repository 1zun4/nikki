import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mona/util/ids.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  const limit = 0x10000000000000;

  test('the same thing has the same id everywhere and forever', () {
    expect(idFor('scale', 'a'), 993819846620902);
    expect(idFor('scale', 'a'), idFor('scale', 'a'));
  });

  test('source and key do not run into each other', () {
    expect(idFor('scale', 'a/b'), isNot(idFor('scale/a', 'b')));
    expect(idFor('scale', 'a'), isNot(idFor('watch', 'a')));
  });

  test('ids use 52 bits, also in a browser', () {
    final ids = [
      for (var i = 0; i < 2000; i++) ...[randomId(), idFor('test', '$i')],
    ];

    expect(ids.toSet(), hasLength(ids.length));
    expect(ids, everyElement(allOf(greaterThan(0), lessThan(limit))));
    expect(ids.where((id) => id >= limit ~/ 2), hasLength(greaterThan(1700)));
    expect(ids.where((id) => id.isOdd), hasLength(greaterThan(1700)));
  });

  test("Mona's counter is no creation time", () {
    expect(isCreationTime(612), isFalse);
    expect(isCreationTime(DateTime.utc(2025, 12, 7).millisecondsSinceEpoch),
        isTrue);
    expect(isCreationTime(DateTime.utc(2100).millisecondsSinceEpoch), isFalse);
    expect(isCreationTime(idFor('other', 'sched-1')), isFalse);
  });

  test('ids avoid bit shifts that break in a browser', () {
    expect(File('lib/util/ids.dart').readAsStringSync(), isNot(contains('<<')));
  });
}
