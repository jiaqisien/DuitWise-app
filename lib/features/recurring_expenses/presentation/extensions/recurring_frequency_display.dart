import '../../domain/entities/recurring_expense_enums.dart';

extension RecurringFrequencyDisplay on RecurringFrequency {
  String get unitLabel {
    return switch (this) {
      RecurringFrequency.daily => 'Day(s)',
      RecurringFrequency.weekly => 'Week(s)',
      RecurringFrequency.monthly => 'Month(s)',
      RecurringFrequency.yearly => 'Year(s)',
    };
  }

  String description(int interval) {
    if (interval == 1) {
      return switch (this) {
        RecurringFrequency.daily => 'Repeats every day',
        RecurringFrequency.weekly => 'Repeats every week',
        RecurringFrequency.monthly => 'Repeats every month',
        RecurringFrequency.yearly => 'Repeats every year',
      };
    }

    final pluralUnit = switch (this) {
      RecurringFrequency.daily => 'days',
      RecurringFrequency.weekly => 'weeks',
      RecurringFrequency.monthly => 'months',
      RecurringFrequency.yearly => 'years',
    };

    return 'Repeats every $interval $pluralUnit';
  }
}
