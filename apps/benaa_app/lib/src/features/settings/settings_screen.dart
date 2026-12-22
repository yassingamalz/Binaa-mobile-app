import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../common/language_switch.dart';
import '../../common/secondary_button.dart';
import '../../data/sync_status_card.dart';
import '../../play/activity_catalog.dart';
import '../auth/auth_models.dart';
import '../auth/session.dart';
import '../auth/sign_in_screen.dart';
import '../common/adult_widgets.dart';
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
    final tokens = BenaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final comfort = ref.watch(comfortSettingsProvider);
    final prefs = ref.watch(appPreferencesProvider);
    final account = ref.watch(sessionProvider.select((s) => s.account));

    Widget heading(String label) => Padding(
      padding: const EdgeInsets.only(
        top: BenaaSpacing.sm,
        bottom: BenaaSpacing.sm,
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
      ValueChanged<bool> onChanged,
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

    return AdultPage(
      key: const Key('settingsScreen'),
      title: l10n.settingsTitle,
      onBack: onBack,
      showLogo: false,
      children: [
        if (fromChildMode) ...[
          SecondaryButton(
            key: const Key('settingsBackToChild'),
            label: l10n.settingsBackToChild,
            icon: Icons.child_care_rounded,
            centerLabel: true,
            onPressed: onBack,
          ),
          const SizedBox(height: BenaaSpacing.md),
        ],
        heading(l10n.settingsDisplaySection),
        AdultCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: BenaaSpacing.md,
                runSpacing: BenaaSpacing.sm,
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
              const SizedBox(height: BenaaSpacing.sm),
              toggle(
                'settingsSound',
                l10n.settingsSound,
                l10n.settingsSoundHint,
                prefs.soundOn,
                (v) => ref
                    .read(appPreferencesProvider.notifier)
                    .update(prefs.copyWith(soundOn: v)),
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
                    const SizedBox(height: BenaaSpacing.xs),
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
            l10n.settingsAboutBody(benaaAppVersion),
            key: const Key('settingsAbout'),
            style: text.bodyLarge?.copyWith(color: tokens.ink),
          ),
        ),
        if (fromChildMode && onLeaveChildMode != null) ...[
          const SizedBox(height: BenaaSpacing.sm),
          SecondaryButton(
            key: const Key('leaveChildModeButton'),
            label: l10n.leaveChildModeAction,
            icon: Icons.exit_to_app_rounded,
            centerLabel: true,
            onPressed: onLeaveChildMode!,
          ),
        ],
        if (account != null) ...[
          const SizedBox(height: BenaaSpacing.md),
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
      showDialog<void>(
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
  final l10n = AppLocalizations.of(context);
  final data = ref.read(deviceChildDataProvider);
  final unsent = await data.unsentCount();
  if (!context.mounted) return;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: const Key('signOutDialog'),
      title: Text(l10n.signOutTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.signOutBody),
          if (unsent > 0) ...[
            const SizedBox(height: BenaaSpacing.sm),
            Text(
              l10n.signOutUnsentWarning(unsent),
              key: const Key('signOutUnsentWarning'),
              style: TextStyle(color: BenaaTokens.of(context).error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          key: const Key('signOutCancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelAction),
        ),
        TextButton(
          key: const Key('signOutConfirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.signOutAction),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  await ref.read(signOutPurgeProvider)();
  await ref.read(sessionProvider.notifier).signOut();
  onSignedOut();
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

  Future<void> _set(bool given) async {
    final l10n = AppLocalizations.of(context);
    if (!given) {
      final confirmed = await showDialog<bool>(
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
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .recordConsent(widget.child, given: given);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = authFailureMessage(l10n, e.failure));
    } on Object {
      if (mounted) setState(() => _error = l10n.authErrorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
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
                size: BenaaSizes.icon,
              ),
              const SizedBox(width: BenaaSpacing.xs),
              Text(
                given ? l10n.consentGivenStatus : l10n.consentMissingStatus,
                key: Key('consentStatus_${widget.child.childRef}'),
                style: text.bodyLarge?.copyWith(color: tokens.ink),
              ),
            ],
          ),
          if (_error != null) AdultMessage(_error!, error: true),
          const SizedBox(height: BenaaSpacing.sm),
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
      insetPadding: const EdgeInsets.all(BenaaSpacing.md),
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
