/// FICTIONAL parent data (CLAUDE.md §2: no real child data) for the demo
/// build, tests and goldens: the two children of the fictional guardian of
/// `FakeAuthRepository` (`c-demo-0001` Sara, `c-demo-0002` Youssef).
///
/// Completion is placed on the days of the requested week up to "today"
/// ([now]), so the summary is the same in every week.
library;

import 'package:binaa_core_models/binaa_core_models.dart'
    show HomeFeedbackAnswer;

import '../../play/activity_catalog.dart' show demoActivityIds;
import 'parent_models.dart';
import 'parent_repository.dart';

/// [ParentRepository] with FICTIONAL data in memory.
class FakeParentRepository implements ParentRepository {
  FakeParentRepository({DateTime Function()? now, this.failWith})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  /// Makes every read fail (offline and error states in tests).
  ParentDataFailure? failWith;

  /// Marks of off-screen tasks: `childRef|assignmentId|YYYY-MM-DD` → done.
  final Map<String, bool> reports = {};

  /// Ready answers (D82): same key → answers.
  final Map<String, Set<HomeFeedbackAnswer>> feedback = {};

  /// Reads served (tests).
  int reads = 0;

  static const String sara = 'c-demo-0001';
  static const String youssef = 'c-demo-0002';

  static const LocalizedText _memoryTrains = LocalizedText({
    'ar': 'تذكر أماكن الأشياء والانتباه إليها.',
    'en': 'Remembering where things are, and paying attention.',
  });

  static List<HomeAssignment> assignmentsOf(
    String childRef,
  ) => switch (childRef) {
    sara => const [
      HomeAssignment(
        id: 'a-demo-0001',
        kind: AssignmentKind.activity,
        activityId: 'ACT-MEMORY_ANIMAL-0001',
        skillId: 'COG.MEM',
        frequencyPerWeek: 3,
        guidance: ParentGuidance(
          whatItTrains: _memoryTrains,
          howToHelp: LocalizedText({
            'ar': 'اجلس بجانب طفلك وسموا الحيوانات معا. دع طفلك يلمس البطاقات. انتظر بضع ثوان قبل أن تساعده.',
            'en':
                'Sit next to your child and name the animals together. Let '
                'your child tap the cards. Wait a few seconds before you help.',
          }),
          howLong: LocalizedText({
            'ar': 'حوالي 5 دقائق، 3 مرات في الأسبوع.',
            'en': 'About 5 minutes, 3 times a week.',
          }),
          ifFrustrated: LocalizedText({
            'ar': 'توقفوا قليلا، وشجعوا طفلك على المحاولة، ثم حاولوا مرة أخرى لاحقا. لا بأس أن تتوقفوا مبكرا.',
            'en':
                'Stop for a moment, praise the effort, and try again later. '
                'It is fine to stop early.',
          }),
        ),
      ),
      HomeAssignment(
        id: 'a-demo-0002',
        kind: AssignmentKind.activity,
        activityId: 'ACT-ODD_SHAPE-0001',
        skillId: 'VIS.DISC',
        frequencyPerWeek: 2,
        guidance: ParentGuidance(
          whatItTrains: LocalizedText({
            'ar': 'النظر جيدا ومعرفة الشيء المختلف.',
            'en': 'Looking closely and finding what is different.',
          }),
          howToHelp: LocalizedText({
            'ar': 'أشر إلى كل شكل وقل اسمه. اسأل: أي شكل مختلف عن الباقي؟',
            'en':
                'Point to each shape and say its name. Ask: which one is not '
                'like the others?',
          }),
          howLong: LocalizedText({
            'ar': 'حوالي 5 دقائق، مرتين في الأسبوع.',
            'en': 'About 5 minutes, twice a week.',
          }),
          ifFrustrated: LocalizedText({
            'ar': 'أر طفلك الإجابة مرة واحدة بهدوء، ثم دعه يحاول مرة أخرى.',
            'en':
                'Show the answer once, calmly, then let your child try again.',
          }),
        ),
      ),
      HomeAssignment(
        id: 'a-demo-0003',
        kind: AssignmentKind.offscreenTask,
        skillId: 'VIS.COL',
        frequencyPerWeek: 2,
        taskText: LocalizedText({
          'ar': 'بعد الغسيل، رتبوا الجوارب معا حسب اللون.',
          'en': 'After the laundry, sort the socks together by colour.',
        }),
        guidance: ParentGuidance(
          whatItTrains: LocalizedText({
            'ar': 'معرفة الألوان ووضع الأشياء في مجموعات.',
            'en': 'Knowing colours and putting things in groups.',
          }),
          howToHelp: LocalizedText({
            'ar': 'ابدأ بلونين فقط. قل اسم اللون كل مرة يختار طفلك جوربا.',
            'en':
                'Start with two colours only. Say the colour name each time '
                'your child picks a sock.',
          }),
          howLong: LocalizedText({
            'ar': 'حوالي 10 دقائق، مرتين في الأسبوع.',
            'en': 'About 10 minutes, twice a week.',
          }),
          ifFrustrated: LocalizedText({
            'ar': 'استخدموا جوارب أقل، أو رتبوها معا يدا بيد.',
            'en': 'Use fewer socks, or sort them together hand in hand.',
          }),
        ),
      ),
    ],
    youssef => [
      HomeAssignment(
        id: 'a-demo-0004',
        kind: AssignmentKind.activity,
        activityId: demoActivityIds[2],
        skillId: 'VIS.COL',
        frequencyPerWeek: 2,
        guidance: const ParentGuidance(
          whatItTrains: LocalizedText({
            'ar': 'معرفة الألوان ووضع الأشياء في مجموعات.',
            'en': 'Knowing colours and putting things in groups.',
          }),
          howToHelp: LocalizedText({
            'ar': 'سموا الألوان معا قبل أن يبدأ طفلك.',
            'en': 'Name the colours together before your child starts.',
          }),
          howLong: LocalizedText({
            'ar': 'حوالي 5 دقائق، مرتين في الأسبوع.',
            'en': 'About 5 minutes, twice a week.',
          }),
          ifFrustrated: LocalizedText({
            'ar': 'خذوا استراحة قصيرة والعبوا شيئا يحبه طفلك.',
            'en': 'Take a short break and play something your child likes.',
          }),
        ),
      ),
    ],
    _ => const [],
  };

  static List<ReleasedItem> releasesOf(String childRef, DateTime weekFrom) {
    if (childRef != sara) return const [];
    DateTime at(int daysBefore) => DateTime.utc(
      weekFrom.year,
      weekFrom.month,
      weekFrom.day - daysBefore,
      10,
    );
    final monthStart = DateTime(
      weekFrom.year,
      weekFrom.month,
      weekFrom.day - 28,
    );
    final monthEnd = DateTime(weekFrom.year, weekFrom.month, weekFrom.day - 1);
    return [
      ReleasedItem(
        id: 'r-demo-0001',
        kind: ReleaseKind.skillSummary,
        skillId: 'COG.MEM',
        periodFrom: monthStart,
        periodTo: monthEnd,
        releasedAt: at(1),
        text: const LocalizedText({
          'ar': 'تستمتع سارة بألعاب الذاكرة. هذا الشهر تجد أزواجا أكثر بنفسها. استمروا في اللعب معا لبضع دقائق في معظم الأيام.',
          'en':
              'Sara enjoys the memory games. This month she finds more pairs '
              'on her own. Keep playing together for a few minutes on most '
              'days.',
        }),
      ),
      ReleasedItem(
        id: 'r-demo-0002',
        kind: ReleaseKind.goalProgress,
        skillId: 'VIS.DISC',
        releasedAt: at(1),
        text: const LocalizedText({
          'ar': 'الهدف: مطابقة الأشكال. سارة تقترب من الهدف. تطابق معظم الأشكال بعد أن نريها مرة واحدة.',
          'en':
              'Goal: matching shapes. Sara is getting closer. She matches '
              'most shapes after we show her once.',
        }),
      ),
      ReleasedItem(
        id: 'r-demo-0003',
        kind: ReleaseKind.recommendation,
        releasedAt: at(1),
        text: const LocalizedText({
          'ar': 'قبل اللعب، اختاروا مكانا هادئا من دون تشغيل التلفاز. التدريب القصير في معظم الأيام يساعد أكثر من جلسة طويلة واحدة.',
          'en':
              'Before playing, choose a quiet place without the TV on. Short '
              'practice on most days helps more than one long session.',
        }),
      ),
      ReleasedItem(
        id: 'r-demo-0004',
        kind: ReleaseKind.observation,
        skillId: 'SOC.TURN',
        releasedAt: at(3),
        text: const LocalizedText({
          'ar': 'في جلسة المركز، انتظرت سارة دورها بهدوء واستخدمت الكلمات لطلب المساعدة.',
          'en':
              'In the center session, Sara waited for her turn calmly and '
              'used words to ask for help.',
        }),
      ),
    ];
  }

  /// Game completion of the fictional week: day offsets from the week
  /// start, per assignment.
  static const Map<String, List<int>> _gameDays = {
    'a-demo-0001': [0, 2],
    'a-demo-0002': [1],
    'a-demo-0004': [0],
  };

  static String _reportKey(String childRef, String assignmentId, DateTime d) =>
      '$childRef|$assignmentId|${isoDate(d)}';

  @override
  Future<ParentOverview> overview(
    String childRef, {
    required DateTime from,
    required DateTime to,
  }) async {
    reads++;
    final failure = failWith;
    if (failure != null) throw ParentDataException(failure);
    final today = dateOnly(_now());
    final start = dateOnly(from);
    final end = dateOnly(to);
    final assignments = assignmentsOf(childRef);
    final completion = <CompletionMark>[];
    for (final a in assignments) {
      for (final offset in _gameDays[a.id] ?? const <int>[]) {
        final day = DateTime(start.year, start.month, start.day + offset);
        if (day.isAfter(today) || day.isAfter(end)) continue;
        completion.add(
          CompletionMark(
            assignmentId: a.id,
            day: day,
            source: CompletionSource.game,
            done: true,
          ),
        );
      }
    }
    for (final e in reports.entries) {
      final [child, assignment, date] = e.key.split('|');
      final day = DateTime.parse(date);
      if (child != childRef || day.isBefore(start) || day.isAfter(end)) {
        continue;
      }
      completion.add(
        CompletionMark(
          assignmentId: assignment,
          day: day,
          source: CompletionSource.parentReport,
          done: e.value,
        ),
      );
    }
    return ParentOverview(
      childRef: childRef,
      from: start,
      to: end,
      assignments: assignments,
      completion: completion,
      releases: releasesOf(childRef, start),
      feedback: [
        for (final e in feedback.entries)
          if (e.key.split('|') case [final child, final assignment, final date]
              when child == childRef &&
                  !DateTime.parse(date).isBefore(start) &&
                  !DateTime.parse(date).isAfter(end))
            HomeFeedback(
              assignmentId: assignment,
              day: DateTime.parse(date),
              answers: e.value,
            ),
      ],
      fetchedAt: _now().toUtc(),
    );
  }

  @override
  Future<void> reportTask({
    required String childRef,
    required String assignmentId,
    required DateTime day,
    required bool done,
  }) async {
    final failure = failWith;
    if (failure != null) throw ParentDataException(failure);
    final allowed = assignmentsOf(childRef).any(
      (a) => a.id == assignmentId && a.kind == AssignmentKind.offscreenTask,
    );
    if (!allowed) {
      throw const ParentDataException(ParentDataFailure.notAllowed);
    }
    reports[_reportKey(childRef, assignmentId, dateOnly(day))] = done;
  }

  @override
  Future<void> saveFeedback({
    required String childRef,
    required String assignmentId,
    required DateTime day,
    required Set<HomeFeedbackAnswer> answers,
  }) async {
    final failure = failWith;
    if (failure != null) throw ParentDataException(failure);
    if (!assignmentsOf(childRef).any((a) => a.id == assignmentId)) {
      throw const ParentDataException(ParentDataFailure.notAllowed);
    }
    final key = _reportKey(childRef, assignmentId, dateOnly(day));
    if (answers.isEmpty) {
      feedback.remove(key);
    } else {
      feedback[key] = {...answers};
    }
  }
}
