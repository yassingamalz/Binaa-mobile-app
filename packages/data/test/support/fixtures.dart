// Fictional test data only (CLAUDE.md: no real child data).
import 'dart:convert';
import 'dart:typed_data';

import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:benaa_data/benaa_data.dart';
import 'package:crypto/crypto.dart';

/// Marker name that must never appear in logs or store files.
const piiMarker = 'ZZ_TEST_NAME';

const centerId = '00000000-0000-4000-8000-00000000c001';
const guardianId = '00000000-0000-4000-8000-00000000a001';
const specialistA = '00000000-0000-4000-8000-00000000a002';
const specialistB = '00000000-0000-4000-8000-00000000a003';
const childId = '00000000-0000-4000-8000-00000000b001';
const child2Id = '00000000-0000-4000-8000-00000000b002';
const planId = '00000000-0000-4000-8000-00000000d001';
const planVersionId = '00000000-0000-4000-8000-00000000d101';
const deviceId = '00000000-0000-4000-8000-00000000e001';
const assetImageId = '00000000-0000-4000-8000-00000000f001';
const assetAudioId = '00000000-0000-4000-8000-00000000f002';
const assetLowStimId = '00000000-0000-4000-8000-00000000f003';

final t0 = DateTime.utc(2027, 1, 20, 15);

DeviceRegistration homeDevice() => const DeviceRegistration(
  deviceId: deviceId,
  centerId: centerId,
  kind: DeviceKind.home,
  platform: 'android',
  appVersion: '0.1.0',
);

Child child({String id = childId, String name = piiMarker}) => Child(
  id: id,
  centerId: centerId,
  displayName: name,
  birthYear: 2020,
  createdAt: t0,
);

String assignmentIdFor(int n) =>
    '00000000-0000-4000-8000-${n.toRadixString(16).padLeft(12, '0')}';

Assignment assignment({
  int n = 1,
  String child = childId,
  int version = 1,
  AssignmentStatus status = AssignmentStatus.active,
  AssignmentPlace place = AssignmentPlace.home,
  String activity = 'ACT-MEM-0001',
}) => Assignment(
  id: assignmentIdFor(n),
  centerId: centerId,
  childId: child,
  planId: planId,
  skillId: SkillId('COG.MEM'),
  activityId: ActivityId(activity),
  activityVersion: version,
  place: place,
  orderIndex: n,
  status: status,
  createdBy: specialistA,
  createdAt: t0,
  updatedAt: t0,
);

ChildComfortSettings comfort({String child = childId, int volume = 70}) =>
    ChildComfortSettings(
      childId: child,
      centerId: centerId,
      soundVolume: volume,
      updatedAt: t0,
    );

ChildAccommodations accommodations({String child = childId}) =>
    ChildAccommodations(
      childId: child,
      centerId: centerId,
      numeralStyle: NumeralStyle.easternArabic,
      updatedAt: t0,
    );

CachedActivityVersion activityVersion({
  String activity = 'ACT-MEM-0001',
  int version = 1,
  bool withBundle = true,
}) => CachedActivityVersion(
  version: ActivityVersion(
    activityId: ActivityId(activity),
    version: version,
    schemaVersion: 1,
    engineId: EngineId('ENG.MEMORY_CARDS'),
    domainCode: DomainCode('COG'),
    locales: const [ContentLocale.ar, ContentLocale.en],
    contentSetId: withBundle ? ContentSetId('CS-ANIMALS-01') : null,
    contentSetVersion: withBundle ? 1 : null,
    config: {'pairs': 3 + version, 'cardBackAssetId': assetImageId},
    configSha256: 'a' * 64,
    reviewStatus: ReviewStatus.published,
    approvedBy: specialistA,
    approvedAt: t0,
    publishedBy: specialistA,
    publishedAt: t0,
  ),
  skills: TargetSkills(primary: SkillId('COG.MEM')),
  locales: {
    'ar': {
      'texts': {'instructions': 'instr.memory_cards.find_pairs'},
      'instruction_audio_id': assetAudioId,
    },
  },
);

const bundle = ContentBundle(
  contentSetId: 'CS-ANIMALS-01',
  version: 1,
  items: [
    {'itemId': 'cat', 'imageAssetId': assetImageId},
  ],
);

final Map<String, Uint8List> assetBytes = {
  assetImageId: Uint8List.fromList(utf8.encode('fake-png-bytes')),
  assetAudioId: Uint8List.fromList(utf8.encode('fake-mp3-bytes')),
  assetLowStimId: Uint8List.fromList(utf8.encode('fake-png-lowstim')),
};

MediaAssetRef mediaRef(String id, {String? variantOf, String kind = 'image'}) =>
    MediaAssetRef(
      id: id,
      bucket: 'content-media',
      path: 'global/$id.bin',
      kind: kind,
      sha256: sha256.convert(assetBytes[id]!).toString(),
      variantOf: variantOf,
      variant: variantOf == null ? 'base' : 'low_stimulation',
    );

var _eventCounter = 0;

/// A new fictional event for [play].
ResultEvent event(
  PlayableActivity play, {
  ResultEventType type = ResultEventType.activityStarted,
  String session = '00000000-0000-4000-8000-0000000051a1',
  String? recordedBy,
  PlayContext context = PlayContext.home,
}) {
  _eventCounter++;
  return ResultEvent(
    eventId:
        '00000000-0000-4000-9000-${_eventCounter.toRadixString(16).padLeft(12, '0')}',
    eventType: type,
    childRef: play.assignment.childId,
    sessionId: session,
    assignmentId: play.assignment.id,
    planVersionId: play.planVersionId,
    activityId: play.activity.version.activityId,
    activityVersion: play.activityVersion,
    engineId: play.activity.version.engineId,
    skillIds: play.activity.skills,
    context: context,
    deviceTime: t0,
    deviceTzOffsetMin: 120,
    appVersion: '0.1.0',
    recordedByUserId: recordedBy,
    payload: type == ResultEventType.activityEnded
        ? const {'completed': true}
        : const {},
  );
}
