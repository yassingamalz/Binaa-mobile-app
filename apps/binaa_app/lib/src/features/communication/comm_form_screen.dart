/// P06 one form (BK-030): fixed question kinds, filled in once per child;
/// afterwards the page shows the answers that were sent.
library;

import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/gradient_button.dart';
import '../common/adult_widgets.dart';
import '../parent/parent_widgets.dart' show formatDate;
import 'comm_models.dart';
import 'comm_repository.dart' show newCommId;
import 'comm_widgets.dart';

class CommFormScreen extends StatelessWidget {
  const CommFormScreen({super.key, required this.formId, required this.onBack});

  final String formId;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final code = Localizations.localeOf(context).languageCode;
    return CommPage(
      key: const Key('commFormScreen'),
      title: l10n.commFormsTitle,
      onBack: onBack,
      // Its notification is read; the form itself stays open.
      readKind: CommReadKind.document,
      unreadIds: (o) => [if (o.form(formId) != null) formId],
      builder: (context, child, o) {
        final form = o.form(formId);
        if (form == null) {
          return (first: [AdultMessage(l10n.commFormsEmpty)], second: const []);
        }
        final blocked = commBlockedText(l10n, o.blocked);
        return (
          first: [
            CommCardTitle(commText(form.title, code)),
            if (form.intro case final intro?) CommBody(commText(intro, code)),
            const SizedBox(height: BinaaSpacing.sm),
            if (form.answers case final answers?)
              ..._sent(l10n, code, form, answers)
            else if (blocked != null)
              AdultMessage(key: const Key('commCannotSend'), blocked)
            else
              _FormFields(
                key: ValueKey('${child.childRef}_$formId'),
                childRef: child.childRef,
                form: form,
              ),
          ],
          second: const [],
        );
      },
    );
  }

  static List<Widget> _sent(
    AppLocalizations l10n,
    String code,
    CommForm form,
    Map<String, Object?> answers,
  ) => [
    AdultMessage(
      key: const Key('commFormSent'),
      l10n.commFormSent(formatDate(form.submittedAt!.toLocal())),
    ),
    for (final q in form.questions)
      AdultCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CommCardTitle(commText(q.text, code)),
            CommBody(formAnswerText(l10n, code, q, answers[q.id])),
          ],
        ),
      ),
  ];
}

/// An answer in words.
String formAnswerText(
  AppLocalizations l10n,
  String languageCode,
  CommQuestion q,
  Object? answer,
) => switch (answer) {
  true => l10n.commYes,
  false => l10n.commNo,
  String() when q.kind == CommQuestionKind.oneChoice => [
    for (final o in q.options)
      if (o.id == answer) commText(o.text, languageCode),
    l10n.commFormNoAnswer,
  ].first,
  String() => answer,
  _ => l10n.commFormNoAnswer,
};

class _FormFields extends ConsumerStatefulWidget {
  const _FormFields({super.key, required this.childRef, required this.form});

  final String childRef;
  final CommForm form;

  @override
  ConsumerState<_FormFields> createState() => _FormFieldsState();
}

class _FormFieldsState extends ConsumerState<_FormFields> {
  final Map<String, Object> _choices = {};
  late final Map<String, TextEditingController> _texts = {
    for (final q in widget.form.questions)
      if (q.kind == CommQuestionKind.shortText) q.id: TextEditingController(),
  };

  /// One id for all tries: a lost answer never counts as "already sent".
  final String _id = newCommId();
  bool _showMissing = false;
  bool _sending = false;

  @override
  void dispose() {
    for (final c in _texts.values) {
      c.dispose();
    }
    super.dispose();
  }

  Object? _answer(CommQuestion q) {
    final text = _texts[q.id]?.text.trim();
    if (text != null) return text.isEmpty ? null : text;
    return _choices[q.id];
  }

  Future<void> _send() async {
    if (_sending) return;
    if (widget.form.questions.any((q) => !q.accepts(_answer(q)))) {
      setState(() => _showMissing = true);
      return;
    }
    _sending = true;
    await runCommAction(
      context,
      ref,
      widget.childRef,
      (r) => r.submitForm(
        widget.childRef,
        id: _id,
        formId: widget.form.id,
        answers: {for (final q in widget.form.questions) q.id: ?_answer(q)},
      ),
      done: AppLocalizations.of(context).commSent,
    );
    _sending = false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final code = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final q in widget.form.questions)
          AdultCard(
            key: Key('commQuestion_${q.id}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CommCardTitle(commText(q.text, code)),
                if (!q.required) CommMeta(l10n.commFormOptional),
                _field(l10n, code, q),
                if (_showMissing && !q.accepts(_answer(q)))
                  AdultMessage(l10n.commFormQuestionMissing, error: true),
              ],
            ),
          ),
        CommMeta(l10n.commFormReaders),
        const SizedBox(height: BinaaSpacing.sm),
        AdultMessage(l10n.commFormOnce),
        if (_showMissing &&
            widget.form.questions.any((q) => !q.accepts(_answer(q))))
          AdultMessage(
            key: const Key('commFormMissing'),
            l10n.commFormMissing,
            error: true,
          ),
        GradientButton(
          key: const Key('commFormSend'),
          label: l10n.commSend,
          icon: Icons.send_rounded,
          centerLabel: true,
          onPressed: _send,
        ),
      ],
    );
  }

  Widget _field(AppLocalizations l10n, String code, CommQuestion q) {
    if (_texts[q.id] case final controller?) {
      return Padding(
        padding: const EdgeInsets.only(top: BinaaSpacing.sm),
        child: CommTextField(
          key: Key('commAnswer_${q.id}'),
          label: l10n.commAnswerLabel,
          controller: controller,
          maxLength: CommLimits.answer,
          onChanged: (_) => setState(() {}),
        ),
      );
    }
    final options = <(Object, String)>[
      if (q.kind == CommQuestionKind.yesNo) ...[
        (true, l10n.commYes),
        (false, l10n.commNo),
      ] else
        for (final o in q.options) (o.id, commText(o.text, code)),
    ];
    return RadioGroup<Object>(
      groupValue: _choices[q.id],
      onChanged: (v) => setState(() => _choices[q.id] = v!),
      child: Column(
        children: [
          for (final (value, label) in options)
            RadioListTile<Object>(
              key: Key('commAnswer_${q.id}_$value'),
              contentPadding: EdgeInsets.zero,
              value: value,
              title: Text(label),
            ),
        ],
      ),
    );
  }
}
