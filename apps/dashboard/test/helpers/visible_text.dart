import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Codes of the data and the project a specialist or parent must never
/// read (BK-124, U10 and U18): activity, engine, content set and off-screen
/// task IDs, skills, levels, backlog and decision numbers, keys and enum
/// names of the activity files.
final internalCode = RegExp(
  r'\b(ACT-[A-Z]|ENG\.|CS-[A-Z]|OST-[A-Z]|AR-\d|BK-\d+|U\d{2}\b|W\d{2}\b'
  r'|[DL]\d+\b|[A-Z]{3}\.[A-Z]{3}\b|(COG|ATT|VIS|AUD|LNG|MOT|SOC|ACA|DLS)\b)'
  r'|\b[a-z]+_[a-z_]+\b|\b[a-z]+[A-Z][a-zA-Z]+\b|\b[a-z_]+\.[a-z]+_[a-z_]+\b'
  r'|\bJSON\b|[{}\[\]]|\bnull\b|\bpending\s+D',
);

/// Smallest text a member of staff reads (docs/10: labels 12).
const minStaffText = 12.0;

/// Every text on the screen, also below the fold when it is built: labels,
/// fields, tooltips and texts for screen readers.
Set<String> visibleTexts(WidgetTester tester) => {
  for (final e in find.byType(RichText).evaluate())
    (e.widget as RichText).text.toPlainText(includePlaceholders: false),
  for (final e in find.byType(EditableText).evaluate())
    (e.widget as EditableText).controller.text,
  for (final e in find.byType(Tooltip).evaluate())
    (e.widget as Tooltip).message ?? '',
  for (final e in find.byType(Semantics).evaluate())
    (e.widget as Semantics).properties.label ?? '',
}..removeWhere((t) => t.trim().isEmpty);

/// Texts that show an internal code. E-mail addresses and links are left
/// out.
List<String> textsWithCodes(Iterable<String> texts) => [
  for (final t in texts)
    if (internalCode.hasMatch(
      t.replaceAll(RegExp(r'\S+@\S+|https?://\S+'), ''),
    ))
      t,
];

/// Icons are characters of the private use area.
bool _isIconOrEmpty(String? text) =>
    text == null ||
    text.runes.every((r) => r >= 0xE000 && r <= 0x10FFFF || r <= 0x20);

/// Texts drawn smaller than [minStaffText] (icons are left out).
List<String> tooSmallTexts(WidgetTester tester) {
  final small = <String>[];
  for (final e in find.byType(RichText).evaluate()) {
    final paragraph = e.renderObject! as RenderParagraph;
    paragraph.text.visitChildren((span) {
      if (span is TextSpan && !_isIconOrEmpty(span.text)) {
        final style = span.style ?? paragraph.text.style;
        final size = style?.fontSize ?? paragraph.text.style?.fontSize ?? 14;
        if (paragraph.textScaler.scale(size) < minStaffText) {
          small.add('${span.text} ($size)');
        }
      }
      return true;
    });
  }
  return small;
}

/// Texts with less contrast than WCAG AA (docs/10: 4.5, or 3 for large
/// text), from the colour of the text and the surfaces painted behind it.
/// Flutter's `textContrastGuideline` measures anti-aliased pixels, which
/// is not stable for small Arabic text. Inactive controls are left out, as
/// in WCAG.
List<String> lowContrastTexts(WidgetTester tester) {
  final low = <String>{};
  for (final e in find.byType(RichText).evaluate()) {
    final paragraph = e.renderObject! as RenderParagraph;
    final background = _background(e);
    paragraph.text.visitChildren((span) {
      if (span is! TextSpan || _isIconOrEmpty(span.text)) return true;
      final style = (paragraph.text.style ?? const TextStyle()).merge(
        span.style,
      );
      final color = style.color;
      if (color == null || color.a < 0.5) return true;
      final ratio = _contrast(Color.alphaBlend(color, background), background);
      final size = style.fontSize ?? 14;
      final bold = (style.fontWeight?.value ?? 400) >= 700;
      final needed = size >= 24 || (bold && size >= 18.66) ? 3.0 : 4.5;
      if (ratio < needed) {
        low.add('${span.text} (${ratio.toStringAsFixed(2)})');
      }
      return true;
    });
  }
  return low.toList();
}

double _contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}

/// The colour behind [element]: its ancestors' fills, nearest on top.
Color _background(Element element) {
  final layers = <Color>[];
  element.visitAncestorElements((a) {
    final w = a.widget;
    final decoration = switch (w) {
      DecoratedBox(:final decoration) => decoration,
      Ink(:final decoration) => decoration,
      _ => null,
    };
    final color = switch (w) {
      ColoredBox(:final color) => color,
      Material(:final color, :final type)
          when type != MaterialType.transparency =>
        color ?? Theme.of(a).canvasColor,
      _ => switch (decoration) {
        BoxDecoration(:final color) => color,
        ShapeDecoration(:final color) => color,
        _ => null,
      },
    };
    if (color != null && color.a > 0) layers.add(color);
    return color == null || color.a < 1;
  });
  var result = const Color.from(alpha: 1, red: 1, green: 1, blue: 1);
  for (final c in layers.reversed) {
    result = Color.alphaBlend(c, result);
  }
  return result;
}
