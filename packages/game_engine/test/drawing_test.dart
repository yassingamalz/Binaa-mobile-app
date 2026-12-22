import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Map<String, Object?> _part(String id, {Object? shapes, bool fixed = false}) => {
  'partId': id,
  if (fixed) 'fixed': true else 'label': 'part_$id',
  'color': 'blue',
  'shapes':
      shapes ??
      [
        {'kind': 'rect', 'x': 10, 'y': 20, 'w': 30, 'h': 40},
      ],
};

ContentSet _set(List<Object?> parts) => ContentSet.fromJson({
  'contentSetId': 'CS-TEST-01',
  'version': 1,
  'items': [
    {
      'itemId': 'thing',
      'visual': {'kind': 'drawing', 'parts': parts},
      'label': 'thing',
      'tags': <String, String>{},
    },
  ],
});

void main() {
  test('a drawing is read from a content set', () {
    final set = _set([
      _part('back', fixed: true),
      _part(
        'front',
        shapes: [
          {'kind': 'ellipse', 'cx': 50, 'cy': 50, 'rx': 20, 'ry': 10},
          {'kind': 'path', 'd': 'M 5 5 L 60 5 Q 70 30 60 90 Z'},
        ],
      ),
    ]);
    final drawing = (set.item('thing').visual as DrawingVisual).drawing;
    expect((drawing.width, drawing.height), (100, 100));
    expect(drawing.active.map((p) => p.partId), ['front']);
    final box = drawing.part('front').box;
    expect((box.left, box.top, box.bottom), (5, 5, 90));
    expect(
      drawingPartPath(drawing.part('front')).contains(const Offset(50, 50)),
      isTrue,
    );
  });

  test('wrong drawings are refused', () {
    for (final parts in [
      <Object?>[],
      [_part('a'), _part('a')],
      [
        {..._part('a')}..remove('label'),
      ],
      [
        {..._part('a'), 'color': 'red'},
      ],
      [_part('a', shapes: <Object?>[])],
      for (final d in ['L 1 2', 'M 1', 'M 1 2 A 3 4', '', 'M 1 2 3 4'])
        [
          _part(
            'a',
            shapes: [
              {'kind': 'path', 'd': d},
            ],
          ),
        ],
    ]) {
      expect(
        () => _set(parts),
        throwsA(isA<ActivityDataException>()),
        reason: '$parts',
      );
    }
  });

  testWidgets('ItemPicture shows a drawing', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: BinaaTheme.light(),
        home: Center(
          child: ItemPicture(item: _set([_part('a')]).item('thing'), size: 80),
        ),
      ),
    );
    expect(find.byType(DrawingView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
