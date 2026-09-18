import 'package:duitwise/core/domain/value_objects/money.dart';
import 'package:duitwise/features/personal_reports/domain/services/personal_financial_report_calculator.dart';
import 'package:duitwise/features/personal_transactions/domain/entities/personal_transaction.dart';
import 'package:duitwise/features/personal_transactions/domain/entities/personal_transaction_enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PersonalTransaction createTransaction({
    required String id,
    required PersonalTransactionType type,
    required int amountMinor,
    required String categoryId,
    required DateTime occurredAt,
    PersonalTransactionStatus status =
        PersonalTransactionStatus.confirmed,
  }) {
    return PersonalTransaction(
      id: id,
      ownerId: 'user-1',
      type: type,
      amount: Money(minorUnits: amountMinor),
      occurredAt: occurredAt,
      categoryId: categoryId,
      paymentMethod: PaymentMethod.cash,
      source: PersonalTransactionSource.manual,
      status: status,
      aiAssisted: false,
    );
  }

  group('PersonalFinancialReportCalculator', () {
    test('calculates income, expenses and balance', () {
      final transactions = [
        createTransaction(
          id: 'income-1',
          type: PersonalTransactionType.income,
          amountMinor: 200000,
          categoryId: 'income_salary',
          occurredAt: DateTime(2026, 6, 1),
        ),
        createTransaction(
          id: 'expense-1',
          type: PersonalTransactionType.expense,
          amountMinor: 50000,
          categoryId: 'expense_food',
          occurredAt: DateTime(2026, 6, 5),
        ),
        createTransaction(
          id: 'expense-2',
          type: PersonalTransactionType.expense,
          amountMinor: 25000,
          categoryId: 'expense_transport',
          occurredAt: DateTime(2026, 6, 10),
        ),
      ];

      final report = PersonalFinancialReportCalculator.calculate(
        transactions: transactions,
        startAt: DateTime(2026, 6, 1),
        endAt: DateTime(2026, 6, 30, 23, 59, 59),
      );

      expect(report.totalIncomeMinor, 200000);
      expect(report.totalExpenseMinor, 75000);
      expect(report.balanceMinor, 125000);
    });

    test('groups expenses by category', () {
      final transactions = [
        createTransaction(
          id: 'food-1',
          type: PersonalTransactionType.expense,
          amountMinor: 2000,
          categoryId: 'expense_food',
          occurredAt: DateTime(2026, 6, 2),
        ),
        createTransaction(
          id: 'food-2',
          type: PersonalTransactionType.expense,
          amountMinor: 3000,
          categoryId: 'expense_food',
          occurredAt: DateTime(2026, 6, 3),
        ),
        createTransaction(
          id: 'transport-1',
          type: PersonalTransactionType.expense,
          amountMinor: 1500,
          categoryId: 'expense_transport',
          occurredAt: DateTime(2026, 6, 4),
        ),
      ];

      final report = PersonalFinancialReportCalculator.calculate(
        transactions: transactions,
        startAt: DateTime(2026, 6, 1),
        endAt: DateTime(2026, 6, 30, 23, 59, 59),
      );

      expect(
        report.expenseByCategoryMinor['expense_food'],
        5000,
      );
      expect(
        report.expenseByCategoryMinor['expense_transport'],
        1500,
      );
    });

    test('groups expenses by month in chronological order', () {
      final transactions = [
        createTransaction(
          id: 'february',
          type: PersonalTransactionType.expense,
          amountMinor: 4000,
          categoryId: 'expense_food',
          occurredAt: DateTime(2026, 2, 10),
        ),
        createTransaction(
          id: 'january',
          type: PersonalTransactionType.expense,
          amountMinor: 3000,
          categoryId: 'expense_food',
          occurredAt: DateTime(2026, 1, 10),
        ),
      ];

      final report = PersonalFinancialReportCalculator.calculate(
        transactions: transactions,
        startAt: DateTime(2026, 1, 1),
        endAt: DateTime(2026, 12, 31, 23, 59, 59),
      );

      expect(report.monthlyExpenseTotals.length, 2);
      expect(report.monthlyExpenseTotals[0].month, 1);
      expect(report.monthlyExpenseTotals[0].amountMinor, 3000);
      expect(report.monthlyExpenseTotals[1].month, 2);
      expect(report.monthlyExpenseTotals[1].amountMinor, 4000);
    });

    test('ignores cancelled and out-of-period transactions', () {
      final transactions = [
        createTransaction(
          id: 'cancelled',
          type: PersonalTransactionType.expense,
          amountMinor: 5000,
          categoryId: 'expense_food',
          occurredAt: DateTime(2026, 6, 5),
          status: PersonalTransactionStatus.cancelled,
        ),
        createTransaction(
          id: 'outside-period',
          type: PersonalTransactionType.expense,
          amountMinor: 8000,
          categoryId: 'expense_food',
          occurredAt: DateTime(2026, 5, 31),
        ),
      ];

      final report = PersonalFinancialReportCalculator.calculate(
        transactions: transactions,
        startAt: DateTime(2026, 6, 1),
        endAt: DateTime(2026, 6, 30, 23, 59, 59),
      );

      expect(report.totalExpenseMinor, 0);
      expect(report.expenseByCategoryMinor, isEmpty);
      expect(report.monthlyExpenseTotals, isEmpty);
    });

    test('rejects an invalid reporting period', () {
      expect(
        () => PersonalFinancialReportCalculator.calculate(
          transactions: const [],
          startAt: DateTime(2026, 7, 1),
          endAt: DateTime(2026, 6, 1),
        ),
        throwsArgumentError,
      );
    });
  });
}