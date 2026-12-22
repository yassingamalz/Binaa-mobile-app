// BK-051: calm sync status for families and staff (FR-SY-04, NFR-OFF-08,
// NFR-REL-06). "Saved on this device" / "sent to the center", never an
// alarm, no error colour. Not for child mode (FR-CM-18).
import 'package:binaa_data/binaa_data.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'sync.dart';

/// The sync status of this device, live, with "send now" when useful.
/// For P01 (parent home), S01 (specialist tablet) and A06 (settings).
class SyncStatusCard extends ConsumerWidget {
  const SyncStatusCard({
    super.key,
    this.showRejected = false,
    this.quiet = false,
  });

  /// Staff only: show results the center did not accept.
  final bool showRejected;

  /// One line while all is well (P01, UX U15); the card only when results
  /// wait for the internet, a sign-in or another try.
  final bool quiet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider).value;
    if (status == null) return const SizedBox.shrink();
    if (quiet && !_waits(status)) return _SyncStatusLine(status);
    final service = ref.read(syncServiceProvider);
    return SyncStatusView(
      status: status,
      showRejected: showRejected,
      onSyncNow: service.canSync ? service.syncNow : null,
    );
  }
}

bool _waits(SyncStatus s) =>
    !s.allSent &&
    switch (s.phase) {
      SyncPhase.waitingForNetwork ||
      SyncPhase.waitingForSignIn ||
      SyncPhase.retrying => true,
      SyncPhase.localOnly || SyncPhase.idle || SyncPhase.syncing => false,
    };

class _SyncStatusLine extends StatelessWidget {
  const _SyncStatusLine(this.status);

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final local = status.phase == SyncPhase.localOnly;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        key: const Key('syncStatusLine'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            local || !status.allSent
                ? Icons.smartphone_rounded
                : Icons.cloud_done_rounded,
            color: tokens.inkMuted,
            size: BinaaSizes.icon,
          ),
          const SizedBox(width: BinaaSpacing.sm),
          Expanded(
            child: Text(
              !status.allSent
                  ? l10n.syncStatusPending(status.pending)
                  : local
                  ? l10n.syncStatusLocalOnly
                  : l10n.syncStatusAllSent,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: tokens.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Stateless view of a [SyncStatus] (tests and goldens use it directly).
class SyncStatusView extends StatelessWidget {
  const SyncStatusView({
    super.key,
    required this.status,
    this.onSyncNow,
    this.showRejected = false,
  });

  final SyncStatus status;

  /// Manual send (FR-SY-04); shown while results wait. Null hides it.
  final Future<Object?> Function()? onSyncNow;

  final bool showRejected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final text = Theme.of(context).textTheme;
    final s = status;
    final local = s.phase == SyncPhase.localOnly;
    final sending = s.phase == SyncPhase.syncing && !s.allSent;

    final IconData icon;
    final String headline;
    String? hint;
    if (local) {
      icon = Icons.smartphone_rounded;
      headline = s.allSent
          ? l10n.syncStatusLocalOnly
          : l10n.syncStatusPending(s.pending);
      hint = s.allSent ? null : l10n.syncStatusLocalOnly;
    } else if (s.allSent) {
      icon = Icons.cloud_done_rounded;
      headline = l10n.syncStatusAllSent;
    } else {
      icon = sending ? Icons.cloud_upload_rounded : Icons.smartphone_rounded;
      headline = l10n.syncStatusPending(s.pending);
      hint = switch (s.phase) {
        SyncPhase.syncing => l10n.syncStatusSending,
        SyncPhase.waitingForSignIn => l10n.syncStatusSignIn,
        _ => l10n.syncStatusWillSend,
      };
    }

    final lastSent = s.lastSentAt;
    final String? lastLine = local
        ? null
        : lastSent == null
        ? (s.allSent ? null : l10n.syncStatusNeverSent)
        : l10n.syncStatusLastSent(_formatTime(context, lastSent));

    final canSend =
        onSyncNow != null &&
        !local &&
        !s.allSent &&
        s.phase != SyncPhase.syncing;

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        key: const Key('syncStatusCard'),
        padding: const EdgeInsets.all(BinaaSpacing.md),
        decoration: BoxDecoration(
          color: tokens.surfaceTint,
          borderRadius: BorderRadius.circular(BinaaRadius.lg),
          border: tokens.mode == BinaaThemeMode.highContrast
              ? Border.all(color: tokens.outline, width: tokens.outlineWidth)
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(
                icon,
                key: Key('syncIcon_${icon.codePoint}'),
                color: tokens.primary,
                size: BinaaSpacing.xl,
              ),
            ),
            const SizedBox(width: BinaaSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.syncStatusTitle,
                    style: text.labelLarge?.copyWith(color: tokens.inkMuted),
                  ),
                  const SizedBox(height: BinaaSpacing.xs),
                  Text(
                    headline,
                    key: const Key('syncHeadline'),
                    style: text.titleMedium?.copyWith(
                      color: tokens.ink,
                      fontWeight: BinaaFonts.extraBold,
                    ),
                  ),
                  if (hint != null) ...[
                    const SizedBox(height: BinaaSpacing.xs),
                    Text(
                      hint,
                      key: const Key('syncHint'),
                      style: text.bodyMedium?.copyWith(color: tokens.inkMuted),
                    ),
                  ],
                  if (lastLine != null) ...[
                    const SizedBox(height: BinaaSpacing.xs),
                    Text(
                      lastLine,
                      key: const Key('syncLastSent'),
                      style: text.bodySmall?.copyWith(color: tokens.inkMuted),
                    ),
                  ],
                  if (showRejected && s.rejected > 0) ...[
                    const SizedBox(height: BinaaSpacing.xs),
                    Text(
                      l10n.syncStatusRejected(s.rejected),
                      key: const Key('syncRejected'),
                      style: text.bodySmall?.copyWith(color: tokens.inkMuted),
                    ),
                  ],
                  if (canSend) ...[
                    const SizedBox(height: BinaaSpacing.sm),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        key: const Key('syncNowButton'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(
                            BinaaSizes.minTouchTarget,
                            BinaaSizes.minTouchTarget,
                          ),
                        ),
                        onPressed: () => onSyncNow!(),
                        icon: const Icon(Icons.cloud_upload_rounded),
                        label: Text(l10n.syncNowAction),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Date and time in the app's language, in the device's time zone.
  static String _formatTime(BuildContext context, DateTime utc) {
    final m = MaterialLocalizations.of(context);
    final local = utc.toLocal();
    final time = m.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return '${m.formatShortDate(local)} $time';
  }
}
