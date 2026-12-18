import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/core/utils/formatters.dart';

void main() {
  group('Formatters', () {
    test('formats Rupiah and Indonesian decimal distance', () {
      expect(Formatters.rupiah(60000), 'Rp60.000');
      expect(Formatters.distance(2.4), '2,4 km');
      expect(Formatters.distance(2), '2 km');
    });

    test('formats UTC timestamps in WITA', () {
      final value = DateTime.utc(2026, 12, 17, 6, 5);

      expect(Formatters.date(value), '17 Des 2026');
      expect(Formatters.time(value), '14:05 WITA');
      expect(Formatters.dateTime(value), '17 Des 2026, 14:05 WITA');
    });

    test('rejects invalid numeric display values', () {
      expect(() => Formatters.rupiah(double.nan), throwsArgumentError);
      expect(() => Formatters.distance(-1), throwsArgumentError);
      expect(() => Formatters.distance(double.infinity), throwsArgumentError);
    });
  });
}
