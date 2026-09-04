import '../../domain/entities/personal_transaction_enums.dart';

extension PersonalTransactionTypeDisplay on PersonalTransactionType {
  String get label {
    return switch (this) {
      PersonalTransactionType.income => 'Income',
      PersonalTransactionType.expense => 'Expense',
    };
  }
}

extension PaymentMethodDisplay on PaymentMethod {
  String get label {
    return switch (this) {
      PaymentMethod.cash => 'Cash',
      PaymentMethod.debitCard => 'Debit card',
      PaymentMethod.creditCard => 'Credit card',
      PaymentMethod.bankTransfer => 'Bank transfer',
      PaymentMethod.duitNowQr => 'DuitNow QR',
      PaymentMethod.touchNGoEWallet => "Touch 'n Go eWallet",
      PaymentMethod.grabPay => 'GrabPay',
      PaymentMethod.shopeePay => 'ShopeePay',
      PaymentMethod.boost => 'Boost',
      PaymentMethod.mae => 'MAE',
      PaymentMethod.eWallet => 'Other e-wallet',
      PaymentMethod.other => 'Other',
    };
  }
}

extension PersonalTransactionSourceDisplay on PersonalTransactionSource {
  String get label {
    return switch (this) {
      PersonalTransactionSource.manual => 'Manual entry',
      PersonalTransactionSource.receipt => 'Receipt',
      PersonalTransactionSource.groupExpense => 'Group expense',
      PersonalTransactionSource.settlement => 'Settlement',
      PersonalTransactionSource.recurringExpense => 'Recurring expense',
    };
  }
}
