import 'dart:async';
import 'dart:math' as math;

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_game_engine/benaa_game_engine.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart' show appPreferencesProvider;
import '../child/child_home_screen.dart' show HomeSizes;
import '../choice/child_gender.dart';
import '../common/illustrations.dart';
import '../common/orientation_lock.dart';
import '../common/voice_prompts.dart';
import 'activity_catalog.dart';
import 'completed_view.dart';
import 'play_background.dart';

/// How long the positive feedback stays before the next question.
const Duration praiseDuration = Duration(milliseconds: 1700);

/// How long the calm "try again" cue stays before the question reopens.
const Duration tryAgainDuration = Duration(milliseconds: 1300);

/// Sizes of the game screens (D61): the 393-dp phone size on every phone
/// (a little less on narrower ones) and ×1.5 on tablets.
class PlaySizes {
  PlaySizes(this.f);

  /// [HomeSizes.factor] of the screen.
  final double f;

  double get topBar => 52 * f;
  double get roundButton => 46 * f;
  double get dot => 15 * f;
  double get prompt => 54 * f;
  double get promptFont => 25 * f;
  double get banner => 46 * f;
  double get bannerFont => 22 * f;
  double get pauseTitleFont => 26 * f;
  double get pauseButton => 52 * f;
  double get pauseContinueFont => 20 * f;
  double get pauseLeaveFont => 18 * f;

  /// C06: the praise on the ribbon and the two buttons (before the
  /// screen's height scale).
  double get ribbonFont => 34 * f;
  double get completedButtonFont => 21 * f;

  /// Preferred answer card (the engine shrinks it to fit).
  double get card => 160 * f;
  double get gap => 10 * f;
}

/// C05 – Activity player (BK-065 part, D71; references C05_01 and
/// C05_01b), with C06 – completed (reference C06_01) at the end.
///
/// Hosts any registered engine: the engine draws the cards, the runner
/// keeps score of attempts and hints, this screen adds the instruction,
/// progress, feedback, pause and the character of the boy / girl choice
/// (D70). Landscape (D8). Results go to [resultSinkProvider] only.
class ActivityPlayerScreen extends ConsumerWidget {
  const ActivityPlayerScreen({
    super.key,
    required this.activityId,
    required this.onExit,
    required this.onNewActivity,
    this.random,
  });

  final String activityId;

  /// Back to the child home (end screen «العودة», or leaving early).
  final VoidCallback onExit;

  /// End screen «نشاط جديد».
  final VoidCallback onNewActivity;

  /// Order of questions and cards; random when null (fixed in tests).
  final math.Random? random;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = ref.watch(activityProvider(activityId));
    return Scaffold(
      key: const Key('playerScreen'),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const PlayBackground(),
          switch (loaded) {
            AsyncData(:final value) => _Player(
              key: ValueKey(activityId),
              activity: value,
              onExit: onExit,
              onNewActivity: onNewActivity,
              random: random,
            ),
            AsyncError() => _LoadError(onExit: onExit),
            _ => const SizedBox.shrink(),
          },
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onExit});
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.playLoadError,
              key: const Key('playerLoadError'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: tokens.ink),
            ),
            const SizedBox(height: BenaaSpacing.md),
            FilledButton(onPressed: onExit, child: Text(l10n.playBack)),
          ],
        ),
      ),
    );
  }
}

class _Player extends ConsumerStatefulWidget {
  const _Player({
    super.key,
    required this.activity,
    required this.onExit,
    required this.onNewActivity,
    this.random,
  });

  final LoadedActivity activity;
  final VoidCallback onExit;
  final VoidCallback onNewActivity;
  final math.Random? random;

  @override
  ConsumerState<_Player> createState() => _PlayerState();
}

class _PlayerState extends ConsumerState<_Player> {
  late final ActivityRunner _runner;
  late final VoicePrompts _voices = ref.read(voicePromptsProvider);
  late final Object _landscape = OrientationLock.request(
    OrientationLock.landscape,
  );
  Timer? _feedbackTimer;
  bool _continueOnResume = false;
  RunnerPhase _lastPhase = RunnerPhase.ready;
  int _lastHint = 0;
  int _lastTrial = 0;

  @override
  void initState() {
    super.initState();
    _landscape;
    _voices;
    final a = widget.activity;
    _runner = ActivityRunner(
      config: a.config,
      preset: a.preset,
      trials: a.preset.planTrials(
        a.config,
        a.content,
        widget.random ?? math.Random(),
      ),
      sink: ref.read(resultSinkProvider),
      session: const PlaySessionInfo(
        childRef: demoChildRefUuid,
        appVersion: benaaAppVersion,
      ),
    )..addListener(_onRunner);
    _runner.start();
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstInstruction());
  }

  ProviderSubscription<ChildGender?>? _genderWait;
  Timer? _genderTimeout;

  /// Plays the instruction once the boy/girl choice is known, so a girl
  /// hears the feminine form from the first word. If the stored choice is
  /// not read soon, the default form plays.
  void _firstInstruction() {
    if (!mounted) return;
    if (ref.read(childGenderProvider) != null) {
      _playInstruction();
      return;
    }
    void play() {
      _genderWait?.close();
      _genderWait = null;
      _genderTimeout?.cancel();
      if (mounted) _playInstruction();
    }

    _genderWait = ref.listenManual(childGenderProvider, (_, next) {
      if (next != null) play();
    });
    _genderTimeout = Timer(const Duration(milliseconds: 600), play);
  }

  bool _posesCached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_posesCached) return;
    _posesCached = true;
    // The cheering pose and the end screen appear at once, without a
    // blank frame while the picture loads.
    for (final spec in [
      BenaaIllustrations.boyPoint,
      BenaaIllustrations.boyCheer,
      BenaaIllustrations.girlPoint,
      BenaaIllustrations.girlCheer,
    ]) {
      precacheImage(AssetImage(spec.assetPath), context, onError: (_, _) {});
    }
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    _genderTimeout?.cancel();
    _genderWait?.close();
    _runner
      ..removeListener(_onRunner)
      ..exitEarly()
      ..dispose();
    _voices.stop();
    OrientationLock.release(_landscape);
    super.dispose();
  }

  ChildGender get _gender => ref.read(childGenderProvider) ?? ChildGender.boy;

  String get _genderArg => _gender == ChildGender.girl ? 'female' : 'other';

  ContentLocale get _locale =>
      Localizations.localeOf(context).languageCode == 'en'
      ? ContentLocale.en
      : ContentLocale.ar;

  void _voice(String name) {
    final girl = _gender == ChildGender.girl ? '_girl' : '';
    _voices.play('$name$girl', Localizations.localeOf(context));
  }

  /// Asset of the spoken instruction for this child, if any.
  String? get _instructionAsset {
    final instruction =
        widget.activity.config.instructions[_locale] ??
        widget.activity.config.instructions.values.first;
    final audio = _gender == ChildGender.girl
        ? instruction.audioGirl ?? instruction.audio
        : instruction.audio;
    return audio == null ? null : '$contentAssetRoot$audio';
  }

  /// Asset of the current trial's own sound (e.g. the spoken word of
  /// ENG.SOUND_PICTURE, BK-056), if the engine has one.
  String? get _promptAsset {
    if (_runner.isOver) return null;
    final a = widget.activity;
    final path = a.preset.promptAudio(_runner.trial, a.content, _locale);
    return path == null ? null : '$contentAssetRoot$path';
  }

  /// The instruction, then the trial's sound (first trial, hint level 1
  /// and the replay button of the prompt).
  void _playInstruction() {
    final instruction = _instructionAsset;
    final prompt = _promptAsset;
    if (prompt == null) {
      if (instruction != null) _voices.playAsset(instruction);
      return;
    }
    _voices.playAssets([?instruction, prompt]);
  }

  /// Only the trial's sound (a new trial, the "listen" button).
  void _playPrompt() {
    final prompt = _promptAsset;
    if (prompt != null) _voices.playAsset(prompt);
  }

  void _onRunner() {
    final phase = _runner.phase;
    if (phase != _lastPhase) {
      _lastPhase = phase;
      switch (phase) {
        case RunnerPhase.feedbackCorrect:
          _voice('praise');
          _scheduleContinue(praiseDuration);
        case RunnerPhase.feedbackTryAgain:
          _voice('try_again');
          _scheduleContinue(tryAgainDuration);
        case RunnerPhase.ended:
          _voice('activity_done');
        default:
          break;
      }
    }
    final trial = _runner.trialIndex;
    if (trial != _lastTrial) {
      _lastTrial = trial;
      if (phase == RunnerPhase.play) _playPrompt();
    }
    final hint = _runner.hintLevel;
    if (hint != _lastHint) {
      if (hint == 1) _playInstruction();
      _lastHint = hint;
    }
    if (mounted) setState(() {});
  }

  void _scheduleContinue(Duration after) {
    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(after, () {
      if (!mounted) return;
      if (_runner.paused) {
        _continueOnResume = true;
      } else {
        _runner.continueAfterFeedback();
      }
    });
  }

  void _pause() {
    _runner.pause();
    _voices.stop();
  }

  void _resume() {
    _runner.resume();
    if (_continueOnResume) {
      _continueOnResume = false;
      _runner.continueAfterFeedback();
    }
  }

  void _leave() {
    _runner.exitEarly();
    widget.onExit();
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild when the boy / girl choice is read from the device.
    ref.watch(childGenderProvider);
    final f = HomeSizes.factor(MediaQuery.sizeOf(context));
    final m = PlaySizes(f);
    final ended = _runner.phase == RunnerPhase.ended;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !ended) _pause();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            child: ended
                ? CompletedView(
                    praise: AppLocalizations.of(context).playPraise(_genderArg),
                    gender: _gender,
                    sizes: m,
                    onNewActivity: widget.onNewActivity,
                    onBack: widget.onExit,
                  )
                : _playLayout(context, m),
          ),
          if (_runner.paused)
            _PausePanel(sizes: m, onContinue: _resume, onLeave: _leave),
        ],
      ),
    );
  }

  Widget _playLayout(BuildContext context, PlaySizes m) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final a = widget.activity;
    final strings = a.stringsFor(_locale);
    final addressee = _gender == ChildGender.girl
        ? Addressee.girl
        : Addressee.boy;
    final instruction =
        a.config.instructions[_locale]?.textKey ?? 'instruction';
    final phase = _runner.phase;
    final open = phase == RunnerPhase.play || phase == RunnerPhase.modelling;
    final soundOn = ref.watch(appPreferencesProvider).soundOn;
    final hasPrompt = _promptAsset != null;
    final cheering = phase == RunnerPhase.feedbackCorrect;
    final boldStyle = textTheme.titleLarge!.copyWith(
      fontWeight: BenaaFonts.extraBold,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        // The character stands on the end side (left in Arabic, as in
        // C05_01) and points at the cards.
        final characterBox = math.min(size.height * 0.92, size.width * 0.34);
        final characterSide = size.width * 0.24;
        return Stack(
          children: [
            PositionedDirectional(
              end: characterSide / 2 - characterBox / 2,
              bottom: 0,
              width: characterBox,
              height: characterBox,
              child: _Character(gender: _gender, cheering: cheering),
            ),
            Column(
              children: [
                SizedBox(
                  height: m.topBar,
                  child: _TopBar(
                    sizes: m,
                    runner: _runner,
                    onPause: _pause,
                    onHint: () => _runner.requestHint(),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: m.gap * 3,
                      end: characterSide,
                    ),
                    child: Column(
                      children: [
                        SizedBox(height: m.gap * 1.6),
                        PromptBar(
                          text: strings.text(instruction, addressee: addressee),
                          onReplay: _playInstruction,
                          replayLabel: l10n.playReplayInstruction,
                          height: m.prompt,
                          textStyle: boldStyle.copyWith(fontSize: m.promptFont),
                        ),
                        SizedBox(height: m.gap * 1.6),
                        Expanded(
                          child: a.preset.buildPlayArea(
                            context,
                            PlayAreaProps(
                              trial: _runner.trial,
                              phase: phase,
                              hintLevel: _runner.hintLevel,
                              wrongOptionId: _runner.wrongOptionId,
                              content: a.content,
                              strings: strings,
                              addressee: addressee,
                              onChoose: open ? _runner.choose : (_) {},
                              targetSize: m.card,
                              assetRoot: contentAssetRoot,
                              onReplayPrompt: hasPrompt ? _playPrompt : null,
                              soundOn: soundOn,
                            ),
                          ),
                        ),
                        SizedBox(height: m.gap),
                        SizedBox(
                          height: m.banner,
                          child: Center(
                            child: switch (phase) {
                              RunnerPhase.feedbackCorrect => FeedbackBanner(
                                kind: FeedbackKind.praise,
                                text: l10n.playPraise(_genderArg),
                                height: m.banner,
                                textStyle: boldStyle.copyWith(
                                  fontSize: m.bannerFont,
                                ),
                              ),
                              RunnerPhase.feedbackTryAgain => FeedbackBanner(
                                kind: FeedbackKind.tryAgain,
                                text: l10n.playTryAgain(_genderArg),
                                height: m.banner,
                                textStyle: boldStyle.copyWith(
                                  fontSize: m.bannerFont,
                                ),
                              ),
                              _ => const SizedBox.shrink(),
                            },
                          ),
                        ),
                        SizedBox(height: m.gap * 1.2),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Pause on the start side, progress in the middle, help on the end side.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.sizes,
    required this.runner,
    required this.onPause,
    required this.onHint,
  });

  final PlaySizes sizes;
  final ActivityRunner runner;
  final VoidCallback onPause;
  final VoidCallback onHint;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final m = sizes;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: m.gap, vertical: m.gap * 0.4),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ProgressDots(
            total: runner.trialCount,
            done: runner.doneTrials,
            dotSize: m.dot,
            semanticLabel: l10n.playProgressLabel(
              math.min(runner.doneTrials + 1, runner.trialCount),
              runner.trialCount,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: RoundPlayButton(
              key: const Key('playerPause'),
              icon: Icons.pause_rounded,
              label: l10n.playPause,
              size: m.roundButton,
              onTap: onPause,
            ),
          ),
          if (runner.config.hints.button)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AnimatedOpacity(
                opacity: runner.canHint ? 1 : 0.35,
                duration: BenaaMotion.medium,
                child: RoundPlayButton(
                  key: const Key('playerHint'),
                  icon: Icons.lightbulb_rounded,
                  label: l10n.playHint,
                  size: m.roundButton,
                  onTap: runner.canHint ? onHint : null,
                  light: true,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Round button of the game screens: purple with a white ring (pause, as
/// in C05_01) or white with a purple icon ([light], help).
class RoundPlayButton extends StatelessWidget {
  const RoundPlayButton({
    super.key,
    required this.icon,
    required this.label,
    required this.size,
    required this.onTap,
    this.light = false,
  });

  final IconData icon;
  final String label;
  final double size;
  final VoidCallback? onTap;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final tokens = BenaaTokens.of(context);
    final palette = BenaaPlayPalette.of(tokens);
    // Touch target never below 48 dp (CLAUDE.md §9).
    final target = math.max(48.0, size);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: target,
          child: Center(
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: light ? palette.promptFill : null,
                gradient: light
                    ? null
                    : LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [palette.speakerTop, palette.speakerBottom],
                      ),
                border: Border.all(
                  color:
                      palette.outline ??
                      (light ? palette.cardBorder : palette.promptFill),
                  width: math.max(2, size * 0.07),
                ),
                boxShadow: [
                  if (palette.promptShadow.a > 0)
                    BoxShadow(
                      color: palette.promptShadow,
                      blurRadius: size * 0.25,
                    ),
                ],
              ),
              child: Icon(
                icon,
                size: size * 0.55,
                color: light ? palette.speakerBottom : palette.speakerIcon,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The child chosen in BK-110 pointing at the cards, cheering after a
/// right answer. Drawn for Arabic; mirrored in English (D46).
class _Character extends StatelessWidget {
  const _Character({required this.gender, required this.cheering});

  final ChildGender gender;
  final bool cheering;

  @override
  Widget build(BuildContext context) {
    final girl = gender == ChildGender.girl;
    final spec = cheering
        ? (girl ? BenaaIllustrations.girlCheer : BenaaIllustrations.boyCheer)
        : (girl ? BenaaIllustrations.girlPoint : BenaaIllustrations.boyPoint);
    return BenaaIllustration(
      spec,
      key: Key('playerCharacter_${girl ? 'girl' : 'boy'}'),
      mirrorInLtr: true,
      alignment: Alignment.bottomCenter,
    );
  }
}

/// Pause panel: a calm break, back to the game or leave (results so far
/// are kept, no guilt message: catalog §2.4).
class _PausePanel extends StatelessWidget {
  const _PausePanel({
    required this.sizes,
    required this.onContinue,
    required this.onLeave,
  });

  final PlaySizes sizes;
  final VoidCallback onContinue;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final palette = BenaaPlayPalette.of(tokens);
    final m = sizes;
    final text = Theme.of(context).textTheme;
    return ColoredBox(
      key: const Key('playerPausePanel'),
      color: tokens.ink.withValues(alpha: 0.35),
      child: Center(
        child: Container(
          width: 360 * m.f,
          padding: EdgeInsets.all(m.gap * 2.2),
          decoration: BoxDecoration(
            color: palette.cardFill,
            borderRadius: BorderRadius.circular(28 * m.f),
            border: palette.outline == null
                ? null
                : Border.all(color: palette.outline!, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.playPausedTitle,
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(
                  fontWeight: BenaaFonts.extraBold,
                  fontSize: m.pauseTitleFont,
                  color: palette.promptText,
                ),
              ),
              SizedBox(height: m.gap * 1.6),
              SizedBox(
                height: m.pauseButton,
                child: FilledButton(
                  key: const Key('playerContinue'),
                  onPressed: onContinue,
                  child: Text(
                    l10n.playContinue,
                    style: TextStyle(
                      fontSize: m.pauseContinueFont,
                      fontWeight: BenaaFonts.extraBold,
                    ),
                  ),
                ),
              ),
              SizedBox(height: m.gap),
              SizedBox(
                height: m.pauseButton,
                child: OutlinedButton(
                  key: const Key('playerLeave'),
                  onPressed: onLeave,
                  child: Text(
                    l10n.playExit,
                    style: TextStyle(
                      fontSize: m.pauseLeaveFont,
                      fontWeight: BenaaFonts.extraBold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
