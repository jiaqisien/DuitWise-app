import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/domain/value_objects/money.dart';
import '../../domain/entities/personal_transaction.dart';
import '../../domain/entities/personal_transaction_enums.dart';
import '../../domain/entities/personal_receipt_details.dart';

abstract final class PersonalTransactionMapper {
  static Map<String, Object?> toFirestore(PersonalTransaction transaction) {
    return {
      'ownerId': transaction.ownerId,
      'type': transaction.type.name,
      'amountMinor': transaction.amount.minorUnits,
      'currency': transaction.amount.currency,
      'occurredAt': Timestamp.fromDate(transaction.occurredAt),
      'categoryId': transaction.categoryId,
      'paymentMethod': transaction.paymentMethod.name,
      'note': transaction.note,
      'receiptDetails': _receiptDetailsToFirestore(transaction.receiptDetails),
      'source': transaction.source.name,
      'groupId': transaction.groupId,
      'groupExpenseId': transaction.groupExpenseId,
      'settlementId': transaction.settlementId,
      'recurringExpenseId': transaction.recurringExpenseId,
      'syncKey': transaction.synchronisationKey,
      'status': transaction.status.name,
      'aiAssisted': transaction.aiAssisted,
    };
  }

  static PersonalTransaction fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError(
        'Personal transaction ${document.id} does not contain data.',
      );
    }

    return PersonalTransaction(
      id: document.id,
      ownerId: data['ownerId'] as String,
      type: PersonalTransactionType.values.byName(data['type'] as String),
      amount: Money(
        minorUnits: data['amountMinor'] as int,
        currency: data['currency'] as String,
      ),
      occurredAt: (data['occurredAt'] as Timestamp).toDate(),
      categoryId: data['categoryId'] as String,
      paymentMethod: PaymentMethod.values.byName(
        data['paymentMethod'] as String,
      ),
      note: data['note'] as String?,
      receiptDetails: _receiptDetailsFromFirestore(data['receiptDetails']),
      source: PersonalTransactionSource.values.byName(data['source'] as String),
      groupId: data['groupId'] as String?,
      groupExpenseId: data['groupExpenseId'] as String?,
      settlementId: data['settlementId'] as String?,
      recurringExpenseId: data['recurringExpenseId'] as String?,
      synchronisationKey: data['syncKey'] as String?,
      status: PersonalTransactionStatus.values.byName(data['status'] as String),
      aiAssisted: data['aiAssisted'] as bool,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  static Map<String, Object?>? _receiptDetailsToFirestore(
    PersonalReceiptDetails? details,
  ) {
    if (details == null) {
      return null;
    }

    return {
      'merchantName': details.merchantName,
      'subtotalMinor': details.subtotalMinor,
      'discountMinor': details.discountMinor,
      'taxMinor': details.taxMinor,
      'serviceChargeMinor': details.serviceChargeMinor,
      'items': details.items
          .map(
            (item) => {
              'name': item.name,
              'quantity': item.quantity,
              'unitAmountMinor': item.unitAmountMinor,
              'subtotalMinor': item.subtotalMinor,
              'categoryId': item.categoryId,
            },
          )
          .toList(growable: false),
    };
  }

  static PersonalReceiptDetails? _receiptDetailsFromFirestore(Object? value) {
    if (value == null) {
      return null;
    }

    if (value is! Map) {
      throw const FormatException(
        'The stored receipt details have an invalid format.',
      );
    }

    final data = Map<String, dynamic>.from(value);
    final merchantName = data['merchantName'];
    final subtotalMinor = data['subtotalMinor'];
    final discountMinor = data['discountMinor'] ?? 0;
    final taxMinor = data['taxMinor'];
    final serviceChargeMinor = data['serviceChargeMinor'];
    final rawItems = data['items'];

    if (merchantName is! String ||
        subtotalMinor is! int ||
        discountMinor is! int ||
        taxMinor is! int ||
        serviceChargeMinor is! int ||
        rawItems is! List) {
      throw const FormatException(
        'The stored receipt details contain invalid information.',
      );
    }

    final items = rawItems
        .map((value) {
          if (value is! Map) {
            throw const FormatException(
              'A stored receipt item has an invalid format.',
            );
          }

          final item = Map<String, dynamic>.from(value);
          final name = item['name'];
          final quantity = item['quantity'];
          final unitAmountMinor = item['unitAmountMinor'];
          final itemSubtotalMinor = item['subtotalMinor'];
          final categoryId = item['categoryId'];

          if (name is! String ||
              quantity is! int ||
              unitAmountMinor is! int ||
              itemSubtotalMinor is! int ||
              categoryId is! String) {
            throw const FormatException(
              'A stored receipt item contains invalid information.',
            );
          }

          return PersonalReceiptItem(
            name: name,
            quantity: quantity,
            unitAmountMinor: unitAmountMinor,
            subtotalMinor: itemSubtotalMinor,
            categoryId: categoryId,
          );
        })
        .toList(growable: false);

    return PersonalReceiptDetails(
      merchantName: merchantName,
      subtotalMinor: subtotalMinor,
      discountMinor: discountMinor,
      taxMinor: taxMinor,
      serviceChargeMinor: serviceChargeMinor,
      items: items,
    );
  }
}
