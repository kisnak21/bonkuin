import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RupiahFormatter', () {
    test('formats Rupiah values with Indonesian dot thousand separators', () {
      expect(RupiahFormatter.format(0), 'Rp 0');
      expect(RupiahFormatter.format(500), 'Rp 500');
      expect(RupiahFormatter.format(25000), 'Rp 25.000');
      expect(RupiahFormatter.format(1250000), 'Rp 1.250.000');
      expect(RupiahFormatter.format(25000, negative: true), '-Rp 25.000');
      expect(RupiahFormatter.format(25000, withPrefix: false), '25.000');
    });

    test('formats and shifts YYYY-MM month strings in Indonesian', () {
      expect(RupiahFormatter.formatYearMonth(DateTime(2026, 12, 13)), '2026-12');
      expect(RupiahFormatter.formatYearMonth(DateTime(2026, 1, 5)), '2026-01');
      expect(RupiahFormatter.formatMonthLabel('2026-12'), 'Des 2026');
      expect(RupiahFormatter.formatMonthLabel('2026-01'), 'Jan 2026');
      expect(RupiahFormatter.shiftMonth('2026-12', 1), '2027-01');
      expect(RupiahFormatter.shiftMonth('2026-01', -1), '2025-12');
    });

    test('formats relative Indonesian date headers', () {
      final now = DateTime(2026, 12, 13, 15, 30);
      expect(
        RupiahFormatter.formatGroupDate(DateTime(2026, 12, 13), now: now),
        'Hari ini',
      );
      expect(
        RupiahFormatter.formatGroupDate(DateTime(2026, 12, 12), now: now),
        'Kemarin',
      );
      expect(
        RupiahFormatter.formatGroupDate(DateTime(2026, 12, 10), now: now),
        '10 Des 2026',
      );
    });
  });
}
