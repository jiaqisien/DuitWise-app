enum PersonalTransactionType { income, expense }

enum PaymentMethod { cash, debitCard, creditCard, eWallet, bankTransfer, other }

enum PersonalTransactionSource {
  manual,
  receipt,
  groupExpense,
  settlement,
  recurringExpense,
}

enum PersonalTransactionStatus { confirmed, cancelled }
