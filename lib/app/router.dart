import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/authentication/application/authentication_providers.dart';
import '../features/authentication/presentation/login_screen.dart';
import '../features/authentication/presentation/registration_screen.dart';
import '../features/authentication/presentation/screens/authentication_loading_screen.dart';
import '../features/navigation/presentation/main_navigation_screen.dart';
import '../features/personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../features/personal_transactions/presentation/screens/add_personal_transaction_screen.dart';
import '../features/personal_transactions/presentation/screens/personal_transactions_screen.dart';
import '../features/personal_transactions/domain/entities/personal_transaction.dart';
import '../features/personal_transactions/presentation/screens/personal_transaction_details_screen.dart';
import '../features/recurring_expenses/presentation/screens/recurring_expense_form_screen.dart';
import '../features/recurring_expenses/presentation/screens/recurring_expenses_screen.dart';
import '../features/recurring_expenses/domain/entities/recurring_expense.dart';
import '../features/recurring_expenses/presentation/screens/recurring_expense_details_screen.dart';
import '../features/budgets/presentation/screens/budget_form_screen.dart';
import '../features/budgets/presentation/screens/budgets_screen.dart';
import '../features/budgets/domain/entities/budget.dart';
import '../features/budgets/presentation/screens/budget_details_screen.dart';
import '../features/personal_reports/presentation/screens/personal_financial_report_screen.dart';
import '../features/receipt_processing/presentation/screens/receipt_capture_screen.dart';
import '../features/receipt_processing/domain/entities/receipt_draft.dart';
import '../features/receipt_processing/presentation/screens/receipt_review_screen.dart';
import '../features/groups/domain/entities/expense_group.dart';
import '../features/groups/presentation/screens/group_details_screen.dart';
import '../features/groups/presentation/screens/group_expense_form_screen.dart';
import '../features/groups/presentation/screens/group_expenses_screen.dart';
import '../features/groups/presentation/screens/group_expense_details_screen.dart';

abstract final class AppRoutes {
  static const loading = '/loading';
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const personalTransactions = '/personal/transactions';
  static const addPersonalTransaction = '/personal/transactions/add';
  static const personalTransactionDetails = '/personal/transactions/details';
  static const editPersonalTransaction = '/personal/transactions/edit';
  static const recurringExpenses = '/personal/recurring-expenses';
  static const addRecurringExpense = '/personal/recurring-expenses/add';
  static const recurringExpenseDetails = '/personal/recurring-expenses/details';
  static const editRecurringExpense = '/personal/recurring-expenses/edit';
  static const budgets = '/personal/budgets';
  static const addBudget = '/personal/budgets/add';
  static const budgetDetails = '/personal/budgets/details';
  static const editBudget = '/personal/budgets/edit';
  static const personalFinancialReports = '/personal/reports';
  static const scanReceipt = '/receipts/scan';
  static const reviewReceipt = '/receipts/review';
  static const groupDetails = '/groups/details';
  static const addGroupExpense = '/groups/expenses/add';
  static const groupExpenses = '/groups/expenses';
  static const groupExpenseDetails = '/groups/expenses/details';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final authenticationState = ref.watch(authenticationStateProvider);

  return GoRouter(
    initialLocation: AppRoutes.loading,
    redirect: (context, state) {
      final currentLocation = state.matchedLocation;
      final isAuthenticationPage =
          currentLocation == AppRoutes.login ||
          currentLocation == AppRoutes.register;

      if (authenticationState.isLoading) {
        return currentLocation == AppRoutes.loading ? null : AppRoutes.loading;
      }

      if (authenticationState.hasError) {
        return isAuthenticationPage ? null : AppRoutes.login;
      }

      final isSignedIn = authenticationState.value != null;

      if (!isSignedIn) {
        return isAuthenticationPage ? null : AppRoutes.login;
      }

      if (currentLocation == AppRoutes.loading || isAuthenticationPage) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.loading,
        builder: (context, state) => const AuthenticationLoadingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegistrationScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) {
          final requestedTab = state.uri.queryParameters['tab'];

          return MainNavigationScreen(
            initialIndex: requestedTab == 'notifications' ? 2 : 0,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.personalTransactions,
        builder: (context, state) => const PersonalTransactionsScreen(),
      ),
      GoRoute(
        path: AppRoutes.addPersonalTransaction,
        builder: (context, state) {
          final initialType =
              state.extra as PersonalTransactionType? ??
              PersonalTransactionType.expense;

          return AddPersonalTransactionScreen(initialType: initialType);
        },
      ),
      GoRoute(
        path: AppRoutes.personalTransactionDetails,
        builder: (context, state) {
          final transaction = state.extra as PersonalTransaction;

          return PersonalTransactionDetailsScreen(transaction: transaction);
        },
      ),
      GoRoute(
        path: AppRoutes.editPersonalTransaction,
        builder: (context, state) {
          final transaction = state.extra as PersonalTransaction;

          return AddPersonalTransactionScreen(
            initialType: transaction.type,
            transaction: transaction,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.recurringExpenses,
        builder: (context, state) => const RecurringExpensesScreen(),
      ),
      GoRoute(
        path: AppRoutes.addRecurringExpense,
        builder: (context, state) => const RecurringExpenseFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.recurringExpenseDetails,
        builder: (context, state) {
          final recurringExpense = state.extra as RecurringExpense;

          return RecurringExpenseDetailsScreen(
            recurringExpense: recurringExpense,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.editRecurringExpense,
        builder: (context, state) {
          final recurringExpense = state.extra as RecurringExpense;

          return RecurringExpenseFormScreen(recurringExpense: recurringExpense);
        },
      ),
      GoRoute(
        path: AppRoutes.budgets,
        builder: (context, state) => const BudgetsScreen(),
      ),
      GoRoute(
        path: AppRoutes.addBudget,
        builder: (context, state) => const BudgetFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.budgetDetails,
        builder: (context, state) {
          final budget = state.extra as Budget;

          return BudgetDetailsScreen(budget: budget);
        },
      ),
      GoRoute(
        path: AppRoutes.editBudget,
        builder: (context, state) {
          final budget = state.extra as Budget;

          return BudgetFormScreen(budget: budget);
        },
      ),
      GoRoute(
        path: AppRoutes.personalFinancialReports,
        builder: (context, state) {
          return const PersonalFinancialReportScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.scanReceipt,
        builder: (context, state) {
          return const ReceiptCaptureScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.reviewReceipt,
        builder: (context, state) {
          final draft = state.extra as ReceiptDraft;

          return ReceiptReviewScreen(draft: draft);
        },
      ),
      GoRoute(
        path: AppRoutes.groupDetails,
        builder: (context, state) {
          final group = state.extra as ExpenseGroup;

          return GroupDetailsScreen(group: group);
        },
      ),
      GoRoute(
        path: AppRoutes.addGroupExpense,
        builder: (context, state) {
          final extra = state.extra;

          if (extra is GroupExpenseFormArguments) {
            return GroupExpenseFormScreen(
              group: extra.group,
              existingExpense: extra.expense,
              initialItems: extra.items,
              initialAllocations: extra.allocations,
            );
          }

          final group = extra as ExpenseGroup;

          return GroupExpenseFormScreen(group: group);
        },
      ),
      GoRoute(
        path: AppRoutes.groupExpenses,
        builder: (context, state) {
          final group = state.extra as ExpenseGroup;

          return GroupExpensesScreen(group: group);
        },
      ),
      GoRoute(
        path: AppRoutes.groupExpenseDetails,
        builder: (context, state) {
          final arguments = state.extra as GroupExpenseDetailsArguments;

          return GroupExpenseDetailsScreen(
            group: arguments.group,
            expenseId: arguments.expenseId,
          );
        },
      ),
    ],
  );
});
