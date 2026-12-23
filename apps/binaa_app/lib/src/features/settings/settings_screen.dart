import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../common/gradient_button.dart';
import '../../common/language_switch.dart';
import '../../common/secondary_button.dart';
import '../../data/sync_status_card.dart';
import '../../play/activity_catalog.dart';
import '../auth/auth_models.dart';
import '../auth/session.dart';
import '../auth/sign_in_screen.dart';
import '../common/adult_text_scale.dart';
import '../child/game_sound_setting.dart';
import '../common/adult_widgets.dart';
import '../parent/parent_reminder.dart';
import '../specialist/specialist_screen.dart';
import 'device_data.dart';

/// A06 – Settings / الإعدادات (BK-044; docs/07 §2.1, FR-LC-01, FR-ID-09,
/// FR-ID-10).
///
/// Language (RTL ⇄ LTR at once, no restart), sound, animation,
/// low-stimulation, high contrast, profile, children's consent (guardian,
/// BK-041), specialist PIN (BK-043), help, about and sign out. Sign-out
/// warns about unsent results and removes the cached child data from the
/// device before the session ends.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({
    super.key,
    required this.onBack,
    required this.onSignedOut,
    this.fromChildMode = false,
    this.onLeaveChildMode,
  });

  /// Back to where A06 was opened (child mode, S01 or the picker).
  final VoidCallback onBack;

  /// After sign-out (to the welcome A02).
  final VoidCallback onSignedOut;

  /// A06 was opened from child mode through the adult gate.
  final bool fromChildMode;

  /// Leaves child mode (only when [fromChildMode]).
  final VoidCallback? onLeaveChildMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final comfort = ref.watch(comfortSettingsProvider);
    final prefs = ref.watch(appPreferencesProvider);
    final gameSounds = ref.watch(appGameSoundsProvider);
    final calm = comfort.lowStimulation;
    final account = ref.watch(sessionProvider.select((s) => s.account));

    Widget heading(String label) => Padding(
      padding: const EdgeInsets.only(
        top: BinaaSpacing.sm,
        bottom: BinaaSpacing.sm,
      ),
      child: Text(
        label,
        style: text.titleMedium?.copyWith(
          color: tokens.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    Widget toggle(
      String key,
      String title,
      String hint,
      bool value,
      ValueChanged<bool>? onChanged,
    ) => SwitchListTile(
      key: Key(key),
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: text.titleMedium?.copyWith(color: tokens.ink)),
      subtitle: Text(
        hint,
        style: text.bodyMedium?.copyWith(color: tokens.inkMuted),
      ),
      value: value,
      onChanged: onChanged,
    );

    return AdultPage.twoColumns(
      key: const Key('settingsScreen'),
      title: l10n.settingsTitle,
      onBack: onBack,
      picture: AdultPicture.family,
      first: [
        if (fromChildMode) ...[
          SecondaryButton(
            key: const Key('settingsBackToChild'),
            label: l10n.settingsBackToChild,
            icon: Icons.child_care_rounded,
            centerLabel: true,
            onPressed: onBack,
          ),
          const SizedBox(height: BinaaSpacing.md),
        ],
        heading(l10n.settingsDisplaySection),
        AdultCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: BinaaSpacing.md,
                runSpacing: BinaaSpacing.sm,
                children: [
                  Text(
                    l10n.settingsLanguage,
                    style: text.titleMedium?.copyWith(color: tokens.ink),
                  ),
                  const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: LanguageSwitch(),
                  ),
                ],
              ),
              const SizedBox(height: BinaaSpacing.sm),
              toggle(
                'settingsSound',
                l10n.settingsSound,
                l10n.settingsSoundHint,
                prefs.soundOn,
                (v) => ref
                    .read(appPreferencesProvider.notifier)
                    .update(prefs.copyWith(soundOn: v)),
              ),
              // BK-132: needs the sound switch above.
              toggle(
                'settingsGameSounds',
                l10n.settingsGameSounds,
                l10n.settingsGameSoundsHint,
                prefs.soundOn && gameSounds.isOn(lowStimulation: calm),
                prefs.soundOn
                    ? (v) => ref
                          .read(appGameSoundsProvider.notifier)
                          .update(
                            gameSounds.withSwitch(on: v, lowStimulation: calm),
                          )
                    : null,
              ),
              toggle(
                'settingsAnimation',
                l10n.settingsAnimation,
                l10n.settingsAnimationHint,
                prefs.animationsOn,
                (v) => ref
                    .read(appPreferencesProvider.notifier)
                    .update(prefs.copyWith(animationsOn: v)),
              ),
              toggle(
                'settingsLowStimulation',
                l10n.settingsLowStimulation,
                l10n.settingsLowStimulationHint,
                comfort.lowStimulation,
                (v) => ref
                    .read(comfortSettingsProvider.notifier)
                    .update(comfort.copyWith(lowStimulation: v)),
              ),
              toggle(
                'settingsHighContrast',
                l10n.settingsHighContrast,
                l10n.settingsHighContrastHint,
                comfort.highContrast,
                (v) => ref
                    .read(comfortSettingsProvider.notifier)
                    .update(comfort.copyWith(highContrast: v)),
              ),
            ],
          ),
        ),
      ],
      second: [
        heading(l10n.settingsAccount),
        AdultCard(
          key: const Key('settingsProfile'),
          child: account == null
              ? Text(
                  l10n.settingsDemoAccount,
                  style: text.bodyLarge?.copyWith(color: tokens.ink),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.displayName,
                      style: text.titleMedium?.copyWith(
                        color: tokens.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        account.email,
                        style: text.bodyMedium?.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: BinaaSpacing.xs),
                    Text(
                      [
                        for (final role in AdultRole.values)
                          if (account.has(role))
                            switch (role) {
                              AdultRole.guardian => l10n.roleGuardian,
                              AdultRole.specialist => l10n.roleSpecialist,
                              AdultRole.admin => l10n.roleAdmin,
                            },
                      ].join(' · '),
                      style: text.bodyMedium?.copyWith(color: tokens.ink),
                    ),
                  ],
                ),
        ),
        // BK-136: only for families, where the device can remind.
        if (ref.watch(reminderSchedulerProvider).available &&
            (account == null || account.has(AdultRole.guardian))) ...[
          heading(l10n.parentReminderSection),
          const _ReminderCard(),
        ],
        // BK-051: whether this device still holds results (FR-SY-04).
        SyncStatusCard(
          showRejected: account?.has(AdultRole.specialist) ?? false,
        ),
        if (account != null && account.guardianChildren.isNotEmpty) ...[
          heading(l10n.settingsConsent),
          for (final child in account.guardianChildren)
            _ConsentRow(child: child),
        ],
        if (account != null && account.has(AdultRole.specialist)) ...[
          heading(l10n.settingsPin),
          AdultCard(
            child: SecondaryButton(
              key: const Key('settingsChangePin'),
              label: l10n.settingsChangePin,
              icon: Icons.pin_rounded,
              centerLabel: true,
              onPressed: () => _changePin(context, ref),
            ),
          ),
        ],
        heading(l10n.settingsHelp),
        AdultCard(
          child: Text(
            l10n.settingsHelpBody,
            style: text.bodyLarge?.copyWith(color: tokens.ink),
          ),
        ),
        heading(l10n.settingsAbout),
        AdultCard(
          child: Text(
            l10n.settingsAboutBody(binaaAppVersion),
            key: const Key('settingsAbout'),
            style: text.bodyLarge?.copyWith(color: tokens.ink),
          ),
        ),
        if (fromChildMode && onLeaveChildMode != null) ...[
          const SizedBox(height: BinaaSpacing.sm),
          SecondaryButton(
            key: const Key('leaveChildModeButton'),
            label: l10n.leaveChildModeAction,
            icon: Icons.exit_to_app_rounded,
            centerLabel: true,
            onPressed: onLeaveChildMode!,
          ),
        ],
        if (account != null) ...[
          const SizedBox(height: BinaaSpacing.md),
          SecondaryButton(
            key: const Key('signOutButton'),
            label: l10n.signOutAction,
            icon: Icons.logout_rounded,
            centerLabel: true,
            onPressed: () => signOutWithPurge(context, ref, onSignedOut),
          ),
        ],
      ],
    );
  }

  Future<void> _changePin(BuildContext context, WidgetRef ref) =>
      showAdultDialog<void>(
        context: context,
        builder: (context) => const _ChangePinDialog(),
      );
}

/// Asks for confirmation (with the unsent-results warning, FR-ID-10),
/// removes the cached child data from the device, then ends the session.
Future<void> signOutWithPurge(
  BuildContext context,
  WidgetRef ref,
  VoidCallback onSignedOut,
) async {
  final data = ref.read(deviceChildDataProvider);
  final container = ProviderScope.containerOf(context, listen: false);
  final unsent = await data.unsentCount();
  if (!context.mounted) return;
  final confirmed = await showAdultDialog<bool>(
    context: context,
    builder: (context) => _SignOutDialog(data: data, unsent: unsent),
  );
  if (confirmed != true) return;
  await container.read(signOutPurgeProvider)();
  // BK-136: no reminder for whoever uses the device next.
  await container.read(parentReminderProvider.notifier).turnOff();
  await container.read(sessionProvider.notifier).signOut();
  forgetChildDataInMemory(container);
  onSignedOut();
}

/// "Sign out?" (BK-044, FR-ID-10, UX U09). While results wait on this
/// device the main button sends them first and signs out only when every
/// result arrived; if some remain, it says so and keeps everything.
/// Signing out without sending stays possible, set apart and named after
/// what it deletes.
class _SignOutDialog extends StatefulWidget {
  const _SignOutDialog({required this.data, required this.unsent});

  final DeviceChildData data;

  /// Results not yet sent when the dialog opened.
  final int unsent;

  /// Width of the dialog's column where the screen allows it.
  static const double width = 360;

  @override
  State<_SignOutDialog> createState() => _SignOutDialogState();
}

class _SignOutDialogState extends State<_SignOutDialog> {
  late int _unsent = widget.unsent;
  bool _sending = false;
  SendUnsentResult? _result;

  Future<void> _sendThenSignOut() async {
    setState(() {
      _sending = true;
      _result = null;
    });
    SendUnsentResult result;
    try {
      result = await widget.data.sendUnsent();
    } on Object {
      // Not known to be sent: the results still count as waiting.
      result = SendUnsentResult(waiting: _unsent);
    }
    // Closed with "stay signed in" while sending: nothing more to do.
    if (!mounted) return;
    if (result.possible && result.waiting == 0 && result.rejected == 0) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _sending = false;
      _result = result;
      if (result.possible) _unsent = result.waiting;
    });
  }

  /// Why the last try did not sign out, in calm words.
  String? _outcome(AppLocalizations l10n) {
    final result = _result;
    if (result == null) return null;
    final reason = !result.possible
        ? l10n.signOutSendNotPossible
        : result.waiting > 0
        ? l10n.signOutSendWaiting(result.waiting)
        : l10n.syncStatusRejected(result.rejected);
    return '$reason\n${l10n.signOutKeptNote}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final outcome = _outcome(l10n);
    final waiting = _unsent > 0;
    final canSend = waiting && (_result?.possible ?? true);
    void stay() => Navigator.of(context).pop(false);
    void leave() => Navigator.of(context).pop(true);
    return AlertDialog(
      key: const Key('signOutDialog'),
      scrollable: true,
      insetPadding: const EdgeInsets.all(BinaaSpacing.md),
      title: Text(l10n.signOutTitle),
      content: SizedBox(
        width: _SignOutDialog.width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (waiting)
              Text(
                l10n.signOutUnsentWarning(_unsent),
                key: const Key('signOutUnsentWarning'),
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: tokens.ink, fontWeight: FontWeight.w700),
              )
            else
              Text(l10n.signOutBody),
            if (outcome != null) ...[
              const SizedBox(height: BinaaSpacing.sm),
              Semantics(
                liveRegion: true,
                child: Text(outcome, key: const Key('signOutSendOutcome')),
              ),
            ],
            const SizedBox(height: BinaaSpacing.lg),
            if (_sending)
              Semantics(
                liveRegion: true,
                child: Row(
                  key: const Key('signOutSending'),
                  children: [
                    const SizedBox.square(
                      dimension: BinaaSpacing.lg,
                      child: CircularProgressIndicator(),
                    ),
                    const SizedBox(width: BinaaSpacing.sm),
                    Expanded(child: Text(l10n.syncStatusSending)),
                  ],
                ),
              )
            else if (canSend)
              GradientButton(
                key: const Key('signOutSendNow'),
                label: l10n.signOutSendFirstAction,
                centerLabel: true,
                horizontalPadding: BinaaSpacing.md,
                onPressed: _sendThenSignOut,
              )
            else if (!waiting)
              GradientButton(
                key: const Key('signOutConfirm'),
                label: l10n.signOutAction,
                centerLabel: true,
                onPressed: leave,
              ),
            if (_sending || canSend || !waiting)
              const SizedBox(height: BinaaSpacing.sm + BinaaSpacing.xs),
            SecondaryButton(
              key: const Key('signOutCancel'),
              label: l10n.signOutStayAction,
              centerLabel: true,
              onPressed: stay,
            ),
            // Set apart from the two safe choices.
            if (waiting && !_sending) ...[
              const SizedBox(height: BinaaSpacing.lg),
              Divider(height: 1, color: tokens.outline),
              const SizedBox(height: BinaaSpacing.sm),
              TextButton(
                key: const Key('signOutConfirm'),
                style: TextButton.styleFrom(
                  foregroundColor: tokens.error,
                  minimumSize: const Size(
                    BinaaSizes.minTouchTarget,
                    BinaaSizes.minTouchTarget,
                  ),
                ),
                onPressed: leave,
                child: Text(
                  l10n.signOutDeleteAction(_unsent),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The optional reminder to play together (BK-136): a switch, off at first,
/// and the time once it is on.
class _ReminderCard extends ConsumerWidget {
  const _ReminderCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final choice = ref.watch(parentReminderProvider);
    final reminder = ref.read(parentReminderProvider.notifier);
    return AdultCard(
      key: const Key('settingsReminderCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            key: const Key('settingsReminder'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              l10n.parentReminderSwitch,
              style: text.titleMedium?.copyWith(color: tokens.ink),
            ),
            subtitle: Text(
              l10n.parentReminderHint,
              style: text.bodyMedium?.copyWith(color: tokens.inkMuted),
            ),
            value: choice.on,
            onChanged: (on) => on ? reminder.turnOn() : reminder.turnOff(),
          ),
          if (choice.refused)
            AdultMessage(
              key: const Key('settingsReminderRefused'),
              l10n.parentReminderNotAllowed,
            ),
          if (choice.on)
            SecondaryButton(
              key: const Key('settingsReminderTime'),
              label: l10n.parentReminderTime(
                MaterialLocalizations.of(context).formatTimeOfDay(choice.time),
              ),
              icon: Icons.schedule_rounded,
              centerLabel: true,
              onPressed: () async {
                final time = await showTimePicker(
                  context: context,
                  initialTime: choice.time,
                );
                if (time != null) await reminder.changeTime(time);
              },
            ),
        ],
      ),
    );
  }
}

/// One child's consent in A06: status, version, give or withdraw
/// (BK-041).
class _ConsentRow extends ConsumerStatefulWidget {
  const _ConsentRow({required this.child});

  final LinkedChild child;

  @override
  ConsumerState<_ConsentRow> createState() => _ConsentRowState();
}

class _ConsentRowState extends ConsumerState<_ConsentRow> {
  bool _busy = false;
  String? _error;

  /// [_error] is information (consent not open yet, UX U18), not an error.
  bool _calm = false;

  Future<void> _set(bool given) async {
    final l10n = AppLocalizations.of(context);
    if (!given) {
      final confirmed = await showAdultDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          key: const Key('withdrawConsentDialog'),
          title: Text(l10n.consentWithdrawTitle),
          content: Text(l10n.consentWithdrawBody(widget.child.displayName)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.cancelAction),
            ),
            TextButton(
              key: const Key('withdrawConsentConfirm'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.consentWithdrawAction),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _calm = false;
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .recordConsent(widget.child, given: given);
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _error = authFailureMessage(l10n, e.failure);
          _calm = e.failure == AuthFailure.consentNotOpen;
        });
      }
    } on Object {
      if (mounted) setState(() => _error = l10n.authErrorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final given = widget.child.consentGiven == true;
    return AdultCard(
      key: Key('consentRow_${widget.child.childRef}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.child.displayName,
            style: text.titleMedium?.copyWith(
              color: tokens.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          Row(
            children: [
              Icon(
                given ? Icons.check_circle_rounded : Icons.cancel_outlined,
                color: given ? tokens.success : tokens.inkMuted,
                size: BinaaSizes.icon,
              ),
              const SizedBox(width: BinaaSpacing.xs),
              Expanded(
                child: Text(
                  given ? l10n.consentGivenStatus : l10n.consentMissingStatus,
                  key: Key('consentStatus_${widget.child.childRef}'),
                  style: text.bodyLarge?.copyWith(color: tokens.ink),
                ),
              ),
            ],
          ),
          if (_error != null) AdultMessage(_error!, error: !_calm),
          const SizedBox(height: BinaaSpacing.sm),
          if (_busy)
            const Center(child: CircularProgressIndicator())
          else
            SecondaryButton(
              key: Key(
                given
                    ? 'withdrawConsent_${widget.child.childRef}'
                    : 'giveConsent_${widget.child.childRef}',
              ),
              label: given
                  ? l10n.consentWithdrawAction
                  : l10n.giveConsentAction,
              centerLabel: true,
              onPressed: () => _set(!given),
            ),
        ],
      ),
    );
  }
}

/// Sets or changes the specialist PIN from A06 (BK-043): twice the same
/// valid PIN.
class _ChangePinDialog extends ConsumerStatefulWidget {
  const _ChangePinDialog();

  @override
  ConsumerState<_ChangePinDialog> createState() => _ChangePinDialogState();
}

class _ChangePinDialogState extends ConsumerState<_ChangePinDialog> {
  String? _first;
  String? _message;
  bool _busy = false;

  Future<void> _submit(String pin) async {
    final l10n = AppLocalizations.of(context);
    if (_first == null) {
      if (!isValidStaffPin(pin)) {
        setState(() => _message = l10n.pinInvalid);
        return;
      }
      setState(() {
        _first = pin;
        _message = null;
      });
      return;
    }
    if (pin != _first) {
      setState(() {
        _first = null;
        _message = l10n.pinMismatch;
      });
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).setStaffPin(pin);
      ref.read(sessionProvider.notifier).setSpecialistUnlocked(true);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.pinSaved)));
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _first = null;
          _message = authFailureMessage(l10n, e.failure);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      key: const Key('changePinDialog'),
      title: Text(l10n.pinSetTitle),
      insetPadding: const EdgeInsets.all(BinaaSpacing.md),
      content: SingleChildScrollView(
        child: PinPad(
          prompt: _first == null ? l10n.pinSetBody : l10n.pinRepeatBody,
          message: _message,
          busy: _busy,
          onSubmit: _submit,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancelAction),
        ),
      ],
    );
  }
}
