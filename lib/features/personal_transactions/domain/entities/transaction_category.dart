import 'personal_transaction_enums.dart';

class TransactionCategory {
  const TransactionCategory({
    required this.id,
    required this.name,
    required this.type,
  });

  final String id;
  final String name;
  final PersonalTransactionType type;
}

abstract final class PredefinedTransactionCategories {
  static const income = [
    TransactionCategory(
      id: 'income_salary',
      name: 'Salary',
      type: PersonalTransactionType.income,
    ),
    TransactionCategory(
      id: 'income_allowance',
      name: 'Allowance',
      type: PersonalTransactionType.income,
    ),
    TransactionCategory(
      id: 'income_pocket_money',
      name: 'Pocket money',
      type: PersonalTransactionType.income,
    ),
    TransactionCategory(
      id: 'income_business',
      name: 'Business',
      type: PersonalTransactionType.income,
    ),
    TransactionCategory(
      id: 'income_freelance',
      name: 'Freelance',
      type: PersonalTransactionType.income,
    ),
    TransactionCategory(
      id: 'income_investment',
      name: 'Investment',
      type: PersonalTransactionType.income,
    ),
    TransactionCategory(
      id: 'income_gift',
      name: 'Gift',
      type: PersonalTransactionType.income,
    ),
    TransactionCategory(
      id: 'income_refund',
      name: 'Refund',
      type: PersonalTransactionType.income,
    ),
    TransactionCategory(
      id: 'income_other',
      name: 'Other income',
      type: PersonalTransactionType.income,
    ),
  ];

  static const expenses = [
    TransactionCategory(
      id: 'expense_food',
      name: 'Food and dining',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_transport',
      name: 'Transport',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_shopping',
      name: 'Shopping',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_bills',
      name: 'Bills and utilities',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_housing',
      name: 'Housing',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_healthcare',
      name: 'Healthcare',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_education',
      name: 'Education',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_entertainment',
      name: 'Entertainment',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_travel',
      name: 'Travel',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_personal_care',
      name: 'Personal care',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_insurance',
      name: 'Insurance',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_debt_repayment',
      name: 'Debt repayment',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_other',
      name: 'Other expense',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_groceries',
      name: 'Groceries',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_mobile_internet',
      name: 'Mobile and internet',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_sports_fitness',
      name: 'Sports and fitness',
      type: PersonalTransactionType.expense,
    ),
    TransactionCategory(
      id: 'expense_gifts_donations',
      name: 'Gifts and donations',
      type: PersonalTransactionType.expense,
    ),
  ];

  static List<TransactionCategory> forType(PersonalTransactionType type) {
    return switch (type) {
      PersonalTransactionType.income => income,
      PersonalTransactionType.expense => expenses,
    };
  }

  static bool isValid({
    required String categoryId,
    required PersonalTransactionType type,
  }) {
    return forType(type).any((category) => category.id == categoryId);
  }

  static String nameFor(String categoryId) {
    final categories = [...income, ...expenses];

    return categories
        .firstWhere(
          (category) => category.id == categoryId,
          orElse: () => const TransactionCategory(
            id: 'unknown',
            name: 'Unknown',
            type: PersonalTransactionType.expense,
          ),
        )
        .name;
  }
}
