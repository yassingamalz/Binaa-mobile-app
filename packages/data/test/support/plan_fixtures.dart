import 'package:benaa_data/benaa_data.dart';

/// Fictional test data only (CLAUDE.md section 2): random UUIDs, no names.
const planChild = '44444444-4444-4444-8444-444444444444';
const planId = '55555555-5555-4555-8555-555555555555';
const homeAssignment = '66666666-6666-4666-8666-666666666661';
const centerAssignment = '66666666-6666-4666-8666-666666666662';

/// A `child_device_plan` reply in the RPC shape.
Map<String, Object?> planJson({int comfortVersion = 1}) => {
  'childId': planChild,
  'serverTime': '2027-02-01T08:00:00.000Z',
  'plan': {'id': planId, 'versionNo': 2},
  'assignments': [
    {
      'assignmentId': homeAssignment,
      'activityId': 'ACT-MEM-0001',
      'activityVersion': 1,
      'place': 'home',
      'days': [1, 3, 5],
      'frequencyPerWeek': 3,
      'orderIndex': 0,
      'status': 'active',
    },
    {
      'assignmentId': centerAssignment,
      'activityId': 'ACT-MEM-0001',
      'activityVersion': 1,
      'place': 'center',
      'days': null,
      'frequencyPerWeek': null,
      'orderIndex': 1,
      'status': 'active',
    },
  ],
  'activities': [
    {
      'activityId': 'ACT-MEM-0001',
      'version': 1,
      'engineId': 'ENG.MEMORY_CARDS',
      'domainCode': 'COG',
      'locales': ['ar', 'en'],
      'config': {
        'engineParams': {'pairs': 3},
      },
      'contentSetId': null,
      'contentSetVersion': null,
      'reviewStatus': 'published',
    },
  ],
  'comfort': {
    'soundOn': true,
    'soundVolume': 70,
    'animationOn': true,
    'lowStimulation': false,
    'highContrast': false,
    'rowVersion': comfortVersion,
  },
  'accommodations': {'tapToPlace': true, 'numeralStyle': 'eastern_arabic'},
  'freePractice': {
    'enabled': true,
    'allowedDomains': ['COG'],
  },
  'avatar': {'hair': 'AV-HAIR-01'},
  'progress': {'starsTotal': 5, 'journeyStage': 1},
  'unlockedRewards': ['RWD-STAR-FIRST'],
};

ChildPlanSnapshot planSnapshot({int comfortVersion = 1}) =>
    ChildPlanSnapshot.fromJson(planJson(comfortVersion: comfortVersion));
