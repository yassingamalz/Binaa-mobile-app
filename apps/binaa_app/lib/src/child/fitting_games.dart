/// Games that fit the child (BK-129): the difficulty of the next games
/// follows the last results on this device. Pure functions; no clock, no
/// random numbers.
///
/// - Only for a child without a specialist's plan: a plan always wins, its
///   games, order and levels are never changed (docs/04 §2.6).
/// - The child only gets another game. No level, no number and no word
///   such as "easier" is shown, and nothing is stored or reported.
/// - The measure is the one of the specialist's suggestions in the
///   dashboard (BK-089): answers right without help.
library;

import 'package:binaa_engine_coloring/binaa_engine_coloring.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:flutter/foundation.dart';

import '../play/activity_catalog.dart';

/// Every threshold of the rule, in this one place **[Assumption – pending
/// D6]**: placeholders until the clinical owner sets them, not clinical
/// values. The two shares are those of `RecommendationRules` in the
/// dashboard (apps/dashboard/lib/src/tools/recommendations.dart): change
/// them together (a test compares them).
@immutable
class FitRules {
  const FitRules({
    this.raiseAtIndependentPct = 80,
    this.lowerBelowIndependentPct = 40,
    this.successRuns = 2,
    this.leftEarlyRuns = 2,
    this.days = 60,
  });

  /// Right without help at or above this share: the game went well.
  final int raiseAtIndependentPct;

  /// Right without help below this share: the game was hard.
  final int lowerBelowIndependentPct;

  /// So many games in a row must go well before a harder one.
  final int successRuns;

  /// So many games left before the end, in a row, count as hard.
  final int leftEarlyRuns;

  /// Older results are not used.
  final int days;

  static const FitRules placeholder = FitRules();
}

/// One game played on this device: only what the rule needs.
@immutable
class PlayRun {
  const PlayRun({
    required this.activityId,
    required this.completed,
    required this.trials,
    required this.independent,
    this.endedAt,
  });

  final String activityId;
  final bool completed;

  /// Questions answered, and those right without help.
  final int trials;
  final int independent;

  /// Device time of the end.
  final DateTime? endedAt;

  int get independentPct =>
      trials == 0 ? 0 : (100 * independent / trials).round();
}

/// The runs in [events], oldest first. Every run ends with one
/// `activity_ended` event, whose counts are enough; an event stored twice
/// counts once.
List<PlayRun> playRunsOf(Iterable<ResultEvent> events) {
  final ended = {
    for (final e in events)
      if (e.eventType == ResultEventType.activityEnded) e.eventId: e,
  }.values.toList()..sort((a, b) => a.deviceTime.compareTo(b.deviceTime));
  int count(ResultEvent e, String key) => switch (e.payload[key]) {
    final int n when n > 0 => n,
    _ => 0,
  };
  return [
    for (final e in ended)
      PlayRun(
        activityId: e.activityId.value,
        completed: e.payload['completed'] == true,
        trials: count(e, 'trialsDone'),
        // An answer that was shown is always assisted (ActivityRunner).
        independent: (count(e, 'trialsDone') - count(e, 'assisted')).clamp(
          0,
          count(e, 'trialsDone'),
        ),
        endedAt: e.deviceTime,
      ),
  ];
}

/// What the last results of one kind of game ask for.
enum _Step { harder, easier }

/// Chooses among [games] by the last results [runs] (oldest first).
class GameFit {
  GameFit(this.games, this.runs, {this.rules = FitRules.placeholder})
    : _byId = {
        for (final a in games)
          if (_ranked(a)) a.config.activityId.value: a,
      };

  /// The games offered to the child, in their order.
  final List<LoadedActivity> games;
  final List<PlayRun> runs;
  final FitRules rules;
  final Map<String, LoadedActivity> _byId;

  /// Free colouring has no right or wrong answer (docs/04 §4.3): its
  /// results say nothing here, and no game takes its place. So does a game
  /// without a level.
  static bool _ranked(LoadedActivity a) =>
      a.config.difficulty != null &&
      !(a.preset is ColoringPreset &&
          ColoringPreset.params(a.config).mode == ColoringMode.free);

  static String _idOf(LoadedActivity a) => a.config.activityId.value;

  static String _level(LoadedActivity a) => a.config.difficulty!;

  /// The same kind of game: one engine in one world.
  static bool _sameKind(LoadedActivity a, LoadedActivity b) =>
      a.config.engineId == b.config.engineId &&
      a.config.domain == b.config.domain;

  static bool _sameSkill(LoadedActivity a, LoadedActivity b) =>
      a.config.targetSkills.primary == b.config.targetSkills.primary;

  /// The game to play in place of [planned], which comes round now:
  /// [planned] itself unless the last games of its kind ask for a harder or
  /// an easier one. The new game is of the same world, never one of
  /// [taken].
  LoadedActivity inPlaceOf(
    LoadedActivity planned, {
    Set<LoadedActivity> taken = const {},
  }) {
    if (!_ranked(planned)) return planned;
    final asked = _stepOf(planned);
    if (asked == null) return planned;
    final from = _level(asked.last);
    final c = _level(planned).compareTo(from);
    switch (asked.step) {
      case _Step.harder:
        // A game the child has not played yet still comes round once.
        if (c > 0 || !runs.any((r) => r.activityId == _idOf(planned))) {
          return planned;
        }
        return _nearest(asked.last, _Step.harder, taken) ?? planned;
      case _Step.easier:
        if (c < 0) return planned;
        final easier = _nearest(asked.last, _Step.easier, taken);
        if (easier != null) return easier;
        // Nothing below: at least not a harder one.
        return c == 0
            ? planned
            : _pick([
                    for (final a in _byId.values)
                      if (_sameKind(a, planned) &&
                          _level(a) == from &&
                          !taken.contains(a))
                        a,
                  ]) ??
                  planned;
    }
  }

  /// The game right after [played] when its kind asks for a harder or an
  /// easier one, or null: then the next one comes round as always.
  LoadedActivity? after(LoadedActivity played) {
    if (!_ranked(played)) return null;
    final asked = _stepOf(played);
    if (asked == null) return null;
    return _nearest(asked.last, asked.step, {played});
  }

  ({_Step step, LoadedActivity last})? _stepOf(LoadedActivity game) {
    final own = [
      for (final r in runs)
        if (_byId[r.activityId] case final a? when _sameKind(a, game))
          (run: r, game: a),
    ];
    if (own.isEmpty) return null;
    // Left before the end, again and again.
    var left = 0;
    for (final r in own.reversed) {
      if (r.run.completed) break;
      left++;
    }
    if (left >= rules.leftEarlyRuns) {
      return (step: _Step.easier, last: own.last.game);
    }
    final finished = [
      for (final r in own)
        if (r.run.completed && r.run.trials > 0) r,
    ];
    if (finished.isEmpty) return null;
    final last = finished.last;
    if (last.run.independentPct < rules.lowerBelowIndependentPct) {
      return (step: _Step.easier, last: last.game);
    }
    if (finished.length < rules.successRuns) return null;
    final recent = finished.sublist(finished.length - rules.successRuns);
    // All of them went well, none on an easier level than the last one.
    final well = recent.every(
      (r) =>
          r.run.independentPct >= rules.raiseAtIndependentPct &&
          _level(r.game).compareTo(_level(last.game)) >= 0,
    );
    return well ? (step: _Step.harder, last: last.game) : null;
  }

  /// The nearest level above or below [from]: of the same kind, else of the
  /// same skill in the same world.
  LoadedActivity? _nearest(
    LoadedActivity from,
    _Step step,
    Set<LoadedActivity> taken,
  ) {
    for (final like in [_sameKind, _sameSkill]) {
      final there = [
        for (final a in _byId.values)
          if (a.config.domain == from.config.domain &&
              like(a, from) &&
              !taken.contains(a) &&
              switch (_level(a).compareTo(_level(from))) {
                > 0 => step == _Step.harder,
                < 0 => step == _Step.easier,
                _ => false,
              })
            a,
      ];
      if (there.isEmpty) continue;
      final levels = there.map(_level).toList()..sort();
      final level = step == _Step.harder ? levels.first : levels.last;
      return _pick([
        for (final a in there)
          if (_level(a) == level) a,
      ]);
    }
    return null;
  }

  /// The one not played for the longest time, so the games come round.
  LoadedActivity? _pick(List<LoadedActivity> from) {
    LoadedActivity? best;
    var bestAt = runs.length;
    for (final a in from) {
      final at = runs.lastIndexWhere((r) => r.activityId == _idOf(a));
      if (at < bestAt) {
        best = a;
        bestAt = at;
      }
    }
    return best;
  }
}
