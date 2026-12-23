// BK-124 (UX review U10, U11, U18, U21): a member of staff without a
// technical background can use every dashboard page. Walks the screens, tabs,
// dialogs and lists with the fictional demo data in both languages and fails
// when a text shows an internal code, is too small or has too little
// contrast.
import 'package:binaa_core_models/binaa_core_models.dart';
import 'package:binaa_dashboard/src/backend/demo_backend.dart';
import 'package:binaa_dashboard/src/reports/child_report.dart';
import 'package:binaa_dashboard/src/tools/activity_builder.dart';
import 'package:binaa_dashboard/src/tools/builder_labels.dart';
import 'package:binaa_dashboard/src/widgets/labels.dart';
import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:binaa_l10n/taxonomy_names.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump.dart';
import 'helpers/test_fonts.dart';
import 'helpers/visible_text.dart';

const nour = DemoDashboardBackend.childNour;

/// High enough to build a whole page without scrolling.
const _tall = Size(1440, 5000);

class _Page {
  const _Page(
    this.account,
    this.location, {
    this.open = const [],
    this.readsFiles = false,
  });

  final String? account;
  final String location;
  final bool readsFiles;

  /// Keys tapped one after another from the page, one list per dialog or
  /// tab. A key ending in `*` is the first one that starts with it.
  final List<List<String>> open;
}

const _specialist = DemoAccounts.specialist;
const _pages = [
  _Page(null, '/sign-in'),
  _Page(_specialist, '/home'),
  _Page(_specialist, '/children'),
  _Page(
    _specialist,
    '/children/$nour',
    open: [
      ['addEntry'],
      ['removeEntry_*'],
      ['tab_assessments'],
      ['tab_assessments', 'addAssessment'],
      ['tab_observations'],
      ['tab_observations', 'addObservation'],
      ['tab_suggestions'],
      ['tab_releases'],
      ['tab_releases', 'newRelease'],
    ],
  ),
  _Page(
    _specialist,
    '/children/$nour/plan',
    readsFiles: true,
    open: [
      ['addGoal'],
      ['editGoal_*'],
      ['addOffscreenTask'],
      ['version_*'],
      ['assignmentMenu_*'],
      ['assignmentMenu_*', 'menuEdit'],
      ['assignmentMenu_*', 'menuHistory'],
    ],
  ),
  _Page(
    _specialist,
    '/library?child=$nour',
    open: [
      ['assign_*'],
    ],
  ),
  _Page(
    _specialist,
    '/children/$nour/results',
    open: [
      ['sessions_*'],
      ['sessions_*', 'session_*'],
    ],
  ),
  _Page(_specialist, '/children/$nour/report'),
  _Page(
    _specialist,
    '/content',
    open: [
      ['content_*'],
    ],
  ),
  _Page(
    _specialist,
    '/content/builder',
    readsFiles: true,
    open: [
      ['builderCheck'],
      ['builderSave'],
    ],
  ),
  _Page(
    DemoAccounts.admin,
    '/admin/users',
    open: [
      ['inviteButton'],
      ['roles_*'],
    ],
  ),
  _Page(
    DemoAccounts.admin,
    '/admin/children/$nour',
    open: [
      ['addChildButton'],
      ['requestDeletion'],
      ['deactivateChild'],
      ['linkGuardian'],
    ],
  ),
  _Page(DemoAccounts.admin, '/admin/reports'),
  _Page(DemoAccounts.admin, '/admin/reports/audit'),
  _Page(
    DemoAccounts.admin,
    '/admin/reports/data',
    open: [
      ['retentionDryRun'],
    ],
  ),
  _Page(DemoAccounts.admin, '/children/$nour'),
  _Page(DemoAccounts.lead, '/settings'),
  // W12 contact with families (BK-030).
  _Page(_specialist, '/contact'),
  _Page(_specialist, '/contact?child=$nour'),
  _Page(
    _specialist,
    '/contact/announcements',
    open: [
      ['newAnnouncement'],
    ],
  ),
  _Page(
    _specialist,
    '/contact/appointments',
    open: [
      ['newAppointment'],
      ['newTime_*'],
      ['cancelAppointment_*'],
    ],
  ),
  _Page(
    DemoAccounts.admin,
    '/contact?child=$nour',
    open: [
      ['purpose_specialist_absence', 'purposeOpen'],
    ],
  ),
  _Page(
    DemoAccounts.admin,
    '/contact/announcements',
    open: [
      ['newAnnouncement'],
      ['publish_*'],
      ['withdraw_*'],
    ],
  ),
  _Page(
    DemoAccounts.admin,
    '/contact/documents',
    open: [
      ['newDocument'],
      ['newDocument', 'chooseFile'],
    ],
  ),
  _Page(
    DemoAccounts.admin,
    '/contact/forms',
    open: [
      ['newForm'],
      ['newForm', 'addQuestion'],
      ['answers_*'],
    ],
  ),
];

Finder _byKey(String key) => key.endsWith('*')
    ? find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey<String> &&
            k.value.startsWith(key.substring(0, key.length - 1));
      })
    : find.byKey(Key(key));

void main() {
  setUpAll(loadTestFonts);

  Future<void> pumpPage(WidgetTester tester, _Page page, String lang) async {
    await pumpDashboard(
      tester,
      signInAs: page.account,
      location: page.location,
      locale: Locale(lang),
      size: _tall,
    );
    if (page.readsFiles) {
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
    }
  }

  for (final lang in ['ar', 'en']) {
    for (final page in _pages) {
      testWidgets('plain words, readable size: $lang ${page.account} '
          '${page.location}', (tester) async {
        void check(String where) {
          expect(tester.takeException(), isNull, reason: where);
          expect(
            textsWithCodes(visibleTexts(tester)),
            isEmpty,
            reason: 'internal code on $where',
          );
          expect(tooSmallTexts(tester), isEmpty, reason: 'text size: $where');
          expect(lowContrastTexts(tester), isEmpty, reason: 'contrast: $where');
        }

        /// Opens every list of choices on the screen.
        Future<void> lists(String where) async {
          final fields = find.byWidgetPredicate(
            (w) => w is DropdownButton<Object?>,
          );
          for (var i = 0; i < fields.evaluate().length; i++) {
            final hit = fields.at(i).hitTestable();
            if (hit.evaluate().isEmpty) continue;
            await tester.tap(hit);
            await tester.pumpAndSettle();
            check('$where, list ${i + 1}');
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
            await tester.pumpAndSettle();
          }
        }

        await pumpPage(tester, page, lang);
        check(page.location);
        await lists(page.location);
        for (final path in page.open) {
          await pumpPage(tester, page, lang);
          for (final key in path) {
            final target = _byKey(key).hitTestable();
            expect(target, findsWidgets, reason: '$key on ${page.location}');
            await tester.tap(target.first);
            await tester.pumpAndSettle();
          }
          final where = '${page.location} > ${path.join(' > ')}';
          check(where);
          await lists(where);
        }
      });
    }

    testWidgets('printed report without codes: $lang', (tester) async {
      final l = await AppLocalizations.delegate.load(Locale(lang));
      final backend = DemoDashboardBackend(now: () => testNow);
      await backend.signIn(_specialist, demoPassword);
      final html = await tester.runAsync(() async {
        final data = ChildReportData.from(
          childName: 'نور',
          author: 'فريق المركز',
          generatedAt: testNow,
          results: await backend.childResults(
            nour,
            from: testNow.subtract(const Duration(days: 55)),
            to: testNow,
          ),
          releases: await backend.releases(nour),
        );
        return childReportHtml(
          data,
          l,
          languageCode: lang,
          tokens: BinaaTokens.standard,
        );
      });
      final text = html!
          .replaceAll(RegExp('<style.*?</style>', dotAll: true), ' ')
          .replaceAll(RegExp('<[^>]*>'), '\n');
      expect(textsWithCodes(text.split('\n')), isEmpty);
      for (final m in RegExp(r'font-size:(\d+)px').allMatches(html)) {
        expect(int.parse(m.group(1)!), greaterThanOrEqualTo(12));
      }
    });

    testWidgets('activity builder: every game has plain labels and choices '
        'the app accepts: $lang', (tester) async {
      final l = await AppLocalizations.delegate.load(Locale(lang));
      final catalog = (await tester.runAsync(loadBuilderCatalog))!;
      expect(catalog.templates.length, 31);
      final generic = {
        l.dashBuilderFixOther,
        l.dashBuilderFixBank,
        l.dashBuilderFixSkill,
      };
      final names = <String>{};
      for (final t in catalog.templates) {
        final name = gameTypeName(l, t.engineId);
        expect(name, isNot(l.gameNameOther), reason: t.engineId);
        expect(names.add(name), isTrue, reason: 'two games named $name');
        final bank = catalog.banks.firstWhere(
          (b) => b.contentSetId == t.contentSetId,
        );
        expect(bankName(l, bank.contentSetId), isNot(l.dashBuilderBankOther));
        final draft = BuilderDraft.fromTemplate(t);
        for (final entry in draft.texts.values) {
          final keys = entry.keys.toList();
          final labels = [for (final k in keys) builderTextLabel(l, k, keys)];
          expect(labels.toSet().length, keys.length, reason: '$labels');
          expect(textsWithCodes(labels), isEmpty);
        }
        for (final s in builderSettings(l, draft, bank)) {
          final where = '${t.engineId} ${s.key}';
          final value = t.config['engineParams']! as Map;
          expect(
            value[s.key] is bool ||
                s.options.any((o) => o.value == value[s.key]),
            isTrue,
            reason: '$where: the value of the model activity is listed',
          );
          expect(
            textsWithCodes([
              s.label,
              s.help ?? '',
              for (final o in s.options) o.label,
            ]),
            isEmpty,
            reason: where,
          );
          for (final o in s.options) {
            final d = BuilderDraft.fromTemplate(t);
            d.engineParams[s.key] = o.value;
            fitQuestionCount(d, bank);
            // Accepted, or the specialist is told which choice to change.
            for (final issue in checkBuilderDraft(d, bank)) {
              final fix = builderFix(l, issue, d, bank);
              expect(
                generic,
                isNot(contains(fix)),
                reason: '$where = ${o.value}: $issue',
              );
              expect(textsWithCodes([fix]), isEmpty, reason: '$issue');
            }
          }
        }
      }
      // An empty text says which text to write.
      final d = BuilderDraft.fromTemplate(catalog.templates.first);
      d.texts[ContentLocale.ar]!['title'] = '';
      final bank = catalog.banks.firstWhere(
        (b) => b.contentSetId == d.contentSetId,
      );
      final fixes = {
        for (final i in checkBuilderDraft(d, bank)) builderFix(l, i, d, bank),
      };
      expect(fixes, hasLength(1), reason: '$fixes');
      expect(fixes.single, contains(l.dashBuilderTextTitle));
    });

    test('unknown codes get a calm general name: $lang', () async {
      final l = await AppLocalizations.delegate.load(Locale(lang));
      expect(skillName(l, 'XXX.YYY'), l.taxonomySkillOther);
      expect(domainName(l, 'XXX'), l.taxonomyDomainOther);
      expect(gameTypeName(l, 'ENG.NEW'), l.gameNameOther);
      expect(errorTypeLabel(l, 'something_new'), l.dashErrTypeOther);
      expect(auditActionLabel(l, 'new.action'), l.dashAuditActionOther);
      expect(bankName(l, 'CS-NEW-09'), l.dashBuilderBankOther);
      expect(levelName(l, 'D2'), l.dashLevelValue('2'));
    });
  }
}
