import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Standard screen states of every route (BK-039, docs/07-sitemap.md §1).
enum BinaaScreenState {
  loading,
  empty,

  /// Error with retry. Never shows technical details.
  error,

  /// No network: cached content stays usable, changes sync later (D4).
  offline,
  permissionDenied,
}

/// Who sees the state.
enum BinaaStateAudience {
  /// Guardians and specialists: title, short explanation, action.
  adult,

  /// Child mode: big picture, one short calm line, big button; no
  /// technical text (SITE §1).
  child,
}

/// Reusable loading / empty / error / offline / permission-denied view.
///
/// Colours, sizes and fonts come from the design system and follow the
/// visual mode (standard, low stimulation, high contrast). Texts come from
/// the ARB files; [title] and [message] override them for one screen.
///
/// It also works where no localizations exist (error fallback in release
/// builds): then only the picture is shown.
class BinaaStateView extends StatelessWidget {
  const BinaaStateView({
    super.key,
    required this.state,
    this.audience = BinaaStateAudience.adult,
    this.title,
    this.message,
    this.onRetry,
    this.actionLabel,
    this.onAction,
  });

  final BinaaScreenState state;
  final BinaaStateAudience audience;

  /// Replaces the default title (adult) or line (child).
  final String? title;

  /// Replaces the default explanation (adult only).
  final String? message;

  /// Shows the retry button (error and offline states).
  final VoidCallback? onRetry;

  /// Optional extra action (e.g. "Back to start"); needs [onAction].
  final String? actionLabel;
  final VoidCallback? onAction;

  bool get _child => audience == BinaaStateAudience.child;

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final tokens = BinaaTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final (defaultTitle, defaultMessage) = l10n == null
        ? (null, null)
        : _texts(l10n);
    final heading = title ?? defaultTitle;
    final body = _child ? null : (message ?? defaultMessage);
    final hasText = Directionality.maybeOf(context) != null;

    final children = <Widget>[
      _Picture(state: state, child: _child),
      if (hasText && heading != null) ...[
        const SizedBox(height: BinaaSpacing.lg),
        Semantics(
          liveRegion: true,
          child: Text(
            heading,
            key: const Key('stateTitle'),
            textAlign: TextAlign.center,
            style: (_child ? textTheme.headlineSmall : textTheme.titleLarge)
                ?.copyWith(color: tokens.ink, fontWeight: BinaaFonts.extraBold),
          ),
        ),
      ],
      if (hasText && body != null) ...[
        const SizedBox(height: BinaaSpacing.sm),
        Text(
          body,
          key: const Key('stateMessage'),
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge?.copyWith(color: tokens.inkMuted),
        ),
      ],
      if (hasText && l10n != null && onRetry != null) ...[
        const SizedBox(height: BinaaSpacing.lg),
        _StateButton(
          key: const Key('stateRetryButton'),
          label: l10n.retryAction,
          icon: Icons.replay_rounded,
          child: _child,
          onPressed: onRetry!,
        ),
      ],
      if (hasText && actionLabel != null && onAction != null) ...[
        const SizedBox(height: BinaaSpacing.md),
        _StateButton(
          key: const Key('stateActionButton'),
          label: actionLabel!,
          child: _child,
          outlined: onRetry != null,
          onPressed: onAction!,
        ),
      ],
    ];

    return Center(
      key: Key('state_${state.name}_${audience.name}'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(BinaaSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: BinaaSizes.maxContentWidth / 2,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: children,
          ),
        ),
      ),
    );
  }

  (String, String?) _texts(AppLocalizations l10n) => _child
      ? switch (state) {
          BinaaScreenState.loading => (l10n.childStateLoading, null),
          BinaaScreenState.empty => (l10n.childStateEmpty, null),
          BinaaScreenState.error => (l10n.childStateError, null),
          BinaaScreenState.offline => (l10n.childStateOffline, null),
          BinaaScreenState.permissionDenied => (
            l10n.childStatePermission,
            null,
          ),
        }
      : switch (state) {
          BinaaScreenState.loading => (l10n.stateLoadingTitle, null),
          BinaaScreenState.empty => (l10n.stateEmptyTitle, l10n.stateEmptyBody),
          BinaaScreenState.error => (l10n.stateErrorTitle, l10n.stateErrorBody),
          BinaaScreenState.offline => (
            l10n.stateOfflineTitle,
            l10n.stateOfflineBody,
          ),
          BinaaScreenState.permissionDenied => (
            l10n.statePermissionTitle,
            l10n.statePermissionBody,
          ),
        };
}

/// Round picture of the state: an icon, or a progress ring while loading.
class _Picture extends StatelessWidget {
  const _Picture({required this.state, required this.child});

  final BinaaScreenState state;
  final bool child;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    // Child mode: a big picture (128 dp); adults: 96 dp.
    final size = BinaaSizes.childTouchTarget * (child ? 2 : 1.5);
    final iconColor = !child && state == BinaaScreenState.error
        ? tokens.error
        : tokens.primary;
    final icon = switch ((state, child)) {
      (BinaaScreenState.loading, _) => null,
      (BinaaScreenState.empty, true) => Icons.sentiment_satisfied_alt_rounded,
      (BinaaScreenState.empty, false) => Icons.inbox_rounded,
      (BinaaScreenState.error, true) => Icons.replay_rounded,
      (BinaaScreenState.error, false) => Icons.error_outline_rounded,
      (BinaaScreenState.offline, _) => Icons.cloud_off_rounded,
      (BinaaScreenState.permissionDenied, true) =>
        Icons.family_restroom_rounded,
      (BinaaScreenState.permissionDenied, false) => Icons.lock_rounded,
    };
    return ExcludeSemantics(
      child: Container(
        key: const Key('statePicture'),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tokens.surfaceTint,
          shape: BoxShape.circle,
          border: tokens.mode == BinaaThemeMode.highContrast
              ? Border.all(color: tokens.outline, width: tokens.outlineWidth)
              : null,
        ),
        alignment: Alignment.center,
        child: icon == null
            ? SizedBox.square(
                dimension: size / 2,
                child: CircularProgressIndicator(
                  color: tokens.primary,
                  backgroundColor: tokens.progressTrack,
                  strokeWidth: child ? BinaaSpacing.sm : BinaaSpacing.xs + 2,
                  strokeCap: StrokeCap.round,
                ),
              )
            : Icon(icon, size: size / 2, color: iconColor),
      ),
    );
  }
}

/// Primary (filled) or secondary (outlined) button of a state.
class _StateButton extends StatelessWidget {
  const _StateButton({
    super.key,
    required this.label,
    required this.child,
    required this.onPressed,
    this.icon,
    this.outlined = false,
  });

  final String label;
  final IconData? icon;
  final bool child;
  final bool outlined;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final height = child
        ? BinaaSizes.childTouchTarget
        : BinaaSizes.buttonHeight;
    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(height * 3, height)),
      textStyle: WidgetStatePropertyAll(
        child
            ? Theme.of(context).textTheme.titleLarge
            : Theme.of(context).textTheme.titleMedium,
      ),
    );
    final text = Text(label);
    if (outlined) {
      return OutlinedButton(style: style, onPressed: onPressed, child: text);
    }
    return icon == null
        ? FilledButton(style: style, onPressed: onPressed, child: text)
        : FilledButton.icon(
            style: style,
            onPressed: onPressed,
            icon: Icon(icon, size: child ? BinaaSizes.iconChild : null),
            label: text,
          );
  }
}
