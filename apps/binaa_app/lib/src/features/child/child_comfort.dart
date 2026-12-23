import 'dart:async';

import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../choice/child_gender.dart';
import '../auth/auth_models.dart';
import '../common/adult_widgets.dart';
import 'child_data.dart';
import 'game_sound_setting.dart';
import 'known_child_gender.dart';

/// The comfort settings and accommodations of one child for P05, read
/// from the cached plan of that child and pulled from the server.
@immutable
class ChildComfortState {
  const ChildComfortState({
    required this.comfort,
    required this.accommodations,
    this.saved = false,
  });

  final PlanComfortSettings comfort;
  final PlanAccommodations accommodations;

  /// A change was saved in this visit (shows the confirmation).
  final bool saved;
}

final childComfortSettingsProvider =
    AsyncNotifierProvider.family<
      ChildComfortController,
      ChildComfortState,
      String
    >(ChildComfortController.new);

/// P05 data (BK-066, FR-PA-06): the guardian edits the comfort subset;
/// the specialist's accommodations are shown read-only (D33). Demo
/// children (no account) keep their settings in memory.
class ChildComfortController extends AsyncNotifier<ChildComfortState> {
  ChildComfortController(this.childRef);

  final String childRef;

  @override
  Future<ChildComfortState> build() async {
    if (!isAccountChild(childRef)) {
      return const ChildComfortState(
        comfort: PlanComfortSettings(),
        accommodations: PlanAccommodations(),
      );
    }
    final sync = ref.watch(planSyncProvider);
    ChildPlanSnapshot? snapshot;
    try {
      snapshot = await sync.cached(childRef);
    } on Object {
      snapshot = null;
    }
    if (sync.hasBackend) unawaited(_pull(sync));
    return ChildComfortState(
      comfort: snapshot?.comfort ?? const PlanComfortSettings(),
      accommodations: snapshot?.accommodations ?? const PlanAccommodations(),
    );
  }

  Future<void> _pull(PlanSync sync) async {
    try {
      final snapshot = (await sync.refresh(childRef)).snapshot;
      if (snapshot == null) return;
      state = AsyncData(
        ChildComfortState(
          comfort: snapshot.comfort,
          accommodations: snapshot.accommodations,
          saved: state.value?.saved ?? false,
        ),
      );
    } on Object {
      // Offline: the cached values stay.
    }
  }

  Future<void> save(PlanComfortSettings comfort) async {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      ChildComfortState(
        comfort: comfort,
        accommodations: current.accommodations,
        saved: true,
      ),
    );
    // The child's own plan (child mode open on this device) follows.
    if (ref.read(currentChildProvider).childRef == childRef) {
      unawaited(ref.read(childPlanProvider.notifier).setComfort(comfort));
      return;
    }
    if (!isAccountChild(childRef)) return;
    try {
      final saved = await ref
          .read(planSyncProvider)
          .setComfort(childRef, comfort);
      state = AsyncData(
        ChildComfortState(
          comfort: saved.comfort,
          accommodations: saved.accommodations,
          saved: true,
        ),
      );
    } on Object {
      // Kept as pending in the cache; sent at the next sync.
    }
  }
}

/// P05 – Child comfort settings (BK-066; FR-CM-11, FR-PA-06, FR-LC-03,
/// D16, D33): low stimulation, high contrast, sound, volume and animation
/// for this child, applied to every child screen and game on every device
/// of the child after sync. Tap-to-place and the numerals of activities
/// are set by the specialist and only shown here.
class ChildComfortScreen extends ConsumerWidget {
  const ChildComfortScreen({
    super.key,
    required this.child,
    required this.onBack,
  });

  final LinkedChild child;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final provider = childComfortSettingsProvider(child.childRef);
    final value = ref.watch(provider).value;
    final soundsProvider = childGameSoundsProvider(child.childRef);
    final gameSounds =
        ref.watch(soundsProvider).value ?? const GameSoundChoice();

    Widget toggle(
      String key,
      String title,
      String hint,
      bool on,
      PlanComfortSettings Function(bool v) change,
    ) => SwitchListTile(
      key: Key(key),
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: text.titleMedium?.copyWith(color: tokens.ink)),
      subtitle: Text(
        hint,
        style: text.bodyMedium?.copyWith(color: tokens.inkMuted),
      ),
      value: on,
      onChanged: (v) => ref.read(provider.notifier).save(change(v)),
    );

    Widget readOnly(String title, String value) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: text.titleMedium?.copyWith(color: tokens.ink)),
      trailing: Text(
        value,
        style: text.titleMedium?.copyWith(color: tokens.inkMuted),
      ),
    );

    return AdultPage(
      key: const Key('childComfortScreen'),
      title: l10n.childComfortTitle,
      subtitle: child.displayName,
      onBack: onBack,
      showLogo: false,
      children: [
        if (value == null)
          const Center(child: CircularProgressIndicator())
        else ...[
          AdultMessage(l10n.childComfortIntro(child.displayName)),
          _GenderCard(childRef: child.childRef),
          AdultCard(
            child: Column(
              children: [
                toggle(
                  'comfortLowStimulation',
                  l10n.settingsLowStimulation,
                  l10n.settingsLowStimulationHint,
                  value.comfort.lowStimulation,
                  (v) => value.comfort.copyWith(lowStimulation: v),
                ),
                toggle(
                  'comfortHighContrast',
                  l10n.settingsHighContrast,
                  l10n.settingsHighContrastHint,
                  value.comfort.highContrast,
                  (v) => value.comfort.copyWith(highContrast: v),
                ),
                toggle(
                  'comfortSound',
                  l10n.settingsSound,
                  l10n.settingsSoundHint,
                  value.comfort.soundOn,
                  (v) => value.comfort.copyWith(soundOn: v),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    l10n.childComfortVolume,
                    style: text.titleMedium?.copyWith(color: tokens.ink),
                  ),
                  subtitle: Slider(
                    key: const Key('comfortVolume'),
                    value: value.comfort.soundVolume.toDouble(),
                    max: 100,
                    divisions: 10,
                    label: '${value.comfort.soundVolume}',
                    onChanged: value.comfort.soundOn
                        ? (v) => ref
                              .read(provider.notifier)
                              .save(
                                value.comfort.copyWith(soundVolume: v.round()),
                              )
                        : null,
                  ),
                ),
                // BK-132: kept on this device.
                SwitchListTile(
                  key: const Key('comfortGameSounds'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    l10n.settingsGameSounds,
                    style: text.titleMedium?.copyWith(color: tokens.ink),
                  ),
                  subtitle: Text(
                    l10n.settingsGameSoundsHint,
                    style: text.bodyMedium?.copyWith(color: tokens.inkMuted),
                  ),
                  value:
                      value.comfort.soundOn &&
                      gameSounds.isOn(
                        lowStimulation: value.comfort.lowStimulation,
                      ),
                  onChanged: value.comfort.soundOn
                      ? (v) => ref
                            .read(soundsProvider.notifier)
                            .change(
                              gameSounds.withSwitch(
                                on: v,
                                lowStimulation: value.comfort.lowStimulation,
                              ),
                            )
                      : null,
                ),
                toggle(
                  'comfortAnimation',
                  l10n.settingsAnimation,
                  l10n.settingsAnimationHint,
                  value.comfort.animationOn,
                  (v) => value.comfort.copyWith(animationOn: v),
                ),
              ],
            ),
          ),
          Text(
            l10n.childComfortSpecialistSection,
            style: text.titleMedium?.copyWith(
              color: tokens.ink,
              fontWeight: BinaaFonts.extraBold,
            ),
          ),
          const SizedBox(height: BinaaSpacing.sm),
          AdultCard(
            child: Column(
              key: const Key('comfortAccommodations'),
              children: [
                readOnly(
                  l10n.childComfortTapToPlace,
                  l10n.childComfortOnOff(
                    value.accommodations.tapToPlace ? 'yes' : 'no',
                  ),
                ),
                readOnly(
                  l10n.childComfortNumerals,
                  l10n.childComfortNumeralsValue(
                    value.accommodations.easternArabicNumerals
                        ? 'eastern'
                        : 'western',
                  ),
                ),
              ],
            ),
          ),
          if (value.saved)
            AdultMessage(
              l10n.childComfortSaved,
              key: const Key('comfortSaved'),
            ),
        ],
      ],
    );
  }
}

/// Boy or girl (D66, BK-147): how the app speaks to this child and which
/// character plays. Kept on this device.
class _GenderCard extends ConsumerWidget {
  const _GenderCard({required this.childRef});

  final String childRef;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final provider = childGenderOfProvider(childRef);
    final gender = ref.watch(provider).value;
    return AdultCard(
      key: const Key('childGenderCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.childGenderSetting,
            style: text.titleMedium?.copyWith(color: tokens.ink),
          ),
          Text(
            l10n.childGenderSettingHint,
            style: text.bodyMedium?.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: BinaaSpacing.sm),
          Wrap(
            spacing: BinaaSpacing.sm,
            children: [
              for (final (g, label) in [
                (ChildGender.boy, l10n.choiceBoy),
                (ChildGender.girl, l10n.choiceGirl),
              ])
                ChoiceChip(
                  key: Key('childGender_${g.name}'),
                  label: Text(label),
                  selected: gender == g,
                  showCheckmark: true,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  labelStyle: text.titleMedium?.copyWith(color: tokens.ink),
                  selectedColor: tokens.surfaceTint,
                  backgroundColor: tokens.surfaceCard,
                  side: BorderSide(
                    color: gender == g ? tokens.primary : tokens.outline,
                    width: tokens.outlineWidth,
                  ),
                  onSelected: (_) => ref.read(provider.notifier).remember(g),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Applies the child's comfort settings (BK-066, FR-CM-11) to a child-mode
/// subtree: colours and decoration (low stimulation, high contrast) and
/// animation. A fictional child without own settings follows the adult
/// settings of A06.
class ChildComfortScope extends ConsumerWidget {
  const ChildComfortScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comfort = ref.watch(childComfortProvider);
    if (comfort == null) return child;
    final tokens = BinaaTokens.resolve(
      lowStimulation: comfort.lowStimulation,
      highContrast: comfort.highContrast,
    );
    Widget result = Theme(data: BinaaTheme.fromTokens(tokens), child: child);
    if (!comfort.animationOn) {
      result = MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: result,
      );
    }
    return result;
  }
}
