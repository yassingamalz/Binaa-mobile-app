import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../router.dart';
import '../scope.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import 'sign_in_screen.dart';

/// Invitation link `/invite/<token>` (FR-ID-01, BK-046): the invited person
/// creates the account with the invited e-mail. The link works once and
/// expires; a used, expired or cancelled link shows a clear message.
class AcceptInvitationScreen extends StatefulWidget {
  const AcceptInvitationScreen({super.key, required this.token});

  final String token;

  @override
  State<AcceptInvitationScreen> createState() => _AcceptInvitationScreenState();
}

class _AcceptInvitationScreenState extends State<AcceptInvitationScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _guardianDone = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _accept() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final scope = DashboardScope.of(context);
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = await scope.backend.acceptInvitation(
        token: widget.token,
        email: _email.text,
        password: _password.text,
        displayName: _name.text,
      );
      if (!mounted) return;
      if (user == null) {
        setState(() => _guardianDone = true);
      } else {
        scope.session.adopt(user);
        context.go(DashRoutes.home(user));
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = errorMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Opens this invitation in the Binaa app (parents, BK-040); the app
  /// registers the `binaa` scheme on Android and iOS.
  Future<void> _openApp() async {
    final l = AppLocalizations.of(context);
    var opened = false;
    try {
      opened = await launchUrl(
        Uri(
          scheme: 'binaa',
          host: 'invite',
          queryParameters: {'token': widget.token},
        ),
        webOnlyWindowName: '_self',
      );
    } on Object {
      // No app for the link: same message as below.
    }
    if (!opened && mounted) showMessage(context, l.dashInviteOpenAppFailed);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    return AuthFrame(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Center(child: BinaaMark(size: 56)),
            const SizedBox(height: BinaaSpacing.lg),
            Text(
              l.dashInviteTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: tokens.ink,
                fontWeight: BinaaFonts.bold,
              ),
            ),
            const SizedBox(height: BinaaSpacing.sm),
            if (_guardianDone)
              AuthNotice(
                key: const Key('inviteGuardianDone'),
                text: l.dashInviteGuardianDone,
              )
            else ...[
              Text(
                l.dashInviteIntro,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tokens.inkMuted,
                ),
              ),
              const SizedBox(height: BinaaSpacing.lg),
              if (_error != null) ...[
                AuthNotice(
                  key: const Key('inviteError'),
                  text: _error!,
                  error: true,
                ),
                const SizedBox(height: BinaaSpacing.md),
              ],
              TextFormField(
                key: const Key('inviteName'),
                controller: _name,
                decoration: InputDecoration(labelText: l.dashNameLabel),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? l.dashFieldRequired : null,
              ),
              const SizedBox(height: BinaaSpacing.md),
              TextFormField(
                key: const Key('inviteEmail'),
                controller: _email,
                textDirection: TextDirection.ltr,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: l.dashEmailLabel),
                validator: (v) =>
                    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch((v ?? '').trim())
                    ? null
                    : l.dashEmailInvalid,
              ),
              const SizedBox(height: BinaaSpacing.md),
              TextFormField(
                key: const Key('invitePassword'),
                controller: _password,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: l.dashNewPasswordLabel),
                validator: (v) =>
                    (v ?? '').length < 8 ? l.dashPasswordTooShort : null,
              ),
              const SizedBox(height: BinaaSpacing.lg),
              SizedBox(
                height: BinaaSizes.buttonHeight,
                child: FilledButton(
                  key: const Key('inviteAccept'),
                  onPressed: _busy ? null : _accept,
                  child: Text(l.dashInviteAccept),
                ),
              ),
              const SizedBox(height: BinaaSpacing.lg),
              Text(
                l.dashInviteOpenAppHint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tokens.inkMuted,
                ),
              ),
              const SizedBox(height: BinaaSpacing.sm),
              OutlinedButton.icon(
                key: const Key('inviteOpenApp'),
                icon: const Icon(Icons.phone_iphone_rounded),
                label: Text(l.dashInviteOpenApp),
                onPressed: _openApp,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
