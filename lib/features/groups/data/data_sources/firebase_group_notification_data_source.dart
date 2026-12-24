// This data source requests notifications for group expenses and settlements.

import 'package:cloud_functions/cloud_functions.dart';

class FirebaseGroupNotificationDataSource {
  FirebaseGroupNotificationDataSource(this._functions);

  final FirebaseFunctions _functions;

  Future<void> notifyExpenseCreated({
    required String groupId,
    required String expenseId,
  }) async {
    final callable = _functions.httpsCallable(
      'notifyGroupExpenseCreated',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
    );

    await callable.call<Map<String, dynamic>>({
      'groupId': groupId,
      'expenseId': expenseId,
    });
  }

  Future<void> notifySettlementCreated({
    required String groupId,
    required String expenseId,
    required String settlementId,
  }) async {
    final callable = _functions.httpsCallable(
      'notifyGroupSettlementCreated',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
    );

    await callable.call<Map<String, dynamic>>({
      'groupId': groupId,
      'expenseId': expenseId,
      'settlementId': settlementId,
    });
  }
}
