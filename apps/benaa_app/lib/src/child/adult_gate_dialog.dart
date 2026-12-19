import 'dart:math';

import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../common/language_switch.dart';
import '../features/auth/auth_models.dart';
import '../features/auth/session.dart';
import '../features/common/adult_widgets.dart';

/// Random numbers of the parental gate; tests may fix them.
final adultGateRandomProvider = Provider<Random>((ref) => Random());

/// Wrong answers after which the gate closes (back to C01).
const int adultGateMaxWrong = 3;

/// The adult gate A07 (BK-042; D11, FR-ID-07, FR-CM-17, NFR-SEC-05).
///
/// - Guardians (and the demo build) get the **parental gate**: a sum of
///   two digits with a two-digit answer (e.g. «7 + 8 = ؟»), answered on a
///   digit keypad. Numbers only, no reading needed (NFR-A11Y-15), same in
///   Arabic and English; Western digits (D43). Young children rarely solve
///   it; low-literacy adults can [Suggestion – user review].
/// - Specialists who opened child mode get the **PIN** (D11, D42),
///   checked on the server.
///
/// Returns true when the adult passed; false when cancelled, closed or
/// failed ([adultGateMaxWrong] wrong sums). The caller then returns to
/// C01. The language switch stays reachable (BK-095).
Future<bool> showAdultGate(BuildContext context) async {
  final passed = await showDialog<bool>(
    context: context,
    builder: (context) => const _AdultGateDialog(),
  );
  return passed ?? false;
}

class _AdultGateDialog extends ConsumerStatefulWidget {
  const _AdultGateDialog();

  @override
  ConsumerState<_AdultGateDialog> createState() => _AdultGateDialogState();
}

class _AdultGateDialogState extends ConsumerState<_AdultGateDialog> {
  late final Random _random = ref.read(adultGateRandomProvider);
  late final bool _pin =
      ref.read(sessionProvider).owner == ChildModeOwner.specialist;
  late (int, int) _sum = _newSum();
  String _value = '';
  int _wrong = 0;
  String? _message;
  bool _busy = false;

  /// Two digits from 2 to 9 whose sum has two digits (10–18).
  (int, int) _newSum() {
    while (true) {
      final a = 2 + _random.nextInt(8);
      final b = 2 + _random.nextInt(8);
      if (a + b >= 10) return (a, b);
    }
  }

  int get _slots => _pin ? max(4, min(8, _value.length + 1)) : 2;

  void _digit(String d) {
    if (_busy) return;
    final limit = _pin ? 8 : 2;
    if (_value.length >= limit) return;
    setState(() => _value += d);
    if (!_pin && _value.length == 2) _checkSum();
  }

  void _delete() {
    if (_value.isEmpty || _busy) return;
    setState(() => _value = _value.substring(0, _value.length - 1));
  }

  void _checkSum() {
    final l10n = AppLocalizations.of(context);
    if (int.tryParse(_value) == _sum.$1 + _sum.$2) {
      Navigator.of(context).pop(true);
      return;
    }
    _wrong++;
    if (_wrong >= adultGateMaxWrong) {
      Navigator.of(context).pop(false);
      return;
    }
    setState(() {
      _sum = _newSum();
      _value = '';
      _message = l10n.adultGateWrong;
    });
  }

  Future<void> _checkPin() async {
    if (_value.length < 4 || _busy) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    PinCheck check;
    try {
      check = await ref.read(authRepositoryProvider).verifyStaffPin(_value);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _value = '';
        _message = e.failure == AuthFailure.network
            ? l10n.authErrorNetwork
            : l10n.authErrorGeneric;
      });
      return;
    }
    if (!mounted) return;
    if (check.ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _value = '';
      _message = switch (check.status) {
        PinStatus.wrong => l10n.pinWrong(check.attemptsLeft ?? 0),
        PinStatus.locked => l10n.pinLocked,
        _ => l10n.pinSetBody,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BenaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height;
    // Phones in landscape (child mode): no room for the icon, the title
    // row and the actions row; they move next to the keypad.
    final short = size.height < 500;

    final cancel = TextButton(
      key: const Key('adultGateCancel'),
      style: TextButton.styleFrom(
        minimumSize: const Size(
          BenaaSizes.minTouchTarget,
          BenaaSizes.minTouchTarget,
        ),
      ),
      onPressed: () => Navigator.of(context).pop(false),
      child: Text(l10n.cancelAction),
    );

    final prompt = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (short) ...[
          Text(
            l10n.adultGateTitle,
            style: text.titleLarge?.copyWith(
              color: tokens.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: BenaaSpacing.xs),
        ],
        Text(
          _pin ? l10n.pinGateBody : l10n.adultGateBody,
          key: const Key('adultGateInstruction'),
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(color: tokens.ink),
        ),
        const SizedBox(height: BenaaSpacing.sm),
        if (!_pin)
          Directionality(
            // The sum reads left to right in both languages.
            textDirection: TextDirection.ltr,
            child: Text(
              l10n.adultGateQuestion(_sum.$1, _sum.$2),
              key: const Key('adultGateQuestion'),
              style: text.headlineMedium?.copyWith(
                color: tokens.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        const SizedBox(height: BenaaSpacing.sm),
        DigitBoxes(
          key: const Key('adultGateAnswer'),
          value: _value,
          slots: _slots,
          obscure: _pin,
          label: _pin ? l10n.pinGateBody : l10n.adultGateAnswerLabel,
        ),
        if (_message != null) ...[
          const SizedBox(height: BenaaSpacing.sm),
          Semantics(
            liveRegion: true,
            child: Text(
              _message!,
              key: const Key('adultGateMessage'),
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: tokens.error),
            ),
          ),
        ],
        const SizedBox(height: BenaaSpacing.sm),
        const LanguageSwitch(),
        if (short) cancel,
      ],
    );
    final keypad = DigitKeypad(
      onDigit: _digit,
      onDelete: _delete,
      onConfirm: _pin ? _checkPin : (_value.length == 2 ? _checkSum : null),
    );

    return AlertDialog(
      key: const Key('adultGateDialog'),
      icon: short ? null : Icon(Icons.lock_rounded, color: tokens.primary),
      title: short ? null : Text(l10n.adultGateTitle),
      insetPadding: const EdgeInsets.all(BenaaSpacing.md),
      contentPadding: EdgeInsets.fromLTRB(
        BenaaSpacing.md,
        short ? BenaaSpacing.md : BenaaSpacing.sm,
        BenaaSpacing.md,
        short ? BenaaSpacing.md : 0,
      ),
      content: SingleChildScrollView(
        child: wide
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: prompt),
                  const SizedBox(width: BenaaSpacing.md),
                  keypad,
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  prompt,
                  const SizedBox(height: BenaaSpacing.sm),
                  keypad,
                ],
              ),
      ),
      actions: short ? null : [cancel],
    );
  }
}
