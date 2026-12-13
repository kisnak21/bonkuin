/// Formatting helpers for Indonesian Rupiah currency and YYYY-MM dates.
abstract final class RupiahFormatter {
  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String format(
    int amount, {
    bool withPrefix = true,
    bool negative = false,
  }) {
    final isNeg = negative || amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    final sign = isNeg ? '-' : '';
    final prefix = withPrefix ? 'Rp ' : '';
    return '$sign$prefix$buffer';
  }

  static String formatYearMonth(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month';
  }

  /// Formats [date] as a YYYY-MM-DD calendar date string for the API.
  static String formatApiDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  /// Parses an API YYYY-MM-DD date string into a local calendar [DateTime].
  static DateTime parseApiDate(String rawDate) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(rawDate.trim());
    if (match == null) {
      throw FormatException('Invalid API calendar date', rawDate);
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      throw FormatException('Non-existent calendar date', rawDate);
    }
    return parsed;
  }

  static String formatMonthLabel(String yearMonth) {
    final parts = yearMonth.split('-');
    if (parts.length != 2) return yearMonth;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) {
      return yearMonth;
    }
    return '${_shortMonths[month - 1]} $year';
  }

  static String shiftMonth(String yearMonth, int deltaMonths) {
    final parts = yearMonth.split('-');
    if (parts.length != 2) return yearMonth;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null) return yearMonth;
    final shifted = DateTime(year, month + deltaMonths, 1);
    return formatYearMonth(shifted);
  }

  static String formatGroupDate(DateTime date, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(date.year, date.month, date.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) return 'Hari ini';
    if (diffDays == 1) return 'Kemarin';
    final monthLabel = _shortMonths[target.month - 1];
    return '${target.day} $monthLabel ${target.year}';
  }
}
