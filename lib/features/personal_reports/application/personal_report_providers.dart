import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../personal_transactions/application/personal_transaction_providers.dart';
import '../domain/entities/personal_financial_report.dart';
import '../domain/entities/personal_report_period.dart';
import '../domain/services/personal_financial_report_calculator.dart';

class PersonalReportPeriodNotifier extends Notifier<PersonalReportPeriod> {
  @override
  PersonalReportPeriod build() {
    return PersonalReportPeriod.currentMonth;
  }

  void selectPeriod(PersonalReportPeriod period) {
    state = period;
  }
}

final personalReportPeriodProvider =
    NotifierProvider<PersonalReportPeriodNotifier, PersonalReportPeriod>(
      PersonalReportPeriodNotifier.new,
    );

final personalFinancialReportProvider =
    Provider.autoDispose<AsyncValue<PersonalFinancialReport>>((ref) {
      final selectedPeriod = ref.watch(personalReportPeriodProvider);
      final transactions = ref.watch(personalTransactionsProvider);

      final dateRange = selectedPeriod.dateRange(DateTime.now());

      return transactions.whenData((items) {
        return PersonalFinancialReportCalculator.calculate(
          transactions: items,
          startAt: dateRange.startAt,
          endAt: dateRange.endAt,
        );
      });
    });
