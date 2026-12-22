import 'dart:math';

import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'scene_board.dart';

/// One spoken command of "Follow audio instructions": its text key and
/// the item the child taps.
class SceneCommand {
  const SceneCommand({required this.textKey, required this.targetItemId});

  final String textKey;
  final String targetItemId;
}

/// One trial = one command on the scene of its round.
class AudioInstructionTrial extends Trial {
  const AudioInstructionTrial({
    required this.command,
    required this.placements,
    required this.targetPlacementId,
    required this.roundTargetIds,
  });

  final SceneCommand command;
  final List<ScenePlacement> placements;
  final String targetPlacementId;

  /// Places of all the commands played on this scene.
  final Set<String> roundTargetIds;

  ScenePlacement placement(String id) =>
      placements.firstWhere((p) => p.placementId == id);

  @override
  String get itemId => command.targetItemId;
}

/// ENG.AUDIO_INSTRUCTIONS (catalog §4.2 #14, family F4 Scene, BK-085): a
/// scene and a command ("Touch the cup"); the child taps the object.
/// Only one-step "tap" commands for now: "drag" and multi-step commands
/// (errors `wrong_place`, `wrong_order`, `partial`) are not supported yet.
class AudioInstructionsPreset extends EnginePreset<AudioInstructionTrial> {
  const AudioInstructionsPreset();

  static final EngineId id = EngineId('ENG.AUDIO_INSTRUCTIONS');

  /// A tap on another object (catalog §4.2 #14).
  static const String wrongObject = 'wrong_object';

  /// The only action type played so far.
  static const String tapAction = 'tap';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F4_SCENE';

  @override
  Set<SkillId> get eligibleSkills => {SkillId('AUD.INS'), SkillId('LNG.INS')};

  /// `engineParams`: `commands` (`{"text": key, "target": itemId,
  /// "actionType": "tap"}`) and the other objects in the scene.
  static ({List<SceneCommand> commands, int distractorCount}) params(
    ActivityConfig config,
  ) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final raw = r.list('commands', minLength: 1);
    final commands = <SceneCommand>[];
    for (var i = 0; i < raw.length; i++) {
      final c = JsonFields(raw[i], '${r.path('commands')}[$i]');
      final action = c.optString('actionType') ?? tapAction;
      if (action != tapAction) {
        throw c.error('actionType', '"$action" is not supported yet (tap)');
      }
      final command = SceneCommand(
        textKey: c.string('text'),
        targetItemId: c.string('target'),
      );
      if (commands.any((o) => o.targetItemId == command.targetItemId)) {
        throw c.error('target', 'duplicate target ${command.targetItemId}');
      }
      commands.add(command);
    }
    return (
      commands: List.unmodifiable(commands),
      distractorCount: r.integer('distractorCount', min: 1, max: 12),
    );
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final ids = {for (final i in content.items) i.itemId};
    for (var i = 0; i < p.commands.length; i++) {
      if (!ids.contains(p.commands[i].targetItemId)) {
        throw ActivityDataException(
          'engineParams.commands[$i].target',
          'unknown item ${p.commands[i].targetItemId}',
        );
      }
    }
    final targets = {for (final c in p.commands) c.targetItemId};
    final others = scenePool(
      config,
      content,
    ).where((i) => !targets.contains(i.itemId));
    if (others.isEmpty) {
      throw ActivityDataException(
        'engineParams.distractorCount',
        'needs at least one item that is not a target',
      );
    }
    if (config.questionCount % p.commands.length != 0) {
      throw ActivityDataException(
        'questionCount',
        'one trial is one command: expected a multiple of the number of '
            'commands (${p.commands.length})',
      );
    }
  }

  @override
  List<PromptWord> promptWords(AudioInstructionTrial trial) => [
    PromptWord(trial.command.textKey),
  ];

  @override
  Set<PromptWord> allPromptWords(ActivityConfig config, ContentSet content) => {
    for (final c in params(config).commands) PromptWord(c.textKey),
  };

  @override
  List<AudioInstructionTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final targets = {for (final c in p.commands) c.targetItemId};
    final others = scenePool(
      config,
      content,
    ).where((i) => !targets.contains(i.itemId)).toList();
    final trials = <AudioInstructionTrial>[];
    final rounds = config.questionCount ~/ p.commands.length;
    for (var round = 0; round < rounds; round++) {
      others.shuffle(random);
      final items = [
        for (final c in p.commands) c.targetItemId,
        for (var i = 0; i < p.distractorCount; i++)
          others[i % others.length].itemId,
      ]..shuffle(random);
      final places = scatterPlaces(items.length, random);
      final placements = [
        for (var i = 0; i < items.length; i++)
          ScenePlacement(
            placementId: 'r${round}_p$i',
            itemId: items[i],
            x: places[i].x,
            y: places[i].y,
            size: places[i].size,
          ),
      ];
      final roundTargets = {
        for (final pl in placements)
          if (targets.contains(pl.itemId)) pl.placementId,
      };
      final order = p.commands.toList()..shuffle(random);
      for (final command in order) {
        trials.add(
          AudioInstructionTrial(
            command: command,
            placements: placements,
            targetPlacementId: placements
                .firstWhere((pl) => pl.itemId == command.targetItemId)
                .placementId,
            roundTargetIds: roundTargets,
          ),
        );
      }
    }
    return trials;
  }

  @override
  TrialResponse evaluate(AudioInstructionTrial trial, String optionId) {
    if (optionId == trial.targetPlacementId) {
      return const TrialResponse.correct();
    }
    final chosen = trial.placements.where((p) => p.placementId == optionId);
    return TrialResponse.incorrect(
      wrongObject,
      errorDetail: chosen.isEmpty ? null : chosen.first.itemId,
    );
  }

  @override
  String answerOf(AudioInstructionTrial trial) => trial.targetPlacementId;

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      AudioInstructionsPlayArea(props: props);
}

/// The command in a prompt chip above the scene, or at its start edge when
/// the area is low (a phone in landscape).
class AudioInstructionsPlayArea extends StatelessWidget {
  const AudioInstructionsPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  @override
  Widget build(BuildContext context) {
    final trial = props.trial as AudioInstructionTrial;
    final open = sceneOpen(props);
    final key = trial.command.textKey;
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        final low = sceneIsLow(area);
        final chip = low
            ? min(area.height * 0.4, 40.0)
            : min(area.height * 0.18, props.targetSize * 0.42);
        final gap = max(6.0, props.targetSize * 0.12);
        final side = low ? area.width * 0.3 : area.width;
        final panel = low
            ? Size(max(0, area.width - side - gap), area.height)
            : Size(area.width, max(0, area.height - chip - gap));
        final fit = fitScene(
          trial.placements,
          panel: panel,
          keep: trial.roundTargetIds,
        );
        final children = [
          SizedBox(
            width: side,
            height: chip,
            child: Center(
              child: PromptChip(
                key: const Key('audioCommand'),
                text: props.strings.has(key)
                    ? props.strings.text(key, addressee: props.addressee)
                    : key,
                height: chip,
                maxWidth: side,
              ),
            ),
          ),
          SizedBox(width: gap, height: gap),
          ScenePanel(
            key: const Key('audioScene'),
            props: props,
            fit: fit,
            size: panel,
            markOf: (p) => ladderMark(props, p, trial.targetPlacementId),
            onTap: (p) => open ? () => props.onChoose(p.placementId) : null,
            spotlightQuadrant: props.hintLevel >= 2 && open
                ? fit.placement(trial.targetPlacementId).quadrant
                : null,
          ),
        ];
        return low ? Row(children: children) : Column(children: children);
      },
    );
  }
}
