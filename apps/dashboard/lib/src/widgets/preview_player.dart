import 'dart:convert';
import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_engine_bubbles/binaa_engine_bubbles.dart';
import 'package:binaa_engine_build_steps/binaa_engine_build_steps.dart';
import 'package:binaa_engine_choice/binaa_engine_choice.dart';
import 'package:binaa_engine_coloring/binaa_engine_coloring.dart';
import 'package:binaa_engine_pairing/binaa_engine_pairing.dart';
import 'package:binaa_engine_path/binaa_engine_path.dart';
import 'package:binaa_engine_recall/binaa_engine_recall.dart';
import 'package:binaa_engine_scene/binaa_engine_scene.dart';
import 'package:binaa_engine_slots/binaa_engine_slots.dart';
import 'package:binaa_engine_story/binaa_engine_story.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';

/// Folder of the content bundled with the dashboard (copy of `content/`
/// without audio; made by `tool/bundle_content.py`).
const String dashContentRoot = 'assets/content/';

/// Pseudonymous child reference of preview runs. Preview events go to a
/// sink that is thrown away: nothing is recorded for any child (FR-LIB-05).
const String previewChildRef = '00000000-0000-4000-8000-000000000000';

/// App version carried by preview events (never stored).
const String previewAppVersion = '0.1.0';

/// Reads a file of the bundled content (replaced in tests).
typedef PreviewReader = Future<String> Function(String path);

/// One activity ready to preview.
class PreviewActivity {
  const PreviewActivity({
    required this.config,
    required this.content,
    required this.strings,
    required this.preset,
  });

  final ActivityConfig config;
  final ContentSet content;
  final Map<ContentLocale, ContentStrings> strings;
  final EnginePreset<Trial> preset;
}

/// Engines the dashboard can preview: the same families as the app, plus
/// the gap-engine drafts #26–#28 (BK-086), so the clinical owner can try
/// them before deciding (D29). The child app does not register them.
EngineRegistry previewRegistry() {
  final registry = EngineRegistry();
  registerChoiceFamily(registry, gapDrafts: true);
  registerPairingFamily(registry);
  registerSlotsFamily(registry, gapDrafts: true);
  registerRecallFamily(registry);
  registerSceneFamily(registry);
  registerStoryFamily(registry);
  registerPathFamily(registry);
  // BK-130: games with another gesture (catalog §4.3).
  registerBubblesFamily(registry);
  registerColoringFamily(registry);
  registerBuildFamily(registry);
  return registry;
}

/// Loads [activityId] from the bundled content. Throws when the activity
/// is not bundled or its engine is unknown.
Future<PreviewActivity> loadPreview(
  String activityId, {
  PreviewReader? read,
}) async {
  final reader =
      read ?? (String path) => rootBundle.loadString('$dashContentRoot$path');
  final config = ActivityConfig.fromJson(
    jsonDecode(await reader('shared/activities/$activityId.json')),
  );
  final setId = config.contentRef.contentSetId.value;
  final content = ContentSet.fromJson(
    jsonDecode(await reader('shared/content-sets/$setId.json')),
  );
  final strings = <ContentLocale, ContentStrings>{};
  for (final locale in config.locales) {
    final activityTexts = jsonDecode(
      await reader('${locale.wire}/activities/$activityId.json'),
    ) as Map<String, Object?>;
    final itemTexts = jsonDecode(
      await reader('${locale.wire}/content-sets/$setId.json'),
    ) as Map<String, Object?>;
    strings[locale] = ContentStrings.fromJson(locale, {
      ...itemTexts,
      ...activityTexts,
    });
  }
  return PreviewActivity(
    config: config,
    content: content,
    strings: strings,
    preset: previewRegistry().resolve(config, content),
  );
}

/// Sink of preview runs: keeps nothing.
class DiscardResultSink implements ResultSink {
  const DiscardResultSink();

  @override
  void add(ResultEvent event) {}
}

/// Opens the preview (W05, FR-LIB-05) in a dialog.
Future<void> showPreview(
  BuildContext context, {
  required String activityId,
  required String title,
  PreviewReader? read,
  math.Random? random,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      key: const Key('previewDialog'),
      insetPadding: const EdgeInsets.all(BinaaSpacing.lg),
      child: SizedBox(
        width: 1000,
        height: 680,
        child: PreviewPlayer(
          activityId: activityId,
          title: title,
          read: read,
          random: random,
        ),
      ),
    ),
  );
}

/// Plays an activity as a child would see it, without recording anything.
class PreviewPlayer extends StatefulWidget {
  const PreviewPlayer({
    super.key,
    required this.activityId,
    required this.title,
    this.read,
    this.random,
  });

  final String activityId;
  final String title;
  final PreviewReader? read;
  final math.Random? random;

  @override
  State<PreviewPlayer> createState() => _PreviewPlayerState();
}

class _PreviewPlayerState extends State<PreviewPlayer> {
  late final Future<PreviewActivity> _load = loadPreview(
    widget.activityId,
    read: widget.read,
  );

  @override
  void initState() {
    super.initState();
    _load.then((a) {
      if (mounted) setState(() => _start(a));
    }, onError: (Object _) {});
  }

  PreviewActivity? _activity;
  ActivityRunner? _runner;
  ContentLocale _locale = ContentLocale.ar;
  Addressee _addressee = Addressee.boy;

  @override
  void dispose() {
    _runner?.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _start(PreviewActivity a) {
    _runner?.dispose();
    _activity = a;
    if (!a.config.locales.contains(_locale)) _locale = a.config.locales.first;
    _runner = ActivityRunner(
      config: a.config,
      preset: a.preset,
      trials: a.preset.planTrials(
        a.config,
        a.content,
        widget.random ?? math.Random(),
      ),
      sink: const DiscardResultSink(),
      session: const PlaySessionInfo(
        childRef: previewChildRef,
        appVersion: previewAppVersion,
      ),
    );
    _runner!
      ..start()
      ..addListener(_changed);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    return FutureBuilder<PreviewActivity>(
      future: _load,
      builder: (context, snap) {
        if (snap.hasError) {
          return _Frame(
            title: widget.title,
            child: EmptyState(
              icon: Icons.visibility_off_outlined,
              message: l.dashPreviewUnavailable,
            ),
          );
        }
        final a = _activity;
        final runner = _runner;
        if (a == null || runner == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final strings = a.strings[_locale] ?? a.strings.values.first;
        final instructionKey =
            a.config.instructions[_locale]?.textKey ?? 'instruction';
        final phase = runner.phase;
        final open =
            phase == RunnerPhase.play || phase == RunnerPhase.modelling;
        return _Frame(
          title: widget.title,
          banner: l.dashPreviewNotRecorded,
          controls: [
            if (a.config.locales.length > 1)
              SegmentedButton<ContentLocale>(
                key: const Key('previewLocale'),
                segments: [
                  for (final c in a.config.locales)
                    ButtonSegment(value: c, label: Text(localeLabel(l, c))),
                ],
                selected: {_locale},
                onSelectionChanged: (s) => setState(() => _locale = s.first),
              ),
            SegmentedButton<Addressee>(
              key: const Key('previewAddressee'),
              segments: [
                ButtonSegment(value: Addressee.boy, label: Text(l.dashBoy)),
                ButtonSegment(value: Addressee.girl, label: Text(l.dashGirl)),
              ],
              selected: {_addressee},
              onSelectionChanged: (s) => setState(() => _addressee = s.first),
            ),
            IconButton(
              key: const Key('previewHint'),
              tooltip: l.dashPreviewHint,
              icon: const Icon(Icons.lightbulb_outline),
              onPressed: runner.canHint ? runner.requestHint : null,
            ),
            IconButton(
              key: const Key('previewRestart'),
              tooltip: l.dashPreviewRestart,
              icon: const Icon(Icons.restart_alt),
              onPressed: () => setState(() => _start(a)),
            ),
          ],
          child: runner.isOver
              ? EmptyState(
                  icon: Icons.check_circle_outline,
                  message: l.dashPreviewEnded,
                  action: FilledButton(
                    key: const Key('previewAgain'),
                    onPressed: () => setState(() => _start(a)),
                    child: Text(l.dashPreviewRestart),
                  ),
                )
              : Column(
                  children: [
                    Text(
                      l.dashPreviewProgress(
                        '${runner.trialIndex + 1}',
                        '${runner.trialCount}',
                      ),
                      key: const Key('previewProgress'),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: tokens.inkMuted,
                      ),
                    ),
                    const SizedBox(height: BinaaSpacing.xs),
                    Directionality(
                      textDirection: _locale == ContentLocale.en
                          ? TextDirection.ltr
                          : TextDirection.rtl,
                      child: Text(
                        strings.text(instructionKey, addressee: _addressee),
                        key: const Key('previewInstruction'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: tokens.ink,
                          fontWeight: BinaaFonts.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: BinaaSpacing.sm),
                    Expanded(
                      child: a.preset.buildPlayArea(
                        context,
                        PlayAreaProps(
                          trial: runner.trial,
                          phase: phase,
                          hintLevel: runner.hintLevel,
                          wrongOptionId: runner.wrongOptionId,
                          content: a.content,
                          strings: strings,
                          addressee: _addressee,
                          onChoose: open ? runner.choose : (_) {},
                          targetSize: 120,
                          assetRoot: dashContentRoot,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 48,
                      child: switch (phase) {
                        RunnerPhase.feedbackCorrect ||
                        RunnerPhase.feedbackTryAgain => FilledButton.tonal(
                          key: const Key('previewContinue'),
                          onPressed: runner.continueAfterFeedback,
                          child: Text(
                            phase == RunnerPhase.feedbackCorrect
                                ? l.dashPreviewCorrect
                                : l.dashPreviewTryAgain,
                          ),
                        ),
                        _ => const SizedBox.shrink(),
                      },
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({
    required this.title,
    required this.child,
    this.banner,
    this.controls = const [],
  });

  final String title;
  final String? banner;
  final List<Widget> controls;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    return Padding(
      padding: const EdgeInsets.all(BinaaSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.dashPreviewTitle(title),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: tokens.ink,
                    fontWeight: BinaaFonts.bold,
                  ),
                ),
              ),
              ...controls,
              IconButton(
                key: const Key('previewClose'),
                tooltip: l.dashClose,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          if (banner != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: BinaaSpacing.xs),
              child: StatusChip(
                banner!,
                key: const Key('previewBanner'),
                tone: ChipTone.attention,
                icon: Icons.info_outline,
              ),
            ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
