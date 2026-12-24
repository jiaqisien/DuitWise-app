// This controller manages personal transaction creation, updates and deletion.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/value_objects/money.dart';
import '../../authentication/application/authentication_providers.dart';
import '../domain/entities/personal_transaction.dart';
import '../domain/entities/personal_transaction_enums.dart';
import 'personal_transaction_providers.dart';
import '../domain/entities/personal_receipt_details.dart';

final personalTransactionControllerProvider =
    AsyncNotifierProvider<PersonalTransactionController, void>(
      PersonalTransactionController.new,
    );

class PersonalTransactionController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> createTransaction({
    required PersonalTransactionType type,
    required int amountMinor,
    required DateTime occurredAt,
    required String categoryId,
    required PaymentMethod paymentMethod,
    PersonalTransactionSource source = PersonalTransactionSource.manual,
    PersonalReceiptDetails? receiptDetails,
    String? note,
    bool aiAssisted = false,
  }) async {
    final authenticatedUser = ref.read(authenticationStateProvider).value;

    if (authenticatedUser == null) {
      state = AsyncError(
        StateError('The user must be signed in.'),
        StackTrace.current,
      );
      return false;
    }

    final transaction = PersonalTransaction(
      id: '',
      ownerId: authenticatedUser.uid,
      type: type,
      amount: Money(minorUnits: amountMinor),
      occurredAt: occurredAt,
      categoryId: categoryId.trim(),
      paymentMethod: paymentMethod,
      note: _normaliseOptionalText(note),
      receiptDetails: receiptDetails,
      source: source,
      status: PersonalTransactionStatus.confirmed,
      aiAssisted: aiAssisted,
    );

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(createPersonalTransactionProvider)(transaction),
    );

    return !state.hasError;
  }

  Future<bool> updateTransaction({
    required PersonalTransaction originalTransaction,
    required PersonalTransactionType type,
    required int amountMinor,
    required DateTime occurredAt,
    required String categoryId,
    required PaymentMethod paymentMethod,
    required PersonalTransactionSource source,
    required PersonalReceiptDetails? receiptDetails,
    String? note,
    bool aiAssisted = false,
  }) async {
    final authenticatedUser = ref.read(authenticationStateProvider).value;

    if (authenticatedUser == null ||
        authenticatedUser.uid != originalTransaction.ownerId) {
      state = AsyncError(
        StateError('The transaction does not belong to the current user.'),
        StackTrace.current,
      );
      return false;
    }

    final updatedTransaction = PersonalTransaction(
      id: originalTransaction.id,
      ownerId: originalTransaction.ownerId,
      type: type,
      amount: Money(minorUnits: amountMinor),
      occurredAt: occurredAt,
      categoryId: categoryId.trim(),
      paymentMethod: paymentMethod,
      note: _normaliseOptionalText(note),
      receiptDetails: receiptDetails,
      source: source,
      status: originalTransaction.status,
      aiAssisted: originalTransaction.aiAssisted || aiAssisted,
      groupId: originalTransaction.groupId,
      groupExpenseId: originalTransaction.groupExpenseId,
      settlementId: originalTransaction.settlementId,
      recurringExpenseId: originalTransaction.recurringExpenseId,
      synchronisationKey: originalTransaction.synchronisationKey,
      createdAt: originalTransaction.createdAt,
      updatedAt: originalTransaction.updatedAt,
    );

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(updatePersonalTransactionProvider)(updatedTransaction),
    );

    return !state.hasError;
  }

  Future<bool> deleteTransaction({required String transactionId}) async {
    final authenticatedUser = ref.read(authenticationStateProvider).value;

    if (authenticatedUser == null) {
      state = AsyncError(
        StateError('The user must be signed in.'),
        StackTrace.current,
      );
      return false;
    }

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(deletePersonalTransactionProvider)(
        ownerId: authenticatedUser.uid,
        transactionId: transactionId,
      ),
    );

    return !state.hasError;
  }

  String? _normaliseOptionalText(String? value) {
    final trimmedValue = value?.trim();

    if (trimmedValue == null || trimmedValue.isEmpty) {
      return null;
    }

    return trimmedValue;
  }
}
