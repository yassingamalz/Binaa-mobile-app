// BK-103: sizes of the portrait entry screens against their reference
// images. Widths are normalised to the screen / reference width; the
// rule (orchestrator, 2026-12-07) is app / reference within ±5 %.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Width of the laid-out text (widest line) of the [Text] keyed [key].
double textWidth(WidgetTester tester, String key) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(
      of: find.byKey(Key(key)),
      matching: find.byType(RichText),
      matchRoot: true,
    ),
  );
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(
      baseOffset: 0,
      extentOffset: paragraph.text.toPlainText().length,
    ),
  );
  var left = double.infinity;
  var right = double.negativeInfinity;
  for (final b in boxes) {
    if (b.left < left) left = b.left;
    if (b.right > right) right = b.right;
  }
  return right - left;
}

/// Expects [appWidth] / [screenWidth] to be within ±5 % of
/// [referenceWidth] / [referenceScreenWidth].
void expectReferenceWidth(
  String name,
  double appWidth,
  double screenWidth,
  double referenceWidth,
  double referenceScreenWidth,
) {
  final ratio =
      (appWidth / screenWidth) / (referenceWidth / referenceScreenWidth);
  expect(ratio, inInclusiveRange(0.95, 1.05), reason: '$name ratio $ratio');
}

/// Expects [appWidth] / [screenWidth] to be at least the reference share
/// [referenceWidth] / [referenceScreenWidth] (−5 % tolerance).
///
/// BK-103 review of 2026-12-07 (rule R6, docs/21): the user asked for a
/// bigger logo, titles, scene and buttons than the reference ("il
/// dimensionamento deve allargare un attimo le nostre cose"), so R5's
/// "within ±5 %" is relaxed to "not smaller than the reference" for these
/// elements. [maxRatio] keeps the growth reasonable.
void expectNotSmallerThanReference(
  String name,
  double appWidth,
  double screenWidth,
  double referenceWidth,
  double referenceScreenWidth, {
  double maxRatio = 1.6,
}) {
  final ratio =
      (appWidth / screenWidth) / (referenceWidth / referenceScreenWidth);
  expect(ratio, inInclusiveRange(0.95, maxRatio), reason: '$name ratio $ratio');
}

/// Largest vertical band (dp) not covered by any of [rects] between the
/// topmost and the bottommost of them: the empty space between content
/// groups (rule R6: at most about 6 % of the screen height).
double largestEmptyBand(Iterable<Rect> rects) {
  final spans = [
    for (final r in rects)
      if (!r.isEmpty) (r.top, r.bottom),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  if (spans.isEmpty) return 0;
  var largest = 0.0;
  var reach = spans.first.$2;
  for (final (top, bottom) in spans.skip(1)) {
    if (top > reach) largest = largest > top - reach ? largest : top - reach;
    if (bottom > reach) reach = bottom;
  }
  return largest;
}
