/// P06 messages between the family, the child's specialists and the
/// administration of the center (BK-030, BK-144): text only, newest first.
/// On top, in plain words: not for emergencies, answers in working hours,
/// and who reads and answers.
library;

import 'package:binaa_core_models/binaa_core_models.dart'
    show CommLimits, newCommId;
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/gradient_button.dart';
import '../common/adult_widgets.dart';
import '../parent/parent_widgets.dart';
import 'comm_models.dart';
import 'comm_providers.dart';
import 'comm_widgets.dart';

class CommMessagesScreen extends ConsumerWidget {
  const CommMessagesScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return CommPage(
      key: const Key('commMessagesScreen'),
      title: l10n.commMessages,
      onBack: onBack,
      readKind: CommReadKind.message,
      unreadIds: (o) => [
        for (final m in o.messages)
          if (!m.read) m.id,
      ],
      builder: (context, child, o) => (
        first: [
          AdultMessage(key: const Key('commNotUrgent'), l10n.commNotUrgent),
          if (o.canBeAnswered) _Readers(overview: o),
          if ((commBlockedText(l10n, o.blocked) ??
                  (o.canBeAnswered ? null : l10n.commNobodyAnswers))
              case final reason?)
            AdultMessage(key: const Key('commCannotSend'), reason)
          else
            _Composer(key: ValueKey(child.childRef), childRef: child.childRef),
        ],
        second: [
          ParentSectionTitle(l10n.commConversation),
          if (o.messages.isEmpty) AdultMessage(l10n.commMessagesEmpty),
          for (final m in o.messages) _MessageCard(m),
          AdultLink(
            key: const Key('commRefresh'),
            label: l10n.commRefresh,
            onPressed: () =>
                ref.invalidate(commOverviewProvider(child.childRef)),
          ),
        ],
      ),
    );
  }
}

class _Readers extends StatelessWidget {
  const _Readers({required this.overview});

  final CommOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final comma = Localizations.localeOf(context).languageCode == 'ar'
        ? '، '
        : ', ';
    return AdultCard(
      key: const Key('commReaders'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CommLine(
            icon: Icons.visibility_outlined,
            text: overview.readers.isEmpty
                ? l10n.commReadersOnlyAdmin
                : l10n.commReaders(overview.readers.join(comma)),
          ),
          if (overview.otherGuardians)
            CommLine(
              icon: Icons.people_outline_rounded,
              text: l10n.commReadersGuardian,
            ),
          if (overview.readers.isNotEmpty) CommMeta(l10n.commReadersAdmin),
        ],
      ),
    );
  }
}

class _Composer extends ConsumerStatefulWidget {
  const _Composer({super.key, required this.childRef});

  final String childRef;

  @override
  ConsumerState<_Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<_Composer> {
  final _text = TextEditingController();
  bool _sending = false;

  /// The id of the text on its way: kept while the same text is sent again,
  /// so a lost answer never makes two messages.
  String? _id;
  String? _idText;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    if (_idText != body) {
      _id = newCommId();
      _idText = body;
    }
    setState(() => _sending = true);
    final l10n = AppLocalizations.of(context);
    final sent = await runCommAction(
      context,
      ref,
      widget.childRef,
      (r) => r.sendMessage(widget.childRef, id: _id!, body: body),
      done: l10n.commSent,
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (sent) {
        _text.clear();
        _idText = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CommTextField(
          key: const Key('commMessageField'),
          label: l10n.commMessageLabel,
          controller: _text,
          maxLength: CommLimits.message,
          minLines: 3,
          enabled: !_sending,
        ),
        const SizedBox(height: BinaaSpacing.sm),
        GradientButton(
          key: const Key('commSendButton'),
          label: l10n.commSend,
          icon: Icons.send_rounded,
          centerLabel: true,
          onPressed: _send,
        ),
        const SizedBox(height: BinaaSpacing.md),
      ],
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard(this.message);

  final CommMessage message;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final m = message;
    final sender = m.mine
        ? l10n.commYou
        : m.fromAdministration
        ? l10n.commAdministration
        : m.sender ?? l10n.commOtherGuardian;
    return Padding(
      // Own messages start further in; the name says it too.
      padding: EdgeInsetsDirectional.only(
        start: m.fromStaff ? 0 : BinaaSpacing.lg,
        end: m.fromStaff ? BinaaSpacing.lg : 0,
      ),
      child: AdultCard(
        key: Key('commMessage_${m.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!m.read)
              CommLine(
                icon: Icons.circle_notifications_rounded,
                text: l10n.commNew,
                strong: true,
              ),
            CommCardTitle(sender),
            CommBody(m.body),
            CommMeta(formatDateTime(m.createdAt)),
          ],
        ),
      ),
    );
  }
}
