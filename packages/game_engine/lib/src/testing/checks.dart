import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../activity.dart';

/// Common event fields of FR-RA-01 (docs/04 2.5), as JSON keys.
/// `planVersionId` is the model's name for the plan reference.
const List<String> requiredCommonEventKeys = [
  'eventId',
  'eventType',
  'childRef',
  'sessionId',
  'assignmentId',
  'planVersionId',
  'activityId',
  'activityVersion',
  'engineId',
  'skillIds',
  'source',
  'context',
  'deviceTimestamp',
  'deviceTzOffsetMin',
  'queuedOffline',
  'appVersion',
];

/// Payload keys each event type must carry (docs/04 2.5). `trial_result`
/// is checked by the model itself ([TrialResultPayload]).
const Map<ResultEventType, List<String>> requiredPayloadKeys = {
  ResultEventType.activityStarted: [
    'difficulty',
    'developmentalLevel',
    'accessibility',
  ],
  ResultEventType.trialResult: [
    'trialIndex',
    'itemId',
    'outcome',
    'attempts',
    'responseTimeMs',
    'hintsUsed',
    'highestHintLevel',
    'assisted',
    'independent',
  ],
  ResultEventType.hintShown: ['trialIndex', 'hintLevel', 'trigger'],
  ResultEventType.adultAssist: ['trialIndex'],
  ResultEventType.difficultyRecommendation: [
    'current',
    'recommended',
    'reasonCode',
    'applied',
  ],
  ResultEventType.activityEnded: [
    'completed',
    'trialsDone',
    'trialsTotal',
    'totals',
    'durationMs',
  ],
};

/// Checks one run's events: one `activity_started` first, one
/// `activity_ended` last with [completed], unique event IDs, the same
/// session/activity fields on every event, every FR-RA-01 key, the payload
/// keys of each type, a JSON round trip, and `trial_result` count equal to
/// `trialsDone`.
void expectValidEventStream(
  List<ResultEvent> events, {
  required ResolvedActivity activity,
  required PlaySession session,
  required bool completed,
}) {
  expect(events, isNotEmpty, reason: 'no result events were written');
  expect(
    events.first.eventType,
    ResultEventType.activityStarted,
    reason: 'first event must be activity_started',
  );
  expect(
    events.last.eventType,
    ResultEventType.activityEnded,
    reason: 'last event must be activity_ended',
  );
  int count(ResultEventType t) => events.where((e) => e.eventType == t).length;
  expect(count(ResultEventType.activityStarted), 1);
  expect(count(ResultEventType.activityEnded), 1);
  expect(
    events.map((e) => e.eventId).toSet().length,
    events.length,
    reason: 'eventId must be unique (de-duplication after offline sync)',
  );
  for (final e in events) {
    final json = e.toJson();
    for (final key in requiredCommonEventKeys) {
      expect(json.containsKey(key), isTrue, reason: '${e.eventType} $key');
    }
    final payload = json['payload']! as Map<String, Object?>;
    for (final key in requiredPayloadKeys[e.eventType] ?? const <String>[]) {
      expect(
        payload.containsKey(key),
        isTrue,
        reason: '${e.eventType.wire} payload must carry $key',
      );
    }
    expect(ResultEvent.fromJson(json), e, reason: 'JSON round trip');
    expect(e.childRef, session.childRef);
    expect(e.sessionId, session.sessionId);
    expect(e.assignmentId, session.assignmentId);
    expect(e.planVersionId, session.planVersionId);
    expect(e.context, session.context);
    expect(e.appVersion, session.appVersion);
    expect(e.source, ResultSource.game);
    expect(e.activityId, activity.activityId);
    expect(e.activityVersion, activity.activityVersion);
    expect(e.engineId, activity.engineId);
    expect(e.skillIds, activity.skills);
  }
  final ended = events.last.payload;
  expect(ended['completed'], completed, reason: 'activity_ended.completed');
  expect(
    ended['trialsDone'],
    count(ResultEventType.trialResult),
    reason: 'trialsDone must equal the trial_result events',
  );
  expect(ended['trialsTotal'], activity.questionCount);
  final indexes = [
    for (final e in events)
      if (e.eventType == ResultEventType.trialResult)
        TrialResultPayload.fromJson(e.payload).trialIndex,
  ];
  expect(indexes, [for (var i = 0; i < indexes.length; i++) i]);
}

/// Every widget found by [targets] is at least [min] wide and high
/// (NFR-A11Y-01).
void expectMinimumTargetSize(
  WidgetTester tester,
  Finder targets, {
  required double min,
}) {
  final elements = targets.evaluate().toList();
  expect(elements, isNotEmpty, reason: 'no child targets found');
  for (final element in elements) {
    final size = (element.renderObject! as RenderBox).size;
    expect(
      size.width >= min - 0.01 && size.height >= min - 0.01,
      isTrue,
      reason:
          'target ${element.widget.key ?? element.widget} is $size, '
          'minimum is ${min}x$min',
    );
  }
}

/// Icons that read as punishment (NFR-SAFE-02: no red crosses, no
/// thumbs down, no broken hearts or sad faces).
final Set<IconData> punishmentIcons = {
  Icons.close,
  Icons.close_rounded,
  Icons.cancel,
  Icons.cancel_outlined,
  Icons.cancel_rounded,
  Icons.clear,
  Icons.highlight_off,
  Icons.thumb_down,
  Icons.thumb_down_outlined,
  Icons.thumb_down_alt,
  Icons.heart_broken,
  Icons.heart_broken_outlined,
  Icons.sentiment_dissatisfied,
  Icons.sentiment_very_dissatisfied,
  Icons.mood_bad,
  Icons.dangerous,
  Icons.error,
  Icons.error_outline,
  Icons.block,
};

/// No punishment cues on screen (NFR-SAFE-02): no [punishmentIcons] and
/// nothing painted in the theme's error colour (icons, boxes, borders,
/// text). Custom painters cannot be inspected; their goldens are reviewed
/// by the user.
void expectNoPunishmentCues(WidgetTester tester) {
  final icons = find.byWidgetPredicate(
    (w) => w is Icon && punishmentIcons.contains(w.icon),
  );
  expect(icons, findsNothing, reason: 'punishment icon on screen');
  final scaffold = find.byType(Scaffold);
  final context = scaffold.evaluate().isEmpty
      ? tester.element(find.byType(Directionality).first)
      : tester.element(scaffold.first);
  final error = Theme.of(context).colorScheme.error;
  bool isError(Color? c) => c != null && c.toARGB32() == error.toARGB32();
  bool decorationIsError(Decoration? d) {
    if (d is! BoxDecoration) return false;
    final border = d.border;
    final borderError =
        border is Border &&
        [
          border.top,
          border.bottom,
          border.left,
          border.right,
        ].any((s) => s.style != BorderStyle.none && isError(s.color));
    return isError(d.color) || borderError;
  }

  final errorColoured = find.byWidgetPredicate(
    (w) => switch (w) {
      Icon(:final color) => isError(color),
      ColoredBox(:final color) => isError(color),
      Container(:final color, :final decoration) =>
        isError(color) || decorationIsError(decoration),
      DecoratedBox(:final decoration) => decorationIsError(decoration),
      Text(:final style) => isError(style?.color),
      _ => false,
    },
  );
  expect(
    errorColoured,
    findsNothing,
    reason: 'error colour used in feedback (punishment cue)',
  );
}

/// No drag-only interaction on screen: with `tapToPlace` the engine must
/// not build [Draggable]s (NFR-A11Y-09).
void expectNoDraggables(WidgetTester tester) {
  expect(
    find.byWidgetPredicate((w) => w is Draggable<Object>),
    findsNothing,
    reason: 'drag widget found; tapToPlace needs a tap alternative',
  );
}

/// Nothing keeps animating once settled (low-stimulation: no idle
/// animations, NFR-A11Y-06).
Future<void> expectNoIdleAnimation(WidgetTester tester) async {
  const step = Duration(milliseconds: 100);
  for (var i = 0; i < 30 && tester.binding.hasScheduledFrame; i++) {
    await tester.pump(step);
  }
  expect(
    tester.binding.hasScheduledFrame,
    isFalse,
    reason: 'an animation is still running after 3 s',
  );
}
