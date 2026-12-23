import 'dart:async';
import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart' show appPreferencesProvider;
import '../child/child_home_screen.dart' show HomeSizes;
import '../child/world_activities.dart' show playedTodayProvider;
import '../choice/child_gender.dart';
import '../common/game_sounds.dart';
import '../common/illustrations.dart';
import '../common/orientation_lock.dart';
import '../common/voice_prompts.dart';
import '../features/child/child_data.dart';
import '../features/child/child_progress.dart' show RewardStep;
import '../features/child/game_sound_setting.dart' show gameSoundsOnProvider;
import 'activity_catalog.dart';
import 'center_session.dart';
import 'completed_view.dart';
import 'moving_character.dart';
import 'play_background.dart';
import 'touch_sound_area.dart';

/// How long the positive feedback stays before the next question.
const Duration praiseDuration = Duration(milliseconds: 1700);

/// How long the calm "try again" cue stays before the question reopens.
const Duration tryAgainDuration = Duration(milliseconds: 1300);

/// Longest wait for a feedback voice: a player that never says "finished"
/// does not hold the game.
const Duration feedbackVoiceLimit = Duration(seconds: 4);

/// Longest wait of a demonstration for the question before it (BK-145).
const Duration questionVoiceLimit = Duration(seconds: 12);

/// Recorded feedback sentences per language: `praise`, `praise_2`, … One
/// after the other, so a child who plays often does not hear the same
/// sentence each time (BK-126).
const Map<String, Map<String, int>> feedbackVoiceVariants = {
  'praise': {'ar': 3, 'en': 3},
  'try_again': {'ar': 2, 'en': 2},
};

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
  double get pauseChoice => 112 * f;
  double get pauseIcon => 60 * f;
  double get pauseFont => 19 * f;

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
    this.assignmentId,
    this.lastOfToday = false,
    this.session,
    this.nextActivityId,
    this.onStickers,
  });

  final String activityId;

  /// The assignment played (BK-063); null = free practice or the demo.
  final String? assignmentId;

  /// This is the last open activity of today's list (FR-CM-02): the end
  /// screen is the "day completed" variant without «نشاط جديد».
  final bool lastOfToday;

  /// Games of today finished (this one included) and planned, shown on the
  /// end screen (BK-127); null outside today's list.
  final ({int done, int total})? session;

  /// The game [onNewActivity] opens, shown as a picture on the end screen;
  /// null when it is not known.
  final String? nextActivityId;

  /// Back to the child's own page the game was opened from (end screen
  /// «العودة», or leaving early). A child page needs no adult gate
  /// (FR-CM-09, U05).
  final VoidCallback onExit;

  /// End screen «نشاط جديد».
  final VoidCallback onNewActivity;

  /// Opens the child's sticker garden (BK-133), offered on the end screen
  /// when the game opened a sticker; null hides it.
  final VoidCallback? onStickers;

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
              assignmentId: assignmentId,
              lastOfToday: lastOfToday,
              session: session,
              nextActivityId: nextActivityId,
              onStickers: onStickers,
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
    final tokens = BinaaTokens.of(context);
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
            const SizedBox(height: BinaaSpacing.md),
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
    this.assignmentId,
    this.lastOfToday = false,
    this.session,
    this.nextActivityId,
    this.onStickers,
  });

  final LoadedActivity activity;
  final VoidCallback onExit;
  final VoidCallback onNewActivity;
  final math.Random? random;
  final String? assignmentId;
  final bool lastOfToday;
  final ({int done, int total})? session;
  final String? nextActivityId;
  final VoidCallback? onStickers;

  @override
  ConsumerState<_Player> createState() => _PlayerState();
}

class _PlayerState extends ConsumerState<_Player> {
  late final ActivityRunner _runner;
  late final ScreenVoice _voices = ScreenVoice(
    ref.read(voicePromptsProvider),
    ref.read(voiceFloorProvider),
  );
  late final GameSounds _sounds = ref.read(gameSoundsProvider);

  /// A sentence that waits for the sound before it (BK-132).
  Timer? _leadTimer;
  Completer<void>? _leadDone;
  late final Object _landscape = OrientationLock.request(
    OrientationLock.landscape,
  );
  Timer? _feedbackTimer;

  /// Number of the feedback shown now; an older one no longer continues.
  int _feedbackRound = 0;

  /// How often each feedback sentence was needed in this game.
  final Map<String, int> _feedbackCount = {};
  bool _continueOnResume = false;
  late final AppLifecycleListener _lifecycle;

  /// The question is being said, or is about to be said for the first
  /// time: a demonstration waits for it (BK-145, C70).
  bool _asking = true;

  /// Number of the question said now; an older one no longer counts.
  int _askRound = 0;
  Timer? _askLimit;
  RunnerPhase _lastPhase = RunnerPhase.ready;
  int _lastHint = 0;
  int _lastTrial = 0;

  @override
  void initState() {
    super.initState();
    _landscape;
    _voices;
    _sounds;
    final a = widget.activity;
    final playContext = ref.read(playContextProvider);
    final sink = ref.read(resultSinkProvider);
    // S02 (BK-078): a center session can tag questions as adult-assisted.
    _assist = playContext == PlayContext.centerSession
        ? AssistTaggingSink(sink)
        : null;
    final assignment = widget.assignmentId;
    _runner = ActivityRunner(
      config: a.config,
      preset: a.preset,
      trials: a.preset.planTrials(
        a.config,
        a.content,
        widget.random ?? math.Random(),
      ),
      sink: _assist ?? sink,
      session: PlaySessionInfo(
        childRef: ref.read(childResultRefProvider),
        appVersion: binaaAppVersion,
        assignmentId: assignment == null || assignment.isEmpty
            ? null
            : assignment,
        context: playContext,
      ),
    )..addListener(_onRunner);
    _runner.start();
    // The phone is locked or another app is opened (BK-145, C103). A game
    // waits on the pause panel; the end screen only stops speaking.
    _lifecycle = AppLifecycleListener(onHide: _pause);
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstInstruction());
  }

  AssistTaggingSink? _assist;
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
      BinaaIllustrations.boyWave,
      BinaaIllustrations.boyListen,
      BinaaIllustrations.boyCheer,
      BinaaIllustrations.girlWave,
      BinaaIllustrations.girlListen,
      BinaaIllustrations.girlCheer,
    ]) {
      precacheImage(AssetImage(spec.assetPath), context, onError: (_, _) {});
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _askLimit?.cancel();
    _feedbackTimer?.cancel();
    _dropLead();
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

  Future<void> _voice(String name) {
    final girl = _gender == ChildGender.girl ? '_girl' : '';
    return _voices.play('$name$girl', Localizations.localeOf(context));
  }

  /// Plays [sound], then says [name]; done when the sentence has ended.
  /// The sentence starts when the notes have sounded, so neither covers the
  /// other; at once when the game sounds are off.
  Future<void> _soundThenVoice(GameSound sound, String name) async {
    final lead = _sounds.play(sound);
    _dropLead();
    if (lead == Duration.zero) return _voice(name);
    final done = _leadDone = Completer<void>();
    var speak = false;
    _leadTimer = Timer(lead, () {
      speak = true;
      done.complete();
    });
    await done.future;
    if (speak && mounted) await _voice(name);
  }

  /// The waiting sentence is not said (pause, leaving, a newer one).
  void _dropLead() {
    _leadTimer?.cancel();
    final done = _leadDone;
    if (done != null && !done.isCompleted) done.complete();
    _leadDone = null;
  }

  /// The next recorded sentence of [name] ([feedbackVoiceVariants]).
  String _nextVariant(String name) {
    final language = Localizations.localeOf(context).languageCode;
    final variants = feedbackVoiceVariants[name]?[language] ?? 1;
    final used = _feedbackCount[name] ?? 0;
    _feedbackCount[name] = used + 1;
    final variant = used % variants + 1;
    return variant == 1 ? name : '${name}_$variant';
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

  Addressee get _addressee =>
      _gender == ChildGender.girl ? Addressee.girl : Addressee.boy;

  /// The words on the screen now, when they are no longer the first ones of
  /// the trial (the pages of a story).
  List<PromptWord>? _shownWords;

  void _showWords(List<PromptWord> words) {
    _shownWords = words;
    if (!_runner.isOver) _playPrompt();
  }

  /// Assets of the current trial's own sounds: the item's word
  /// (ENG.SOUND_PICTURE, BK-056) or the recorded words of its question
  /// (U01). Words that are not recorded yet are left out.
  List<String> get _promptAssets {
    if (_runner.isOver) return const [];
    final a = widget.activity;
    final trial = _runner.trial;
    return [
      for (final path in [
        ?a.preset.promptAudio(trial, a.content, _locale),
        for (final word in _shownWords ?? a.preset.promptWords(trial))
          ?a.voiceOf(word, _locale, _addressee),
      ])
        '$contentAssetRoot$path',
    ];
  }

  /// The instruction, then the trial's sounds (first trial, hint level 1
  /// and the replay button of the prompt).
  void _playInstruction() => _playAll([?_instructionAsset, ..._promptAssets]);

  /// Only the trial's sounds (a new trial, the "listen" button).
  void _playPrompt() => _playAll(_promptAssets);

  /// Nothing is said while the game is paused; [_resume] asks again.
  void _playAll(List<String> assets) {
    if (_runner.paused) return;
    final round = ++_askRound;
    _askLimit?.cancel();
    void asked() {
      if (!mounted || round != _askRound) return;
      _askLimit?.cancel();
      if (_asking) setState(() => _asking = false);
    }

    if (assets.isEmpty) return asked();
    // Called while a page of a story is built too: no setState here, the
    // engines read the value at their next build.
    _asking = true;
    _askLimit = Timer(questionVoiceLimit, asked);
    _voices
        .playAssets(assets)
        .then((_) => asked(), onError: (Object _) => asked());
  }

  void _onRunner() {
    final phase = _runner.phase;
    if (phase != _lastPhase) {
      _lastPhase = phase;
      switch (phase) {
        case RunnerPhase.feedbackCorrect:
          _feedback('praise', GameSound.match, praiseDuration);
        case RunnerPhase.feedbackTryAgain:
          _feedback('try_again', GameSound.tryAgain, tryAgainDuration);
        case RunnerPhase.ended:
          _recordCompletion();
          unawaited(
            _soundThenVoice(
              _reward?.unlocked ?? false
                  ? GameSound.sticker
                  : GameSound.gameEnd,
              'activity_done',
            ),
          );
        default:
          break;
      }
    }
    final trial = _runner.trialIndex;
    if (trial != _lastTrial) {
      _lastTrial = trial;
      _shownWords = null;
      if (phase == RunnerPhase.play) _playPrompt();
    }
    final hint = _runner.hintLevel;
    if (hint != _lastHint) {
      if (hint == 1) _playInstruction();
      _lastHint = hint;
    }
    if (mounted) setState(() {});
  }

  /// The way to the next sticker, for the end screen.
  RewardStep? _reward;

  /// Every sticker was the child's own before this game.
  bool _allStickers = false;

  /// BK-067: stars, badges and the journey count a completed activity;
  /// the "done today" checks read the new result.
  void _recordCompletion() {
    final domain = widget.activity.config.domain.value;
    final before = ref.read(childProgressProvider).value;
    if (before != null) {
      _reward = RewardStep.between(before, before.withCompletion(domain));
      _allStickers = before.nextReward == null;
    }
    unawaited(
      ref
          .read(childProgressProvider.notifier)
          .recordCompletion(domain)
          .catchError((Object _) {}),
    );
    ref.invalidate(playedTodayProvider);
  }

  /// Plays [sound], says the feedback [name] and goes on when it has been on screen for
  /// [atLeast] and the voice has finished, so the next question never cuts
  /// the sentence (BK-126).
  void _feedback(String name, GameSound sound, Duration atLeast) {
    final round = ++_feedbackRound;
    var shown = false;
    var spoken = false;
    void goOn() {
      if (!mounted || round != _feedbackRound || !shown || !spoken) return;
      _feedbackRound++;
      _feedbackTimer?.cancel();
      if (_runner.paused) {
        _continueOnResume = true;
      } else {
        _runner.continueAfterFeedback();
      }
    }

    void voiceEnded() {
      spoken = true;
      goOn();
    }

    _soundThenVoice(
      sound,
      _nextVariant(name),
    ).then((_) => voiceEnded(), onError: (Object _) => voiceEnded());
    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(atLeast, () {
      shown = true;
      if (!spoken) {
        _feedbackTimer = Timer(feedbackVoiceLimit - atLeast, voiceEnded);
      }
      goOn();
    });
  }

  void _pause() {
    _askRound++;
    _askLimit?.cancel();
    _asking = false;
    _runner.pause();
    _dropLead();
    _voices.stop();
  }

  void _resume() {
    final trial = _runner.trialIndex;
    _runner.resume();
    if (_continueOnResume) {
      _continueOnResume = false;
      _runner.continueAfterFeedback();
    }
    // The pause cut the question: say it again (BK-145, C68). A new
    // question has been said by [_onRunner].
    final open =
        _runner.phase == RunnerPhase.play ||
        _runner.phase == RunnerPhase.modelling;
    if (open && _runner.trialIndex == trial) {
      _playInstruction();
      setState(() {});
    }
  }

  void _leave() {
    _runner.exitEarly();
    ref.invalidate(playedTodayProvider);
    widget.onExit();
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild when the boy / girl choice is read from the device.
    ref.watch(childGenderProvider);
    // Read from the start, so the end screen knows the stars before and
    // after this game.
    ref.watch(childProgressProvider);
    // Reads the child's own switch before the first touch (BK-132).
    ref.watch(gameSoundsOnProvider);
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
                    praise: widget.lastOfToday
                        ? AppLocalizations.of(context)
                              .childDayCompletedPraise(_genderArg)
                        : AppLocalizations.of(context).playPraise(_genderArg),
                    showNewActivity: !widget.lastOfToday,
                    session: widget.session,
                    reward: _reward,
                    allStickers: _allStickers,
                    onStickers: widget.onStickers,
                    moving: ref.watch(characterMotionProvider),
                    next: switch (widget.nextActivityId) {
                      final id? when !widget.lastOfToday =>
                        ref.watch(activityProvider(id)).value,
                      _ => null,
                    },
                    gender: _gender,
                    sizes: m,
                    onNewActivity: widget.onNewActivity,
                    onBack: widget.onExit,
                  )
                : _playLayout(context, m),
          ),
          if (_assist case final assist? when !ended && !_runner.paused)
            PositionedDirectional(
              start: m.gap,
              bottom: m.gap,
              child: CenterSessionBar(
                f: m.f,
                marked: assist.tagged.contains(_runner.trialIndex),
                enabled:
                    _runner.phase == RunnerPhase.play ||
                    _runner.phase == RunnerPhase.modelling ||
                    _runner.phase == RunnerPhase.feedbackTryAgain,
                onAssist: () => setState(() => assist.markAssisted(_runner)),
              ),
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
    final addressee = _addressee;
    final instruction =
        a.config.instructions[_locale]?.textKey ?? 'instruction';
    final phase = _runner.phase;
    final open = phase == RunnerPhase.play || phase == RunnerPhase.modelling;
    final soundOn = ref.watch(appPreferencesProvider).soundOn;
    final hasPrompt = _promptAssets.isNotEmpty;
    final cheering = phase == RunnerPhase.feedbackCorrect;
    final boldStyle = textTheme.titleLarge!.copyWith(
      fontWeight: BinaaFonts.extraBold,
    );
    final eastern =
        _locale == ContentLocale.ar &&
        ref.watch(childAccommodationsProvider).easternArabicNumerals;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        // The character stands on the end side (left in Arabic, as in
        // C05_01).
        final characterBox = math.min(size.height * 0.92, size.width * 0.34);
        // Picture searches need every bit of width for the scene (U07):
        // no character beside them.
        final wideBoard = a.preset.familyId == 'F4_SCENE';
        final characterSide = wideBoard ? m.gap * 3 : size.width * 0.24;
        return Stack(
          children: [
            if (!wideBoard)
              PositionedDirectional(
                end: characterSide / 2 - characterBox / 2,
                bottom: 0,
                width: characterBox,
                height: characterBox,
                child: PlayerCharacter(
                  gender: _gender,
                  cheering: cheering,
                  question: _runner.trialIndex,
                  moving:
                      ref.watch(characterMotionProvider) &&
                      characterMoves(context),
                ),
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
                        // The feedback takes the place of the sentence, so
                        // the games get the rest of the height (BK-127).
                        SizedBox(
                          height: m.prompt * 1.12,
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
                              _ => PromptBar(
                                text: applyNumerals(
                                  strings.text(
                                    instruction,
                                    addressee: addressee,
                                  ),
                                  eastern: eastern,
                                ),
                                onReplay: _playInstruction,
                                replayLabel: l10n.playReplayInstruction,
                                height: m.prompt,
                                textStyle: boldStyle.copyWith(
                                  fontSize: m.promptFont,
                                ),
                              ),
                            },
                          ),
                        ),
                        SizedBox(height: m.gap * 1.6),
                        Expanded(
                          // BK-094: whole-hand and repeated taps, switch
                          // access – the same for every engine.
                          child: MotorAccessScope(
                            access: ref.watch(childMotorAccessProvider),
                            child: TouchSoundArea(
                              onTouch: open && !_runner.paused
                                  ? () => _sounds.play(GameSound.touch)
                                  : null,
                              builder: (context) => a.preset.buildPlayArea(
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
                                  easternNumerals: eastern,
                                  onReplayPrompt: hasPrompt
                                      ? _playPrompt
                                      : null,
                                  onShowWords: _showWords,
                                  soundOn: soundOn,
                                  hold: _asking || _runner.paused,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: m.gap * 1.6),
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
                duration: BinaaMotion.medium,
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
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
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

/// Pause panel: a calm break, back to the game or to the child's own page
/// (results so far are kept, no guilt message: catalog §2.4). Each choice
/// has a big picture for children who do not read (U05).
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
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final m = sizes;
    final text = Theme.of(context).textTheme;
    final style = ButtonStyle(
      fixedSize: WidgetStatePropertyAll(Size.fromHeight(m.pauseChoice)),
      padding: WidgetStatePropertyAll(EdgeInsets.all(m.gap)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(22 * m.f)),
      ),
    );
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
                  fontWeight: BinaaFonts.extraBold,
                  fontSize: m.pauseTitleFont,
                  color: palette.promptText,
                ),
              ),
              SizedBox(height: m.gap * 1.6),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      key: const Key('playerContinue'),
                      style: style,
                      onPressed: onContinue,
                      child: _PauseChoice(
                        sizes: m,
                        icon: Icons.play_arrow_rounded,
                        label: l10n.playContinue,
                      ),
                    ),
                  ),
                  SizedBox(width: m.gap * 1.4),
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('playerLeave'),
                      style: style,
                      onPressed: onLeave,
                      child: _PauseChoice(
                        sizes: m,
                        icon: Icons.home_rounded,
                        label: l10n.playExit,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Picture and word of one choice of the pause panel.
class _PauseChoice extends StatelessWidget {
  const _PauseChoice({
    required this.sizes,
    required this.icon,
    required this.label,
  });

  final PlaySizes sizes;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // A play sign points the same way in both directions.
        Icon(icon, size: sizes.pauseIcon, textDirection: TextDirection.ltr),
        Text(
          label,
          style: TextStyle(
            fontSize: sizes.pauseFont,
            fontWeight: BinaaFonts.extraBold,
          ),
        ),
      ],
    ),
  );
}

/// Content digits as Eastern Arabic numerals when the child's setting asks
/// for them (D16, FR-LC-03); child-mode UI digits stay Western (D43).
String applyNumerals(String text, {required bool eastern}) {
  if (!eastern) return text;
  const digits = '٠١٢٣٤٥٦٧٨٩';
  return text.replaceAllMapped(
    RegExp('[0-9]'),
    (m) => digits[m.group(0)!.codeUnitAt(0) - 48],
  );
}
