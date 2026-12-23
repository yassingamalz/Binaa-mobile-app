/// FICTIONAL communication (CLAUDE.md §2: no real child data) for the demo
/// build, tests and goldens: the two children of the fictional guardian.
library;

import 'package:binaa_core_models/binaa_core_models.dart';

import '../parent/fake_parent_repository.dart' show FakeParentRepository;
import 'comm_models.dart';
import 'comm_repository.dart';

/// [CommRepository] in memory; follows the rules of the RPCs.
class FakeCommRepository implements CommRepository {
  FakeCommRepository({DateTime Function()? now, this.failWith, this.blocked})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  /// Makes every call fail (offline and error states in tests).
  CommFailure? failWith;

  /// What the overview says about sending: `consent` or `inactive`.
  String? blocked;

  /// Whether the center has administrators who can answer (D83).
  bool administration = true;

  /// Link of every document; null as in the demo build (no file).
  Uri? link;

  final Map<String, Map<String, Object?>> _children = {};

  /// Ids marked as read, by kind (tests).
  final Map<CommReadKind, Set<String>> marked = {};

  Map<String, Object?> _child(String ref) =>
      (_children[ref] ??= _seed(ref, _now()))
        ..['administration'] = administration;

  static List<Map<String, Object?>> _list(Map<String, Object?> c, String key) =>
      c[key]! as List<Map<String, Object?>>;

  static Map<String, Object?> _seed(String ref, DateTime now) {
    final sara = ref == FakeParentRepository.sara;
    // Whole hours, so appointments look like appointments.
    final today = DateTime(now.year, now.month, now.day);
    String ago(Duration d) => now.subtract(d).toUtc().toIso8601String();
    String at(int days, int hour) => DateTime(
      today.year,
      today.month,
      today.day + days,
      hour,
    ).toUtc().toIso8601String();
    return {
      'childRef': ref,
      'readers': sara ? ['أخصائية تجريبية'] : <String>[],
      'otherGuardians': false,
      'messages': <Map<String, Object?>>[
        if (sara) ...[
          {
            'id': 'm-demo-0003',
            'mine': false,
            'fromStaff': true,
            'sender': 'أخصائية تجريبية',
            'body': 'أهلًا بك. نعم، خمس دقائق تكفي. توقفوا عندما تتعب سارة، وأكملوا في يوم آخر.',
            'createdAt': ago(const Duration(hours: 3)),
            'read': false,
          },
          {
            'id': 'm-demo-0002',
            'mine': true,
            'fromStaff': false,
            'sender': null,
            'body': 'هل تكفي خمس دقائق من لعبة الذاكرة كل يوم؟',
            'createdAt': ago(const Duration(days: 1, hours: 2)),
            'read': true,
          },
          {
            'id': 'm-demo-0001',
            'mine': false,
            'fromStaff': true,
            'sender': 'أخصائية تجريبية',
            'body': 'مرحبًا، أنا أتابع خطة سارة. يمكنك أن تكتب لي هنا.',
            'createdAt': ago(const Duration(days: 6)),
            'read': true,
          },
        ] else ...[
          // No specialist yet: the administration answers (D83).
          {
            'id': 'm-demo-0005',
            'mine': false,
            'fromStaff': true,
            'fromAdministration': true,
            'sender': null,
            'body': 'أهلًا بك. نختار الآن أخصائيًا ليوسف، وسنخبرك هنا.',
            'createdAt': ago(const Duration(days: 2)),
            'read': true,
          },
          {
            'id': 'm-demo-0004',
            'mine': true,
            'fromStaff': false,
            'sender': null,
            'body': 'متى تبدأ جلسات يوسف؟',
            'createdAt': ago(const Duration(days: 2, hours: 4)),
            'read': true,
          },
        ],
      ],
      'announcements': <Map<String, Object?>>[
        {
          'id': 'n-demo-0002',
          'title': {
            'ar': 'المركز مغلق يوم الخميس',
            'en': 'The center is closed on Thursday',
          },
          'body': {
            'ar': 'يغلق المركز يوم الخميس القادم للصيانة. تعود الجلسات يوم السبت في مواعيدها المعتادة.',
            'en':
                'The center is closed next Thursday for maintenance. Sessions '
                'are back on Saturday at their usual times.',
          },
          'publishedAt': ago(const Duration(hours: 5)),
          'read': false,
        },
        {
          'id': 'n-demo-0001',
          // Only one language: the other one shows it too.
          'title': {'ar': 'يوم مفتوح للعائلات'},
          'body': {
            'ar':
                'ندعوكم إلى يوم للعب معًا في المركز. الدخول لكل أفراد العائلة.',
          },
          'publishedAt': ago(const Duration(days: 9)),
          'read': true,
        },
      ],
      'appointments': <Map<String, Object?>>[
        if (sara) ...[
          {
            'id': 't-demo-0001',
            'version': 2,
            'startsAt': at(-14, 11),
            'durationMin': 45,
            'place': 'center',
            'purpose': 'assessment',
            'status': 'confirmed',
          },
          {
            'id': 't-demo-0002',
            'version': 1,
            'startsAt': at(4, 16),
            'durationMin': 30,
            'place': 'center',
            'purpose': 'parent_meeting',
            'note': 'نتحدث معًا عن الأسابيع القادمة.',
            'status': 'proposed',
          },
          {
            'id': 't-demo-0003',
            'version': 2,
            'startsAt': at(8, 12),
            'durationMin': 15,
            'place': 'phone',
            'purpose': 'follow_up',
            'status': 'confirmed',
          },
        ],
      ],
      'documents': <Map<String, Object?>>[
        if (sara)
          {
            'id': 'd-demo-0002',
            'title': {
              'ar': 'أفكار للعب في المنزل',
              'en': 'Ideas for playing at home',
            },
            'mimeType': 'application/pdf',
            'sizeBytes': 1258291,
            'filePath': 'demo/d-demo-0002/file.pdf',
            'sharedAt': ago(const Duration(days: 1)),
            'read': false,
          },
        {
          'id': 'd-demo-0001',
          'title': {'ar': 'مواعيد عمل المركز', 'en': 'Opening hours'},
          'mimeType': 'image/png',
          'sizeBytes': 312000,
          'filePath': 'demo/d-demo-0001/file.png',
          'sharedAt': ago(const Duration(days: 20)),
          'read': true,
        },
      ],
      'forms': <Map<String, Object?>>[
        {
          'id': 'f-demo-0001',
          'title': {
            'ar': 'المشاركة في اليوم المفتوح',
            'en': 'Taking part in the open day',
          },
          'intro': {
            'ar': 'ساعدنا على الاستعداد لليوم.',
            'en': 'Help us to get ready for the day.',
          },
          'questions': <Object?>[
            {
              'id': 'q1',
              'kind': 'yes_no',
              'text': {'ar': 'هل ستحضرون؟', 'en': 'Will you come?'},
              'required': true,
            },
            {
              'id': 'q2',
              'kind': 'one_choice',
              'text': {
                'ar': 'أي وقت يناسبكم أكثر؟',
                'en': 'Which time suits you better?',
              },
              'required': true,
              'options': <Object?>[
                {
                  'id': 'a',
                  'text': {'ar': 'الصباح', 'en': 'Morning'},
                },
                {
                  'id': 'b',
                  'text': {'ar': 'بعد الظهر', 'en': 'Afternoon'},
                },
              ],
            },
            {
              'id': 'q3',
              'kind': 'short_text',
              'text': {
                'ar': 'هل هناك شيء نجهزه لكم؟',
                'en': 'Is there anything we should prepare?',
              },
              'required': false,
            },
          ],
          'answers': null,
          'submittedAt': null,
        },
      ],
    };
  }

  void _check() {
    if (failWith case final f?) throw CommException(f);
  }

  void _checkOpen() {
    _check();
    if (blocked != null) throw const CommException(CommFailure.consent);
  }

  @override
  Future<CommOverview> overview(String childRef) async {
    _check();
    final c = _child(childRef);
    return CommOverview.fromJson({
      for (final e in c.entries)
        e.key: e.value is List<Map<String, Object?>>
            ? [for (final x in _list(c, e.key)) Map<String, Object?>.of(x)]
            : e.value,
      'blocked': blocked,
    });
  }

  @override
  Future<void> markRead(
    String childRef,
    CommReadKind kind,
    List<String> ids,
  ) async {
    _check();
    (marked[kind] ??= {}).addAll(ids);
    final key = switch (kind) {
      CommReadKind.announcement => 'announcements',
      CommReadKind.message => 'messages',
      CommReadKind.document => 'documents',
      CommReadKind.appointment => null,
    };
    if (key == null) return;
    for (final x in _list(_child(childRef), key)) {
      if (ids.contains(x['id'])) x['read'] = true;
    }
  }

  @override
  Future<void> sendMessage(
    String childRef, {
    required String id,
    required String body,
  }) async {
    _checkOpen();
    final c = _child(childRef);
    if ((c['readers']! as List).isEmpty && c['administration'] != true) {
      throw const CommException(CommFailure.nobodyAnswers);
    }
    final messages = _list(c, 'messages');
    if (messages.any((m) => m['id'] == id)) return;
    messages.insert(0, {
      'id': id,
      'mine': true,
      'fromStaff': false,
      'sender': null,
      'body': body,
      'createdAt': _now().toUtc().toIso8601String(),
      'read': true,
    });
  }

  @override
  Future<void> answerAppointment(
    String childRef,
    CommAppointment appointment, {
    AppointmentChangeReason? reason,
    String? note,
  }) async {
    _checkOpen();
    final t = _list(
      _child(childRef),
      'appointments',
    ).firstWhere((x) => x['id'] == appointment.id);
    if (t['version'] != appointment.version || t['status'] == 'cancelled') {
      throw const CommException(CommFailure.changed);
    }
    t['version'] = appointment.version + 1;
    t['status'] = reason == null ? 'confirmed' : 'change_requested';
    t['changeReason'] = reason?.wire;
    t['changeNote'] = note;
  }

  @override
  Future<void> submitForm(
    String childRef, {
    required String id,
    required String formId,
    required Map<String, Object> answers,
  }) async {
    _checkOpen();
    final f = _list(
      _child(childRef),
      'forms',
    ).firstWhere((x) => x['id'] == formId);
    if (f['submittedAt'] != null) {
      throw const CommException(CommFailure.changed);
    }
    f['answers'] = Map<String, Object?>.of(answers);
    f['submittedAt'] = _now().toUtc().toIso8601String();
  }

  @override
  Future<Uri?> documentLink(CommDocument document) async {
    _check();
    return link;
  }
}
