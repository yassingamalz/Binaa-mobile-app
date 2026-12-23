// Wave C2: BK-089 suggestions and AI support (W07), BK-090 off-screen tasks
// in W04 / W06, BK-092 activity builder and its W10 review. Fictional data
// only (demo backend).
import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_dashboard/src/app.dart';
import 'package:binaa_dashboard/src/backend/backend.dart';
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:binaa_dashboard/src/tools/activity_builder.dart';
import 'package:binaa_dashboard/src/tools/ai_support.dart';
import 'package:binaa_dashboard/src/tools/offscreen_catalog.dart';
import 'package:binaa_dashboard/src/tools/recommendations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';

const nour = DemoDashboardBackend.childNour;

/// Waits for a screen that reads the bundled content with real file IO
/// (which does not advance in the fake clock of pumpAndSettle).
Future<void> _waitFor(WidgetTester tester, Key key) async {
  for (var i = 0; i < 100 && find.byKey(key).evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

/// Scrolls the last vertical scrollable (page or open panel) down, then
/// up, until [key] is built.
Future<void> _reveal(WidgetTester tester, Key key) =>
    _revealFinder(tester, find.byKey(key));

Future<void> _revealFinder(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 45 && finder.evaluate().isEmpty; i++) {
    final dy = i < 15 ? -300.0 : 300.0;
    final vertical = find.byWidgetPredicate(
      (w) =>
          w is Scrollable &&
          axisDirectionToAxis(w.axisDirection) == Axis.vertical,
    );
    await tester.pumpAndSettle();
    if (vertical.evaluate().isEmpty) continue;
    await tester.drag(vertical.last, Offset(0, dy), warnIfMissed: false);
    await tester.pumpAndSettle();
  }
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await _reveal(tester, key);
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

ChildResults _results(List<SkillResultRow> rows) => ChildResults(
  from: DateTime.utc(2027, 2, 1),
  to: DateTime.utc(2027, 2, 28),
  skills: rows,
  trend: const [],
  markers: const [],
  goals: const [],
  adherence: const [],
);

SkillResultRow _row(
  String skill,
  int trials,
  int independent,
  int assisted, {
  ResultSource source = ResultSource.game,
  bool free = false,
}) => SkillResultRow(
  skillId: skill,
  role: SkillRole.primary,
  context: PlayContext.home,
  source: source,
  freePractice: free,
  trials: trials,
  correctIndependent: independent,
  correctAssisted: assisted,
);

PlanAssignment _asg(
  String id, {
  String activity = 'ACT-A-0001',
  String skill = 'VIS.DSC',
  String difficulty = 'D1',
  DifficultyMode mode = DifficultyMode.recommend,
  bool locked = false,
  bool hints = true,
  String? goal,
}) => PlanAssignment(
  id: id,
  activityId: activity,
  activityVersion: 1,
  title: BiText(ar: activity, en: activity),
  engineId: 'ENG.ODD_ONE_OUT',
  place: AssignmentPlace.home,
  frequencyPerWeek: 2,
  status: AssignmentStatus.active,
  skillId: skill,
  goalId: goal,
  difficultyMode: mode,
  difficulty: difficulty,
  difficultyLocked: locked,
  overrides: AssignmentOverrides(hintsOn: hints),
);

ChildPlan _plan(List<PlanAssignment> a, {List<PlanGoal> goals = const []}) =>
    ChildPlan(
      planId: 'p',
      childId: 'c',
      status: PlanStatus.active,
      rowVersion: 1,
      versionNo: 1,
      goals: goals,
      assignments: a,
      versions: const [],
      freePractice: const FreePractice(),
    );

LibraryActivity _lib(String id, String skill) => LibraryActivity(
  activityId: id,
  version: 1,
  engineId: 'ENG.ODD_ONE_OUT',
  domain: skill.split('.').first,
  primarySkill: skill,
  title: BiText(ar: id, en: id),
  locales: const {ContentLocale.ar, ContentLocale.en},
  reviewStatus: ReviewStatus.published,
);

class _FakeAi implements AiSupport {
  DeidentifiedResults? received;

  @override
  bool get available => true;

  @override
  Future<AiDraft> draftProgressSummary(
    DeidentifiedResults input, {
    required String languageCode,
  }) async {
    received = input;
    return const AiDraft('Fictional AI draft text.');
  }

  @override
  Future<AiActivityTexts> draftActivityTexts({
    required String engineId,
    required String primarySkill,
  }) async => const AiActivityTexts(
    title: BiText(ar: 'عنوان تجريبي', en: 'Fictional title'),
    instruction: BiText(ar: 'تعليمات تجريبية', en: 'Fictional instruction'),
  );
}

void main() {
  group('BK-089 rules (placeholders, pending D6)', () {
    test('raise, lower, hints, related activity and goal suggestions', () {
      final results = _results([
        _row('VIS.DSC', 30, 27, 1),
        _row('COG.MEM', 30, 6, 20),
        _row('ATT.SEL', 30, 5, 10),
        _row('VIS.COL', 30, 28, 0),
      ]);
      final recs = recommend(
        results: results,
        plan: _plan(
          [
            _asg('a1'),
            _asg(
              'a2',
              activity: 'ACT-B-0001',
              skill: 'COG.MEM',
              difficulty: 'D2',
            ),
            _asg('a3', activity: 'ACT-C-0001', skill: 'ATT.SEL', hints: false),
            _asg(
              'a4',
              activity: 'ACT-D-0001',
              skill: 'VIS.COL',
              difficulty: 'D3',
            ),
          ],
          goals: const [
            PlanGoal(id: 'g1', skillId: 'LNG.VOC', status: GoalStatus.active),
          ],
        ),
        library: [_lib('ACT-E-0001', 'VIS.COL'), _lib('ACT-F-0001', 'LNG.VOC')],
      );
      final byKind = {for (final r in recs) r.kind: r};
      expect(
        byKind[RecommendationKind.raiseDifficulty]!.suggestedDifficulty,
        'D2',
      );
      expect(
        byKind[RecommendationKind.lowerDifficulty]!.suggestedDifficulty,
        'D1',
      );
      expect(byKind[RecommendationKind.hintsBackOn]!.assignment!.id, 'a3');
      expect(
        byKind[RecommendationKind.tryRelatedActivity]!.activity!.activityId,
        'ACT-E-0001',
      );
      expect(
        byKind[RecommendationKind.activityForGoal]!.activity!.activityId,
        'ACT-F-0001',
      );
      expect(
        byKind[RecommendationKind.raiseDifficulty]!.evidence!.independentPct,
        90,
      );
    });

    test('never for a locked or fixed assignment, too few trials, other '
        'sources or free practice', () {
      final results = _results([
        _row('VIS.DSC', 30, 29, 0),
        _row('COG.MEM', 10, 10, 0),
        _row('ATT.SEL', 30, 30, 0, source: ResultSource.parentReport),
        _row('ATT.SEL', 30, 30, 0, free: true),
      ]);
      final recs = recommend(
        results: results,
        plan: _plan([
          _asg('locked', locked: true),
          _asg('fixed', activity: 'X', mode: DifficultyMode.fixed),
          _asg('few', activity: 'Y', skill: 'COG.MEM'),
          _asg('other', activity: 'Z', skill: 'ATT.SEL'),
        ]),
        library: const [],
      );
      expect(recs, isEmpty);
    });

    test('the AI input carries no identity: codes and counts only', () {
      final input = DeidentifiedResults.from(
        _results([
          _row('VIS.DSC', 12, 8, 2),
          _row('COG.MEM', 5, 5, 0, free: true),
        ]),
      );
      final json = input.toJson().toString();
      expect(input.periodDays, 28);
      expect(input.skills.single.skillId, 'VIS.DSC');
      expect(json, isNot(contains('2027')));
      expect(const DisabledAiSupport().available, isFalse);
    });
  });

  group('BK-089 W07 card', () {
    testWidgets('shows a suggestion for the recommend-mode assignment; '
        'applying opens W06 with the suggested level; nothing saved until '
        'save', (tester) async {
      final backend = await pumpDashboard(
        tester,
        signInAs: DemoAccounts.specialist,
        location: '/children/$nour/results',
        locale: const Locale('en'),
      );
      await _reveal(tester, const Key('recommendationsCard'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('recNotice')), findsOneWidget);
      expect(find.byKey(const Key('recThresholds')), findsOneWidget);
      final apply = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('recApply_'),
      );
      expect(apply, findsWidgets, reason: 'demo data has a suggestion');
      final before = (await backend.childPlan(nour))!.assignments
          .firstWhere((a) => a.id == 'asg-nour-2')
          .difficulty;
      await tester.ensureVisible(apply.first);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('rec_lowerDifficulty_asg-nour-2_D1')),
        findsOneWidget,
      );
      await tester.tap(apply.first);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('assignPanel')), findsOneWidget);
      final after = (await backend.childPlan(nour))!.assignments
          .firstWhere((a) => a.id == 'asg-nour-2')
          .difficulty;
      expect(after, before, reason: 'a suggestion never changes anything');
    });

    testWidgets('AI support is off by default (pending D7)', (tester) async {
      await pumpDashboard(
        tester,
        signInAs: DemoAccounts.specialist,
        location: '/children/$nour/results',
        locale: const Locale('en'),
      );
      await _reveal(tester, const Key('aiSupportCard'));
      expect(find.byKey(const Key('aiOff')), findsOneWidget);
      expect(find.byKey(const Key('aiDraftSummary')), findsNothing);
    });

    testWidgets('with an AI provider: a marked, editable draft from '
        'de-identified input', (tester) async {
      final ai = _FakeAi();
      final backend = DemoDashboardBackend(now: () => testNow);
      await backend.signIn(DemoAccounts.specialist, demoPassword);
      setSize(tester, webWide);
      await tester.pumpWidget(
        AiSupportScope(
          ai: ai,
          child: DashboardApp(
            backend: backend,
            initialLocale: const Locale('en'),
            initialLocation: '/children/$nour/results',
            now: () => testNow,
            followUserLocale: false,
            sessionCheckInterval: null,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, const Key('aiDraftSummary'));
      expect(find.byKey(const Key('aiDraftLabel')), findsOneWidget);
      expect(find.text('Fictional AI draft text.'), findsOneWidget);
      expect(ai.received, isNotNull);
      expect(ai.received!.toJson().toString(), isNot(contains(nour)));
      await _tap(tester, const Key('aiDiscard'));
      expect(find.byKey(const Key('aiDraftText')), findsNothing);
    });
  });

  group('BK-090 off-screen tasks', () {
    test('the bundled catalogue has the tasks with both languages', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final list = await loadOffscreenCatalog();
      expect(list.length, greaterThanOrEqualTo(32));
      // BK-135: at least three for each of the nine worlds, kept together.
      final worlds = [for (final t in list) t.primarySkill.split('.').first];
      expect(worlds.toSet(), hasLength(9));
      for (final w in worlds.toSet()) {
        expect(worlds.where((x) => x == w).length, greaterThanOrEqualTo(3));
        final first = worlds.indexOf(w);
        final last = worlds.lastIndexOf(w);
        expect(worlds.sublist(first, last + 1).toSet(), {w});
      }
      final t = list.firstWhere((t) => t.taskId == 'OST-MOT-0001');
      expect(t.primarySkill, 'MOT.FIN');
      expect(t.task.ar, isNotEmpty);
      expect(t.task.en, isNotEmpty);
      expect(t.guidance.howToHelp.en, isNotEmpty);
    });

    testWidgets('W04: add a task from the catalogue; the plan lists it as an '
        'off-screen task without difficulty or version', (tester) async {
      final backend = await pumpDashboard(
        tester,
        signInAs: DemoAccounts.specialist,
        location: '/children/$nour/plan',
        locale: const Locale('en'),
      );
      await _tap(tester, const Key('addOffscreenTask'));
      expect(find.byKey(const Key('offscreenPanel')), findsOneWidget);
      // Without text: refused.
      await _tap(tester, const Key('offscreenSave'));
      await _reveal(tester, const Key('offscreenError'));
      expect(find.byKey(const Key('offscreenError')), findsOneWidget);
      // Let the catalogue load (real file IO) before opening the menu.
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      await _tap(tester, const Key('offscreenTemplate'));
      // BK-135: a long list, grouped by world; the menu scrolls.
      final item = find.byKey(const Key('template_OST-DLS-0001'));
      await tester.scrollUntilVisible(
        item,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byKey(const Key('templateWorld_DLS')), findsWidgets);
      await tester.ensureVisible(item.last);
      await tester.pumpAndSettle();
      await tester.tap(item.last);
      await tester.pumpAndSettle();
      await _tap(tester, const Key('offscreenSave'));
      final plan = (await backend.childPlan(nour))!;
      final task = plan.assignments.firstWhere((a) => a.isTask);
      expect(task.place, AssignmentPlace.home);
      expect(task.skillId, 'DLS.HYG');
      expect(task.frequencyPerWeek, 5);
      expect(task.taskText.ar, isNotEmpty);
      expect(task.guidance.howToHelp.en, isNotEmpty);
      expect(find.byKey(Key('task_${task.id}')), findsOneWidget);
      expect(find.byKey(const Key('offscreenPanel')), findsNothing);
    });

    test('the backend refuses a task without text or skill', () async {
      final backend = DemoDashboardBackend(now: () => testNow);
      await backend.signIn(DemoAccounts.specialist, demoPassword);
      expect(
        () => backend.assignActivity(
          nour,
          const AssignmentDraft.offscreenTask(
            taskText: BiText(ar: 'نص', en: ''),
            frequencyPerWeek: 2,
            skillId: 'MOT.FIN',
          ),
        ),
        throwsA(isA<BackendException>()),
      );
      expect(
        () => backend.assignActivity(
          nour,
          const AssignmentDraft.offscreenTask(
            taskText: BiText(ar: 'نص', en: 'Text'),
            frequencyPerWeek: 2,
          ),
        ),
        throwsA(isA<BackendException>()),
      );
    });
  });

  group('BK-092 activity builder', () {
    test('every bundled template passes the app loader rules unchanged; a '
        'wrong parameter is reported with its field', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final catalog = await loadBuilderCatalog();
      expect(
        catalog.templates.map((t) => t.engineId),
        containsAll([
          'ENG.ODD_ONE_OUT',
          'ENG.MATCH_IDENTICAL',
          'ENG.MEMORY_CARDS',
          'ENG.CATEGORY_SORT',
        ]),
      );
      for (final t in catalog.templates) {
        final d = BuilderDraft.fromTemplate(t);
        final bank = catalog.banks.firstWhere(
          (b) => b.contentSetId == d.contentSetId,
        );
        expect(checkBuilderDraft(d, bank), isEmpty, reason: t.engineId);
        final config = d.configJson();
        expect(config['review'], containsPair('status', 'draft'));
        expect((config['instructions']! as Map).values.first, {
          'text': 'instruction',
        });
      }
      final odd = BuilderDraft.fromTemplate(
        catalog.templates.firstWhere((t) => t.engineId == 'ENG.ODD_ONE_OUT'),
      )..engineParams['itemsPerTrial'] = 99;
      final bank = catalog.banks.firstWhere(
        (b) => b.contentSetId == odd.contentSetId,
      );
      expect(
        checkBuilderDraft(odd, bank).map((i) => i.field),
        contains('engineParams.itemsPerTrial'),
      );
      // The topic (BK-143) is about the pictures of the template.
      final topic = odd.template.config['topic'];
      expect(topic, isNotNull);
      expect(odd.configJson()['topic'], topic);
      odd.itemTags = {'group': 'other'};
      expect(odd.configJson().containsKey('topic'), isFalse);
      final empty = BuilderDraft.fromTemplate(catalog.templates.first)
        ..texts[ContentLocale.en]!['title'] = ' ';
      expect(
        checkBuilderDraft(empty, catalog.banks.first).map((i) => i.field),
        contains('en.title'),
      );
    });

    test('save, send to review, author cannot approve, another specialist '
        'approves, admin publishes, then it is assignable', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final catalog = await loadBuilderCatalog();
      final backend = DemoDashboardBackend(now: () => testNow);
      await backend.signIn(DemoAccounts.specialist, demoPassword);
      final d = BuilderDraft.fromTemplate(catalog.templates.first)
        ..aiGenerated = true;
      final saved = await backend.saveBuilderDraft(d.submission());
      final id = saved.activity.activityId;
      expect(id, matches(RegExp(r'^ACT-[A-Z]{3}-5001$')));
      expect(saved.activity.reviewStatus, ReviewStatus.draft);
      expect(saved.activity.aiGenerated, isTrue);
      expect(saved.files.keys, contains('shared/activities/$id.json'));
      expect(saved.files['shared/activities/$id.json'], contains('"draft"'));
      expect(
        (await backend.library()).any((a) => a.activityId == id),
        isFalse,
        reason: 'a draft is never in the library',
      );
      await backend.submitForReview(id, 1);
      final checklist = {
        for (final s in ChecklistSection.values) s: ChecklistResult.pass,
      };
      expect(
        () => backend.reviewContent(
          id,
          1,
          ReviewStatus.approved,
          checklist: checklist,
        ),
        throwsA(
          isA<BackendException>().having(
            (e) => e.kind,
            'kind',
            BackendErrorKind.notAllowed,
          ),
        ),
      );
      await backend.signOut();
      await backend.signIn(DemoAccounts.lead, demoPassword);
      await backend.reviewContent(
        id,
        1,
        ReviewStatus.approved,
        checklist: checklist,
      );
      await backend.signOut();
      await backend.signIn(DemoAccounts.admin, demoPassword);
      await backend.reviewContent(id, 1, ReviewStatus.published);
      final versions = await backend.contentVersions();
      final v = versions.firstWhere((x) => x.activity.activityId == id);
      expect(v.status, ReviewStatus.published);
      expect(v.builderFiles, isNotNull);
      expect(
        backend.auditLog.map((a) => a.action),
        contains('content.builder_draft_saved'),
      );
    });

    testWidgets('builder screen: check, save as draft, send to review; W10 '
        'shows it as made with the builder', (tester) async {
      await pumpDashboard(
        tester,
        signInAs: DemoAccounts.specialist,
        location: '/content',
        locale: const Locale('en'),
      );
      await tester.tap(find.byKey(const Key('openBuilder')));
      await _waitFor(tester, const Key('builderForm'));
      expect(find.byKey(const Key('builderForm')), findsOneWidget);
      expect(find.byKey(const Key('builderAiOff')), findsOneWidget);
      await _tap(tester, const Key('builderCheck'));
      expect(find.byKey(const Key('builderValid')), findsOneWidget);
      await _tap(tester, const Key('builderSave'));
      expect(find.byKey(const Key('builderSavedBanner')), findsOneWidget);
      await _tap(tester, const Key('builderSubmitSaved'));
      expect(find.byKey(const Key('builderSavedBanner')), findsNothing);
      await _tap(tester, const Key('builderBack'));
      final row = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            RegExp(r'^content_ACT-[A-Z]{3}-5001')
                .hasMatch((w.key! as ValueKey<String>).value),
      );
      await _revealFinder(tester, row);
      expect(row, findsOneWidget);
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reviewBuilderChip')), findsOneWidget);
      // The author cannot approve the own activity (docs/18 §2).
      final approve = find.byKey(const Key('approve'));
      if (approve.evaluate().isNotEmpty) {
        expect(tester.widget<ButtonStyleButton>(approve).enabled, isFalse);
      }
    });
  });
}
