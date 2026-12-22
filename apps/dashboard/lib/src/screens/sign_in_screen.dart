import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/demo_backend.dart';
import '../scope.dart';
import '../session.dart';
import '../shell.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';

/// Staff sign-in (BK-045, FR-ID-02): e-mail and password, recovery by
/// e-mail, a non-revealing error. There is no sign-up form (FR-ID-01):
/// accounts come from invitations only.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

/// Card on a calm brand background, used by sign-in and invitation pages.
class AuthFrame extends StatelessWidget {
  const AuthFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: tokens.backgroundGradient),
        child: SafeArea(
          child: Stack(
            children: [
              const PositionedDirectional(
                top: BinaaSpacing.md,
                end: BinaaSpacing.md,
                child: LanguageSwitch(),
              ),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(BinaaSpacing.lg),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: DecoratedBox(
                      decoration: tokens.cardDecoration(),
                      child: Padding(
                        padding: const EdgeInsets.all(BinaaSpacing.xl),
                        child: child,
                      ),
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

class _SignInScreenState extends State<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final scope = DashboardScope.of(context);
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await scope.session.signIn(_email.text, _password.text);
    } on Object catch (e) {
      if (mounted) setState(() => _error = errorMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final l = AppLocalizations.of(context);
    final email = _email.text.trim();
    if (!_emailOk(email)) {
      setState(() => _error = l.dashEmailInvalid);
      return;
    }
    await DashboardScope.of(context).backend.requestPasswordReset(email);
    if (mounted) {
      setState(() {
        _error = null;
        _info = l.dashResetSent;
      });
    }
  }

  static bool _emailOk(String v) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scope = DashboardScope.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final expired = scope.session.lastEnd == SessionEndReason.expired;
    return AuthFrame(
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Center(child: BinaaMark(size: 56)),
              const SizedBox(height: BinaaSpacing.lg),
              Text(
                l.dashSignInTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: tokens.ink,
                  fontWeight: BinaaFonts.bold,
                ),
              ),
              Text(
                l.dashSignInSubtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tokens.inkMuted,
                ),
              ),
              const SizedBox(height: BinaaSpacing.lg),
              if (expired && _error == null) ...[
                _Notice(
                  key: const Key('sessionExpired'),
                  text: l.dashSessionExpired,
                ),
                const SizedBox(height: BinaaSpacing.md),
              ],
              if (_error != null) ...[
                _Notice(
                  key: const Key('signInError'),
                  text: _error!,
                  error: true,
                ),
                const SizedBox(height: BinaaSpacing.md),
              ],
              if (_info != null) ...[
                _Notice(key: const Key('signInInfo'), text: _info!),
                const SizedBox(height: BinaaSpacing.md),
              ],
              TextFormField(
                key: const Key('emailField'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: l.dashEmailLabel,
                  prefixIcon: const Icon(Icons.alternate_email),
                ),
                validator: (v) => _emailOk(v ?? '') ? null : l.dashEmailInvalid,
              ),
              const SizedBox(height: BinaaSpacing.md),
              TextFormField(
                key: const Key('passwordField'),
                controller: _password,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: l.dashPasswordLabel,
                  prefixIcon: const Icon(Icons.lock_outline),
                ),
                validator: (v) =>
                    (v ?? '').isEmpty ? l.dashFieldRequired : null,
                onFieldSubmitted: (_) => _signIn(),
              ),
              const SizedBox(height: BinaaSpacing.lg),
              SizedBox(
                height: BinaaSizes.buttonHeight,
                child: FilledButton(
                  key: const Key('signInButton'),
                  onPressed: _busy ? null : _signIn,
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l.dashSignInButton),
                ),
              ),
              const SizedBox(height: BinaaSpacing.sm),
              TextButton(
                key: const Key('forgotPassword'),
                onPressed: _busy ? null : _forgot,
                child: Text(l.dashForgotPassword),
              ),
              if (scope.config.demoMode) ...[
                const SizedBox(height: BinaaSpacing.md),
                _Notice(
                  key: const Key('demoAccounts'),
                  text: l.dashDemoAccounts(
                    DemoAccounts.admin,
                    DemoAccounts.specialist,
                    DemoAccounts.lead,
                    demoPassword,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({super.key, required this.text, this.error = false});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final color = error ? tokens.error : tokens.primary;
    return Container(
      padding: const EdgeInsets.all(BinaaSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: const BorderRadius.all(Radius.circular(BinaaRadius.sm)),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            error ? Icons.error_outline : Icons.info_outline,
            color: color,
            size: 20,
          ),
          const SizedBox(width: BinaaSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: tokens.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Public so the invitation page shows its messages the same way.
class AuthNotice extends _Notice {
  const AuthNotice({super.key, required super.text, super.error});
}
