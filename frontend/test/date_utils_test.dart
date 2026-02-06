import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/utils/date_utils.dart';

void main() {
  test('initialDateFrom parses valid ISO date', () {
    final date = initialDateFrom('2026-01-20');
    expect(date.year, 2026);
    expect(date.month, 1);
    expect(date.day, 20);
  });

  test('initialDateFrom falls back on invalid date', () {
    final before = DateTime.now();
    final parsed = initialDateFrom('not-a-date');
    expect(parsed.isAfter(before.subtract(const Duration(seconds: 1))), isTrue);
  });

  test('formatIsoDate returns padded date', () {
    final formatted = formatIsoDate(DateTime(2026, 1, 5));
    expect(formatted, '2026-01-05');
  });

  test('formatDisplayDate handles invalid input', () {
    expect(formatDisplayDate(''), '');
    expect(formatDisplayDate('not-a-date'), 'not-a-date');
  });

  test('formatDisplayDate formats valid date', () {
    final formatted = formatDisplayDate('2026-01-05');
    expect(formatted.contains('2026'), isTrue);
  });
}
