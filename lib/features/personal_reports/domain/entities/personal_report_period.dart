enum PersonalReportPeriod {
  currentMonth,
  lastThreeMonths,
  currentYear,
}

class PersonalReportDateRange {
  const PersonalReportDateRange({
    required this.startAt,
    required this.endAt,
  });

  final DateTime startAt;
  final DateTime endAt;
}

extension PersonalReportPeriodDetails on PersonalReportPeriod {
  String get label {
    return switch (this) {
      PersonalReportPeriod.currentMonth => 'This month',
      PersonalReportPeriod.lastThreeMonths => 'Last 3 months',
      PersonalReportPeriod.currentYear => 'This year',
    };
  }

  PersonalReportDateRange dateRange(DateTime referenceDate) {
    return switch (this) {
      PersonalReportPeriod.currentMonth => PersonalReportDateRange(
          startAt: DateTime(
            referenceDate.year,
            referenceDate.month,
          ),
          endAt: DateTime(
            referenceDate.year,
            referenceDate.month + 1,
          ).subtract(const Duration(microseconds: 1)),
        ),
      PersonalReportPeriod.lastThreeMonths => PersonalReportDateRange(
          startAt: DateTime(
            referenceDate.year,
            referenceDate.month - 2,
          ),
          endAt: DateTime(
            referenceDate.year,
            referenceDate.month + 1,
          ).subtract(const Duration(microseconds: 1)),
        ),
      PersonalReportPeriod.currentYear => PersonalReportDateRange(
          startAt: DateTime(referenceDate.year),
          endAt: DateTime(
            referenceDate.year + 1,
          ).subtract(const Duration(microseconds: 1)),
        ),
    };
  }
}