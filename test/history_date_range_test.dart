import 'package:duty/utils/history_date_range.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final day = DateTime(2026, 12, 16, 15, 30);

  test('daily range uses local midnight boundaries', () {
    final range = buildHistoryDateRange(
      period: HistoryPeriod.daily,
      selectedDate: day,
      customStart: day,
      customEnd: day,
    );

    expect(range.startInclusive, DateTime(2026, 12, 16));
    expect(range.endExclusive, DateTime(2026, 12, 17));
  });

  test('weekly range starts Monday and ends before the next Monday', () {
    final range = buildHistoryDateRange(
      period: HistoryPeriod.weekly,
      selectedDate: day,
      customStart: day,
      customEnd: day,
    );

    expect(range.startInclusive, DateTime(2026, 12, 14));
    expect(range.endExclusive, DateTime(2026, 12, 21));
  });

  test('monthly range handles the next month boundary', () {
    final range = buildHistoryDateRange(
      period: HistoryPeriod.monthly,
      selectedDate: DateTime(2024, 2, 29),
      customStart: day,
      customEnd: day,
    );

    expect(range.startInclusive, DateTime(2024, 2));
    expect(range.endExclusive, DateTime(2024, 3));
  });

  test('custom date range includes both selected days', () {
    final range = buildHistoryDateRange(
      period: HistoryPeriod.custom,
      selectedDate: day,
      customStart: DateTime(2026, 12, 15, 20),
      customEnd: DateTime(2026, 12, 16, 4),
    );

    expect(range.startInclusive, DateTime(2026, 12, 15));
    expect(range.endExclusive, DateTime(2026, 12, 17));
  });

  test('custom single day is valid and reversed range is rejected', () {
    final sameDay = buildHistoryDateRange(
      period: HistoryPeriod.custom,
      selectedDate: day,
      customStart: day,
      customEnd: day,
    );
    expect(sameDay.endExclusive.difference(sameDay.startInclusive).inDays, 1);

    expect(
      () => buildHistoryDateRange(
        period: HistoryPeriod.custom,
        selectedDate: day,
        customStart: DateTime(2026, 12, 17),
        customEnd: DateTime(2026, 12, 16),
      ),
      throwsArgumentError,
    );
  });
}
