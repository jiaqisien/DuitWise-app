enum PersonalTransactionType { income, expense }

enum PaymentMethod {
  cash,
  debitCard,
  creditCard,
  bankTransfer,
  duitNowQr,
  touchNGoEWallet,
  grabPay,
  shopeePay,
  boost,
  mae,
  eWallet,
  other,
}

enum PersonalTransactionSource {
  manual,
  receipt,
  groupExpense,
  settlement,
  recurringExpense,
}

enum PersonalTransactionStatus { confirmed, cancelled }
