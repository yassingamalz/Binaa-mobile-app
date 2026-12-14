import 'dart:io';
import 'dart:typed_data';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_data/benaa_data.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

/// Records calls and answers from canned rows.
final class FakeGateway implements PostgrestGateway {
  final List<String> calls = [];
  final Map<String, List<Map<String, Object?>>> tables = {};
  Object? rpcReply;
  Map<String, Object?>? lastRpcParams;
  Map<String, Object?>? lastInsert;
  List<Map<String, Object?>> updateReply = [];

  @override
  Future<Object?> rpc(String function, Map<String, Object?> params) async {
    calls.add('rpc $function');
    lastRpcParams = params;
    return rpcReply;
  }

  @override
  Future<List<Map<String, Object?>>> select(
    String table, {
    required String columns,
    Map<String, Object> eq = const {},
    Map<String, List<Object>> inFilter = const {},
  }) async {
    calls.add('select $table($columns) in ${inFilter.keys.join(',')}');
    return [
      for (final row in tables[table] ?? const <Map<String, Object?>>[])
        if (inFilter.entries.every((f) => f.value.contains(row[f.key]))) row,
    ];
  }

  @override
  Future<List<Map<String, Object?>>> update(
    String table,
    Map<String, Object?> values, {
    required Map<String, Object> eq,
  }) async {
    calls.add(
      'update $table ${values.keys.join(',')} where ${eq.keys.join(',')}',
    );
    return updateReply;
  }

  @override
  Future<void> insertIgnoreDuplicates(
    String table,
    Map<String, Object?> row,
  ) async {
    calls.add('insert $table');
    lastInsert = row;
  }

  @override
  Future<Uint8List> download(String bucket, String path) async {
    calls.add('download $bucket/$path');
    return Uint8List(0);
  }

  @override
  Future<void> refreshSession() async => calls.add('refresh');
}

/// Column names per table, read from the migrations (the source of truth).
Map<String, Set<String>> migrationColumns() {
  final dir = Directory('../../backend/supabase/migrations');
  final tables = <String, Set<String>>{};
  final start = RegExp(r'^create table public\.(\w+) \(');
  final column = RegExp(r'^\s+([a-z_][a-z0-9_]*)\s+[a-z]');
  const notColumns = {'unique', 'foreign', 'check', 'primary', 'constraint'};
  for (final f in dir.listSync().whereType<File>()) {
    String? table;
    for (final line in f.readAsLinesSync()) {
      final s = start.firstMatch(line);
      if (s != null) {
        table = s.group(1);
        tables[table!] = {};
        continue;
      }
      if (table == null) continue;
      if (line.startsWith(')')) {
        table = null;
        continue;
      }
      final c = column.firstMatch(line);
      if (c != null && !notColumns.contains(c.group(1))) {
        tables[table]!.add(c.group(1)!);
      }
    }
  }
  return tables;
}

void main() {
  group('column lists match the migrations', () {
    final columns = migrationColumns();
    final cases = {
      'children': SupabaseRemoteApi.childColumns,
      'assignments': SupabaseRemoteApi.assignmentColumns,
      'child_comfort_settings': SupabaseRemoteApi.comfortColumns,
      'child_accommodations': SupabaseRemoteApi.accommodationColumns,
      'activity_versions': SupabaseRemoteApi.activityVersionColumns,
      'media_assets': SupabaseRemoteApi.mediaColumns,
      'activity_version_skills': 'activity_id,version,skill_id,role',
      'activity_version_locales':
          'activity_id,version,locale,texts,instruction_audio_id',
      'content_set_versions': 'content_set_id,version,items,scenes,paths',
      'plans': 'id,current_version_no',
      'plan_versions': 'id,plan_id,version_no',
      'devices': 'id,center_id,registered_by,kind,platform,app_version',
    };
    for (final c in cases.entries) {
      test(c.key, () {
        expect(columns[c.key], isNotNull, reason: 'table missing');
        for (final col in c.value.split(',')) {
          expect(columns[c.key], contains(col), reason: '${c.key}.$col');
        }
      });
    }
    test('comfort fields are columns', () {
      for (final f in ComfortField.values) {
        expect(columns['child_comfort_settings'], contains(f.column));
      }
    });
    test('the ingest RPC has the parameters the client sends', () {
      final rpc = File(
        '../../backend/supabase/migrations/20261206090800_rpc.sql',
      ).readAsStringSync();
      expect(
        rpc,
        contains(
          'public.ingest_events(p_device_id uuid, p_events jsonb, '
          'p_pending_after integer default null)',
        ),
      );
    });
  });

  group('SupabaseRemoteApi', () {
    late FakeGateway gateway;
    late SupabaseRemoteApi api;
    setUp(() {
      gateway = FakeGateway();
      api = SupabaseRemoteApi(gateway);
    });

    test('ingestEvents calls ingest_events with p_ parameters', () async {
      gateway.rpcReply = {
        'accepted': 1,
        'duplicate': 1,
        'rejected': 1,
        'results': [
          {'eventId': 'a', 'status': 'accepted'},
          {'eventId': 'b', 'status': 'duplicate'},
          {'eventId': 'c', 'status': 'rejected', 'reason': 'no_consent'},
        ],
      };
      final reply = await api.ingestEvents(
        deviceId: deviceId,
        events: [
          {'eventId': 'a'},
        ],
        pendingAfter: 3,
      );
      expect(gateway.calls, ['rpc ingest_events']);
      expect(gateway.lastRpcParams, {
        'p_device_id': deviceId,
        'p_events': [
          {'eventId': 'a'},
        ],
        'p_pending_after': 3,
      });
      expect(
        [for (final r in reply.results) r.status],
        [IngestStatus.accepted, IngestStatus.duplicate, IngestStatus.rejected],
      );
      expect(reply.results.last.reason, 'no_consent');

      await api.ingestEvents(deviceId: deviceId, events: const []);
      expect(gateway.lastRpcParams!.containsKey('p_pending_after'), isFalse);
    });

    test('batches over 500 are refused before the call', () async {
      await expectLater(
        api.ingestEvents(
          deviceId: deviceId,
          events: List.filled(501, const {}),
        ),
        throwsArgumentError,
      );
      expect(gateway.calls, isEmpty);
    });

    test('a malformed reply is a server error', () async {
      gateway.rpcReply = 'oops';
      await expectLater(
        api.ingestEvents(deviceId: deviceId, events: const []),
        throwsA(
          isA<RemoteException>().having(
            (e) => e.kind,
            'kind',
            RemoteErrorKind.server,
          ),
        ),
      );
    });

    test(
      'registerDevice inserts the devices row (ignore duplicates)',
      () async {
        await api.registerDevice(homeDevice(), registeredBy: guardianId);
        expect(gateway.lastInsert, {
          'id': deviceId,
          'center_id': centerId,
          'registered_by': guardianId,
          'kind': 'home',
          'platform': 'android',
          'app_version': '0.1.0',
        });
      },
    );

    test(
      'updateComfortField patches one column; empty reply = refused',
      () async {
        expect(
          await api.updateComfortField(
            childId: childId,
            column: 'sound_volume',
            value: 40,
          ),
          isFalse,
        );
        gateway.updateReply = [comfort().toJson()];
        expect(
          await api.updateComfortField(
            childId: childId,
            column: 'sound_on',
            value: false,
          ),
          isTrue,
        );
        expect(
          gateway.calls.last,
          'update child_comfort_settings sound_on where child_id',
        );
        expect(
          () => api.updateComfortField(
            childId: childId,
            column: 'tap_to_place',
            value: true,
          ),
          throwsStateError, // not a comfort column (D33)
        );
      },
    );

    test(
      'fetchSnapshot reads children, assignments, settings, plan version',
      () async {
        gateway.tables
          ..['children'] = [
            {...child().toJson(), 'admin_note': null},
            {
              ...child(id: child2Id).toJson(),
              'display_name': null,
              'status': 'anonymised',
            },
          ]
          ..['assignments'] = [assignment().toJson()]
          ..['child_comfort_settings'] = [comfort().toJson()]
          ..['child_accommodations'] = [accommodations().toJson()]
          ..['plans'] = [
            {'id': planId, 'current_version_no': 2},
          ]
          ..['plan_versions'] = [
            {
              'id': '00000000-0000-4000-8000-00000000d100',
              'plan_id': planId,
              'version_no': 1,
            },
            {'id': planVersionId, 'plan_id': planId, 'version_no': 2},
          ];
        final s = await api.fetchSnapshot();
        expect([for (final c in s.children) c.id], [childId]);
        expect(s.assignments.single.id, assignmentIdFor(1));
        expect(s.comfort.single.childId, childId);
        expect(
          s.accommodations.single.numeralStyle,
          NumeralStyle.easternArabic,
        );
        expect(s.planVersionIds, {planId: planVersionId});
        expect(gateway.calls.first, contains('select children('));
        expect(gateway.calls.first, isNot(contains('admin_note')));
        expect(gateway.calls.first, isNot(contains('birth_year')));
      },
    );

    test('guardian: plans are not readable, so no plan version', () async {
      gateway.tables
        ..['children'] = [child().toJson()]
        ..['assignments'] = [assignment().toJson()];
      final s = await api.fetchSnapshot();
      expect(s.planVersionIds, isEmpty);
    });

    test(
      'fetchActivityVersions joins skills and locales per version',
      () async {
        final v = activityVersion();
        gateway.tables
          ..['activity_versions'] = [
            v.version.toJson(),
            activityVersion(version: 2).version.toJson(),
          ]
          ..['activity_version_skills'] = [
            {
              'activity_id': 'ACT-MEM-0001',
              'version': 1,
              'skill_id': 'COG.MEM',
              'role': 'primary',
            },
            {
              'activity_id': 'ACT-MEM-0001',
              'version': 1,
              'skill_id': 'ATT.VIS',
              'role': 'secondary',
            },
          ]
          ..['activity_version_locales'] = [
            {
              'activity_id': 'ACT-MEM-0001',
              'version': 1,
              'locale': 'ar',
              'texts': {'instructions': 'k'},
              'instruction_audio_id': assetAudioId,
            },
          ];
        final got = await api.fetchActivityVersions({
          const VersionKey('ACT-MEM-0001', 1),
        });
        expect(got, hasLength(1));
        expect(got.single.skills.primary, SkillId('COG.MEM'));
        expect(got.single.skills.secondary, [SkillId('ATT.VIS')]);
        expect(got.single.locales['ar']!['instruction_audio_id'], assetAudioId);
      },
    );

    test(
      'fetchMediaAssets also fetches variants; download uses the bucket',
      () async {
        gateway.tables['media_assets'] = [
          mediaRef(assetImageId).toJson(),
          mediaRef(assetLowStimId, variantOf: assetImageId).toJson(),
          mediaRef(assetAudioId, kind: 'audio').toJson(),
        ];
        final got = await api.fetchMediaAssets({assetImageId});
        expect({for (final m in got) m.id}, {assetImageId, assetLowStimId});
        await api.downloadMedia(got.first);
        expect(
          gateway.calls.last,
          'download content-media/global/$assetImageId.bin',
        );
      },
    );
  });
}
