import 'package:benaa_content/benaa_content.dart';
import 'package:test/test.dart';

void main() {
  final set = SchemaSet.fromDocuments({
    'a.json': {
      'type': 'object',
      'additionalProperties': false,
      'required': ['n', 'tags'],
      'properties': {
        'n': {'type': 'integer', 'minimum': 1, 'maximum': 3},
        'tags': {
          'type': 'array',
          'uniqueItems': true,
          'items': {r'$ref': r'#/$defs/tag'},
        },
        'kind': {
          'enum': ['x', 'y', null],
        },
        'map': {
          'type': 'object',
          'propertyNames': {'pattern': r'^[a-z]+$'},
          'additionalProperties': {r'$ref': r'b.json#/$defs/label'},
        },
        'opt': {
          'type': ['string', 'null'],
          'pattern': r'^L[0-9]+$',
        },
      },
      r'$defs': {
        'tag': {'type': 'string', 'pattern': r'^[a-z]+$'},
      },
    },
    'b.json': {
      r'$defs': {
        'label': {'type': 'string', 'minLength': 1},
      },
    },
  });

  List<String> check(Object? v) => [
    for (final x in set.validate('a.json', v)) x.toString(),
  ];

  test('valid instance has no violations', () {
    expect(
      check({
        'n': 2,
        'tags': ['a', 'b'],
        'kind': null,
        'map': {'ab': 'x'},
        'opt': null,
      }),
      isEmpty,
    );
  });

  test('reports exact paths', () {
    expect(
      check({
        'n': 5,
        'tags': ['a', 'a', 'B'],
        'kind': 'z',
        'map': {'Ab': '', 'ok': 3},
        'opt': 'X1',
        'extra': true,
      }),
      unorderedEquals([
        r'$.n: must be <= 3, got 5',
        r'$.tags[1]: duplicate of [0]',
        r'$.tags[2]: string "B" does not match the pattern ^[a-z]+$',
        r'$.kind: must be one of "x", "y", null; got string "z"',
        r'$.map.Ab: invalid property name: string "Ab" does not match the '
            r'pattern ^[a-z]+$',
        r'$.map.Ab: must not be empty',
        r'$.map.ok: expected string, got integer 3',
        r'$.opt: string "X1" does not match the pattern ^L[0-9]+$',
        r'$.extra: unknown property (not allowed by the schema)',
      ]),
    );
  });

  test('missing required property is reported at its own path', () {
    expect(check(<String, Object?>{}), [
      r'$.n: required property is missing',
      r'$.tags: required property is missing',
    ]);
  });

  test('integer accepts 4.0 but not "4"', () {
    expect(check({'n': 2.0, 'tags': <Object?>[]}), isEmpty);
    expect(check({'n': '2', 'tags': <Object?>[]}), [
      r'$.n: expected integer, got string "2"',
    ]);
  });

  test('base path is prefixed', () {
    final v = set.validate('b.json', 'x', at: JsonPath.of(['engineParams']));
    expect(v, isEmpty);
    expect(JsonPath.of(['a', 0, 'ENG.X']).toString(), r"$.a[0]['ENG.X']");
  });

  test('rejects unsupported keywords at load time', () {
    expect(
      () => SchemaSet.fromDocuments({
        'x.json': {
          'type': 'object',
          'properties': {
            'a': {'type': 'string', 'format': 'date'},
          },
        },
      }),
      throwsA(isA<SchemaDefinitionException>()),
    );
  });

  test('rejects default values (NFR-CONT-06)', () {
    expect(
      () => SchemaSet.fromDocuments({
        'x.json': {
          'properties': {
            'pairCount': {'type': 'integer', 'default': 4},
          },
        },
      }),
      throwsA(
        isA<SchemaDefinitionException>().having(
          (e) => e.message,
          'message',
          contains('NFR-CONT-06'),
        ),
      ),
    );
  });

  test('rejects unresolved references', () {
    expect(
      () => SchemaSet.fromDocuments({
        'x.json': {r'$ref': r'#/$defs/nope'},
      }),
      throwsA(isA<SchemaDefinitionException>()),
    );
  });
}
