// This controller manages budget creation, updates, deletion and active status.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/value_objects/money.dart';
import '../../authentication/application/authentication_providers.dart';
import '../domain/entities/budget.dart';
import '../domain/entities/budget_enums.dart';
import '../domain/services/budget_period_calculator.dart';
import 'budget_providers.dart';

final budgetControllerProvider = AsyncNotifierProvider<BudgetController, void>(
  BudgetController.new,
);

class BudgetController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> createBudget({
    required String name,
    required String? categoryId,
    required int limitMinor,
    required BudgetPeriodType periodType,
    required DateTime referenceDate,
    required DateTime? customStartAt,
    required DateTime? customEndAt,
    required int alertThresholdPercentage,
  }) async {
    final authenticatedUser = ref.read(authenticationStateProvider).value;

    if (authenticatedUser == null) {
      return _setAuthenticationError();
    }

    final period = BudgetPeriodCalculator.calculate(
      periodType: periodType,
      referenceDate: referenceDate,
      customStartAt: customStartAt,
      customEndAt: customEndAt,
    );

    final budget = Budget(
      id: '',
      ownerId: authenticatedUser.uid,
      name: name.trim(),
      categoryId: _normaliseCategory(categoryId),
      limit: Money(minorUnits: limitMinor),
      periodType: periodType,
      startAt: period.startAt,
      endAt: period.endAt,
      alertThresholdPercentage: alertThresholdPercentage,
      active: true,
    );

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(createBudgetProvider)(budget),
    );

    return !state.hasError;
  }

  Future<bool> updateBudget({
    required Budget originalBudget,
    required String name,
    required String? categoryId,
    required int limitMinor,
    required BudgetPeriodType periodType,
    required DateTime referenceDate,
    required DateTime? customStartAt,
    required DateTime? customEndAt,
    required int alertThresholdPercentage,
  }) async {
    final authenticatedUser = ref.read(authenticationStateProvider).value;

    if (authenticatedUser == null ||
        authenticatedUser.uid != originalBudget.ownerId) {
      state = AsyncError(
        StateError('The budget does not belong to the current user.'),
        StackTrace.current,
      );
      return false;
    }

    final period = BudgetPeriodCalculator.calculate(
      periodType: periodType,
      referenceDate: referenceDate,
      customStartAt: customStartAt,
      customEndAt: customEndAt,
    );

    final updatedBudget = Budget(
      id: originalBudget.id,
      ownerId: originalBudget.ownerId,
      name: name.trim(),
      categoryId: _normaliseCategory(categoryId),
      limit: Money(minorUnits: limitMinor),
      periodType: periodType,
      startAt: period.startAt,
      endAt: period.endAt,
      alertThresholdPercentage: alertThresholdPercentage,
      active: originalBudget.active,
      createdAt: originalBudget.createdAt,
      updatedAt: originalBudget.updatedAt,
    );

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(updateBudgetProvider)(updatedBudget),
    );

    return !state.hasError;
  }

  Future<bool> deleteBudget({required String budgetId}) async {
    final authenticatedUser = ref.read(authenticationStateProvider).value;

    if (authenticatedUser == null) {
      return _setAuthenticationError();
    }

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(deleteBudgetProvider)(
        ownerId: authenticatedUser.uid,
        budgetId: budgetId,
      ),
    );

    return !state.hasError;
  }

  Future<bool> setBudgetActive({
    required String budgetId,
    required bool active,
  }) async {
    final authenticatedUser = ref.read(authenticationStateProvider).value;

    if (authenticatedUser == null) {
      return _setAuthenticationError();
    }

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(setBudgetActiveProvider)(
        ownerId: authenticatedUser.uid,
        budgetId: budgetId,
        active: active,
      ),
    );

    return !state.hasError;
  }

  String? _normaliseCategory(String? categoryId) {
    final value = categoryId?.trim();

    if (value == null || value.isEmpty) {
      return null;
    }

    return value;
  }

  bool _setAuthenticationError() {
    state = AsyncError(
      StateError('The user must be signed in.'),
      StackTrace.current,
    );

    return false;
  }
}
