import 'package:duitwise/features/receipt_processing/domain/entities/receipt_draft.dart';
import 'package:duitwise/features/receipt_processing/domain/entities/receipt_line_item.dart';
import 'package:duitwise/features/receipt_processing/domain/services/receipt_draft_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReceiptDraftValidator', () {
    test('accepts a valid receipt draft', () {
      final draft = ReceiptDraft(
        merchantName: 'DuitWise Cafe',
        transactionDate: DateTime.now().subtract(const Duration(days: 1)),
        lineItems: const [
          ReceiptLineItem(
            name: 'Matcha',
            quantity: 2,
            unitAmountMinor: 1000,
            subtotalMinor: 2000,
            categoryId: 'expense_food',
            aiSuggested: true,
          ),
          ReceiptLineItem(
            name: 'Bread',
            quantity: 1,
            unitAmountMinor: 1200,
            subtotalMinor: 1200,
            categoryId: 'expense_groceries',
            aiSuggested: true,
          ),
        ],
        subtotalMinor: 3200,
        discountMinor: 180,
        taxMinor: 320,
        serviceChargeMinor: 160,
        totalMinor: 3500,
        currency: 'MYR',
        categoryId: 'expense_food',
        aiAssisted: true,
      );

      final errors = ReceiptDraftValidator.validate(draft);

      expect(errors, isEmpty);
      expect(ReceiptDraftValidator.isValid(draft), isTrue);
    });

    test('rejects an incorrect line-item subtotal', () {
      final draft = ReceiptDraft(
        merchantName: 'DuitWise Cafe',
        transactionDate: DateTime.now().subtract(const Duration(days: 1)),
        lineItems: const [
          ReceiptLineItem(
            name: 'Matcha',
            quantity: 2,
            unitAmountMinor: 1000,
            subtotalMinor: 2100,
            categoryId: 'expense_food',
            aiSuggested: true,
          ),
        ],
        subtotalMinor: 2100,
        taxMinor: 0,
        serviceChargeMinor: 0,
        totalMinor: 2100,
        currency: 'MYR',
        categoryId: 'expense_food',
        aiAssisted: true,
      );

      final errors = ReceiptDraftValidator.validate(draft);

      expect(
        errors,
        contains('Matcha does not match its quantity and unit amount.'),
      );
    });

    test('rejects an incorrect receipt total', () {
      final draft = ReceiptDraft(
        merchantName: 'DuitWise Cafe',
        transactionDate: DateTime.now().subtract(const Duration(days: 1)),
        lineItems: const [
          ReceiptLineItem(
            name: 'Bread',
            quantity: 1,
            unitAmountMinor: 3200,
            subtotalMinor: 3200,
            categoryId: 'expense_groceries',
            aiSuggested: true,
          ),
        ],
        subtotalMinor: 3200,
        taxMinor: 320,
        serviceChargeMinor: 160,
        totalMinor: 3700,
        currency: 'MYR',
        categoryId: 'expense_groceries',
        aiAssisted: true,
      );

      final errors = ReceiptDraftValidator.validate(draft);

      expect(
        errors,
        contains(
          'The receipt total does not match the subtotal, discount, tax and '
          'service charge.',
        ),
      );
    });
  });
}
