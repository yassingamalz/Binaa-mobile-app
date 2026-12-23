import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/gradient_button.dart';
import '../../common/language_switch.dart';
import '../common/adult_widgets.dart';
import 'auth_models.dart';
import 'session.dart';

/// The three forms of A03.
enum SignInMode { signIn, recovery, invitation }

/// The message of an [AuthFailure] (calm, non-technical, FR-ID-02).
String authFailureMessage(AppLocalizations l10n, AuthFailure failure) =>
    switch (failure) {
      AuthFailure.invalidCredentials => l10n.signInErrorCredentials,
      AuthFailure.invitationInvalid => l10n.invitationErrorInvalid,
      AuthFailure.invitationUsed => l10n.invitationErrorUsed,
      AuthFailure.invitationExpired => l10n.invitationErrorExpired,
      AuthFailure.invitationEmailMismatch => l10n.invitationErrorEmail,
      AuthFailure.weakPassword => l10n.passwordTooShort(minPasswordLength),
      AuthFailure.network => l10n.authErrorNetwork,
      AuthFailure.consentNotOpen => l10n.consentNotOpen,
      AuthFailure.notAllowed || AuthFailure.unknown => l10n.authErrorGeneric,
    };

/// A03 – Sign in / تسجيل الدخول (BK-040; FR-ID-01, FR-ID-02).
///
/// E-mail and password; password recovery by e-mail; accepting an
/// invitation (link or code) with a new password. There is no sign-up form
/// without an invitation (FR-ID-01). Errors never say whether an e-mail
/// has an account.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({
    super.key,
    required this.onSignedIn,
    required this.onBack,
    this.invitation,
  });

  /// Called with the account after sign-in or invitation acceptance.
  final ValueChanged<AuthAccount> onSignedIn;

  /// Back to the welcome screen A02.
  final VoidCallback onBack;

  /// An invitation link that opened A03: starts on the invitation form.
  final InvitationLink? invitation;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  late SignInMode _mode = widget.invitation == null
      ? SignInMode.signIn
      : SignInMode.invitation;
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.invitation?.email);
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late final _code = TextEditingController(text: widget.invitation?.token);
  String? _error;
  String? _info;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _code.dispose();
    super.dispose();
  }

  void _switch(SignInMode mode) => setState(() {
    _mode = mode;
    _error = null;
    _info = null;
    _password.clear();
    _confirm.clear();
  });

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    final session = ref.read(sessionProvider.notifier);
    try {
      switch (_mode) {
        case SignInMode.signIn:
          final account = await session.signIn(
            email: _email.text,
            password: _password.text,
          );
          if (mounted) widget.onSignedIn(account);
        case SignInMode.recovery:
          await ref
              .read(authRepositoryProvider)
              .requestPasswordReset(_email.text);
          if (mounted) setState(() => _info = l10n.recoverySent);
        case SignInMode.invitation:
          final link = InvitationLink(
            token: _code.text.trim(),
            tokenHash: widget.invitation?.tokenHash,
            email: _email.text.trim(),
          );
          final account = await session.acceptInvitation(
            link: link,
            email: _email.text,
            password: _password.text,
          );
          if (mounted) widget.onSignedIn(account);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = authFailureMessage(l10n, e.failure));
    } on Object {
      if (mounted) setState(() => _error = l10n.authErrorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _required(String? value) => (value == null || value.trim().isEmpty)
      ? AppLocalizations.of(context).fieldRequired
      : null;

  String? _emailCheck(String? value) {
    final missing = _required(value);
    if (missing != null) return missing;
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value!.trim())
        ? null
        : AppLocalizations.of(context).emailInvalid;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, subtitle) = switch (_mode) {
      SignInMode.signIn => (l10n.signInTitle, l10n.signInSubtitle),
      SignInMode.recovery => (l10n.recoveryTitle, l10n.recoveryBody),
      SignInMode.invitation => (l10n.invitationTitle, l10n.invitationBody),
    };
    final action = switch (_mode) {
      SignInMode.signIn => l10n.signInAction,
      SignInMode.recovery => l10n.recoverySendAction,
      SignInMode.invitation => l10n.invitationAcceptAction,
    };
    return AdultPage(
      key: const Key('signInScreen'),
      title: title,
      subtitle: subtitle,
      onBack: _mode == SignInMode.signIn
          ? widget.onBack
          : () => _switch(SignInMode.signIn),
      picture: AdultPicture.family,
      largePicture: true,
      children: [
        const Center(
          child: FittedBox(fit: BoxFit.scaleDown, child: LanguageSwitch()),
        ),
        const SizedBox(height: BinaaSpacing.lg),
        if (_error != null)
          AdultMessage(_error!, key: const Key('signInError'), error: true),
        if (_info != null) AdultMessage(_info!, key: const Key('signInInfo')),
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Field(
                  fieldKey: const Key('emailField'),
                  controller: _email,
                  label: l10n.emailLabel,
                  keyboard: TextInputType.emailAddress,
                  autofill: const [AutofillHints.email],
                  validator: _emailCheck,
                  onSubmit: _mode == SignInMode.recovery ? _submit : null,
                ),
                if (_mode == SignInMode.invitation)
                  _Field(
                    fieldKey: const Key('invitationCodeField'),
                    controller: _code,
                    label: l10n.invitationCodeLabel,
                    validator: _required,
                  ),
                if (_mode != SignInMode.recovery)
                  _Field(
                    fieldKey: const Key('passwordField'),
                    controller: _password,
                    label: _mode == SignInMode.invitation
                        ? l10n.newPasswordLabel
                        : l10n.passwordLabel,
                    obscure: true,
                    autofill: [
                      _mode == SignInMode.invitation
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    validator: (v) {
                      final missing = _required(v);
                      if (missing != null) return missing;
                      if (_mode == SignInMode.invitation &&
                          v!.length < minPasswordLength) {
                        return l10n.passwordTooShort(minPasswordLength);
                      }
                      return null;
                    },
                    onSubmit: _mode == SignInMode.signIn ? _submit : null,
                  ),
                if (_mode == SignInMode.invitation)
                  _Field(
                    fieldKey: const Key('confirmPasswordField'),
                    controller: _confirm,
                    label: l10n.confirmPasswordLabel,
                    obscure: true,
                    validator: (v) =>
                        v != _password.text ? l10n.passwordsDoNotMatch : null,
                    onSubmit: _submit,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: BinaaSpacing.sm),
        _busy
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(BinaaSpacing.sm),
                  child: CircularProgressIndicator(),
                ),
              )
            : GradientButton(
                key: const Key('signInSubmit'),
                label: action,
                centerLabel: true,
                onPressed: _submit,
              ),
        const SizedBox(height: BinaaSpacing.md),
        if (_mode == SignInMode.signIn) ...[
          AdultLink(
            key: const Key('forgotPasswordLink'),
            label: l10n.forgotPasswordAction,
            onPressed: () => _switch(SignInMode.recovery),
          ),
          AdultLink(
            key: const Key('invitationLink'),
            label: l10n.haveInvitationAction,
            onPressed: () => _switch(SignInMode.invitation),
          ),
          const SizedBox(height: BinaaSpacing.sm),
          Text(
            l10n.noSignUpNote,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: BinaaTokens.of(context).inkMuted),
          ),
        ] else
          AdultLink(
            key: const Key('backToSignInLink'),
            label: l10n.backToSignInAction,
            onPressed: () => _switch(SignInMode.signIn),
          ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.fieldKey,
    required this.controller,
    required this.label,
    this.validator,
    this.obscure = false,
    this.keyboard,
    this.autofill,
    this.onSubmit,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;
  final bool obscure;
  final TextInputType? keyboard;
  final List<String>? autofill;

  /// Given to the last field: the keyboard sends the form (BK-150). The
  /// other fields go to the next one.
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(BinaaRadius.md),
      borderSide: BorderSide(color: tokens.outlineStrong),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: BinaaSpacing.md),
      child: TextFormField(
        key: fieldKey,
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboard,
        autofillHints: autofill,
        textInputAction: onSubmit == null
            ? TextInputAction.next
            : TextInputAction.done,
        // The keyboard stays open when a value is missing or wrong.
        onEditingComplete: onSubmit,
        autocorrect: false,
        enableSuggestions: !obscure,
        validator: validator,
        decoration: InputDecoration(
          // Smaller instead of cut when the text of the phone is large.
          label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
          filled: true,
          fillColor: tokens.surfaceCard,
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(
              color: tokens.focus,
              width: tokens.focusWidth,
            ),
          ),
        ),
      ),
    );
  }
}
