import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// @agent claude-opus-5-6
void expectLabelsApart(WidgetTester tester, String reason) {
  for (final chart in tester.elementList(find.byType(LineChart))) {
    final labels = find.descendant(
      of: find.byElementPredicate((it) => it == chart),
      matching: find.descendant(
          of: find.byType(SideTitleWidget), matching: find.byType(Text)),
    );
    final boxes = [
      for (final label in labels.evaluate())
        (
          (label.widget as Text).data,
          tester.getRect(find.byElementPredicate((it) => it == label)),
        ),
    ];
    for (final (index, (text, box)) in boxes.indexed) {
      for (final (other, otherBox) in boxes.skip(index + 1)) {
        expect(box.inflate(1.5).overlaps(otherBox), isFalse,
            reason: '$reason: $text, $other');
      }
    }
  }
}

/// @agent claude-opus-5-6
Set<String> cutTexts(WidgetTester tester) => {
      for (final text in tester.allRenderObjects.whereType<RenderParagraph>())
        if (text.didExceedMaxLines) text.text.toPlainText(),
    };

/// @agent claude-opus-5-6
Set<String> brokenWords(WidgetTester tester) => {
      for (final text in tester.allRenderObjects.whereType<RenderParagraph>())
        for (final word
            in RegExp(r'[^\s\uFFFC/-]+').allMatches(text.text.toPlainText()))
          if (text
                  .getBoxesForSelection(TextSelection(
                    baseOffset: word.start,
                    extentOffset: word.end,
                  ))
                  .map((box) => box.top.round())
                  .toSet()
                  .length >
              1)
            word[0]!,
    };
