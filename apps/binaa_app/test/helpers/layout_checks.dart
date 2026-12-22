// BK-095: automated overlap and clipping checks for the child screens.
//
// For the screen that is currently pumped, [layoutProblems] collects:
// - text (and icon glyphs) outside the screen, or cut by a clip or the
//   edge of a scroll view (a text fully below the fold of a scroll view
//   that can scroll is allowed);
// - text or a foreground element (language switch, logo, buttons, chips,
//   tip card) that intersects a decoration: the visible part of the mascot
//   and scene images, plants, hills, rays, sparks (widgets keyed `deco_*`),
//   the world icons, and every solid wave of `SceneWaves` (washes of at
//   most 35 % opacity are background tints and allowed under text);
// - two texts that intersect each other;
// - texts that lose lines or words to `maxLines` (BK-096);
// - world icons and rays that leave their tile, and tiles or rail items
//   that are not fully visible.
// RenderFlex overflows are reported by the test framework itself
// (`tester.takeException()`).
import 'package:binaa_app/src/common/illustrations.dart';
import 'package:binaa_app/src/common/scene_waves.dart';
import 'package:binaa_app/src/welcome/welcome_waves.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Keys of foreground elements that decorations must not cover.
const List<String> foregroundKeys = [
  'languageSwitch',
  'binaaLogo',
  'getStartedButton',
  'signInButton',
  'startTrainingButton',
  // BK-099 child home C01.
  'childAvatar',
  'starsCounter',
  'badgesCounter',
  // BK-101 coming-soon page.
  'comingSoonHeader',
  'comingSoonUpdateBadge',
  'comingSoonLookForward',
  'comingSoonBackHomeButton',
  'comingSoonExploreButton',
  // BK-103 picker A04 and portrait coming-soon page.
  'pickerBackButton',
  'portraitBackButton',
  // D71 first game: player C05 and completed C06.
  'promptText',
  'promptReplay',
  'playerPause',
  'playerHint',
  'feedbackPraise',
  'feedbackTryAgain',
  'completedPraise',
  'completedStars',
  'completedNewActivity',
  'completedBack',
];

/// Pixels of tolerance (anti-aliasing, line boxes that touch).
const double _tolerance = 1;

class _Box {
  _Box(this.name, this.rect);

  final String name;
  final Rect rect;

  @override
  String toString() => '$name ${_fmt(rect)}';
}

class _Obstacle {
  _Obstacle(
    this.name,
    this.object, {
    this.rect,
    this.path,
    this.background = false,
    this.textsOnly = false,
  });

  final String name;
  final RenderObject object;
  final Rect? rect;
  final Path? path;

  /// Painted behind all content (see [layoutProblems]).
  final bool background;

  /// Only texts are checked (world icons next to buttons and arrows).
  final bool textsOnly;
}

class _Front {
  _Front(
    this.name,
    this.rect,
    this.object, {
    this.text = false,
    this.strict = false,
    this.onPicture = false,
  });

  final String name;
  final Rect rect;
  final RenderObject object;
  final bool text;
  final bool strict;

  /// Text written on a picture (inside a widget keyed `onPicture_*`).
  final bool onPicture;
}

/// Whether [object] sits on an opaque surface (card, tile, rail, button)
/// that is not also under [decoration].
bool _onSurface(RenderObject object, RenderObject decoration) {
  final below = <RenderObject>{};
  for (RenderObject? o = decoration; o != null; o = o.parent) {
    below.add(o);
  }
  bool opaque(Color? c) => c != null && c.a >= 0.6;
  for (var o = object.parent; o != null; o = o.parent) {
    if (below.contains(o)) return false;
    final surface = switch (o) {
      RenderDecoratedBox(:final decoration) =>
        decoration is BoxDecoration &&
            (opaque(decoration.color) || decoration.gradient != null),
      RenderPhysicalShape(:final color) => opaque(color),
      RenderPhysicalModel(:final color) => opaque(color),
      _ => false,
    };
    if (surface) return true;
  }
  return false;
}

String _fmt(Rect r) =>
    '(${r.left.toStringAsFixed(1)}, ${r.top.toStringAsFixed(1)}, '
    '${r.right.toStringAsFixed(1)}, ${r.bottom.toStringAsFixed(1)})';

Rect _global(RenderBox box, [Rect? local]) => MatrixUtils.transformRect(
  box.getTransformTo(null),
  local ?? Offset.zero & box.size,
);

bool _clips(RenderObject o) => switch (o) {
  RenderClipRect(:final clipBehavior) => clipBehavior != Clip.none,
  RenderClipRRect(:final clipBehavior) => clipBehavior != Clip.none,
  RenderClipOval(:final clipBehavior) => clipBehavior != Clip.none,
  RenderClipPath(:final clipBehavior) => clipBehavior != Clip.none,
  RenderPhysicalShape(:final clipBehavior) => clipBehavior != Clip.none,
  RenderPhysicalModel(:final clipBehavior) => clipBehavior != Clip.none,
  RenderAbstractViewport() => true,
  _ => false,
};

/// The part of [rect] (global) left visible by the clipping ancestors of
/// [object], and the nearest scroll viewport, if any. With [viewports]
/// false the clips of scroll views are ignored (content past the fold).
(Rect, RenderAbstractViewport?) _visible(
  RenderObject object,
  Rect rect, {
  bool viewports = true,
}) {
  var visible = rect;
  RenderAbstractViewport? viewport;
  for (var o = object.parent; o != null; o = o.parent) {
    if (!viewports && o is RenderAbstractViewport) {
      viewport ??= o;
      continue;
    }
    if (o is RenderBox && o.hasSize && _clips(o)) {
      visible = visible.intersect(_global(o));
      if (o is RenderAbstractViewport && viewport == null) {
        viewport = o as RenderAbstractViewport;
      }
    }
  }
  return (visible, viewport);
}

bool _hidden(RenderObject object) {
  for (RenderObject? o = object; o != null; o = o.parent) {
    if (o is RenderOffstage && o.offstage) return true;
    if (o is RenderOpacity && o.opacity == 0) return true;
  }
  return false;
}

bool _inside(Rect inner, Rect outer) =>
    inner.left >= outer.left - _tolerance &&
    inner.top >= outer.top - _tolerance &&
    inner.right <= outer.right + _tolerance &&
    inner.bottom <= outer.bottom + _tolerance;

bool _overlaps(Rect a, Rect b) {
  final i = a.intersect(b);
  return i.width > _tolerance && i.height > _tolerance;
}

bool _pathOverlaps(Path path, Rect rect) {
  final hit = Path.combine(
    PathOperation.intersect,
    path,
    Path()..addRect(rect.deflate(_tolerance)),
  ).getBounds();
  return hit.width > _tolerance && hit.height > _tolerance;
}

String _keyName(Key? key) =>
    key is ValueKey<String> ? key.value : (key?.toString() ?? '?');

/// Texts and icon glyphs with their tight (glyph line box) global rects.
List<(_Box, RenderParagraph)> _texts(WidgetTester tester) {
  final result = <(_Box, RenderParagraph)>[];
  for (final p
      in tester.allRenderObjects.whereType<RenderParagraph>().toSet()) {
    if (!p.attached || !p.hasSize || _hidden(p)) continue;
    final plain = p.text.toPlainText();
    if (plain.trim().isEmpty) continue;
    final boxes = p.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: plain.length),
    );
    if (boxes.isEmpty) continue;
    var local = boxes.first.toRect();
    for (final b in boxes.skip(1)) {
      local = local.expandToInclude(b.toRect());
    }
    // Tight glyph boxes use the font's ascent and descent, which can exceed
    // the line box; keep the paragraph's own height.
    local = local.intersect(Offset.zero & p.size);
    final icon = plain.runes.every((r) => r >= 0xE000 && r <= 0xF8FF);
    final label = icon
        ? 'icon U+${plain.runes.first.toRadixString(16)}'
        : '"${plain.replaceAll('\n', ' ')}"';
    result.add((_Box(label, _global(p, local)), p));
  }
  return result;
}

/// Visible part of a [BinaaIllustration] (its content bounds).
Rect? _illustrationRect(Element element) {
  final widget = element.widget as BinaaIllustration;
  final box = element.renderObject;
  if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return null;
  final size = box.size;
  final spec = widget.spec;
  Rect image;
  if (widget.fit == BoxFit.cover) {
    image = Offset.zero & size;
  } else {
    final fitted = applyBoxFit(
      BoxFit.contain,
      Size(spec.aspectRatio, 1),
      size,
    ).destination;
    image = Alignment.center.inscribe(fitted, Offset.zero & size);
  }
  var c = spec.contentBounds;
  if (widget.isFlipped(Directionality.of(element))) {
    c = Rect.fromLTRB(1 - c.right, c.top, 1 - c.left, c.bottom);
  }
  final local = Rect.fromLTRB(
    image.left + c.left * image.width,
    image.top + c.top * image.height,
    image.left + c.right * image.width,
    image.top + c.bottom * image.height,
  );
  return _visible(box, _global(box, local)).$1;
}

/// Problems of the current layout (empty when the layout is clean).
///
/// With [dialog], only the texts inside it are checked: the page behind a
/// dialog is covered, not overlapped.
List<String> layoutProblems(WidgetTester tester, {Finder? dialog}) {
  final problems = <String>[];
  final view = tester.view;
  final screen = Offset.zero & (view.physicalSize / view.devicePixelRatio);

  // Texts: inside the screen and not cut.
  final inDialog = dialog?.evaluate().single.renderObject;
  bool counts(RenderObject text) {
    if (inDialog == null) return true;
    for (RenderObject? o = text; o != null; o = o.parent) {
      if (o == inDialog) return true;
    }
    return false;
  }

  final texts = [
    for (final text in _texts(tester))
      if (counts(text.$2)) text,
  ];
  // No text loses lines or words to maxLines (BK-096).
  for (final (text, paragraph) in texts) {
    if (paragraph.didExceedMaxLines) {
      problems.add('lines dropped (maxLines): $text');
    }
  }
  for (final (text, paragraph) in texts) {
    final (visible, viewport) = _visible(paragraph, text.rect);
    final shown = visible.intersect(screen);
    final fullyShown =
        _inside(text.rect, screen) && _inside(text.rect, visible);
    if (fullyShown) continue;
    var canScroll = false;
    // A text that is only cut by the edge of a scroll view that can
    // scroll (the fold) can be scrolled into view: allowed (BK-103, large
    // text on the welcome screen).
    // The same for the side edges of a horizontal scroll view (the
    // picker carousel, BK-103: the titles of the neighbour cards).
    final horizontal =
        viewport is RenderViewportBase &&
        axisDirectionToAxis(viewport.axisDirection) == Axis.horizontal;
    final atFold =
        viewport != null &&
        (horizontal ||
            (text.rect.left >= screen.left - _tolerance &&
                text.rect.right <= screen.right + _tolerance)) &&
        _inside(text.rect, _visible(paragraph, text.rect, viewports: false).$1);
    if (viewport != null && (atFold || shown.width <= 0 || shown.height <= 0)) {
      final element = find
          .byElementPredicate(
            (e) => e.renderObject == paragraph,
            skipOffstage: false,
          )
          .evaluate()
          .first;
      canScroll =
          (Scrollable.maybeOf(element)?.position.maxScrollExtent ?? 0) > 0;
    }
    if (!canScroll) problems.add('cut or outside the screen: $text');
  }

  // Decorations. Background ones (back waves of the child screens,
  // widgets keyed `deco_bg_*`) are painted behind all content: they may
  // pass behind an opaque card or tile, so only elements that sit directly
  // on the background are checked against them. All other decorations
  // (mascots in cards, hero, hills, rays, sparks, icons, welcome waves,
  // front waves) are checked against every element.
  final obstacles = <_Obstacle>[];
  for (final element
      in find.byWidgetPredicate((w) => w.key is ValueKey<String>).evaluate()) {
    final name = _keyName(element.widget.key);
    final isIcon =
        name.startsWith('homeWorldIcon_') || name.startsWith('worldIcon_');
    if (!name.startsWith('deco_') && !isIcon) continue;
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize) continue;
    final rect = element.widget is BinaaIllustration
        ? _illustrationRect(element)
        : _visible(box, _global(box)).$1;
    if (rect == null || rect.isEmpty) continue;
    obstacles.add(
      _Obstacle(
        name,
        box,
        rect: rect,
        background: name.startsWith('deco_bg_'),
        textsOnly: isIcon,
      ),
    );
  }
  for (final element in find.byType(SceneWaves).evaluate()) {
    final widget = element.widget as SceneWaves;
    final paint = find
        .descendant(
          of: find.byWidget(widget),
          matching: find.byType(CustomPaint),
        )
        .evaluate();
    if (paint.isEmpty) continue;
    final box = paint.first.renderObject! as RenderBox;
    final origin = box.localToGlobal(Offset.zero);
    final shapes = sceneWaveShapes(
      widget.layout,
      box.size,
      mirror: widget.mirror,
      front: widget.front,
    );
    for (var i = 0; i < shapes.length; i++) {
      if (!shapes[i].solid) continue;
      obstacles.add(
        _Obstacle(
          'wave ${widget.layout.name}${widget.front ? ' front' : ''} #$i',
          box,
          path: shapes[i].path.shift(origin),
          background: !widget.front,
        ),
      );
    }
  }

  // The moving waves of the welcome screen, the picker and the portrait
  // coming-soon page (BK-103), at the phase shown. In the child shell
  // (BK-099) they are painted behind the rail, cards and tiles: background.
  for (final element
      in find
          .byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is WelcomeWavesPainter,
          )
          .evaluate()) {
    final paint = element.widget as CustomPaint;
    final painter = paint.painter! as WelcomeWavesPainter;
    final box = element.renderObject! as RenderBox;
    if (!box.hasSize) continue;
    final origin = box.localToGlobal(Offset.zero);
    for (final (layer, path) in WelcomeWaves.paths(
      box.size,
      phase: painter.phase,
      mirror: painter.mirror,
      set: painter.set,
    )) {
      // Adult pages paint only the top corner (UX U20).
      if (!painter.band && layer.index > WelcomeWaveLayer.cornerPurple.index) {
        continue;
      }
      obstacles.add(
        _Obstacle(
          'wave ${layer.name}',
          box,
          path: path.shift(origin),
          background: paint.key == const Key('childShellWaves'),
        ),
      );
    }
  }

  // Elements that decorations must not cover: texts, icon glyphs and the
  // foreground boxes. The language switch is checked against background
  // decorations too, whatever is under it.
  final pictures = <RenderObject>{
    for (final element
        in find
            .byWidgetPredicate((w) => _keyName(w.key).startsWith('onPicture_'))
            .evaluate())
      if (element.renderObject case final RenderObject o) o,
  };
  bool onPicture(RenderObject object) {
    for (RenderObject? o = object; o != null; o = o.parent) {
      if (pictures.contains(o)) return true;
    }
    return false;
  }

  final front = <_Front>[
    for (final (t, p) in texts)
      _Front(t.name, t.rect, p, text: true, onPicture: onPicture(p)),
  ];
  for (final key in foregroundKeys) {
    for (final element in find.byKey(Key(key)).evaluate()) {
      final box = element.renderObject;
      if (box is RenderBox && box.hasSize) {
        front.add(
          _Front(key, _global(box), box, strict: key == 'languageSwitch'),
        );
      }
    }
  }
  for (final f in front) {
    if (inDialog != null) break;
    // Only the part left visible by clips and scroll views counts.
    final shown = _visible(f.object, f.rect).$1;
    if (shown.width <= _tolerance || shown.height <= _tolerance) continue;
    for (final o in obstacles) {
      if (o.textsOnly && !f.text) continue;
      if (f.onPicture && o.path == null) continue;
      if (o.background &&
          !f.strict &&
          (!f.text || _onSurface(f.object, o.object))) {
        continue;
      }
      final hit = o.path != null
          ? _pathOverlaps(o.path!, shown)
          : _overlaps(shown, o.rect!);
      if (hit) problems.add('${f.name} ${_fmt(f.rect)} overlaps ${o.name}');
    }
  }

  // Texts do not overlap each other.
  for (var i = 0; i < texts.length; i++) {
    for (var j = i + 1; j < texts.length; j++) {
      final (textA, paragraphA) = texts[i];
      final (textB, paragraphB) = texts[j];
      final a = textA.rect.deflate(_tolerance);
      final b = textB.rect.deflate(_tolerance);
      // Text scrolled away under a fixed header does not count.
      if (_overlaps(a, b) &&
          _overlaps(_visible(paragraphA, a).$1, _visible(paragraphB, b).$1)) {
        problems.add('${texts[i].$1} overlaps ${texts[j].$1}');
      }
    }
  }

  // World icons and rays stay inside their tile; tiles and rail items are
  // fully visible.
  Rect? rectOf(String key) {
    final found = find.byKey(Key(key)).evaluate();
    if (found.isEmpty) return null;
    final box = found.first.renderObject! as RenderBox;
    return _global(box);
  }

  for (final icon in obstacles.where(
    (o) => o.textsOnly || o.name.startsWith('deco_rays_'),
  )) {
    final world = icon.name.split('_').last;
    final tile =
        rectOf(
          icon.name.startsWith('homeWorldIcon_')
              ? 'homeWorld_$world'
              : 'world_$world',
        ) ??
        rectOf('homeWorld_$world');
    if (tile != null && !_inside(icon.rect!, tile)) {
      problems.add(
        '${icon.name} ${_fmt(icon.rect!)} leaves its tile ${_fmt(tile)}',
      );
    }
  }
  for (final element in find.byWidgetPredicate((w) {
    final name = _keyName(w.key);
    return w.key is ValueKey<String> &&
        (name.startsWith('nav_') ||
            name.startsWith('homeWorld_') ||
            name.startsWith('world_'));
  }).evaluate()) {
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize) continue;
    final rect = _global(box);
    final (visible, _) = _visible(box, rect);
    if (!_inside(rect, screen) || !_inside(rect, visible)) {
      problems.add(
        'not fully visible: ${_keyName(element.widget.key)} ${_fmt(rect)}',
      );
    }
  }
  return problems;
}
