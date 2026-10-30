enum PersonalReportMode { monthly, yearly }

class PersonalReportPeriod {
  const PersonalReportPeriod.monthly({required this.year, required this.month})
    : mode = PersonalReportMode.monthly;

  const PersonalReportPeriod.yearly({required this.year})
    : mode = PersonalReportMode.yearly,
      month = null;

  final PersonalReportMode mode;
  final int year;
  final int? month;

  bool get isMonthly => mode == PersonalReportMode.monthly;

  bool get isYearly => mode == PersonalReportMode.yearly;

  PersonalReportDateRange get dateRange {
    if (isMonthly) {
      final selectedMonth = month!;

      return PersonalReportDateRange(
        startAt: DateTime(year, selectedMonth),
        endAt: DateTime(
          year,
          selectedMonth + 1,
        ).subtract(const Duration(microseconds: 1)),
      );
    }

    return PersonalReportDateRange(
      startAt: DateTime(year),
      endAt: DateTime(year + 1).subtract(const Duration(microseconds: 1)),
    );
  }

  PersonalReportPeriod copyWith({
    PersonalReportMode? mode,
    int? year,
    int? month,
  }) {
    final nextMode = mode ?? this.mode;
    final nextYear = year ?? this.year;

    if (nextMode == PersonalReportMode.monthly) {
      return PersonalReportPeriod.monthly(
        year: nextYear,
        month: month ?? this.month ?? DateTime.now().month,
      );
    }

    return PersonalReportPeriod.yearly(year: nextYear);
  }
}

class PersonalReportDateRange {
  const PersonalReportDateRange({required this.startAt, required this.endAt});

  final DateTime startAt;
  final DateTime endAt;
}
