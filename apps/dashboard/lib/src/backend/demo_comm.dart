part of 'demo_backend.dart';

// Contact with families in the demo backend (BK-030), FICTIONAL texts.
// Same rules as 20261222220000_communication.sql: admins address all
// families or any child, specialists their assigned children; whatever is
// bound to a child needs an active consent; admins read conversations and
// answers with a purpose (D41) and answer as the administration (D83,
// 20261223110000_admin_answers_families.sql); audit rows without content.

class _CommItem {
  _CommItem({
    required this.id,
    required this.by,
    required this.at,
    required this.title,
    this.body,
    this.childIds = const [],
    this.status = CommPublishStatus.draft,
    this.questions = const [],
    this.file,
    this.readCount = 0,
  });

  final String id;
  final String by;
  DateTime at;
  LocalizedText title;
  LocalizedText? body;

  /// Empty = all families.
  List<String> childIds;
  CommPublishStatus status;
  List<CommQuestion> questions;
  (String, int)? file;
  int readCount;
  final List<(String, Map<String, Object?>, DateTime)> answers = [];
}

mixin _DemoComm on _DemoReports {
  List<_Consent> get _consentList;
  @override
  bool _isAssigned(String childId, String userId);

  final Map<String, List<(String, String, String, DateTime)>> _commMessages =
      {}; // child → (id, sender, body, at), oldest first
  final Set<String> _administrationMessages = {}; // ids
  final Map<(String, String), DateTime> _commRead = {}; // (child, user)
  final List<_CommItem> _announcements = [];
  final List<_CommItem> _documents = [];
  final List<_CommItem> _forms = [];
  final List<StaffAppointment> _appointments = [];
  bool _commSeeded = false;

  static LocalizedText _bi(String ar, String en) =>
      LocalizedText({ContentLocale.ar: ar, ContentLocale.en: en});

  void _seedComm() {
    if (_commSeeded) return;
    _commSeeded = true;
    const nour = DemoDashboardBackend.childNour;
    const mariam = DemoDashboardBackend.childMariam;
    final now = _clock().toUtc();
    DateTime ago(int hours) => now.subtract(Duration(hours: hours));
    DateTime day(int days, int hour) =>
        DateTime(now.year, now.month, now.day + days, hour).toUtc();
    _commMessages[nour] = [
      (
        'cm-1',
        DemoDashboardBackend.specialistId,
        'مرحبًا، يمكنكم الكتابة لي هنا عن أنشطة نور في المنزل.',
        ago(120),
      ),
      (
        'cm-6',
        DemoDashboardBackend.adminId,
        'الأخصائية ليلى في إجازة حتى الأحد. اكتبوا لنا هنا وسنرد عليكم.',
        ago(101),
      ),
      (
        'cm-2',
        DemoDashboardBackend.guardianId,
        'شكرًا. لعبنا لعبة الذاكرة أمس وأحبها نور.',
        ago(26),
      ),
      (
        'cm-3',
        DemoDashboardBackend.guardianId,
        'هل يمكن أن نلعبها مرتين في اليوم؟',
        ago(3),
      ),
    ];
    _administrationMessages.add('cm-6');
    for (final s in [
      DemoDashboardBackend.specialistId,
      DemoDashboardBackend.specialistTwoId,
    ]) {
      _commRead[(nour, s)] = ago(100);
    }
    _commMessages[mariam] = [
      (
        'cm-4',
        DemoDashboardBackend.guardianTwoId,
        'سنتأخر قليلًا عن موعد اليوم.',
        ago(50),
      ),
      (
        'cm-5',
        DemoDashboardBackend.leadId,
        'لا مشكلة، نحن في انتظاركم.',
        ago(49),
      ),
    ];
    _commRead[(mariam, DemoDashboardBackend.leadId)] = ago(49);
    _announcements.addAll([
      _CommItem(
        id: 'ca-2',
        by: DemoDashboardBackend.adminId,
        at: ago(6),
        title: _bi('يوم مفتوح للعائلات', 'Open day for families'),
        body: _bi(
          'ندعوكم إلى يوم للعب معًا في المركز.',
          'You are invited to a day of playing together at the center.',
        ),
      ),
      _CommItem(
        id: 'ca-1',
        by: DemoDashboardBackend.adminId,
        at: ago(30),
        title: _bi(
          'المركز مغلق يوم الخميس',
          'The center is closed on Thursday',
        ),
        body: _bi(
          'يغلق المركز يوم الخميس القادم للصيانة.',
          'The center is closed next Thursday for maintenance.',
        ),
        status: CommPublishStatus.published,
        readCount: 2,
      ),
    ]);
    _appointments.addAll([
      StaffAppointment(
        nour,
        CommAppointment(
          id: 'ct-1',
          version: 2,
          startsAt: day(-14, 11),
          durationMin: 45,
          place: AppointmentPlace.center,
          purpose: AppointmentPurpose.assessment,
          status: AppointmentStatus.confirmed,
        ),
      ),
      StaffAppointment(
        nour,
        CommAppointment(
          id: 'ct-2',
          version: 2,
          startsAt: day(3, 16),
          durationMin: 30,
          place: AppointmentPlace.center,
          purpose: AppointmentPurpose.parentMeeting,
          status: AppointmentStatus.changeRequested,
          changeReason: AppointmentChangeReason.otherTime,
          changeNote: 'بعد الخامسة أفضل لنا.',
        ),
      ),
      StaffAppointment(
        mariam,
        CommAppointment(
          id: 'ct-3',
          version: 1,
          startsAt: day(6, 12),
          durationMin: 15,
          place: AppointmentPlace.phone,
          purpose: AppointmentPurpose.followUp,
          status: AppointmentStatus.proposed,
        ),
      ),
    ]);
    _documents.addAll([
      _CommItem(
        id: 'cd-2',
        by: DemoDashboardBackend.specialistId,
        at: ago(24),
        title: _bi('أفكار للعب في المنزل', 'Ideas for playing at home'),
        childIds: const [nour],
        status: CommPublishStatus.published,
        file: ('application/pdf', 1258291),
        readCount: 1,
      ),
      _CommItem(
        id: 'cd-1',
        by: DemoDashboardBackend.adminId,
        at: ago(480),
        title: _bi('مواعيد عمل المركز', 'Opening hours'),
        status: CommPublishStatus.published,
        file: ('image/png', 312000),
        readCount: 2,
      ),
    ]);
    final form = _CommItem(
      id: 'cf-1',
      by: DemoDashboardBackend.adminId,
      at: ago(28),
      title: _bi('المشاركة في اليوم المفتوح', 'Taking part in the open day'),
      status: CommPublishStatus.published,
      questions: [
        CommQuestion(
          id: 'q1',
          kind: CommQuestionKind.yesNo,
          text: _bi('هل ستحضرون؟', 'Will you come?'),
        ),
        CommQuestion(
          id: 'q2',
          kind: CommQuestionKind.oneChoice,
          text: _bi('أي وقت يناسبكم؟', 'Which time suits you?'),
          options: [
            CommOption(id: 'a', text: _bi('الصباح', 'Morning')),
            CommOption(id: 'b', text: _bi('بعد الظهر', 'Afternoon')),
          ],
        ),
        CommQuestion(
          id: 'q3',
          kind: CommQuestionKind.shortText,
          text: _bi('هل هناك شيء نجهزه لكم؟', 'Is there anything to prepare?'),
          required: false,
        ),
      ],
    );
    form.answers.add((nour, const {'q1': true, 'q2': 'b'}, ago(20)));
    _forms.add(form);
  }

  // --- rules ---------------------------------------------------------------

  bool get _admin => _rolesOf(_me().id).contains(AppRole.admin);

  Never _refuse([BackendErrorKind kind = BackendErrorKind.notAllowed]) =>
      throw BackendException(kind);

  void _commStaff() {
    _seedComm();
    if (!_admin && !_rolesOf(_me().id).contains(AppRole.specialist)) _refuse();
  }

  bool _mine(String childId) =>
      _childMap.containsKey(childId) &&
      (_admin || _isAssigned(childId, _me().id));

  bool _consented(String childId) =>
      _consentList.where((c) => c.childId == childId).lastOrNull?.action ==
      ConsentAction.given;

  void _requireOpen(String childId) {
    if (_childMap[childId]!.status != ChildStatus.active) _refuse();
    if (!_consented(childId)) _refuse(BackendErrorKind.consentMissing);
  }

  void _requireSharer(String? childId) {
    _commStaff();
    if (childId == null ? !_admin : !_mine(childId)) _refuse();
    if (childId != null) _requireOpen(childId);
  }

  bool _manages(_CommItem i) =>
      _admin ||
      (i.by == _me().id &&
          i.childIds.isNotEmpty &&
          i.childIds.every((c) => _isAssigned(c, _me().id)));

  bool _sees(_CommItem i) =>
      _manages(i) ||
      (i.status != CommPublishStatus.draft &&
          (i.childIds.isEmpty || i.childIds.any(_mine)));

  _CommItem _managed(List<_CommItem> items, String id) {
    _commStaff();
    for (final i in items) {
      if (i.id == id && _manages(i)) return i;
    }
    _refuse();
  }

  void _move(_CommItem i, CommPublishStatus from, CommPublishStatus to) {
    if (i.status != from) _refuse(BackendErrorKind.conflict);
    i
      ..status = to
      ..at = _clock().toUtc();
  }

  void _adminRead(String target, String? childId, AccessPurpose? purpose) {
    if (!_admin) _refuse();
    if (purpose == null) _refuse(BackendErrorKind.purposeRequired);
    if (purpose.purpose.requiresNote && (purpose.note ?? '').trim().isEmpty) {
      _refuse(BackendErrorKind.invalidInput);
    }
    _log(
      'clinical.read',
      target: target,
      child: childId,
      purpose: purpose.purpose.code,
    );
  }

  static void _fits(LocalizedText? text, int max) {
    if (text != null && text.values.values.any((t) => t.length > max)) {
      throw const BackendException(BackendErrorKind.invalidInput);
    }
  }

  // --- reads ---------------------------------------------------------------

  int _unreadOf(String childId) {
    final me = _me().id;
    if (!_isAssigned(childId, me)) return 0;
    final read = _commRead[(childId, me)];
    return (_commMessages[childId] ?? const [])
        .where((m) => !_fromStaff(m.$2) && (read == null || m.$4.isAfter(read)))
        .length;
  }

  bool _fromStaff(String userId) =>
      _rolesOf(userId)
          .any((r) => r == AppRole.admin || r == AppRole.specialist);

  Future<int> commUnread() async {
    await _delay();
    _commStaff();
    return _commMessages.keys.fold<int>(0, (n, c) => n + _unreadOf(c));
  }

  Future<int> commWaiting() async {
    await _delay();
    _commStaff();
    if (!_admin) _refuse();
    return _commMessages.entries
        .where(
          (e) =>
              e.value.isNotEmpty &&
              !_fromStaff(e.value.last.$2) &&
              _childMap[e.key]!.status == ChildStatus.active &&
              _consented(e.key),
        )
        .length;
  }

  Future<StaffComm> commOverview() async {
    await _delay();
    _commStaff();
    final children = [
      for (final c in _childMap.values)
        if (c.status == ChildStatus.active && _mine(c.id))
          CommChild(
            id: c.id,
            name: c.displayName,
            assigned: _isAssigned(c.id, _me().id),
            open: _consented(c.id),
          ),
    ]..sort((a, b) => a.name.compareTo(b.name));
    List<_CommItem> visible(List<_CommItem> items) => [
      for (final i in items)
        if (_sees(i)) i,
    ]..sort((a, b) => b.at.compareTo(a.at));
    return StaffComm(
      children: children,
      threads: [
        for (final MapEntry(key: child, value: messages)
            in _commMessages.entries)
          if (messages.isNotEmpty && _mine(child))
            CommThreadInfo(
              childId: child,
              lastAt: messages.last.$4,
              lastFromStaff: _fromStaff(messages.last.$2),
              unread: _unreadOf(child),
            ),
      ]..sort((a, b) => b.lastAt.compareTo(a.lastAt)),
      announcements: [
        for (final i in visible(_announcements))
          StaffAnnouncement(
            id: i.id,
            title: i.title,
            body: i.body!,
            status: i.status,
            childIds: List.of(i.childIds),
            at: i.at,
            readCount: i.readCount,
            mayManage: _manages(i),
          ),
      ],
      appointments:
          [
            for (final a in _appointments)
              if (_mine(a.childId)) a,
          ]..sort(
            (a, b) => a.appointment.startsAt.compareTo(b.appointment.startsAt),
          ),
      documents: [
        for (final i in visible(_documents))
          StaffDocument(
            id: i.id,
            childId: i.childIds.firstOrNull,
            title: i.title,
            mimeType: i.file!.$1,
            sizeBytes: i.file!.$2,
            filePath: 'demo/${i.id}',
            withdrawn: i.status == CommPublishStatus.withdrawn,
            at: i.at,
            readCount: i.readCount,
            mayManage: _manages(i),
          ),
      ],
      forms: [
        for (final i in visible(_forms))
          StaffForm(
            id: i.id,
            childId: i.childIds.firstOrNull,
            title: i.title,
            intro: i.body,
            questions: i.questions,
            status: i.status,
            at: i.at,
            answerCount: i.answers.where((a) => _mine(a.$1)).length,
            mayManage: _manages(i),
          ),
      ],
    );
  }

  // --- messages ------------------------------------------------------------

  Future<StaffThread> commThread(
    String childId, {
    AccessPurpose? purpose,
  }) async {
    await _delay();
    _commStaff();
    if (!_mine(childId)) _refuse();
    final me = _me().id;
    final assigned = _isAssigned(childId, me);
    if (!assigned) _adminRead(childId, childId, purpose);
    final messages = _commMessages[childId] ?? const [];
    if (assigned && messages.isNotEmpty) {
      _commRead[(childId, me)] = messages.last.$4;
    }
    return StaffThread(
      blocked:
          !_consented(childId) ||
          _childMap[childId]!.status != ChildStatus.active,
      messages: [
        for (final m in messages.reversed)
          StaffMessage(
            id: m.$1,
            mine: m.$2 == me,
            fromStaff: _fromStaff(m.$2),
            fromAdministration: _administrationMessages.contains(m.$1),
            sender: _userMap[m.$2]!.displayName,
            body: m.$3,
            createdAt: m.$4,
          ),
      ],
    );
  }

  Future<void> sendCommMessage(
    String childId, {
    required String id,
    required String body,
  }) async {
    await _delay();
    _commStaff();
    if (!_mine(childId)) _refuse();
    _requireOpen(childId);
    final text = body.trim();
    if (text.isEmpty || text.length > CommLimits.message) {
      _refuse(BackendErrorKind.invalidInput);
    }
    final messages = _commMessages[childId] ??= [];
    if (messages.any((m) => m.$1 == id)) return;
    messages.add((id, _me().id, text, _clock().toUtc()));
    if (!_isAssigned(childId, _me().id)) _administrationMessages.add(id);
    _log('comm.message_sent', target: id, child: childId);
  }

  // --- announcements -------------------------------------------------------

  Future<String> saveAnnouncement({
    String? id,
    required LocalizedText title,
    required LocalizedText body,
    required List<String> childIds,
  }) async {
    await _delay();
    _commStaff();
    if (childIds.isEmpty ? !_admin : !childIds.every(_mine)) _refuse();
    _fits(title, CommLimits.title);
    _fits(body, CommLimits.announcement);
    final now = _clock().toUtc();
    final _CommItem item;
    if (id == null) {
      item = _CommItem(id: _newId('ca'), by: _me().id, at: now, title: title);
      _announcements.add(item);
    } else {
      item = _managed(_announcements, id);
      if (item.status == CommPublishStatus.published) {
        _refuse(BackendErrorKind.conflict);
      }
    }
    item
      ..title = title
      ..body = body
      ..childIds = List.of(childIds)
      ..status = CommPublishStatus.draft
      ..readCount = 0
      ..at = now;
    _log('comm.announcement_saved', target: item.id);
    return item.id;
  }

  Future<void> publishAnnouncement(String id) async {
    await _delay();
    _move(
      _managed(_announcements, id),
      CommPublishStatus.draft,
      CommPublishStatus.published,
    );
    _log('comm.announcement_published', target: id);
  }

  Future<void> withdrawAnnouncement(String id) async {
    await _delay();
    _move(
      _managed(_announcements, id),
      CommPublishStatus.published,
      CommPublishStatus.withdrawn,
    );
    _log('comm.announcement_withdrawn', target: id);
  }

  // --- appointments --------------------------------------------------------

  Future<void> proposeAppointment(
    String childId, {
    CommAppointment? replacing,
    required DateTime startsAt,
    required int durationMin,
    required AppointmentPlace place,
    required AppointmentPurpose purpose,
    String? note,
  }) async {
    await _delay();
    _requireSharer(childId);
    final now = _clock();
    if (!startsAt.isAfter(now) ||
        startsAt.isAfter(now.add(const Duration(days: 365))) ||
        durationMin < 10 ||
        durationMin > 240 ||
        (note?.length ?? 0) > CommLimits.note) {
      _refuse(BackendErrorKind.invalidInput);
    }
    if (replacing != null) {
      final i = _appointments.indexWhere(
        (a) => a.appointment.id == replacing.id && a.childId == childId,
      );
      if (i < 0) _refuse();
      final current = _appointments[i].appointment;
      if (current.version != replacing.version ||
          current.status == AppointmentStatus.cancelled) {
        _refuse(BackendErrorKind.conflict);
      }
      _appointments.removeAt(i);
    }
    final id = replacing?.id ?? _newId('ct');
    _appointments.add(
      StaffAppointment(
        childId,
        CommAppointment(
          id: id,
          version: (replacing?.version ?? 0) + 1,
          startsAt: startsAt.toUtc(),
          durationMin: durationMin,
          place: place,
          purpose: purpose,
          status: AppointmentStatus.proposed,
          note: note,
        ),
      ),
    );
    _log('comm.appointment_proposed', target: id, child: childId);
  }

  Future<void> cancelAppointment(String id) async {
    await _delay();
    _commStaff();
    final i = _appointments.indexWhere((a) => a.appointment.id == id);
    if (i < 0 || !_mine(_appointments[i].childId)) _refuse();
    final StaffAppointment(:childId, appointment: a) = _appointments[i];
    if (a.status == AppointmentStatus.cancelled) return;
    if (!a.startsAt.isAfter(_clock())) _refuse(BackendErrorKind.conflict);
    _appointments[i] = StaffAppointment(
      childId,
      CommAppointment(
        id: id,
        version: a.version + 1,
        startsAt: a.startsAt,
        durationMin: a.durationMin,
        place: a.place,
        purpose: a.purpose,
        note: a.note,
        status: AppointmentStatus.cancelled,
      ),
    );
    _log('comm.appointment_cancelled', target: id, child: childId);
  }

  // --- documents -----------------------------------------------------------

  Future<void> shareDocument({
    String? childId,
    required LocalizedText title,
    required PickedFile file,
  }) async {
    await _delay();
    _requireSharer(childId);
    _fits(title, CommLimits.title);
    if (!file.typeAllowed || !file.sizeAllowed) {
      _refuse(BackendErrorKind.invalidInput);
    }
    final id = _newId('cd');
    // The demo keeps no file.
    _documents.add(
      _CommItem(
        id: id,
        by: _me().id,
        at: _clock().toUtc(),
        title: title,
        childIds: [?childId],
        status: CommPublishStatus.published,
        file: (file.mimeType, file.bytes.length),
      ),
    );
    _log('comm.document_shared', target: id, child: childId);
  }

  Future<void> withdrawDocument(String id) async {
    await _delay();
    final d = _managed(_documents, id);
    d.status = CommPublishStatus.withdrawn;
    _log('comm.document_withdrawn', target: id, child: d.childIds.firstOrNull);
  }

  Future<Uri?> documentLink(StaffDocument document) async {
    await _delay();
    _commStaff();
    return null;
  }

  // --- forms ---------------------------------------------------------------

  Future<String> saveForm({
    String? id,
    String? childId,
    required LocalizedText title,
    LocalizedText? intro,
    required List<CommQuestion> questions,
  }) async {
    await _delay();
    _requireSharer(childId);
    _fits(title, CommLimits.title);
    _fits(intro, CommLimits.formIntro);
    if (questions.isEmpty || questions.length > CommLimits.questions) {
      _refuse(BackendErrorKind.invalidInput);
    }
    for (final q in questions) {
      _fits(q.text, CommLimits.question);
      final choice = q.kind == CommQuestionKind.oneChoice;
      if (choice &&
          (q.options.length < CommLimits.minOptions ||
              q.options.length > CommLimits.maxOptions)) {
        _refuse(BackendErrorKind.invalidInput);
      }
      for (final o in q.options) {
        _fits(o.text, CommLimits.option);
      }
    }
    final now = _clock().toUtc();
    final _CommItem form;
    if (id == null) {
      form = _CommItem(id: _newId('cf'), by: _me().id, at: now, title: title);
      _forms.add(form);
    } else {
      form = _managed(_forms, id);
      if (form.status != CommPublishStatus.draft) {
        _refuse(BackendErrorKind.conflict);
      }
    }
    form
      ..title = title
      ..body = intro
      ..questions = List.of(questions)
      ..childIds = [?childId]
      ..at = now;
    _log('comm.form_saved', target: form.id, child: childId);
    return form.id;
  }

  Future<void> publishForm(String id) async {
    await _delay();
    final f = _managed(_forms, id);
    f.childIds.forEach(_requireOpen);
    _move(f, CommPublishStatus.draft, CommPublishStatus.published);
    _log('comm.form_published', target: id, child: f.childIds.firstOrNull);
  }

  Future<void> withdrawForm(String id) async {
    await _delay();
    final f = _managed(_forms, id);
    _move(f, CommPublishStatus.published, CommPublishStatus.withdrawn);
    _log('comm.form_withdrawn', target: id, child: f.childIds.firstOrNull);
  }

  Future<List<StaffFormAnswers>> formAnswers(
    String formId, {
    AccessPurpose? purpose,
  }) async {
    await _delay();
    _commStaff();
    final f = _forms.where((x) => x.id == formId && _sees(x)).firstOrNull;
    if (f == null) _refuse();
    final specialist = _rolesOf(_me().id).contains(AppRole.specialist);
    final all = _admin && (purpose != null || !specialist);
    if (all) _adminRead(formId, f.childIds.firstOrNull, purpose);
    return [
      for (final (child, answers, at) in f.answers.reversed)
        if (all || _isAssigned(child, _me().id))
          StaffFormAnswers(
            childName: _childMap[child]!.displayName,
            answers: answers,
            submittedAt: at,
          ),
    ];
  }
}
