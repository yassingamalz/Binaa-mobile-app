/// Pictures described as data (BK-130): named parts made of simple vector
/// shapes in the picture's own units. The colouring engine fills the parts
/// one by one, the building engine puts them in place one after the
/// other. No Flutter imports.
library;

import 'dart:math';

import 'json_reader.dart';

/// Colours of the parts: the item colours (one colour per mode in the
/// design system) and the two of small details.
enum DrawingColor { purple, orange, green, blue, magenta, yellow, ink, white }

/// One shape of a part.
sealed class DrawingShape {
  const DrawingShape();

  /// Points whose box contains the shape (the control points of curves).
  List<Point<double>> get hull;

  factory DrawingShape.fromJson(JsonFields r) {
    final kind = r.string('kind');
    switch (kind) {
      case 'rect':
        return RectShape(
          x: _number(r, 'x'),
          y: _number(r, 'y'),
          w: _number(r, 'w', above: 0),
          h: _number(r, 'h', above: 0),
          r: r.has('r') ? _number(r, 'r') : 0,
        );
      case 'ellipse':
        return EllipseShape(
          cx: _number(r, 'cx'),
          cy: _number(r, 'cy'),
          rx: _number(r, 'rx', above: 0),
          ry: _number(r, 'ry', above: 0),
        );
      case 'path':
        return PathShape(_steps(r));
      default:
        throw r.error('kind', 'expected "rect", "ellipse" or "path"');
    }
  }

  static double _number(JsonFields r, String key, {double? above}) {
    final v = r.value(key);
    if (v is! num) throw r.error(key, 'expected a number');
    if (above != null && v <= above) throw r.error(key, 'must be > $above');
    return v.toDouble();
  }

  static final RegExp _token = RegExp(r'[MLQCZ]|-?\d+(?:\.\d+)?');
  static const Map<String, int> _numbersOf = {
    'M': 2,
    'L': 2,
    'Q': 4,
    'C': 6,
    'Z': 0,
  };

  static List<PathStep> _steps(JsonFields r) {
    final text = r.string('d');
    final steps = <PathStep>[];
    final rest = text.replaceAll(_token, '').replaceAll(RegExp(r'[\s,]'), '');
    if (rest.isEmpty && text.startsWith('M')) {
      final tokens = [for (final m in _token.allMatches(text)) m[0]!];
      var i = 0;
      while (i < tokens.length) {
        final command = tokens[i++];
        final count = _numbersOf[command];
        if (count == null) break;
        final numbers = <double>[];
        while (numbers.length < count && i < tokens.length) {
          final v = double.tryParse(tokens[i]);
          if (v == null) break;
          numbers.add(v);
          i++;
        }
        if (numbers.length != count) break;
        steps.add(PathStep(command, List.unmodifiable(numbers)));
        if (i == tokens.length) return List.unmodifiable(steps);
      }
    }
    throw r.error(
      'd',
      'expected a path of M, L, Q, C and Z with absolute numbers',
    );
  }
}

class RectShape extends DrawingShape {
  const RectShape({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.r = 0,
  });

  final double x;
  final double y;
  final double w;
  final double h;

  /// Radius of the corners.
  final double r;

  @override
  List<Point<double>> get hull => [Point(x, y), Point(x + w, y + h)];
}

class EllipseShape extends DrawingShape {
  const EllipseShape({
    required this.cx,
    required this.cy,
    required this.rx,
    required this.ry,
  });

  final double cx;
  final double cy;
  final double rx;
  final double ry;

  @override
  List<Point<double>> get hull => [
    Point(cx - rx, cy - ry),
    Point(cx + rx, cy + ry),
  ];
}

/// One command of a path: `M`, `L`, `Q`, `C` (absolute) or `Z`.
class PathStep {
  const PathStep(this.command, this.numbers);

  final String command;
  final List<double> numbers;
}

class PathShape extends DrawingShape {
  const PathShape(this.steps);

  final List<PathStep> steps;

  @override
  List<Point<double>> get hull => [
    for (final s in steps)
      for (var i = 0; i + 1 < s.numbers.length; i += 2)
        Point(s.numbers[i], s.numbers[i + 1]),
  ];
}

/// One part of a [Drawing].
class DrawingPart {
  DrawingPart({
    required this.partId,
    required this.color,
    required List<DrawingShape> shapes,
    this.labelKey,
    this.tint = 0,
    this.fixed = false,
  }) : shapes = List.unmodifiable(shapes);

  final String partId;

  /// Key of the part's name in the content strings; null only for a
  /// [fixed] part.
  final String? labelKey;
  final DrawingColor color;

  /// Lighter (up to 0.9) or darker (down to -0.9) than [color].
  final double tint;

  /// A detail that belongs to the picture (an eye, a window): never
  /// coloured or placed by the child.
  final bool fixed;
  final List<DrawingShape> shapes;

  /// The box around the part, in units of the drawing.
  late final Rectangle<double> box = _boxOf([
    for (final s in shapes) ...s.hull,
  ]);
}

/// A picture made of parts, painted in order (the first is at the back).
class Drawing {
  Drawing({
    required this.width,
    required this.height,
    required List<DrawingPart> parts,
  }) : parts = List.unmodifiable(parts);

  final double width;
  final double height;
  final List<DrawingPart> parts;

  /// The parts the child colours or places, in order.
  late final List<DrawingPart> active = List.unmodifiable([
    for (final p in parts)
      if (!p.fixed) p,
  ]);

  DrawingPart part(String partId) =>
      parts.firstWhere((p) => p.partId == partId);

  /// The box around [only] (all parts when null).
  Rectangle<double> boxOf([Set<String>? only]) => _boxOf([
    for (final p in parts)
      if (only == null || only.contains(p.partId)) ...[
        p.box.topLeft,
        p.box.bottomRight,
      ],
  ]);

  factory Drawing.fromJson(JsonFields r) {
    double side(String key) {
      final v = r.value(key) ?? 100;
      if (v is! num || v <= 0) throw r.error(key, 'expected a number above 0');
      return v.toDouble();
    }

    final raw = r.list('parts', minLength: 1);
    final parts = <DrawingPart>[];
    for (var i = 0; i < raw.length; i++) {
      final f = JsonFields(raw[i], '${r.path('parts')}[$i]');
      final id = f.string('partId');
      if (parts.any((p) => p.partId == id)) {
        throw f.error('partId', 'duplicate part $id');
      }
      final fixed = f.boolean('fixed', defaultValue: false);
      final tint = f.value('tint') ?? 0;
      if (tint is! num || tint.abs() > 0.9) {
        throw f.error('tint', 'expected a number from -0.9 to 0.9');
      }
      final shapes = f.list('shapes', minLength: 1);
      parts.add(
        DrawingPart(
          partId: id,
          labelKey: fixed ? f.optString('label') : f.string('label'),
          color: f.field(
            'color',
            (v) => DrawingColor.values.firstWhere(
              (c) => c.name == v,
              orElse: () =>
                  throw 'expected one of '
                      '${DrawingColor.values.map((c) => c.name).join(', ')}',
            ),
          ),
          tint: tint.toDouble(),
          fixed: fixed,
          shapes: [
            for (var k = 0; k < shapes.length; k++)
              DrawingShape.fromJson(
                JsonFields(shapes[k], '${f.path('shapes')}[$k]'),
              ),
          ],
        ),
      );
    }
    return Drawing(width: side('width'), height: side('height'), parts: parts);
  }
}

Rectangle<double> _boxOf(List<Point<double>> points) {
  var left = double.infinity;
  var top = double.infinity;
  var right = double.negativeInfinity;
  var bottom = double.negativeInfinity;
  for (final p in points) {
    left = min(left, p.x);
    top = min(top, p.y);
    right = max(right, p.x);
    bottom = max(bottom, p.y);
  }
  return points.isEmpty
      ? const Rectangle(0, 0, 0, 0)
      : Rectangle(left, top, right - left, bottom - top);
}
