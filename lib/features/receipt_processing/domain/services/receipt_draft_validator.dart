// This validator checks receipt details and amounts before confirmation.

import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../entities/receipt_draft.dart';
import '../../../../core/domain/constants/money_limits.dart';

abstract final class ReceiptDraftValidator {
  static List<String> validate(ReceiptDraft draft) {
    final errors = <String>[];

    if (draft.merchantName.trim().isEmpty) {
      errors.add('The merchant name is required.');
    }

    if (draft.transactionDate == null) {
      errors.add('The transaction date is required.');
    } else if (draft.transactionDate!.isAfter(DateTime.now())) {
      errors.add('The transaction date cannot be in the future.');
    }

    if (draft.currency != 'MYR') {
      errors.add('Only MYR receipts are currently supported.');
    }

    if (draft.subtotalMinor < 0) {
      errors.add('The receipt subtotal cannot be negative.');
    }

    if (draft.discountMinor < 0) {
      errors.add('The receipt discount cannot be negative.');
    } else if (draft.discountMinor > draft.subtotalMinor) {
      errors.add('The receipt discount cannot exceed the subtotal.');
    }

    if (draft.taxMinor < 0) {
      errors.add('The receipt tax cannot be negative.');
    }

    if (draft.serviceChargeMinor < 0) {
      errors.add('The receipt service charge cannot be negative.');
    }

    if (draft.totalMinor <= 0) {
      errors.add('The receipt total must be greater than zero.');
    }

    if (draft.totalMinor > MoneyLimits.maximumMinorUnits) {
      errors.add(
        'The receipt total cannot exceed ${MoneyLimits.maximumFormatted}.',
      );
    }

    if (draft.lineItems.isEmpty) {
      errors.add('At least one receipt item is required.');
    }

    if (!PredefinedTransactionCategories.isValid(
      categoryId: draft.categoryId,
      type: PersonalTransactionType.expense,
    )) {
      errors.add('The receipt category is not supported.');
    }

    var calculatedSubtotalMinor = 0;

    for (final item in draft.lineItems) {
      if (item.name.trim().isEmpty) {
        errors.add('Every receipt item must have a name.');
      }

      if (item.quantity <= 0) {
        errors.add('${item.name} must have a quantity greater than zero.');
      }

      if (item.unitAmountMinor < 0 || item.subtotalMinor < 0) {
        errors.add('${item.name} contains an invalid amount.');
      }

      if (item.unitAmountMinor > MoneyLimits.maximumMinorUnits ||
          item.subtotalMinor > MoneyLimits.maximumMinorUnits) {
        errors.add('${item.name} exceeds the maximum supported amount.');
      }

      final expectedItemSubtotal = item.unitAmountMinor * item.quantity;

      if (expectedItemSubtotal != item.subtotalMinor) {
        errors.add('${item.name} does not match its quantity and unit amount.');
      }

      if (!PredefinedTransactionCategories.isValid(
        categoryId: item.categoryId,
        type: PersonalTransactionType.expense,
      )) {
        errors.add('${item.name} contains an unsupported category.');
      }

      calculatedSubtotalMinor += item.subtotalMinor;
    }

    if (calculatedSubtotalMinor != draft.subtotalMinor) {
      errors.add(
        'The receipt subtotal does not match the total of its line items.',
      );
    }

    final calculatedTotalMinor =
        draft.subtotalMinor -
        draft.discountMinor +
        draft.taxMinor +
        draft.serviceChargeMinor;

    if (calculatedTotalMinor != draft.totalMinor) {
      errors.add(
        'The receipt total does not match the subtotal, discount, tax and '
        'service charge.',
      );
    }

    return errors;
  }

  static bool isValid(ReceiptDraft draft) {
    return validate(draft).isEmpty;
  }
}
