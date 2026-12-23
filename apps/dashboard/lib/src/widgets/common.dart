/// Shared building blocks of the dashboard screens: page header, section
/// card, status chips, empty / error / loading states, error messages and
/// date formats. Colours, spacing and fonts come from the design system.
library;

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../scope.dart';

/// Localized message of a backend error.
String errorMessage(AppLocalizations l, Object error) {
  final kind = error is BackendException
      ? error.kind
      : BackendErrorKind.unknown;
  return switch (kind) {
    BackendErrorKind.invalidCredentials => l.dashErrorInvalidCredentials,
    BackendErrorKind.notStaff => l.dashErrorNotStaff,
    BackendErrorKind.accountDeactivated => l.dashErrorDeactivated,
    BackendErrorKind.notAllowed => l.dashErrorNotAllowed,
    BackendErrorKind.notFound => l.dashErrorNotFound,
    BackendErrorKind.invitationNotFound => l.dashErrorInvitationNotFound,
    BackendErrorKind.invitationUsed => l.dashErrorInvitationUsed,
    BackendErrorKind.invitationExpired => l.dashErrorInvitationExpired,
    BackendErrorKind.invitationEmailMismatch => l.dashErrorInvitationEmail,
    BackendErrorKind.cannotChangeSelf => l.dashErrorCannotChangeSelf,
    BackendErrorKind.purposeRequired => l.dashPurposeBody,
    BackendErrorKind.invalidInput => l.dashErrorInvalidInput,
    BackendErrorKind.conflict => l.dashErrorConflict,
    BackendErrorKind.publishBlocked => l.dashErrorPublishBlocked,
    BackendErrorKind.notAssignable => l.dashErrorNotAssignable,
    BackendErrorKind.consentMissing => l.commStaffNoConsent,
    BackendErrorKind.uploadFailed => l.commStaffUploadFailed,
    BackendErrorKind.network => l.dashErrorNetwork,
    BackendErrorKind.unknown => l.dashErrorUnknown,
  };
}

/// Western digits everywhere in the dashboard (D43 for child screens; staff
/// screens follow the same rule [Suggestion]).
String westernDigits(String text) {
  const eastern = '٠١٢٣٤٥٦٧٨٩';
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    final i = eastern.indexOf(char);
    buffer.write(i >= 0 ? '$i' : char);
  }
  return buffer.toString();
}

/// "12 Mar 2027" in the current language.
String formatDay(BuildContext context, DateTime date) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return westernDigits(DateFormat.yMMMd(locale).format(date.toLocal()));
}

/// "12 Mar" in the current language, with the year only when it is not the
/// year of [now]: for narrow columns (BK-150).
String formatDayShort(BuildContext context, DateTime date, DateTime now) {
  final day = date.toLocal();
  if (day.year != now.toLocal().year) return formatDay(context, date);
  final locale = Localizations.localeOf(context).toLanguageTag();
  return westernDigits(DateFormat.MMMd(locale).format(day));
}

/// "14:05".
String formatTime(BuildContext context, DateTime date) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return westernDigits(DateFormat.Hm(locale).format(date.toLocal()));
}

/// "12 Mar 2027, 14:05" in the current language.
String formatDayTime(BuildContext context, DateTime date) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return westernDigits(
    DateFormat.yMMMd(locale).add_Hm().format(date.toLocal()),
  );
}

String roleLabel(AppLocalizations l, AppRole role) => switch (role) {
  AppRole.admin => l.dashRoleAdmin,
  AppRole.specialist => l.dashRoleSpecialist,
  AppRole.guardian => l.dashRoleGuardian,
};

String numeralLabel(AppLocalizations l, NumeralStyle style) => switch (style) {
  NumeralStyle.western => l.dashNumeralsWestern,
  NumeralStyle.easternArabic => l.dashNumeralsEastern,
};

String localeLabel(AppLocalizations l, ContentLocale locale) =>
    switch (locale) {
      ContentLocale.ar => l.dashLocaleArabic,
      ContentLocale.en => l.dashLocaleEnglish,
    };

/// Shows a short message at the bottom of the screen.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Runs [action]; shows [done] or the localized error.
Future<bool> runAction(
  BuildContext context,
  Future<void> Function() action, {
  String? done,
}) async {
  final l = AppLocalizations.of(context);
  try {
    await action();
    if (done != null && context.mounted) showMessage(context, done);
    return true;
  } on Object catch (e) {
    if (context.mounted) showMessage(context, errorMessage(l, e));
    return false;
  }
}

/// Asks for confirmation; true when confirmed.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  bool destructive = false,
}) async {
  final l = AppLocalizations.of(context);
  final tokens = BinaaTokens.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Text(body),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.dashCancel),
        ),
        FilledButton(
          key: const Key('confirmAction'),
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: tokens.error)
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Title row of a page with optional actions.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.leading,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BinaaTokens.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        BinaaSpacing.lg,
        BinaaSpacing.lg,
        BinaaSpacing.lg,
        BinaaSpacing.md,
      ),
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: BinaaSpacing.sm),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: tokens.ink,
                    fontWeight: BinaaFonts.bold,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
              ],
            ),
          ),
          for (final a in actions) ...[
            const SizedBox(width: BinaaSpacing.sm),
            a,
          ],
        ],
      ),
    );
  }
}

/// A titled card section.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.icon,
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BinaaTokens.of(context);
    return DecoratedBox(
      decoration: tokens.cardDecoration(radius: BinaaRadius.md),
      // Ink of list tiles inside the card paints on this layer, above the
      // card background.
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.all(BinaaSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: tokens.primary, size: BinaaSizes.icon),
                    const SizedBox(width: BinaaSpacing.sm),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: tokens.ink,
                        fontWeight: BinaaFonts.bold,
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: BinaaSpacing.sm),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Tone of a [StatusChip].
enum ChipTone { positive, neutral, attention, negative, brand }

/// A small rounded label (status, role).
class StatusChip extends StatelessWidget {
  const StatusChip(
    this.label, {
    super.key,
    this.tone = ChipTone.neutral,
    this.icon,
  });

  final String label;
  final ChipTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final color = switch (tone) {
      ChipTone.positive => tokens.success,
      ChipTone.neutral => tokens.inkMuted,
      ChipTone.attention => tokens.tertiary,
      ChipTone.negative => tokens.error,
      ChipTone.brand => tokens.primary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BinaaSpacing.sm,
        vertical: BinaaSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: const BorderRadius.all(Radius.circular(BinaaRadius.sm)),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: BinaaSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              // Green, orange and grey on their tint miss 4.5:1 (docs/10):
              // the icon and border carry the colour, the words are ink.
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: switch (tone) {
                  ChipTone.attention ||
                  ChipTone.positive ||
                  ChipTone.neutral => tokens.ink,
                  _ => color,
                },
                fontWeight: BinaaFonts.semiBold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Calm message when a list is empty.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(BinaaSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: tokens.outlineStrong),
            const SizedBox(height: BinaaSpacing.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: tokens.inkMuted),
            ),
            if (action != null) ...[
              const SizedBox(height: BinaaSpacing.md),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Error with a retry button.
class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EmptyState(
      icon: Icons.cloud_off_outlined,
      message: errorMessage(l, error),
      action: OutlinedButton(onPressed: onRetry, child: Text(l.dashRetry)),
    );
  }
}

/// Builds [builder] from a future with loading and error states.
class Loader<T> extends StatelessWidget {
  const Loader({
    super.key,
    required this.future,
    required this.builder,
    required this.onRetry,
  });

  final Future<T>? future;
  final Widget Function(BuildContext context, T data) builder;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorPanel(error: snapshot.error!, onRetry: onRetry);
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        return builder(context, snapshot.data as T);
      },
    );
  }
}

/// The dashboard clock.
DateTime nowOf(BuildContext context) => DashboardScope.of(context).now();

/// Initials of a name for an avatar circle.
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  return parts.take(2).map((p) => p.characters.first).join();
}

/// Round avatar with initials (no photos, NFR-PRIV).
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.name, {super.key, this.radius = 18});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return CircleAvatar(
      radius: radius,
      backgroundColor: tokens.surfaceTint,
      child: Text(
        initialsOf(name),
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: tokens.primary, fontWeight: BinaaFonts.bold),
      ),
    );
  }
}
