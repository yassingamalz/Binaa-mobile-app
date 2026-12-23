import 'dart:math' as math;

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../child/child_home_screen.dart' show HomeSizes;
import '../../child/world_activities.dart';
import '../../child/world_activities_screen.dart' show ActivityCardPicture;
import '../../choice/child_gender.dart';
import '../../common/gradient_button.dart';
import '../../common/orientation_lock.dart';
import '../../common/voice_prompts.dart';
import '../../play/activity_catalog.dart';
import '../../play/activity_player_screen.dart' show RoundPlayButton;
import '../../play/play_background.dart';
import 'child_page.dart';

/// C04 – Activity details (BK-065, FR-CM-04): the game's picture and
/// name, its goal in the child's words (the activity's own instruction,
/// spoken on open and again with «اسمع»), and one big start button.
/// Focus mode: no rail; back returns to today's list. Landscape (D8).
class ActivityDetailsScreen extends ConsumerStatefulWidget {
  const ActivityDetailsScreen({
    super.key,
    required this.activityId,
    required this.onStart,
    required this.onBack,
  });

  final String activityId;
  final VoidCallback onStart;
  final VoidCallback onBack;

  @override
  ConsumerState<ActivityDetailsScreen> createState() =>
      _ActivityDetailsScreenState();
}

class _ActivityDetailsScreenState extends ConsumerState<ActivityDetailsScreen> {
  late final Object _landscape = OrientationLock.request(
    OrientationLock.landscape,
  );
  late final ScreenVoice _voices = ScreenVoice(
    ref.read(voicePromptsProvider),
    ref.read(voiceFloorProvider),
  );
  late final AppLifecycleListener _lifecycle;
  bool _spoken = false;

  @override
  void initState() {
    super.initState();
    _landscape;
    _voices;
    _lifecycle = AppLifecycleListener(onHide: () => _voices.stop());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _voices.stop();
    OrientationLock.release(_landscape);
    super.dispose();
  }

  void _speak(LoadedActivity a) {
    final locale = Localizations.localeOf(context).languageCode == 'en'
        ? ContentLocale.en
        : ContentLocale.ar;
    final instruction =
        a.config.instructions[locale] ?? a.config.instructions.values.first;
    final girl = ref.read(childGenderProvider) == ChildGender.girl;
    final audio = girl
        ? instruction.audioGirl ?? instruction.audio
        : instruction.audio;
    if (audio != null) _voices.playAsset('$contentAssetRoot$audio');
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(activityProvider(widget.activityId));
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack();
      },
      child: Scaffold(
        key: const Key('activityDetailsScreen'),
        body: Stack(
          fit: StackFit.expand,
          children: [
            const PlayBackground(),
            SafeArea(
              child: Semantics(
                label: l10n.childDetailsLabel,
                child: switch (loaded) {
                  AsyncData(:final value) => _body(context, value),
                  AsyncError() => Center(
                    child: FilledButton(
                      key: const Key('detailsBackOnError'),
                      onPressed: widget.onBack,
                      child: Text(l10n.playBack),
                    ),
                  ),
                  _ => const SizedBox.shrink(),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, LoadedActivity a) {
    if (!_spoken) {
      _spoken = true;
      // FR-CM-04: the goal is spoken when the screen opens.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _speak(a);
      });
    }
    final tokens = BinaaTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final f = HomeSizes.factor(MediaQuery.sizeOf(context));
    final locale = Localizations.localeOf(context).languageCode == 'en'
        ? ContentLocale.en
        : ContentLocale.ar;
    final girl = ref.watch(childGenderProvider) == ChildGender.girl;
    final addressee = girl ? Addressee.girl : Addressee.boy;
    final strings = a.stringsFor(locale);
    final textKey = a.config.instructions[locale]?.textKey ?? 'instruction';
    final goal = strings.has(textKey)
        ? strings.text(textKey, addressee: addressee)
        : '';
    final title = activityCardTitle(a, locale, l10n, addressee: addressee);
    final g = childGenderArg(ref);
    final standard = tokens.mode == BinaaThemeMode.standard;
    return LayoutBuilder(
      builder: (context, box) {
        final card = math.min(box.maxHeight * 0.62, box.maxWidth * 0.36);
        return Stack(
          children: [
            PositionedDirectional(
              start: 10 * f,
              top: 8 * f,
              child: RoundPlayButton(
                key: const Key('detailsBack'),
                icon: Icons.arrow_back_rounded,
                label: l10n.playBack,
                size: 46 * f,
                onTap: widget.onBack,
              ),
            ),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: card,
                    child: ChildCard(
                      f: f,
                      padding: 18 * f,
                      child: ExcludeSemantics(
                        child: ActivityCardPicture(activity: a),
                      ),
                    ),
                  ),
                  SizedBox(width: 28 * f),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.42),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          key: const Key('detailsTitle'),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: textTheme.headlineMedium?.copyWith(
                            fontSize: f * 32,
                            fontWeight: BinaaFonts.extraBold,
                            color: standard ? tokens.primaryDark : tokens.ink,
                          ),
                        ),
                        SizedBox(height: 10 * f),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            RoundPlayButton(
                              key: const Key('detailsListen'),
                              icon: Icons.volume_up_rounded,
                              label: l10n.childDetailsListen(g),
                              size: 44 * f,
                              onTap: () => _speak(a),
                              light: true,
                            ),
                            SizedBox(width: 10 * f),
                            Flexible(
                              child: Text(
                                goal,
                                key: const Key('detailsGoal'),
                                maxLines: 2,
                                style: textTheme.titleLarge?.copyWith(
                                  fontSize: f * 22,
                                  color: tokens.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 22 * f),
                        SizedBox(
                          width: 240 * f,
                          child: GradientButton(
                            key: const Key('detailsStart'),
                            label: l10n.childDetailsStart,
                            icon: Icons.play_arrow_rounded,
                            mirrorIconInRtl: false,
                            centerLabel: true,
                            // FR-CM-04: child target size (NFR-A11Y-01).
                            height: math.max(64 * f, 64),
                            textStyle: textTheme.titleLarge?.copyWith(
                              fontSize: f * 26,
                            ),
                            onPressed: widget.onStart,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
