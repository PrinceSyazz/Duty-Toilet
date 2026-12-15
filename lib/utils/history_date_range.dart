enum HistoryPeriod { daily, weekly, monthly, custom }

class HistoryDateRange {
  const HistoryDateRange({
    required this.startInclusive,
    required this.endExclusive,
  });

  final DateTime startInclusive;
  final DateTime endExclusive;
}

HistoryDateRange buildHistoryDateRange({
  required HistoryPeriod period,
  required DateTime selectedDate,
  required DateTime customStart,
  required DateTime customEnd,
}) {
  final selectedDay = DateTime(
    selectedDate.year,
    selectedDate.month,
    selectedDate.day,
  );
  switch (period) {
    case HistoryPeriod.daily:
      return HistoryDateRange(
        startInclusive: selectedDay,
        endExclusive: selectedDay.add(const Duration(days: 1)),
      );
    case HistoryPeriod.weekly:
      final start = selectedDay.subtract(
        Duration(days: selectedDay.weekday - DateTime.monday),
      );
      return HistoryDateRange(
        startInclusive: start,
        endExclusive: start.add(const Duration(days: 7)),
      );
    case HistoryPeriod.monthly:
      final start = DateTime(selectedDay.year, selectedDay.month);
      return HistoryDateRange(
        startInclusive: start,
        endExclusive: DateTime(start.year, start.month + 1),
      );
    case HistoryPeriod.custom:
      final start = DateTime(
        customStart.year,
        customStart.month,
        customStart.day,
      );
      final end = DateTime(customEnd.year, customEnd.month, customEnd.day);
      if (end.isBefore(start)) {
        throw ArgumentError('The end date must not be before the start date.');
      }
      return HistoryDateRange(
        startInclusive: start,
        endExclusive: end.add(const Duration(days: 1)),
      );
  }
}
