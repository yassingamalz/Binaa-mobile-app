/// P06 appointments (BK-030): the center proposes; the parent confirms or
/// asks for another time with a fixed reason and an optional short note.
library;

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/gradient_button.dart';
import '../../data/local_results.dart' show clockProvider;
import '../common/adult_widgets.dart';
import '../parent/parent_widgets.dart';
import 'comm_models.dart';
import 'comm_widgets.dart';

class CommAppointmentsScreen extends ConsumerWidget {
  const CommAppointmentsScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    return CommPage(
      key: const Key('commAppointmentsScreen'),
      title: l10n.commAppointments,
      onBack: onBack,
      // Appointments keep their status; only their notifications are read.
      readKind: CommReadKind.appointment,
      unreadIds: (o) => [
        for (final a in o.appointments)
          if (a.startsAt.isAfter(now)) a.id,
      ],
      builder: (context, child, o) {
        final upcoming = [
          for (final a in o.appointments)
            if (a.isUpcoming(now)) a,
        ];
        final past = [
          for (final a in o.appointments.reversed)
            if (!a.isUpcoming(now)) a,
        ];
        return (
          first: [
            if (commBlockedText(l10n, o.blocked) case final reason?)
              AdultMessage(key: const Key('commCannotSend'), reason),
            ParentSectionTitle(l10n.commUpcoming),
            if (upcoming.isEmpty) AdultMessage(l10n.commUpcomingEmpty),
            for (final a in upcoming)
              _AppointmentCard(
                key: ValueKey('commAppointment_${a.id}_${a.version}'),
                childRef: child.childRef,
                appointment: a,
                canAnswer: o.blocked == null,
              ),
          ],
          second: [
            if (past.isNotEmpty) ...[
              ParentSectionTitle(l10n.commPast),
              for (final a in past)
                _AppointmentCard(
                  key: ValueKey('commAppointment_${a.id}_${a.version}'),
                  childRef: child.childRef,
                  appointment: a,
                  past: true,
                ),
            ],
          ],
        );
      },
    );
  }
}

class _AppointmentCard extends ConsumerStatefulWidget {
  const _AppointmentCard({
    super.key,
    required this.childRef,
    required this.appointment,
    this.canAnswer = false,
    this.past = false,
  });

  final String childRef;
  final CommAppointment appointment;
  final bool canAnswer;
  final bool past;

  @override
  ConsumerState<_AppointmentCard> createState() => _AppointmentCardState();
}

class _AppointmentCardState extends ConsumerState<_AppointmentCard> {
  final _note = TextEditingController();
  bool _asking = false;
  bool _sending = false;
  AppointmentChangeReason _reason = AppointmentChangeReason.otherDay;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _answer({AppointmentChangeReason? reason}) async {
    if (_sending) return;
    _sending = true;
    final note = _note.text.trim();
    await runCommAction(
      context,
      ref,
      widget.childRef,
      (r) => r.answerAppointment(
        widget.childRef,
        widget.appointment,
        reason: reason,
        note: reason == null || note.isEmpty ? null : note,
      ),
      done: AppLocalizations.of(context).commSent,
    );
    _sending = false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final a = widget.appointment;
    final local = a.startsAt.toLocal();
    final (icon, status) = switch (a.status) {
      AppointmentStatus.cancelled => (
        Icons.event_busy_rounded,
        l10n.commStatusCancelled,
      ),
      _ when widget.past => (Icons.history_rounded, l10n.commStatusPast),
      AppointmentStatus.proposed => (
        Icons.help_outline_rounded,
        l10n.commStatusProposed,
      ),
      AppointmentStatus.confirmed => (
        Icons.event_available_rounded,
        l10n.commStatusConfirmed,
      ),
      AppointmentStatus.changeRequested => (
        Icons.update_rounded,
        l10n.commStatusChange,
      ),
    };
    final reason = a.changeReason;
    return AdultCard(
      key: Key('commAppointmentCard_${a.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CommLine(icon: icon, text: status, strong: !widget.past),
          CommCardTitle(
            '${weekdayName(context, local)} ${formatDateTime(a.startsAt)}',
          ),
          CommBody(
            [
              appointmentPurposeText(l10n, a.purpose),
              appointmentPlaceText(l10n, a.place),
              l10n.commMinutes(a.durationMin),
            ].join(' · '),
          ),
          if (a.note case final note?) CommBody(note),
          if (a.status == AppointmentStatus.changeRequested && reason != null)
            CommMeta(
              [changeReasonText(l10n, reason), ?a.changeNote].join(' · '),
            ),
          if (widget.canAnswer) ...[
            const SizedBox(height: BinaaSpacing.sm),
            if (_asking)
              ..._requestForm(l10n)
            else ...[
              if (a.status == AppointmentStatus.proposed)
                GradientButton(
                  key: Key('commConfirm_${a.id}'),
                  label: l10n.commConfirm,
                  centerLabel: true,
                  onPressed: _answer,
                ),
              if (a.status != AppointmentStatus.changeRequested)
                AdultLink(
                  key: Key('commAskChange_${a.id}'),
                  label: l10n.commAskChange,
                  onPressed: () => setState(() => _asking = true),
                ),
            ],
          ],
        ],
      ),
    );
  }

  List<Widget> _requestForm(AppLocalizations l10n) => [
    CommCardTitle(l10n.commChangeWhy),
    RadioGroup<AppointmentChangeReason>(
      groupValue: _reason,
      onChanged: (v) => setState(() => _reason = v!),
      child: Column(
        children: [
          for (final r in AppointmentChangeReason.values)
            RadioListTile<AppointmentChangeReason>(
              key: Key('commReason_${r.name}'),
              contentPadding: EdgeInsets.zero,
              value: r,
              title: Text(changeReasonText(l10n, r)),
            ),
        ],
      ),
    ),
    const SizedBox(height: BinaaSpacing.sm),
    CommTextField(
      key: const Key('commChangeNote'),
      label: l10n.commNoteOptional,
      controller: _note,
      maxLength: CommLimits.note,
    ),
    const SizedBox(height: BinaaSpacing.sm),
    GradientButton(
      key: const Key('commSendRequest'),
      label: l10n.commSendRequest,
      centerLabel: true,
      onPressed: () => _answer(reason: _reason),
    ),
    AdultLink(
      label: l10n.commCancel,
      onPressed: () => setState(() => _asking = false),
    ),
  ];
}
