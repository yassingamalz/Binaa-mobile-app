import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../common/gradient_button.dart';
import '../../common/secondary_button.dart';
import '../common/adult_widgets.dart';
import 'auth_models.dart';
import 'session.dart';
import 'sign_in_screen.dart';

/// A04 for an admin-only account (BK-040, FR-ID-05): "use the web
/// dashboard" and sign out. Never reaches P, S or C routes. A person with
/// other roles too opens it from the Admin card of the picker (FR-ID-04):
/// with [onBack] instead of sign out; it gives no further access.
class AdminOnlyScreen extends StatelessWidget {
  const AdminOnlyScreen({super.key, required VoidCallback this.onSignOut})
    : onBack = null;

  /// Opened from the Admin card of the picker.
  const AdminOnlyScreen.fromPicker({
    super.key,
    required VoidCallback this.onBack,
  }) : onSignOut = null;

  final VoidCallback? onSignOut;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    return AdultPage(
      key: const Key('adminOnlyScreen'),
      title: l10n.adminOnlyTitle,
      subtitle: onBack == null ? l10n.adminOnlyBody : l10n.adminAreaBody,
      onBack: onBack,
      children: [
        Icon(Icons.computer_rounded, size: 64, color: tokens.primary),
        if (onSignOut case final signOut?) ...[
          const SizedBox(height: BinaaSpacing.xl),
          SecondaryButton(
            key: const Key('signOutButton'),
            label: l10n.signOutAction,
            icon: Icons.logout_rounded,
            centerLabel: true,
            onPressed: signOut,
          ),
        ],
      ],
    );
  }
}

/// One child as a big tile of an adult list (A04 children, S01).
class ChildTile extends StatelessWidget {
  const ChildTile({
    super.key,
    required this.child,
    required this.onTap,
    this.badge,
  });

  final LinkedChild child;
  final VoidCallback onTap;

  /// Short status under the name (e.g. "needs your consent").
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final initial = child.displayName.characters.isEmpty
        ? '?'
        : child.displayName.characters.first;
    return Padding(
      padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
      child: Material(
        color: tokens.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BinaaRadius.lg),
          side: BorderSide(color: tokens.outline, width: tokens.outlineWidth),
        ),
        child: InkWell(
          key: Key('child_${child.childRef}'),
          borderRadius: BorderRadius.circular(BinaaRadius.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(BinaaSpacing.md),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: tokens.surfaceTint,
                  child: Text(
                    initial,
                    style: text.titleLarge?.copyWith(
                      color: tokens.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: BinaaSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        child.displayName,
                        style: text.titleLarge?.copyWith(
                          color: tokens.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (badge != null)
                        Text(
                          badge!,
                          style: text.bodyMedium?.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: tokens.inkMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A04 children of a guardian (BK-040, D22): only the linked children; a
/// child without consent opens the consent A05 instead of child mode
/// (BK-041, FR-ID-09).
class GuardianChildrenScreen extends ConsumerWidget {
  const GuardianChildrenScreen({
    super.key,
    required this.onBack,
    required this.onPlay,
    required this.onConsent,
  });

  final VoidCallback onBack;

  /// Child mode for a child with consent.
  final ValueChanged<LinkedChild> onPlay;

  /// The consent A05 for a child without consent.
  final ValueChanged<LinkedChild> onConsent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final children = ref.watch(
      sessionProvider.select(
        (s) => s.account?.guardianChildren ?? const <LinkedChild>[],
      ),
    );
    return AdultPage(
      key: const Key('guardianChildrenScreen'),
      title: l10n.childrenTitle,
      subtitle: l10n.childrenSubtitle,
      onBack: onBack,
      children: [
        if (children.isEmpty) AdultMessage(l10n.childrenEmpty),
        for (final child in children)
          ChildTile(
            child: child,
            badge: child.consentGiven == true ? null : l10n.childNeedsConsent,
            onTap: () =>
                child.consentGiven == true ? onPlay(child) : onConsent(child),
          ),
      ],
    );
  }
}

/// A05 – Consent / الموافقة (BK-041; FR-ID-09, NFR-PRIV-01).
///
/// One card per child without consent (or the one [childRef]): the
/// PLACEHOLDER text, clearly marked, until the legal check
/// **[Assumption – pending D7]**; "I agree" records consent with the text
/// version and date on the server; "Not now" leaves child mode closed for
/// that child.
class ConsentScreen extends ConsumerStatefulWidget {
  const ConsentScreen({super.key, required this.onDone, this.childRef});

  /// Leaves A05 (to the picker A04 or back to the children list).
  final VoidCallback onDone;

  /// Only this child (from the children list or A06); null = every child
  /// without consent (first guardian sign-in).
  final String? childRef;

  @override
  ConsumerState<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends ConsumerState<ConsentScreen> {
  late final List<LinkedChild> _asked = [
    for (final c
        in ref.read(sessionProvider).account?.guardianChildren ??
            const <LinkedChild>[])
      if (widget.childRef == null
          ? c.consentGiven != true
          : c.childRef == widget.childRef)
        c,
  ];
  final Set<String> _busy = {};
  String? _error;
  String? _version;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final text = await ref
          .read(authRepositoryProvider)
          .consentText(ref.read(localeProvider).languageCode);
      if (mounted) setState(() => _version = text.version);
    } on Object {
      // The version shows once the text can be read.
    }
  }

  Future<void> _agree(LinkedChild child) async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy.add(child.childRef);
      _error = null;
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .recordConsent(child, given: true);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = authFailureMessage(l10n, e.failure));
    } on Object {
      if (mounted) setState(() => _error = l10n.authErrorGeneric);
    } finally {
      if (mounted) setState(() => _busy.remove(child.childRef));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final current = {
      for (final c
          in ref.watch(sessionProvider).account?.guardianChildren ??
              const <LinkedChild>[])
        c.childRef: c,
    };
    return AdultPage(
      key: const Key('consentScreen'),
      title: l10n.consentTitle,
      onBack: widget.onDone,
      children: [
        Container(
          key: const Key('consentPlaceholderNotice'),
          padding: const EdgeInsets.all(BinaaSpacing.sm),
          margin: const EdgeInsets.only(bottom: BinaaSpacing.md),
          decoration: BoxDecoration(
            color: tokens.placeholder,
            borderRadius: BorderRadius.circular(BinaaRadius.sm),
          ),
          child: Text(
            l10n.consentPlaceholderNotice,
            textAlign: TextAlign.center,
            style: text.titleSmall?.copyWith(
              color: tokens.onPlaceholder,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          l10n.consentBody,
          style: text.bodyLarge?.copyWith(color: tokens.ink),
        ),
        if (_version != null) ...[
          const SizedBox(height: BinaaSpacing.sm),
          Text(
            l10n.consentVersion(_version!),
            style: text.bodySmall?.copyWith(color: tokens.inkMuted),
          ),
        ],
        const SizedBox(height: BinaaSpacing.lg),
        if (_error != null) AdultMessage(_error!, error: true),
        for (final asked in _asked)
          AdultCard(
            key: Key('consentCard_${asked.childRef}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.consentForChild(asked.displayName),
                  style: text.titleMedium?.copyWith(
                    color: tokens.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: BinaaSpacing.sm),
                if (current[asked.childRef]?.consentGiven == true)
                  Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: tokens.success),
                      const SizedBox(width: BinaaSpacing.sm),
                      Text(
                        l10n.consentGivenStatus,
                        key: Key('consentGiven_${asked.childRef}'),
                        style: text.bodyLarge?.copyWith(color: tokens.ink),
                      ),
                    ],
                  )
                else if (_busy.contains(asked.childRef))
                  const Center(child: CircularProgressIndicator())
                else
                  GradientButton(
                    key: Key('consentAgree_${asked.childRef}'),
                    label: l10n.consentAgreeAction,
                    centerLabel: true,
                    onPressed: () => _agree(asked),
                  ),
              ],
            ),
          ),
        const SizedBox(height: BinaaSpacing.sm),
        SecondaryButton(
          key: const Key('consentDone'),
          label: _asked.every((c) => current[c.childRef]?.consentGiven == true)
              ? l10n.continueAction
              : l10n.consentLaterAction,
          centerLabel: true,
          onPressed: widget.onDone,
        ),
      ],
    );
  }
}
