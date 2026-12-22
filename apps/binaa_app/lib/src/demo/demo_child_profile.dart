/// FICTIONAL sample data for the BK-032 demo screens.
///
/// No real child data, ever (CLAUDE.md section 2). Replaced by the child's
/// account data once sign-in and roles exist (D22, Phase 2).
library;

/// Profile and journey numbers of the demo child.
class DemoChildProfile {
  const DemoChildProfile({
    required this.childRef,
    required this.nameAr,
    required this.nameEn,
    required this.gender,
    required this.journeyStage,
    required this.stageProgress,
    required this.activitiesCompleted,
    required this.stars,
    required this.badges,
    required this.todayActivityCount,
  });

  /// Pseudonymous reference of the child (route parameter, logs). Never
  /// derived from the name (docs/12-architecture.md §6.6).
  final String childRef;

  /// Fictional first name.
  final String nameAr;
  final String nameEn;

  /// `female` or `other`; selects the Arabic grammatical gender in ARB.
  final String gender;

  /// Stage of the app journey (D23: never a developmental level).
  final int journeyStage;

  /// Progress inside the current stage, 0–1.
  final double stageProgress;

  final int activitiesCompleted;
  final int stars;
  final int badges;

  /// Activities in today's training (no time shown to the child, D23).
  final int todayActivityCount;

  String nameFor(String languageCode) => languageCode == 'ar' ? nameAr : nameEn;

  /// Redacted: a profile printed into a log or an error never shows the
  /// name (NFR-PRIV-04).
  @override
  String toString() => 'DemoChildProfile(childRef: $childRef)';
}

/// The fictional demo child shown on the child screens.
const DemoChildProfile demoChildProfile = DemoChildProfile(
  childRef: 'demo',
  nameAr: 'أحمد',
  nameEn: 'Ahmad',
  gender: 'other',
  journeyStage: 2,
  stageProgress: 0.65,
  activitiesCompleted: 12,
  stars: 320,
  badges: 5,
  todayActivityCount: 3,
);
