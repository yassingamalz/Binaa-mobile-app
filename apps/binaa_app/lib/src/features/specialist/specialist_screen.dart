import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/gradient_button.dart';
import '../../common/secondary_button.dart';
import '../../data/sync_status_card.dart';
import '../auth/account_screens.dart';
import '../auth/auth_models.dart';
import '../auth/session.dart';
import '../auth/sign_in_screen.dart';
import '../common/adult_widgets.dart';

/// A digit pad for a PIN: boxes, message, keypad; [onSubmit] gets the
/// PIN when the adult confirms (4–8 digits, D42).
class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.prompt,
    required this.onSubmit,
    this.message,
    this.busy = false,
  });

  final String prompt;
  final String? message;
  final bool busy;
  final ValueChanged<String> onSubmit;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _value = '';

  @override
  void didUpdateWidget(PinPad oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new prompt or message starts a fresh entry.
    if (oldWidget.prompt != widget.prompt ||
        oldWidget.message != widget.message) {
      _value = '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          widget.prompt,
          key: const Key('pinPrompt'),
          textAlign: TextAlign.center,
          style: text.titleMedium?.copyWith(color: tokens.ink),
        ),
        const SizedBox(height: BinaaSpacing.md),
        DigitBoxes(
          key: const Key('pinBoxes'),
          value: _value,
          slots: max(4, min(8, _value.length + 1)),
          obscure: true,
          label: widget.prompt,
        ),
        if (widget.message != null) ...[
          const SizedBox(height: BinaaSpacing.sm),
          Semantics(
            liveRegion: true,
            child: Text(
              widget.message!,
              key: const Key('pinMessage'),
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: tokens.error),
            ),
          ),
        ],
        const SizedBox(height: BinaaSpacing.md),
        if (widget.busy)
          const CircularProgressIndicator()
        else
          DigitKeypad(
            onDigit: (d) {
              if (_value.length < 8) setState(() => _value += d);
            },
            onDelete: () {
              if (_value.isNotEmpty) {
                setState(() => _value = _value.substring(0, _value.length - 1));
              }
            },
            onConfirm: _value.length >= 4
                ? () {
                    final pin = _value;
                    setState(() => _value = '');
                    widget.onSubmit(pin);
                  }
                : null,
          ),
      ],
    );
  }
}

enum _Step { checking, enterPin, setPin, repeatPin, password, children }

/// S01 – Specialist unlock and child switcher (BK-043; D11, D42, FR-ID-08,
/// FR-CS-01, NFR-SEC-06).
///
/// The specialist enters the PIN (checked on the server, D42); without a
/// PIN yet, the screen says so at once and asks to choose one, twice (BK-150); a locked PIN is replaced after the account
/// password. Then only the assigned children are listed; choosing one
/// starts child mode for that child and clears the previous child's state
/// (the session does it, [SessionController.startChildMode]).
class SpecialistScreen extends ConsumerStatefulWidget {
  const SpecialistScreen({
    super.key,
    required this.onBack,
    required this.onChildChosen,
    required this.onSettings,
  });

  final VoidCallback onBack;

  /// Child mode for the chosen child (already set in the session).
  final ValueChanged<LinkedChild> onChildChosen;
  final VoidCallback onSettings;

  @override
  ConsumerState<SpecialistScreen> createState() => _SpecialistScreenState();
}

class _SpecialistScreenState extends ConsumerState<SpecialistScreen> {
  late _Step _step = ref.read(sessionProvider).specialistUnlocked
      ? _Step.children
      : _Step.checking;
  String? _message;
  String _firstPin = '';
  bool _busy = false;
  final _password = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (_step == _Step.checking) _checkPin();
  }

  /// The first time there is no PIN yet: "choose your PIN" at once
  /// (BK-150). When the server cannot say, the PIN is asked for and
  /// [_verify] still finds out.
  Future<void> _checkPin() async {
    var chosen = true;
    try {
      chosen = await ref.read(authRepositoryProvider).hasStaffPin();
    } on Object {
      chosen = true;
    }
    if (!mounted || _step != _Step.checking) return;
    setState(() => _step = chosen ? _Step.enterPin : _Step.setPin);
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  AppLocalizations get _l10n => AppLocalizations.of(context);

  Future<void> _run(Future<void> Function() call) async {
    setState(() => _busy = true);
    try {
      await call();
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _message = authFailureMessage(_l10n, e.failure));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _unlocked() {
    ref.read(sessionProvider.notifier).setSpecialistUnlocked(true);
    setState(() {
      _step = _Step.children;
      _message = null;
    });
  }

  Future<void> _verify(String pin) => _run(() async {
    final check = await ref.read(authRepositoryProvider).verifyStaffPin(pin);
    if (!mounted) return;
    switch (check.status) {
      case PinStatus.ok:
        _unlocked();
      case PinStatus.notSet:
        setState(() {
          _step = _Step.setPin;
          _message = null;
        });
      case PinStatus.wrong:
        setState(() => _message = _l10n.pinWrong(check.attemptsLeft ?? 0));
      case PinStatus.locked:
        setState(() => _message = _l10n.pinLocked);
    }
  });

  void _first(String pin) {
    if (!isValidStaffPin(pin)) {
      setState(() => _message = _l10n.pinInvalid);
      return;
    }
    setState(() {
      _firstPin = pin;
      _step = _Step.repeatPin;
      _message = null;
    });
  }

  Future<void> _repeat(String pin) async {
    if (pin != _firstPin) {
      setState(() {
        _step = _Step.setPin;
        _message = _l10n.pinMismatch;
      });
      return;
    }
    await _run(() async {
      await ref.read(authRepositoryProvider).setStaffPin(pin);
      if (mounted) _unlocked();
    });
  }

  Future<void> _confirmPassword() => _run(() async {
    final email = ref.read(sessionProvider).account?.email ?? '';
    // A locked PIN is replaced only from a fully signed-in session (D42).
    await ref
        .read(sessionProvider.notifier)
        .signIn(email: email, password: _password.text);
    _password.clear();
    if (mounted) {
      setState(() {
        _step = _Step.setPin;
        _message = null;
      });
    }
  });

  Future<void> _choose(LinkedChild child) async {
    final ok = await ref
        .read(sessionProvider.notifier)
        .startChildMode(child, ChildModeOwner.specialist);
    if (ok && mounted) widget.onChildChosen(child);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final children = ref.watch(
      sessionProvider.select(
        (s) => s.account?.specialistChildren ?? const <LinkedChild>[],
      ),
    );
    final locked = _message == l10n.pinLocked;
    return AdultPage(
      key: const Key('specialistScreen'),
      title: switch (_step) {
        _Step.children => l10n.specialistChildrenTitle,
        _Step.setPin || _Step.repeatPin => l10n.pinSetTitle,
        _ => l10n.specialistTitle,
      },
      subtitle: switch (_step) {
        _Step.children => l10n.specialistChildrenSubtitle,
        _Step.setPin => l10n.pinSetBody,
        _Step.password => l10n.pinResetPasswordBody,
        _ => null,
      },
      onBack: widget.onBack,
      picture: AdultPicture.specialist,
      largePicture: _step != _Step.children,
      children: switch (_step) {
        _Step.checking => const [Center(child: CircularProgressIndicator())],
        _Step.enterPin => [
          PinPad(
            prompt: l10n.pinGateBody,
            message: _message,
            busy: _busy,
            onSubmit: _verify,
          ),
          if (locked) ...[
            const SizedBox(height: BinaaSpacing.md),
            SecondaryButton(
              key: const Key('pinResetButton'),
              label: l10n.pinResetAction,
              centerLabel: true,
              onPressed: () => setState(() {
                _step = _Step.password;
                _message = null;
              }),
            ),
          ],
        ],
        _Step.setPin => [
          PinPad(
            prompt: l10n.pinSetTitle,
            message: _message,
            busy: _busy,
            onSubmit: _first,
          ),
        ],
        _Step.repeatPin => [
          PinPad(
            prompt: l10n.pinRepeatBody,
            message: _message,
            busy: _busy,
            onSubmit: _repeat,
          ),
        ],
        _Step.password => [
          if (_message != null) AdultMessage(_message!, error: true),
          TextField(
            key: const Key('pinResetPasswordField'),
            controller: _password,
            obscureText: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _busy ? null : _confirmPassword(),
            decoration: InputDecoration(labelText: l10n.passwordLabel),
          ),
          const SizedBox(height: BinaaSpacing.md),
          if (_busy)
            const Center(child: CircularProgressIndicator())
          else
            GradientButton(
              key: const Key('pinResetConfirm'),
              label: l10n.continueAction,
              centerLabel: true,
              onPressed: _confirmPassword,
            ),
        ],
        _Step.children => [
          if (children.isEmpty) AdultMessage(l10n.specialistChildrenEmpty),
          for (final child in children)
            ChildTile(child: child, onTap: () => _choose(child)),
          // BK-051: staff also see results the center did not accept.
          const SyncStatusCard(showRejected: true),
          const SizedBox(height: BinaaSpacing.md),
          SecondaryButton(
            key: const Key('specialistSettingsButton'),
            label: l10n.settingsTitle,
            icon: Icons.settings_rounded,
            centerLabel: true,
            onPressed: widget.onSettings,
          ),
          const SizedBox(height: BinaaSpacing.sm),
          AdultLink(
            key: const Key('specialistLockButton'),
            label: l10n.lockAction,
            onPressed: () {
              ref.read(sessionProvider.notifier).setSpecialistUnlocked(false);
              setState(() => _step = _Step.enterPin);
            },
          ),
        ],
      },
    );
  }
}
