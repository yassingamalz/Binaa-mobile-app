/// S02 – Center session overlay (BK-078; FR-CS-02, FR-CS-03).
///
/// In child mode opened by a specialist (S01) every result carries
/// `context = center_session` (the player's [PlaySessionInfo]). Over the
/// player the specialist sees a small "center session" tag and one button
/// that marks the current question as adult-assisted: it emits an
/// `adult_assist` event and the question's `trial_result` is sent with
/// `assisted: true`, `independent: false`, `adultAssisted: true`, so it is
/// never counted as independent (FR-RA-05).
library;

import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Passes events on to [inner]; `trial_result` events of the questions in
/// [tagged] get the adult-assisted flags.
class AssistTaggingSink implements ResultSink {
  AssistTaggingSink(this.inner);

  final ResultSink inner;

  /// Question indexes marked as adult-assisted.
  final Set<int> tagged = {};

  @override
  void add(ResultEvent event) {
    final index = event.payload['trialIndex'];
    if (event.eventType == ResultEventType.trialResult &&
        index is int &&
        tagged.contains(index)) {
      inner.add(
        event.copyWith(
          payload: {
            ...event.payload,
            'assisted': true,
            'independent': false,
            'adultAssisted': true,
          },
        ),
      );
      return;
    }
    inner.add(event);
  }

  /// Marks the open question [trialIndex] of [runner] as adult-assisted
  /// and emits `adult_assist` (once per question).
  void markAssisted(ActivityRunner runner) {
    final index = runner.trialIndex;
    if (!tagged.add(index)) return;
    final now = runner.clock.now();
    final session = runner.session;
    final config = runner.config;
    inner.add(
      ResultEvent(
        eventId: randomUuid(runner.idRandom),
        eventType: ResultEventType.adultAssist,
        childRef: session.childRef,
        sessionId: runner.sessionId,
        assignmentId: session.assignmentId,
        activityId: config.activityId,
        activityVersion: config.version,
        engineId: config.engineId,
        skillIds: config.targetSkills,
        context: session.context,
        isFreePractice: session.assignmentId == null,
        deviceTime: now,
        deviceTzOffsetMin: now.timeZoneOffset.inMinutes,
        appVersion: session.appVersion,
        payload: {'trialIndex': index},
      ),
    );
  }
}

/// The specialist's strip over C05: the "center session" tag and the
/// one-tap adult-assisted button (adult-facing text).
class CenterSessionBar extends StatelessWidget {
  const CenterSessionBar({
    super.key,
    required this.marked,
    required this.enabled,
    required this.onAssist,
    required this.f,
  });

  /// The open question is already marked.
  final bool marked;

  /// A question is open (not between questions or at the end).
  final bool enabled;
  final VoidCallback onAssist;
  final double f;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final height = math.max(40 * f, BinaaSizes.minTouchTarget);
    return Row(
      key: const Key('centerSessionBar'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          key: const Key('centerSessionTag'),
          padding: EdgeInsets.symmetric(horizontal: 10 * f, vertical: 4 * f),
          decoration: BoxDecoration(
            color: tokens.surfaceCard.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(12 * f),
            border: Border.all(color: tokens.outline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.apartment_rounded, size: 16 * f, color: tokens.ink),
              SizedBox(width: 4 * f),
              Text(
                l10n.childCenterSession,
                style: text.labelLarge?.copyWith(
                  fontSize: f * 13,
                  color: tokens.ink,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: 8 * f),
        SizedBox(
          height: height,
          child: OutlinedButton.icon(
            key: const Key('adultAssistButton'),
            onPressed: enabled && !marked ? onAssist : null,
            icon: Icon(
              marked ? Icons.check_rounded : Icons.back_hand_rounded,
              size: 18 * f,
            ),
            label: Text(
              marked ? l10n.childAdultAssistMarked : l10n.childAdultAssist,
              style: TextStyle(fontSize: f * 14),
            ),
          ),
        ),
      ],
    );
  }
}
