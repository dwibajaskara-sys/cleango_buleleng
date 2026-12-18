import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/core/utils/validators.dart';

void main() {
  group('Validators', () {
    test('rejects empty values and malformed email addresses', () {
      expect(Validators.requiredField('  '), isNotNull);
      expect(Validators.email('bukan-email'), isNotNull);
      expect(Validators.email('user@example.com'), isNull);
    });

    test('applies address, note, and integer range constraints', () {
      expect(Validators.address('Jalan'), isNotNull);
      expect(Validators.address('Jalan Melati No. 1'), isNull);
      expect(Validators.optionalNote(''), isNull);
      expect(Validators.optionalNote('x' * 201), isNotNull);
      expect(
        Validators.integerInRange('0', minimum: 1, maximum: 500),
        isNotNull,
      );
      expect(Validators.integerInRange('8', minimum: 1, maximum: 8), isNull);
      expect(
        Validators.integerInRange('1.5', minimum: 1, maximum: 8),
        isNotNull,
      );
    });

    test('uses fallback schedule limits when settings are not supplied', () {
      final now = DateTime(2026, 12, 18, 12);

      expect(
        Validators.scheduledAt(now.add(const Duration(hours: 1)), now: now),
        isNotNull,
      );
      expect(
        Validators.scheduledAt(now.add(const Duration(hours: 2)), now: now),
        isNull,
      );
      expect(
        Validators.scheduledAt(
          now.add(const Duration(days: 7, minutes: 1)),
          now: now,
        ),
        isNotNull,
      );
    });

    test('uses externally supplied schedule limits at both boundaries', () {
      final now = DateTime(2026, 12, 18, 12);

      expect(
        Validators.scheduledAt(
          now.add(const Duration(hours: 2, minutes: 59)),
          now: now,
          minimumHours: 3,
          maximumDays: 5,
        ),
        isNotNull,
      );
      expect(
        Validators.scheduledAt(
          now.add(const Duration(hours: 3)),
          now: now,
          minimumHours: 3,
          maximumDays: 5,
        ),
        isNull,
      );
      expect(
        Validators.scheduledAt(
          now.add(const Duration(days: 5)),
          now: now,
          minimumHours: 3,
          maximumDays: 5,
        ),
        isNull,
      );
      expect(
        Validators.scheduledAt(
          now.add(const Duration(days: 5, minutes: 1)),
          now: now,
          minimumHours: 3,
          maximumDays: 5,
        ),
        isNotNull,
      );
    });
  });
}
