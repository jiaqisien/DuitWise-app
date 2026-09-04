import 'package:flutter/material.dart';

abstract final class TransactionCategoryIcons {
  static IconData forCategory(String categoryId) {
    return switch (categoryId) {
      // Income
      'income_salary' => Icons.work_outline,
      'income_allowance' => Icons.account_balance_wallet_outlined,
      'income_pocket_money' => Icons.savings_outlined,
      'income_business' => Icons.business_center_outlined,
      'income_freelance' => Icons.laptop_mac_outlined,
      'income_investment' => Icons.trending_up,
      'income_gift' => Icons.card_giftcard,
      'income_refund' => Icons.currency_exchange,
      'income_other' => Icons.add_card_outlined,

      // Expenses
      'expense_food' => Icons.restaurant_outlined,
      'expense_groceries' => Icons.local_grocery_store_outlined,
      'expense_transport' => Icons.directions_car_outlined,
      'expense_shopping' => Icons.shopping_bag_outlined,
      'expense_bills' => Icons.receipt_long_outlined,
      'expense_mobile_internet' => Icons.phone_android_outlined,
      'expense_housing' => Icons.home_outlined,
      'expense_healthcare' => Icons.medical_services_outlined,
      'expense_sports_fitness' => Icons.fitness_center,
      'expense_education' => Icons.school_outlined,
      'expense_entertainment' => Icons.movie_outlined,
      'expense_travel' => Icons.flight_outlined,
      'expense_personal_care' => Icons.spa_outlined,
      'expense_insurance' => Icons.health_and_safety_outlined,
      'expense_debt_repayment' => Icons.payments_outlined,
      'expense_gifts_donations' => Icons.volunteer_activism_outlined,
      'expense_other' => Icons.category_outlined,

      _ => Icons.receipt_outlined,
    };
  }
}
