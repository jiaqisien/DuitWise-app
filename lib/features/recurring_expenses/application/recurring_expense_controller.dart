// This controller manages recurring expense schedules and their active status.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/value_objects/money.dart';
import '../../authentication/application/authentication_providers.dart';
import '../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../domain/entities/recurring_expense.dart';
import '../domain/entities/recurring_expense_enums.dart';
import 'recurring_expense_providers.dart';

final recurringExpenseControllerProvider =
    AsyncNotifierProvider<RecurringExpenseController, void>(
      RecurringExpenseController.new,
    );

class RecurringExpenseController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> createRecurringExpense({
    required String title,
    required int amountMinor,
    required String categoryId,
    required PaymentMethod paymentMethod,
    required RecurringFrequency frequency,
    required int interval,
    required DateTime nextDueAt,
    required DateTime? endAt,
    required int reminderDaysBefore,
  }) async {
    final authenticatedUser = ref.read(authenticationStateProvider).value;

    if (authenticatedUser == null) {
      return _setAuthenticationError();
    }

    final recurringExpense = RecurringExpense(
      id: '',
      ownerId: authenticatedUser.uid,
      title: title.trim(),
      amount: Money(minorUnits: amountMinor),
      categoryId: categoryId,
      paymentMethod: paymentMethod,
      frequency: frequency,
      interval: interval,
      nextDueAt: nextDueAt,
      endAt: endAt,
      reminderDaysBefore: reminderDaysBefore,
      active: true,
    );

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(createRecurringExpenseProvider)(recurringExpense),
    );

    return !state.hasError;
  }

  Future<bool> updateRecurringExpense({
    required RecurringExpense originalRecurringExpense,
    required String title,
    required int amountMinor,
    required String categoryId,
    required PaymentMethod paymentMethod,
    required RecurringFrequency frequency,
    required int interval,
    required DateTime nextDueAt,
    required DateTime? endAt,
    required int reminderDaysBefore,
  }) async {
    final authenticatedUser = ref.read(authenticationStateProvider).value;

    if (authenticatedUser == null ||
        authenticatedUser.uid != originalRecurringExpense.ownerId) {
      state = AsyncError(
        StateError(
          'The recurring expense does not belong to the current user.',
        ),
        StackTrace.current,
      );
      return false;
    }

    final updatedRecurringExpense = RecurringExpense(
      id: originalRecurringExpense.id,
      ownerId: originalRecurringExpense.ownerId,
      title: title.trim(),
      amount: Money(minorUnits: amountMinor),
      categoryId: categoryId,
      paymentMethod: paymentMethod,
      frequency: frequency,
      interval: interval,
      nextDueAt: nextDueAt,
      endAt: endAt,
      reminderDaysBefore: reminderDaysBefore,
      active: originalRecurringExpense.active,
      createdAt: originalRecurringExpense.createdAt,
      updatedAt: originalRecurringExpense.updatedAt,
    );

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(updateRecurringExpenseProvider)(updatedRecurringExpense),
    );

    return !state.hasError;
  }

  Future<bool> deleteRecurringExpense({
    required String recurringExpenseId,
  }) async {
    final authenticatedUser = ref.read(authenticationStateProvider).value;

    if (authenticatedUser == null) {
      return _setAuthenticationError();
    }

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(deleteRecurringExpenseProvider)(
        ownerId: authenticatedUser.uid,
        recurringExpenseId: recurringExpenseId,
      ),
    );

    return !state.hasError;
  }

  Future<bool> setRecurringExpenseActive({
    required String recurringExpenseId,
    required bool active,
  }) async {
    final authenticatedUser = ref.read(authenticationStateProvider).value;

    if (authenticatedUser == null) {
      return _setAuthenticationError();
    }

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(setRecurringExpenseActiveProvider)(
        ownerId: authenticatedUser.uid,
        recurringExpenseId: recurringExpenseId,
        active: active,
      ),
    );

    return !state.hasError;
  }

  bool _setAuthenticationError() {
    state = AsyncError(
      StateError('The user must be signed in.'),
      StackTrace.current,
    );

    return false;
  }
}
