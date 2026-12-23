/// Building blocks of the communication pages (BK-030): the page frame
/// with loading, error, offline and "cannot send" notices, unread marks,
/// status lines, and the words of fixed values.
library;

import 'dart:async';

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_models.dart' show LinkedChild;
import '../common/adult_widgets.dart';
import '../notifications/notifications_providers.dart';
import '../parent/parent_providers.dart';
import '../parent/parent_widgets.dart';
import 'comm_models.dart';
import 'comm_providers.dart';
import 'comm_repository.dart';

/// The two parts of a page (side by side on wide screens).
typedef CommPageParts = ({List<Widget> first, List<Widget> second});

/// A page about the selected child: reads the overview, marks what it
/// shows as read, and reads everything again when it is left.
class CommPage extends ConsumerStatefulWidget {
  const CommPage({
    super.key,
    required this.title,
    required this.onBack,
    required this.builder,
    this.subtitle,
    this.picture,
    this.readKind,
    this.unreadIds,
  });

  final String title;
  final String? Function(LinkedChild child)? subtitle;
  final AdultPicture? picture;
  final VoidCallback onBack;
  final CommPageParts Function(
    BuildContext context,
    LinkedChild child,
    CommOverview overview,
  )
  builder;

  /// What opening the page marks as read; [unreadIds] picks it.
  final CommReadKind? readKind;
  final List<String> Function(CommOverview overview)? unreadIds;

  @override
  ConsumerState<CommPage> createState() => _CommPageState();
}

class _CommPageState extends ConsumerState<CommPage> {
  final Set<String> _marked = {};
  Future<void> _marking = Future.value();

  void _markRead(CommOverview overview) {
    final kind = widget.readKind;
    if (kind == null || overview.fromCache) return;
    final ids = [
      for (final id in widget.unreadIds!(overview))
        if (_marked.add(id)) id,
    ];
    if (ids.isEmpty) return;
    final repository = ref.read(commRepositoryProvider);
    _marking = _marking.then((_) async {
      try {
        await repository.markRead(overview.childRef, kind, ids);
      } on Object {
        // Read marks are a convenience: they stay "new" until next time.
      }
    });
  }

  void _back() {
    // "New" stays visible while the page is open; the counts of the hub
    // and of P01 are read again after it.
    final container = ProviderScope.containerOf(context, listen: false);
    unawaited(
      _marking.whenComplete(() {
        container
          ..invalidate(commOverviewProvider)
          ..invalidate(guardianNotificationsProvider);
      }),
    );
    widget.onBack();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final child = ref.watch(parentChildProvider);
    var parts = (first: <Widget>[], second: <Widget>[]);
    if (child == null) {
      parts = (first: [AdultMessage(l10n.commNoChild)], second: []);
    } else {
      switch (ref.watch(commOverviewProvider(child.childRef))) {
        case AsyncData(:final value):
          _markRead(value);
          final built = widget.builder(context, child, value);
          parts = (
            first: [
              if (value.fromCache)
                AdultMessage(
                  key: const Key('commOffline'),
                  l10n.commOfflineCached,
                ),
              ...built.first,
            ],
            second: built.second,
          );
        case AsyncError():
          parts = (
            first: [
              ParentLoadError(
                onRetry: () =>
                    ref.invalidate(commOverviewProvider(child.childRef)),
              ),
            ],
            second: [],
          );
        default:
          parts = (first: [const ParentLoading()], second: []);
      }
    }
    return AdultPage.twoColumns(
      title: widget.title,
      subtitle: child == null ? null : widget.subtitle?.call(child),
      picture: widget.picture,
      onBack: _back,
      first: parts.first,
      second: parts.second,
    );
  }
}

/// Runs a sending [action]; shows [done], or why it was not sent. True when
/// it was sent. The content is read again either way when it changed.
Future<bool> runCommAction(
  BuildContext context,
  WidgetRef ref,
  String childRef,
  Future<void> Function(CommRepository repository) action, {
  required String done,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final container = ProviderScope.containerOf(context, listen: false);
  void show(String text) => messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
  try {
    await action(container.read(commRepositoryProvider));
    container.invalidate(commOverviewProvider(childRef));
    show(done);
    return true;
  } on CommException catch (e) {
    show(switch (e.failure) {
      CommFailure.offline => l10n.commErrorOffline,
      CommFailure.consent => l10n.commBlockedConsent,
      CommFailure.nobodyAnswers => l10n.commNobodyAnswers,
      CommFailure.changed => l10n.commErrorChanged,
      CommFailure.notAllowed || CommFailure.server => l10n.commErrorSend,
    });
    if (e.failure == CommFailure.changed || e.failure == CommFailure.consent) {
      container.invalidate(commOverviewProvider(childRef));
    }
    return false;
  }
}

/// Why nothing can be sent, or null.
String? commBlockedText(AppLocalizations l10n, CommBlocked? blocked) =>
    switch (blocked) {
      CommBlocked.consent => l10n.commBlockedConsent,
      CommBlocked.inactive => l10n.commBlockedInactive,
      null => null,
    };

/// A line with an icon: status, place, "new" (never by colour alone).
class CommLine extends StatelessWidget {
  const CommLine({
    super.key,
    required this.icon,
    required this.text,
    this.strong = false,
  });

  final IconData icon;
  final String text;

  /// Bold in the main colour (new, waiting).
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: BinaaSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: BinaaSizes.icon, color: tokens.primaryDark),
          const SizedBox(width: BinaaSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: strong ? tokens.primaryDark : tokens.ink,
                fontWeight: strong ? FontWeight.w700 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The direction of a text people wrote: a family may read Arabic in the
/// English app and the other way round. It keeps the side of the page.
TextDirection _directionOf(BuildContext context, String text) {
  for (final c in text.runes) {
    if (c >= 0x0600 && c <= 0x06FF) return TextDirection.rtl;
    if ((c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A)) {
      return TextDirection.ltr;
    }
  }
  return Directionality.of(context);
}

TextAlign _sideOf(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
    ? TextAlign.right
    : TextAlign.left;

/// Title of a card.
class CommCardTitle extends StatelessWidget {
  const CommCardTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: BinaaSpacing.xs),
    child: Text(
      text,
      textDirection: _directionOf(context, text),
      textAlign: _sideOf(context),
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: BinaaTokens.of(context).ink,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// Small muted text (date, size).
class CommMeta extends StatelessWidget {
  const CommMeta(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: BinaaTokens.of(context).inkMuted),
  );
}

/// Body text of a card.
class CommBody extends StatelessWidget {
  const CommBody(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: BinaaSpacing.xs),
    child: Text(
      text,
      textDirection: _directionOf(context, text),
      textAlign: _sideOf(context),
      style: Theme.of(context).textTheme.bodyLarge
          ?.copyWith(color: BinaaTokens.of(context).ink),
    ),
  );
}

/// A text field for a few sentences. The counter appears near the limit.
class CommTextField extends StatelessWidget {
  const CommTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.maxLength,
    this.minLines = 2,
    this.enabled = true,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final int maxLength;
  final int minLines;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    enabled: enabled,
    minLines: minLines,
    maxLines: 10,
    maxLength: maxLength,
    onChanged: onChanged,
    textCapitalization: TextCapitalization.sentences,
    buildCounter:
        (context, {required currentLength, required isFocused, maxLength}) =>
            currentLength * 5 > maxLength! * 4
            ? Text('$currentLength / $maxLength')
            : null,
    decoration: InputDecoration(
      labelText: label,
      alignLabelWithHint: true,
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(BinaaRadius.md)),
      ),
    ),
  );
}

String appointmentPlaceText(AppLocalizations l10n, AppointmentPlace p) =>
    switch (p) {
      AppointmentPlace.center => l10n.commPlaceCenter,
      AppointmentPlace.phone => l10n.commPlacePhone,
      AppointmentPlace.video => l10n.commPlaceVideo,
    };

String appointmentPurposeText(AppLocalizations l10n, AppointmentPurpose p) =>
    switch (p) {
      AppointmentPurpose.session => l10n.commPurposeSession,
      AppointmentPurpose.followUp => l10n.commPurposeFollowUp,
      AppointmentPurpose.assessment => l10n.commPurposeAssessment,
      AppointmentPurpose.parentMeeting => l10n.commPurposeParentMeeting,
      AppointmentPurpose.other => l10n.commPurposeOther,
    };

String changeReasonText(AppLocalizations l10n, AppointmentChangeReason r) =>
    switch (r) {
      AppointmentChangeReason.otherDay => l10n.commReasonOtherDay,
      AppointmentChangeReason.otherTime => l10n.commReasonOtherTime,
      AppointmentChangeReason.otherPlace => l10n.commReasonOtherPlace,
      AppointmentChangeReason.notNeeded => l10n.commReasonNotNeeded,
    };
