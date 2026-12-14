import 'dart:io';

import 'package:benaa_content/benaa_content.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final validator = ContentValidator(ContentRegistry.bundled());

  List<String> keys(ValidationReport r) => [
    for (final i in r.issues)
      '${i.isError ? 'E' : 'W'} ${i.code} ${i.file} ${i.path}',
  ];

  group('sample library in content/', () {
    test('is valid, without warnings', () {
      final r = validator.validate(repoContent);
      expect(r.issues.map((i) => i.format()), isEmpty);
      expect(r.counts['activities'], 3);
      expect(r.counts['contentSets'], 1);
    });

    test('has an activity in Arabic only (NFR-L10N-10)', () {
      final a = readJson(repoContent, 'shared/activities/ACT-SRT-0001.json');
      expect(a['locales'], ['ar']);
      expect(
        File('${repoContent.path}/en/activities/ACT-SRT-0001.json')
            .existsSync(),
        isFalse,
      );
    });

    test('contains only draft content and no clinical levels', () {
      for (final f in Directory(
        '${repoContent.path}/shared/activities',
      ).listSync()) {
        if (f.path.endsWith('.manifest.json')) continue;
        final rel = f.path.substring(repoContent.path.length + 1);
        final a = readJson(repoContent, rel);
        expect((a['review']! as Map)['status'], 'draft');
        expect(a['developmentalLevel'], isNull);
        expect((a['successCriteria']! as Map)['value'], isNull);
      }
    });
  });

  group('broken fixture', () {
    late ValidationReport report;
    setUpAll(() => report = validator.validate(brokenFixture));

    test('fails', () => expect(report.isValid, isFalse));

    final expected = <String>[
      r'E engine-params shared/activities/ACT-ODD-0901.json $.engineParams.itemsPerTrial',
      r'E engine-params shared/activities/ACT-ODD-0901.json $.engineParams.basis',
      r'E engine-params shared/activities/ACT-ODD-0901.json $.engineParams.speed',
      r'E budget shared/activities/ACT-ODD-0901.manifest.json $.assets[0].file',
      r'E skill-eligible shared/activities/ACT-MEM-0901.json $.targetSkills.primary',
      r'E skill shared/activities/ACT-MEM-0901.json $.targetSkills.secondary[0]',
      r'E domain shared/activities/ACT-MEM-0901.json $.domain',
      r'E locale-missing shared/activities/ACT-SND-0901.json $.locales[1]',
      r'E asset-missing ar/activities/ACT-SND-0901.json $.instructions.audio',
      r'E manifest-missing ar/activities/ACT-SND-0901.json $.instructions.audio',
      r'E review shared/activities/ACT-SRT-0901.json $.review.approvedBy',
      r'E review shared/activities/ACT-SRT-0901.json $.review.status',
      r'E tts-status ar/activities/ACT-SRT-0901.json $.instructions.audio',
      r'E placeholder-status ar/activities/ACT-SRT-0901.json $.instructions.audio',
      r'E tts-status shared/activities/ACT-SRT-0901.json $.review.status',
      r'E placeholder-status shared/activities/ACT-SRT-0901.json $.review.status',
      r'E schema shared/activities/ACT-MAT-0901.json $.questionCount',
      r'E schema shared/activities/ACT-MAT-0901.json $.hints',
      r'E schema shared/activities/ACT-MAT-0901.json $.timeLimit.scope',
      r'E schema shared/activities/ACT-MAT-0901.json $.timeLimit.seconds',
      r'E schema shared/activities/ACT-MAT-0901.json $.title',
      r'E engine shared/activities/ACT-TRC-0901.json $.engineId',
      r'E json shared/activities/ACT-MEM-0902.json $',
      r'E asset-meta shared/content-sets/CS-STARTER-01.manifest.json $.assets[0].sha256',
      r'E locale-missing en/content-sets/CS-STARTER-01.json $.items.duck',
      r'E engine-content shared/activities/ACT-MEM-0001.json $.contentRef.itemTags',
    ];
    for (final e in expected) {
      test('reports $e', () => expect(keys(report), contains(e)));
    }

    test('reports nothing else', () {
      expect(
        keys(report).where((k) => k.startsWith('E ')).toSet(),
        expected.toSet(),
      );
    });

    test('messages name the problem', () {
      final m = {
        for (final i in report.issues) '${i.file} ${i.path}': i.message,
      };
      expect(
        m[r'shared/activities/ACT-ODD-0901.json $.engineParams.itemsPerTrial'],
        'expected integer, got string "4" (ENG.ODD_ONE_OUT)',
      );
      expect(
        m[r'shared/activities/ACT-MEM-0902.json $'],
        startsWith('invalid JSON at line 5, column 1'),
      );
    });
  });

  group('single changes to a copy of the sample library', () {
    late Directory dir;
    setUp(() => dir = copyToTemp(repoContent));
    tearDown(() => dir.deleteSync(recursive: true));

    ValidationReport run() => validator.validate(dir);

    void edit(String rel, void Function(Map<String, Object?> j) change) {
      final j = readJson(dir, rel);
      change(j);
      writeJson(dir, rel, j);
    }

    for (final field in [
      'domain',
      'targetSkills',
      'developmentalLevel',
      'difficulty',
      'questionCount',
      'distractorCount',
      'timeLimit',
      'prompts',
      'hints',
      'reinforcement',
      'successCriteria',
      'accessibility',
    ]) {
      test('missing brief section 6 field $field fails (FR-LIB-02)', () {
        edit('shared/activities/ACT-MEM-0001.json', (j) => j.remove(field));
        expect(
          keys(run()),
          contains('E schema shared/activities/ACT-MEM-0001.json \$.$field'),
        );
      });
    }

    test('missing objective in a locale file fails', () {
      edit('en/activities/ACT-MEM-0001.json', (j) => j.remove('objective'));
      expect(
        keys(run()),
        contains(r'E schema en/activities/ACT-MEM-0001.json $.objective'),
      );
    });

    test('locale file for a locale the activity does not list fails', () {
      writeJson(
        dir,
        'en/activities/ACT-SRT-0001.json',
        readJson(dir, 'en/activities/ACT-MEM-0001.json')
          ..['activityId'] = 'ACT-SRT-0001',
      );
      expect(
        keys(run()),
        contains(r'E locale-extra en/activities/ACT-SRT-0001.json $.locale'),
      );
    });

    test('Arabic audio path in the English file fails', () {
      edit('en/activities/ACT-SND-0001.json', (j) {
        (j['instructions']! as Map)['audio'] =
            'ar/audio/instructions/aud_ar_instr_sound_tap_picture.m4a';
      });
      expect(
        keys(run()),
        contains(
          r'E locale-path en/activities/ACT-SND-0001.json $.instructions.audio',
        ),
      );
    });

    test('TTS audio in review fails; recorded audio passes', () {
      edit('shared/activities/ACT-SND-0001.json', (j) {
        (j['review']! as Map)['status'] = 'in_review';
      });
      expect(
        keys(run()),
        containsAll(<String>[
          r'E tts-status ar/activities/ACT-SND-0001.json $.instructions.audio',
          r'E tts-status shared/activities/ACT-SND-0001.json $.review.status',
        ]),
      );
    });

    test('adaptation bounds must contain the parameter value', () {
      edit('shared/activities/ACT-MEM-0001.json', (j) {
        (j['adaptation']! as Map)['bounds'] = {
          'pairCount': [4, 6],
          'layout': [1, 2],
        };
      });
      expect(
        keys(run()),
        containsAll(<String>[
          r'E adaptation shared/activities/ACT-MEM-0001.json $.adaptation.bounds.pairCount',
          r'E adaptation shared/activities/ACT-MEM-0001.json $.adaptation.bounds.layout',
        ]),
      );
    });

    test('not enough items for the parameters fails', () {
      edit('shared/activities/ACT-SND-0001.json', (j) {
        (j['engineParams']! as Map)['optionsCount'] = 4;
      });
      expect(
        keys(run()),
        contains(
          r'E capacity shared/activities/ACT-SND-0001.json $.engineParams.optionsCount',
        ),
      );
    });

    test('category sort needs enough categories and bin pictures', () {
      edit('shared/activities/ACT-SRT-0001.json', (j) {
        (j['engineParams']! as Map)['binCount'] = 3;
      });
      expect(
        keys(run()),
        contains(
          r'E capacity shared/activities/ACT-SRT-0001.json $.engineParams.binCount',
        ),
      );
    });

    test('odd one out needs the basis tag on every item', () {
      final a = readJson(dir, 'shared/activities/ACT-MEM-0001.json')
        ..['activityId'] = 'ACT-ODD-0001'
        ..['engineId'] = 'ENG.ODD_ONE_OUT'
        ..['domain'] = 'COG'
        ..['targetSkills'] = {'primary': 'COG.CLS', 'secondary': <String>[]}
        ..['locales'] = ['ar']
        ..['prompts'] = {
          'visual': {'showLabels': false},
          'auditory': {'autoplayInstruction': true, 'itemNameOnFlip': false},
        }
        ..['engineParams'] = {
          'itemsPerTrial': 3,
          'basis': 'colour',
          'askWhy': false,
        };
      writeJson(dir, 'shared/activities/ACT-ODD-0001.json', a);
      writeJson(
        dir,
        'ar/activities/ACT-ODD-0001.json',
        readJson(dir, 'ar/activities/ACT-MEM-0001.json')
          ..['activityId'] = 'ACT-ODD-0001',
      );
      final r = run();
      expect(
        keys(r),
        contains(
          r'E engine-content shared/activities/ACT-ODD-0001.json $.contentRef.itemTags',
        ),
      );
      // Restricting to fruit (all have a colour) makes it valid.
      edit('shared/activities/ACT-ODD-0001.json', (j) {
        (j['contentRef']! as Map)['itemTags'] = {'category': 'fruit'};
      });
      expect(keys(run()).where((k) => k.startsWith('E ')), isEmpty);
    });

    test('a changed asset no longer matches its manifest hash', () {
      File('${dir.path}/shared/sounds/snd_cat_meow.m4a')
          .writeAsBytesSync([1, 2, 3], mode: FileMode.append);
      expect(
        keys(run()).where((k) => k.contains('asset-meta')),
        hasLength(2), // bytes and sha256
      );
    });

    test('an asset file outside every manifest is a warning', () {
      File('${dir.path}/shared/images/starter/img_starter_extra.png')
          .writeAsBytesSync(
            File('${dir.path}/shared/images/starter/img_starter_cat.png')
                .readAsBytesSync(),
          );
      final r = run();
      expect(r.isValid, isTrue);
      expect(
        keys(r),
        contains(r'W orphan shared/images/starter/img_starter_extra.png $'),
      );
    });

    test('missing budgets file fails (NFR-PERF-05)', () {
      File('${dir.path}/budgets.json').deleteSync();
      expect(keys(run()), contains(r'E budget budgets.json $'));
    });

    test('approved content needs hashes, approver and recorded audio', () {
      edit('shared/content-sets/CS-STARTER-01.manifest.json', (j) {
        for (final a in (j['assets']! as List).cast<Map<String, Object?>>()) {
          a['bytes'] = null;
          a['sha256'] = null;
          a['placeholder'] = false;
          if (a['kind'] == 'audio') a['audioOrigin'] = 'recorded';
        }
      });
      edit('shared/content-sets/CS-STARTER-01.json', (j) {
        j['review'] = {
          'status': 'approved',
          'approvedBy': 'SPEC-REF-001',
          'date': '2027-01-15',
        };
      });
      final r = run();
      expect(keys(r).where((k) => k.startsWith('E manifest-hash')), isNotEmpty);
      expect(keys(r).where((k) => k.contains('tts-status')), isEmpty);
    });
  });
}
