// This controller processes a prepared receipt image and manages the draft result.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/prepared_receipt_image.dart';
import '../domain/entities/receipt_draft.dart';
import 'receipt_processing_providers.dart';

final receiptExtractionControllerProvider =
    AsyncNotifierProvider<ReceiptExtractionController, ReceiptDraft?>(
      ReceiptExtractionController.new,
    );

class ReceiptExtractionController extends AsyncNotifier<ReceiptDraft?> {
  @override
  FutureOr<ReceiptDraft?> build() {
    return null;
  }

  Future<ReceiptDraft?> processReceipt(PreparedReceiptImage image) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() {
      return ref.read(processReceiptProvider)(image);
    });

    return state.asData?.value;
  }

  void clearDraft() {
    state = const AsyncData(null);
  }
}
