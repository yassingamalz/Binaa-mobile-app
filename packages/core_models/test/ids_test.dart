import 'package:benaa_core_models/benaa_core_models.dart';
import 'package:test/test.dart';

void main() {
  group('SkillId', () {
    test('accepts taxonomy IDs and sub-skills', () {
      for (final id in ['COG.MEM', 'VIS.MEM', 'DLS.IND', 'COG.MEM.01']) {
        expect(SkillId(id).value, id);
      }
    });

    test('rejects malformed IDs', () {
      for (final id in [
        '',
        'cog.mem',
        'COG',
        'COG.ME',
        'COG.MEMO',
        'COG-MEM',
        'COG.MEM.1',
        'COG.MEM.001',
        'CO1.MEM',
        ' COG.MEM',
      ]) {
        expect(
          () => SkillId(id),
          throwsA(isA<ModelValidationException>()),
          reason: id,
        );
        expect(SkillId.tryParse(id), isNull, reason: id);
      }
    });

    test('exposes domain, skill code and parent', () {
      final sub = SkillId('COG.MEM.01');
      expect(sub.domain, DomainCode.cog);
      expect(sub.skillCode, 'MEM');
      expect(sub.isSubSkill, isTrue);
      expect(sub.parent, SkillId('COG.MEM'));
      expect(SkillId('COG.MEM').parent, isNull);
    });

    test('value equality and JSON form', () {
      expect(SkillId('ATT.VIS'), SkillId('ATT.VIS'));
      expect(SkillId('ATT.VIS').hashCode, SkillId('ATT.VIS').hashCode);
      expect(SkillId('ATT.VIS').toJson(), 'ATT.VIS');
    });
  });

  group('DomainCode', () {
    test('nine known domains in taxonomy order', () {
      expect(DomainCode.known.map((d) => d.value).toList(), [
        'COG',
        'ATT',
        'VIS',
        'AUD',
        'LNG',
        'MOT',
        'SOC',
        'ACA',
        'DLS',
      ]);
      expect(DomainCode('VIS').isKnown, isTrue);
      expect(DomainCode('XYZ').isKnown, isFalse);
    });

    test('rejects malformed codes', () {
      expect(() => DomainCode('co'), throwsA(isA<ModelValidationException>()));
      expect(() => DomainCode('COGS'), throwsFormatException);
    });
  });

  group('EngineId, ActivityId, ContentSetId', () {
    test('accept documented examples', () {
      expect(EngineId('ENG.MEMORY_CARDS').value, 'ENG.MEMORY_CARDS');
      expect(ActivityId('ACT-MEM-0001').value, 'ACT-MEM-0001');
      expect(ContentSetId('CS-ANIMALS-01').value, 'CS-ANIMALS-01');
    });

    test('reject malformed values', () {
      expect(() => EngineId('MEMORY_CARDS'), throwsFormatException);
      expect(() => EngineId('ENG.memory'), throwsFormatException);
      expect(() => ActivityId('ACT-MEM-1'), throwsFormatException);
      expect(() => ActivityId('act-mem-0001'), throwsFormatException);
      expect(() => ContentSetId('CS-ANIMALS'), throwsFormatException);
    });
  });
}
