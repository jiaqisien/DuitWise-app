import '../../domain/entities/receipt_draft.dart';
import '../../domain/entities/receipt_line_item.dart';

class ReceiptLineItemModel {
  const ReceiptLineItemModel({
    required this.name,
    required this.quantity,
    required this.unitAmountMinor,
    required this.subtotalMinor,
    required this.categoryId,
    required this.aiSuggested,
  });

  final String name;
  final int quantity;
  final int unitAmountMinor;
  final int subtotalMinor;
  final String categoryId;
  final bool aiSuggested;

  factory ReceiptLineItemModel.fromMap(Object? value) {
    if (value is! Map) {
      throw const FormatException('A receipt line item has an invalid format.');
    }

    final data = Map<String, dynamic>.from(value);

    final name = data['name'];
    final quantity = data['quantity'];
    final unitAmountMinor = data['unitAmountMinor'];
    final subtotalMinor = data['subtotalMinor'];
    final categoryId = data['categoryId'];
    final aiSuggested = data['aiSuggested'];

    if (name is! String ||
        quantity is! int ||
        unitAmountMinor is! int ||
        subtotalMinor is! int ||
        categoryId is! String ||
        aiSuggested is! bool) {
      throw const FormatException(
        'A receipt line item contains invalid information.',
      );
    }

    return ReceiptLineItemModel(
      name: name,
      quantity: quantity,
      unitAmountMinor: unitAmountMinor,
      subtotalMinor: subtotalMinor,
      categoryId: categoryId,
      aiSuggested: aiSuggested,
    );
  }

  ReceiptLineItem toDomain() {
    return ReceiptLineItem(
      name: name,
      quantity: quantity,
      unitAmountMinor: unitAmountMinor,
      subtotalMinor: subtotalMinor,
      categoryId: categoryId,
      aiSuggested: aiSuggested,
    );
  }
}

class ReceiptDraftModel {
  const ReceiptDraftModel({
    required this.merchantName,
    required this.transactionDate,
    required this.lineItems,
    required this.subtotalMinor,
    required this.discountMinor,
    required this.taxMinor,
    required this.serviceChargeMinor,
    required this.totalMinor,
    required this.currency,
    required this.categoryId,
    required this.aiAssisted,
  });

  final String merchantName;
  final DateTime? transactionDate;
  final List<ReceiptLineItemModel> lineItems;
  final int subtotalMinor;
  final int discountMinor;
  final int taxMinor;
  final int serviceChargeMinor;
  final int totalMinor;
  final String currency;
  final String categoryId;
  final bool aiAssisted;

  factory ReceiptDraftModel.fromMap(Object? value) {
    if (value is! Map) {
      throw const FormatException(
        'The receipt-processing response is invalid.',
      );
    }

    final data = Map<String, dynamic>.from(value);

    final merchantName = data['merchantName'];
    final rawTransactionDate = data['transactionDate'];
    final rawLineItems = data['lineItems'];
    final subtotalMinor = data['subtotalMinor'];
    final discountMinor = data['discountMinor'];
    final taxMinor = data['taxMinor'];
    final serviceChargeMinor = data['serviceChargeMinor'];
    final totalMinor = data['totalMinor'];
    final currency = data['currency'];
    final categoryId = data['categoryId'];
    final aiAssisted = data['aiAssisted'];

    if (merchantName is! String ||
        rawLineItems is! List ||
        subtotalMinor is! int ||
        discountMinor is! int ||
        taxMinor is! int ||
        serviceChargeMinor is! int ||
        totalMinor is! int ||
        currency is! String ||
        categoryId is! String ||
        aiAssisted is! bool) {
      throw const FormatException(
        'The receipt-processing response contains invalid information.',
      );
    }

    DateTime? transactionDate;

    if (rawTransactionDate is String) {
      transactionDate = DateTime.tryParse(rawTransactionDate);
    } else if (rawTransactionDate != null) {
      throw const FormatException(
        'The extracted receipt date has an invalid format.',
      );
    }

    final lineItems = rawLineItems
        .map(ReceiptLineItemModel.fromMap)
        .toList(growable: false);

    return ReceiptDraftModel(
      merchantName: merchantName,
      transactionDate: transactionDate,
      lineItems: lineItems,
      subtotalMinor: subtotalMinor,
      discountMinor: discountMinor,
      taxMinor: taxMinor,
      serviceChargeMinor: serviceChargeMinor,
      totalMinor: totalMinor,
      currency: currency,
      categoryId: categoryId,
      aiAssisted: aiAssisted,
    );
  }

  ReceiptDraft toDomain() {
    return ReceiptDraft(
      merchantName: merchantName,
      transactionDate: transactionDate,
      lineItems: lineItems
          .map((item) => item.toDomain())
          .toList(growable: false),
      subtotalMinor: subtotalMinor,
      discountMinor: discountMinor,
      taxMinor: taxMinor,
      serviceChargeMinor: serviceChargeMinor,
      totalMinor: totalMinor,
      currency: currency,
      categoryId: categoryId,
      aiAssisted: aiAssisted,
    );
  }
}
