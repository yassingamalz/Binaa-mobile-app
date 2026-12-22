import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../backend/models.dart';
import '../platform/browser.dart';
import '../screens/child_profile_screen.dart' show PurposeForm;
import 'common.dart';

/// Dialogs and words of W12 (BK-030). A dialog closes with true when it
/// saved something; an error is shown and it stays open.

/// Chooses a file with the browser; tests replace it.
@visibleForTesting
Future<PickedFile?> Function() contactFilePicker = _pickFile;

Future<PickedFile?> _pickFile() async {
  final f = await pickBrowserFile(
    CommLimits.fileTypes.values.toSet().join(','),
    CommLimits.fileBytes,
  );
  return f == null
      ? null
      : PickedFile(
          name: f.name,
          mimeType: f.type,
          bytes: f.bytes ?? Uint8List(0),
          size: f.size,
        );
}

String appointmentPlaceLabel(AppLocalizations l, AppointmentPlace p) =>
    switch (p) {
      AppointmentPlace.center => l.commPlaceCenter,
      AppointmentPlace.phone => l.commPlacePhone,
      AppointmentPlace.video => l.commPlaceVideo,
    };

String appointmentPurposeLabel(AppLocalizations l, AppointmentPurpose p) =>
    switch (p) {
      AppointmentPurpose.session => l.commPurposeSession,
      AppointmentPurpose.followUp => l.commPurposeFollowUp,
      AppointmentPurpose.assessment => l.commPurposeAssessment,
      AppointmentPurpose.parentMeeting => l.commPurposeParentMeeting,
      AppointmentPurpose.other => l.commPurposeOther,
    };

String changeReasonLabel(AppLocalizations l, AppointmentChangeReason r) =>
    switch (r) {
      AppointmentChangeReason.otherDay => l.commReasonOtherDay,
      AppointmentChangeReason.otherTime => l.commReasonOtherTime,
      AppointmentChangeReason.otherPlace => l.commReasonOtherPlace,
      AppointmentChangeReason.notNeeded => l.commReasonNotNeeded,
    };

String questionKindLabel(AppLocalizations l, CommQuestionKind k) => switch (k) {
  CommQuestionKind.yesNo => l.commStaffKindYesNo,
  CommQuestionKind.oneChoice => l.commStaffKindChoice,
  CommQuestionKind.shortText => l.commStaffKindText,
};

/// "PDF file · 1.2 MB"; the parts keep their places in Arabic.
String fileLabel(AppLocalizations l, String mimeType, int bytes) {
  final size = bytes < 1000000
      ? l.commSizeKb('${(bytes / 1000).ceil()}')
      : l.commSizeMb((bytes / 1000000).toStringAsFixed(1));
  final type = mimeType == 'application/pdf' ? l.commFilePdf : l.commFileImage;
  return '\u2068$type\u2069 · \u2068$size\u2069';
}

/// The direction of a text people wrote: Arabic also reads right in the
/// English dashboard and the other way round. Used with [pageSide].
TextDirection directionOf(BuildContext context, String text) {
  for (final c in text.runes) {
    if (c >= 0x0600 && c <= 0x06FF) return TextDirection.rtl;
    if ((c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A)) {
      return TextDirection.ltr;
    }
  }
  return Directionality.of(context);
}

/// The side where lines of the page start.
TextAlign pageSide(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
    ? TextAlign.right
    : TextAlign.left;

/// A calm explanation.
class ContactNotice extends StatelessWidget {
  const ContactNotice(this.text, {super.key, this.icon = Icons.info_outline});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(BinaaSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.surfaceTint,
        borderRadius: const BorderRadius.all(Radius.circular(BinaaRadius.sm)),
      ),
      child: Row(
        children: [
          Icon(icon, color: tokens.primary),
          const SizedBox(width: BinaaSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: tokens.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Frame of the dialogs: title, scrolling fields, cancel and save.
class _Frame extends StatefulWidget {
  const _Frame({
    required this.title,
    required this.saveLabel,
    required this.fields,
    required this.onSave,
  });

  final String title;
  final String saveLabel;
  final List<Widget> fields;

  /// Null while something required is missing.
  final Future<void> Function()? onSave;

  @override
  State<_Frame> createState() => _FrameState();
}

class _FrameState extends State<_Frame> {
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final done = await runAction(context, widget.onSave!);
    if (!mounted) return;
    if (done) {
      Navigator.pop(context, true);
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          // Room for the floating label of the first field.
          padding: const EdgeInsets.only(top: BinaaSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final f in widget.fields) ...[
                f,
                const SizedBox(height: BinaaSpacing.sm),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(l.dashCancel),
        ),
        FilledButton(
          key: const Key('contactSave'),
          onPressed: _saving || widget.onSave == null ? null : _save,
          child: Text(widget.saveLabel),
        ),
      ],
    );
  }
}

/// A text in Arabic and English; one of them is enough.
class _Pair {
  _Pair([LocalizedText? text])
    : ar = TextEditingController(text: text?[ContentLocale.ar] ?? ''),
      en = TextEditingController(text: text?[ContentLocale.en] ?? '');

  final TextEditingController ar;
  final TextEditingController en;

  LocalizedText? get value => commTextFrom(ar: ar.text, en: en.text);

  void dispose() {
    ar.dispose();
    en.dispose();
  }

  List<Widget> fields({
    required String key,
    required String arLabel,
    required String enLabel,
    required int max,
    required VoidCallback onChanged,
    int lines = 1,
  }) => [
    for (final (code, label, controller, direction) in [
      ('ar', arLabel, ar, TextDirection.rtl),
      ('en', enLabel, en, TextDirection.ltr),
    ])
      TextField(
        key: Key('${key}_$code'),
        controller: controller,
        textDirection: direction,
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines * 3,
        maxLength: max,
        buildCounter:
            (
              _, {
              required currentLength,
              required isFocused,
              required maxLength,
            }) => currentLength * 5 > maxLength! * 4
            ? Text('$currentLength / $maxLength')
            : null,
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => onChanged(),
      ),
  ];
}

Widget _dropdown<T>({
  required String key,
  required String label,
  required T? value,
  required List<(T, String)> items,
  required ValueChanged<T?>? onChanged,
}) => DropdownButtonFormField<T>(
  key: Key(key),
  initialValue: value,
  isExpanded: true,
  decoration: InputDecoration(labelText: label),
  items: [
    for (final (v, text) in items)
      DropdownMenuItem(value: v, child: Text(text)),
  ],
  onChanged: onChanged,
);

/// One family or all of them; only children with consent.
class _Audience extends StatelessWidget {
  const _Audience({
    required this.children,
    required this.value,
    required this.onChanged,
    this.all = false,
  });

  /// Value of "all families".
  static const everyone = '';

  final List<CommChild> children;
  final bool all;
  final String? value;
  final ValueChanged<String?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _dropdown<String>(
          key: 'contactAudience',
          label: all ? l.commStaffAudience : l.commStaffChild,
          value: value,
          items: [
            if (all) (everyone, l.commStaffAllFamilies),
            for (final c in children)
              if (c.open || c.id == value) (c.id, c.name),
          ],
          onChanged: onChanged,
        ),
        const SizedBox(height: BinaaSpacing.xs),
        Text(
          l.commStaffOnlyConsent,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: BinaaTokens.of(context).inkMuted),
        ),
      ],
    );
  }
}

// --- announcement -----------------------------------------------------------

class AnnouncementDialog extends StatefulWidget {
  const AnnouncementDialog({
    super.key,
    required this.backend,
    required this.isAdmin,
    required this.children,
    this.editing,
  });

  final DashboardBackend backend;
  final bool isAdmin;
  final List<CommChild> children;
  final StaffAnnouncement? editing;

  @override
  State<AnnouncementDialog> createState() => _AnnouncementDialogState();
}

class _AnnouncementDialogState extends State<AnnouncementDialog> {
  late final _title = _Pair(widget.editing?.title);
  late final _body = _Pair(widget.editing?.body);
  late final Set<String> _chosen = {...?widget.editing?.childIds};
  late bool _all = widget.isAdmin && _chosen.isEmpty;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final title = _title.value;
    final body = _body.value;
    void changed() => setState(() {});
    return _Frame(
      title: widget.editing == null
          ? l.commStaffNewAnnouncement
          : l.commStaffEditAnnouncement,
      saveLabel: l.commStaffSaveDraft,
      onSave: title == null || body == null || (!_all && _chosen.isEmpty)
          ? null
          : () => widget.backend.saveAnnouncement(
              id: widget.editing?.id,
              title: title,
              body: body,
              childIds: _all ? const [] : _chosen.toList(),
            ),
      fields: [
        ContactNotice(l.commStaffOneLanguage),
        ..._title.fields(
          key: 'title',
          arLabel: l.commStaffTitleAr,
          enLabel: l.commStaffTitleEn,
          max: CommLimits.title,
          onChanged: changed,
        ),
        ..._body.fields(
          key: 'body',
          arLabel: l.commStaffTextAr,
          enLabel: l.commStaffTextEn,
          max: CommLimits.announcement,
          onChanged: changed,
          lines: 3,
        ),
        Text(
          l.commStaffAudience,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (widget.isAdmin)
          RadioGroup<bool>(
            groupValue: _all,
            onChanged: (v) => setState(() => _all = v!),
            child: Column(
              children: [
                RadioListTile<bool>(
                  key: const Key('audienceAll'),
                  value: true,
                  title: Text(l.commStaffAllFamilies),
                ),
                RadioListTile<bool>(
                  key: const Key('audienceChosen'),
                  value: false,
                  title: Text(l.commStaffChosenFamilies),
                ),
              ],
            ),
          ),
        if (!_all)
          for (final c in widget.children)
            CheckboxListTile(
              key: Key('audience_${c.id}'),
              value: _chosen.contains(c.id),
              title: Text(c.name),
              onChanged: (v) =>
                  setState(() => v! ? _chosen.add(c.id) : _chosen.remove(c.id)),
            ),
      ],
    );
  }
}

// --- appointment ------------------------------------------------------------

class AppointmentDialog extends StatefulWidget {
  const AppointmentDialog({
    super.key,
    required this.backend,
    required this.now,
    required this.children,
    this.replacing,
  });

  final DashboardBackend backend;
  final DateTime now;
  final List<CommChild> children;
  final StaffAppointment? replacing;

  @override
  State<AppointmentDialog> createState() => _AppointmentDialogState();
}

class _AppointmentDialogState extends State<AppointmentDialog> {
  static const _durations = [15, 20, 30, 45, 60, 90, 120];

  late String? _child = widget.replacing?.childId;
  late DateTime _start = _firstStart();
  late int _duration = widget.replacing?.appointment.durationMin ?? 30;
  late AppointmentPlace _place =
      widget.replacing?.appointment.place ?? AppointmentPlace.center;
  late AppointmentPurpose _purpose =
      widget.replacing?.appointment.purpose ?? AppointmentPurpose.session;
  late final _note = TextEditingController(
    text: widget.replacing?.appointment.note,
  );

  /// The time that is being changed, or tomorrow at ten.
  DateTime _firstStart() {
    if (widget.replacing case final r?) return r.appointment.startsAt.toLocal();
    final now = widget.now.toLocal();
    return DateTime(now.year, now.month, now.day + 1, 10);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = widget.now.toLocal();
    final d = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year, now.month, now.day + 364),
    );
    if (d == null || !mounted) return;
    setState(
      () =>
          _start = DateTime(d.year, d.month, d.day, _start.hour, _start.minute),
    );
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_start),
    );
    if (t == null || !mounted) return;
    setState(
      () => _start = DateTime(
        _start.year,
        _start.month,
        _start.day,
        t.hour,
        t.minute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final child = _child;
    final past = !_start.isAfter(widget.now);
    final note = _note.text.trim();
    String two(int n) => n.toString().padLeft(2, '0');
    Widget pick(String key, String label, String value, VoidCallback onTap) =>
        OutlinedButton(
          key: Key(key),
          onPressed: onTap,
          child: Text('$label: \u2068$value\u2069'),
        );
    return _Frame(
      title: widget.replacing == null
          ? l.commStaffNewAppointment
          : l.commStaffNewTime,
      saveLabel: l.commStaffPropose,
      onSave: child == null || past
          ? null
          : () => widget.backend.proposeAppointment(
              child,
              replacing: widget.replacing?.appointment,
              startsAt: _start.toUtc(),
              durationMin: _duration,
              place: _place,
              purpose: _purpose,
              note: note.isEmpty ? null : note,
            ),
      fields: [
        _Audience(
          children: widget.children,
          value: child,
          onChanged: widget.replacing != null
              ? null
              : (v) => setState(() => _child = v),
        ),
        Wrap(
          spacing: BinaaSpacing.sm,
          runSpacing: BinaaSpacing.sm,
          children: [
            pick(
              'appointmentDate',
              l.commStaffDate,
              formatDay(context, _start),
              _pickDate,
            ),
            pick(
              'appointmentTime',
              l.commStaffTime,
              '${two(_start.hour)}:${two(_start.minute)}',
              _pickTime,
            ),
          ],
        ),
        if (past) ContactNotice(l.commStaffPastTime),
        _dropdown<int>(
          key: 'appointmentDuration',
          label: l.commStaffDuration,
          value: _duration,
          items: [
            for (final d in {..._durations, _duration}.toList()..sort())
              (d, l.commMinutes(d)),
          ],
          onChanged: (v) => setState(() => _duration = v!),
        ),
        _dropdown<AppointmentPlace>(
          key: 'appointmentPlace',
          label: l.commStaffPlace,
          value: _place,
          items: [
            for (final p in AppointmentPlace.values)
              (p, appointmentPlaceLabel(l, p)),
          ],
          onChanged: (v) => setState(() => _place = v!),
        ),
        _dropdown<AppointmentPurpose>(
          key: 'appointmentPurpose',
          label: l.commStaffPurpose,
          value: _purpose,
          items: [
            for (final p in AppointmentPurpose.values)
              (p, appointmentPurposeLabel(l, p)),
          ],
          onChanged: (v) => setState(() => _purpose = v!),
        ),
        TextField(
          key: const Key('appointmentNote'),
          controller: _note,
          maxLength: CommLimits.note,
          decoration: InputDecoration(labelText: l.commNoteOptional),
        ),
      ],
    );
  }
}

// --- document ---------------------------------------------------------------

class DocumentDialog extends StatefulWidget {
  const DocumentDialog({
    super.key,
    required this.backend,
    required this.isAdmin,
    required this.children,
  });

  final DashboardBackend backend;
  final bool isAdmin;
  final List<CommChild> children;

  @override
  State<DocumentDialog> createState() => _DocumentDialogState();
}

class _DocumentDialogState extends State<DocumentDialog> {
  final _title = _Pair();
  String? _child;
  PickedFile? _file;
  String? _problem;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final l = AppLocalizations.of(context);
    if (!canPickFile && identical(contactFilePicker, _pickFile)) {
      setState(() => _problem = l.commStaffFileBrowser);
      return;
    }
    final f = await contactFilePicker();
    if (f == null || !mounted) return;
    setState(() {
      _problem = !f.typeAllowed
          ? l.commStaffFileType
          : f.size > CommLimits.fileBytes
          ? l.commStaffFileSize
          : !f.sizeAllowed
          ? l.commStaffUploadFailed
          : null;
      _file = _problem == null ? f : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final title = _title.value;
    final file = _file;
    final child = _child;
    return _Frame(
      title: l.commStaffShareDocument,
      saveLabel: l.commStaffShare,
      onSave: title == null || file == null || child == null
          ? null
          : () => widget.backend.shareDocument(
              childId: child == _Audience.everyone ? null : child,
              title: title,
              file: file,
            ),
      fields: [
        ContactNotice(l.commStaffOneLanguage),
        ..._title.fields(
          key: 'title',
          arLabel: l.commStaffTitleAr,
          enLabel: l.commStaffTitleEn,
          max: CommLimits.title,
          onChanged: () => setState(() {}),
        ),
        _Audience(
          children: widget.children,
          all: widget.isAdmin,
          value: child,
          onChanged: (v) => setState(() => _child = v),
        ),
        Text(l.commStaffFileHint),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            key: const Key('chooseFile'),
            onPressed: _pick,
            icon: const Icon(Icons.attach_file),
            label: Text(l.commStaffChooseFile),
          ),
        ),
        if (_problem case final p?)
          ContactNotice(
            p,
            key: const Key('fileProblem'),
            icon: Icons.error_outline,
          ),
        if (file != null)
          Text(
            '\u2068${file.name}\u2069 · '
            '${fileLabel(l, file.mimeType, file.size)}',
            key: const Key('chosenFile'),
          ),
      ],
    );
  }
}

// --- form -------------------------------------------------------------------

class _Question {
  _Question(this.id, [CommQuestion? q])
    : text = _Pair(q?.text),
      kind = q?.kind ?? CommQuestionKind.yesNo,
      required = q?.required ?? true,
      options = [
        for (final o in q?.options ?? const <CommOption>[])
          (o.id, _Pair(o.text)),
      ];

  final String id;
  final _Pair text;
  CommQuestionKind kind;
  bool required;
  final List<(String, _Pair)> options;

  /// The next free id "o1", "o2" …
  void addOption() {
    var n = 1;
    while (options.any((o) => o.$1 == 'o$n')) {
      n++;
    }
    options.add(('o$n', _Pair()));
  }

  void dispose() {
    text.dispose();
    for (final o in options) {
      o.$2.dispose();
    }
  }

  /// Null while a text is missing.
  CommQuestion? get value {
    final t = text.value;
    if (t == null) return null;
    final list = <CommOption>[];
    if (kind == CommQuestionKind.oneChoice) {
      for (final (id, pair) in options) {
        final o = pair.value;
        if (o == null) return null;
        list.add(CommOption(id: id, text: o));
      }
      if (list.length < CommLimits.minOptions) return null;
    }
    return CommQuestion(
      id: id,
      kind: kind,
      text: t,
      required: required,
      options: list,
    );
  }
}

class FormDialog extends StatefulWidget {
  const FormDialog({
    super.key,
    required this.backend,
    required this.isAdmin,
    required this.children,
    this.editing,
  });

  final DashboardBackend backend;
  final bool isAdmin;
  final List<CommChild> children;
  final StaffForm? editing;

  @override
  State<FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<FormDialog> {
  late final _title = _Pair(widget.editing?.title);
  late final _intro = _Pair(widget.editing?.intro);
  late String? _child = widget.editing == null
      ? null
      : widget.editing!.childId ?? _Audience.everyone;
  late final List<_Question> _questions = [
    for (final q in widget.editing?.questions ?? const <CommQuestion>[])
      _Question(q.id, q),
    if (widget.editing == null) _Question('q1'),
  ];

  /// Removed fields, disposed with the dialog (they may still be building).
  final List<_Question> _removed = [];

  @override
  void dispose() {
    _title.dispose();
    _intro.dispose();
    for (final q in [..._questions, ..._removed]) {
      q.dispose();
    }
    super.dispose();
  }

  void _addQuestion() => setState(() {
    var n = 1;
    while (_questions.any((q) => q.id == 'q$n')) {
      n++;
    }
    _questions.add(_Question('q$n'));
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    void changed() => setState(() {});
    final title = _title.value;
    final questions = [for (final q in _questions) ?q.value];
    final complete =
        title != null &&
        questions.isNotEmpty &&
        questions.length == _questions.length;
    final child = _child;
    return _Frame(
      title: widget.editing == null ? l.commStaffNewForm : l.commStaffEditForm,
      saveLabel: l.commStaffSaveDraft,
      onSave: !complete || child == null
          ? null
          : () => widget.backend.saveForm(
              id: widget.editing?.id,
              childId: child == _Audience.everyone ? null : child,
              title: title,
              intro: _intro.value,
              questions: questions,
            ),
      fields: [
        ContactNotice(l.commStaffFormPrivacy, icon: Icons.privacy_tip_outlined),
        Text(l.commStaffOneLanguage),
        ..._title.fields(
          key: 'title',
          arLabel: l.commStaffTitleAr,
          enLabel: l.commStaffTitleEn,
          max: CommLimits.title,
          onChanged: changed,
        ),
        ..._intro.fields(
          key: 'intro',
          arLabel: l.commStaffIntroAr,
          enLabel: l.commStaffIntroEn,
          max: CommLimits.formIntro,
          onChanged: changed,
          lines: 2,
        ),
        _Audience(
          children: widget.children,
          all: widget.isAdmin,
          value: child,
          onChanged: (v) => setState(() => _child = v),
        ),
        for (final (i, q) in _questions.indexed)
          KeyedSubtree(key: ObjectKey(q), child: _question(l, i, q, changed)),
        if (_questions.length < CommLimits.questions)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: const Key('addQuestion'),
              onPressed: _addQuestion,
              icon: const Icon(Icons.add),
              label: Text(l.commStaffAddQuestion),
            ),
          ),
        if (!complete) Text(l.commStaffFormIncomplete),
      ],
    );
  }

  Widget _question(
    AppLocalizations l,
    int i,
    _Question q,
    VoidCallback changed,
  ) => SectionCard(
    title: l.commStaffQuestion(i + 1),
    trailing: _questions.length < 2
        ? null
        : TextButton(
            key: Key('removeQuestion_${q.id}'),
            onPressed: () => setState(() {
              _questions.remove(q);
              _removed.add(q);
            }),
            child: Text(l.commStaffRemove),
          ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...q.text.fields(
          key: 'question_${q.id}',
          arLabel: l.commStaffQuestionAr,
          enLabel: l.commStaffQuestionEn,
          max: CommLimits.question,
          onChanged: changed,
        ),
        const SizedBox(height: BinaaSpacing.sm),
        _dropdown<CommQuestionKind>(
          key: 'kind_${q.id}',
          label: l.commStaffQuestionKind,
          value: q.kind,
          items: [
            for (final k in CommQuestionKind.values)
              (k, questionKindLabel(l, k)),
          ],
          onChanged: (k) => setState(() {
            q.kind = k!;
            while (k == CommQuestionKind.oneChoice &&
                q.options.length < CommLimits.minOptions) {
              q.addOption();
            }
          }),
        ),
        SwitchListTile(
          key: Key('required_${q.id}'),
          contentPadding: EdgeInsets.zero,
          value: q.required,
          title: Text(l.commStaffRequired),
          onChanged: (v) => setState(() => q.required = v),
        ),
        if (q.kind == CommQuestionKind.oneChoice) ...[
          for (final (n, (id, pair)) in q.options.indexed)
            ...pair.fields(
              key: 'option_${q.id}_$id',
              arLabel: l.commStaffChoiceAr(n + 1),
              enLabel: l.commStaffChoiceEn(n + 1),
              max: CommLimits.option,
              onChanged: changed,
            ),
          const SizedBox(height: BinaaSpacing.sm),
          Wrap(
            spacing: BinaaSpacing.sm,
            children: [
              if (q.options.length < CommLimits.maxOptions)
                TextButton(
                  key: Key('addOption_${q.id}'),
                  onPressed: () => setState(q.addOption),
                  child: Text(l.commStaffAddChoice),
                ),
              if (q.options.length > CommLimits.minOptions)
                TextButton(
                  key: Key('removeOption_${q.id}'),
                  onPressed: () => setState(() {
                    _removed.add(
                      _Question('')..options.add(q.options.removeLast()),
                    );
                  }),
                  child: Text(l.commStaffRemove),
                ),
            ],
          ),
        ],
      ],
    ),
  );
}

// --- answers ----------------------------------------------------------------

/// The answers of the families, one card per child.
class FormAnswersDialog extends StatefulWidget {
  const FormAnswersDialog({
    super.key,
    required this.backend,
    required this.form,
    required this.needsPurpose,
  });

  final DashboardBackend backend;
  final StaffForm form;

  /// An admin says why first (D41).
  final bool needsPurpose;

  @override
  State<FormAnswersDialog> createState() => _FormAnswersDialogState();
}

class _FormAnswersDialogState extends State<FormAnswersDialog> {
  AccessPurpose? _purpose;
  late Future<List<StaffFormAnswers>>? _answers = widget.needsPurpose
      ? null
      : _load();

  Future<List<StaffFormAnswers>> _load() =>
      widget.backend.formAnswers(widget.form.id, purpose: _purpose);

  static String _words(
    AppLocalizations l,
    String code,
    CommQuestion q,
    Object? answer,
  ) => switch (answer) {
    true => l.commYes,
    false => l.commNo,
    String() when q.kind == CommQuestionKind.oneChoice => [
      for (final o in q.options)
        if (o.id == answer) commText(o.text, code),
      l.commFormNoAnswer,
    ].first,
    String() => answer,
    _ => l.commFormNoAnswer,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final code = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context).textTheme;
    final tokens = BinaaTokens.of(context);
    return AlertDialog(
      key: const Key('answersDialog'),
      title: Text(commText(widget.form.title, code)),
      content: SizedBox(
        width: 640,
        height: 520,
        child: _answers == null
            ? PurposeForm(
                onOpen: (p) => setState(() {
                  _purpose = p;
                  _answers = _load();
                }),
              )
            : Loader<List<StaffFormAnswers>>(
                future: _answers,
                onRetry: () => setState(() {
                  _answers = _load();
                }),
                builder: (context, rows) => ListView(
                  children: [
                    if (rows.isEmpty) Text(l.commStaffAnswers(0)),
                    for (final r in rows) ...[
                      SectionCard(
                        title: r.childName,
                        trailing: Text(formatDayTime(context, r.submittedAt)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final q in widget.form.questions) ...[
                              Text(
                                commText(q.text, code),
                                style: theme.bodyMedium?.copyWith(
                                  color: tokens.inkMuted,
                                ),
                              ),
                              Text(
                                _words(l, code, q, r.answers[q.id]),
                                style: theme.bodyLarge?.copyWith(
                                  color: tokens.ink,
                                ),
                              ),
                              const SizedBox(height: BinaaSpacing.sm),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: BinaaSpacing.md),
                    ],
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.dashClose),
        ),
      ],
    );
  }
}
