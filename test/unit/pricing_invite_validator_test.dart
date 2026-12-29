import 'dart:math';

import 'package:creator_course_studio/features/courses/domain/plan_quota_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PKR pricing validation', () {
    test('accepts free (0) and valid PKR tuition amounts up to max cap', () {
      expect(PlanQuotaValidator.validatePkrPrice('0'), isNull);
      expect(PlanQuotaValidator.validatePkrPrice('1999'), isNull);
      expect(PlanQuotaValidator.validatePkrPrice('  2499  '), isNull);
      expect(PlanQuotaValidator.validatePkrPrice('5000000'), isNull);
    });

    test('rejects negative, empty, non-integer, and excessive PKR amounts', () {
      expect(PlanQuotaValidator.validatePkrPrice(null), isNotNull);
      expect(PlanQuotaValidator.validatePkrPrice(''), isNotNull);
      expect(PlanQuotaValidator.validatePkrPrice('-1'), isNotNull);
      expect(PlanQuotaValidator.validatePkrPrice('-2499'), isNotNull);
      expect(PlanQuotaValidator.validatePkrPrice('1999.50'), isNotNull);
      expect(PlanQuotaValidator.validatePkrPrice('PKR 1999'), isNotNull);
      expect(PlanQuotaValidator.validatePkrPrice('5000001'), isNotNull);
    });
  });

  group('Invite code normalization, formatting & matching', () {
    test('normalizes lowercase and padded invite codes cleanly', () {
      expect(PlanQuotaValidator.normalizeInviteCode(' figma26 '), 'FIGMA26');
      expect(PlanQuotaValidator.normalizeInviteCode('reels26\n'), 'REELS26');
      expect(PlanQuotaValidator.normalizeInviteCode('pkai2026'), 'PKAI2026');
    });

    test('validates 4-12 char alphanumeric invite codes and rejects bad inputs',
        () {
      expect(PlanQuotaValidator.validateInviteCode('FIGMA26'), isNull);
      expect(PlanQuotaValidator.validateInviteCode('reels26'), isNull);
      expect(PlanQuotaValidator.validateInviteCode('PKAI2026'), isNull);

      expect(PlanQuotaValidator.validateInviteCode(null), isNotNull);
      expect(PlanQuotaValidator.validateInviteCode(''), isNotNull);
      expect(PlanQuotaValidator.validateInviteCode('ABC'), isNotNull);
      expect(
        PlanQuotaValidator.validateInviteCode('ABCDEFGHIJKLM'),
        isNotNull,
      );
      expect(PlanQuotaValidator.validateInviteCode('FIGMA-26'), isNotNull);
      expect(PlanQuotaValidator.validateInviteCode('FIGMA 26'), isNotNull);
    });

    test('generateInviteCode is deterministic with seeded Random and avoids 0/O/1/I',
        () {
      final codeA = PlanQuotaValidator.generateInviteCode(random: Random(7));
      final codeB = PlanQuotaValidator.generateInviteCode(random: Random(7));
      expect(codeA, equals(codeB));
      expect(codeA.length, 8);

      for (var seed = 0; seed < 50; seed++) {
        final generated =
            PlanQuotaValidator.generateInviteCode(random: Random(seed));
        expect(generated.contains('0'), isFalse);
        expect(generated.contains('O'), isFalse);
        expect(generated.contains('1'), isFalse);
        expect(generated.contains('I'), isFalse);
        expect(PlanQuotaValidator.validateInviteCode(generated), isNull);
      }
    });
  });

  group('Course title safety validator', () {
    test('accepts normal Pakistani course titles and blocks XSS/oversized titles',
        () {
      expect(
        PlanQuotaValidator.validateSafeTitle(
          'UI/UX & Figma Design Systems for Global Clients',
        ),
        isNull,
      );
      expect(PlanQuotaValidator.validateSafeTitle('Hi'), isNotNull);
      expect(PlanQuotaValidator.validateSafeTitle('A' * 141), isNotNull);
      expect(
        PlanQuotaValidator.validateSafeTitle('<script>alert(1)</script>Course'),
        isNotNull,
      );
    });
  });
}
