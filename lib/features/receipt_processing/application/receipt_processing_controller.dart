// This controller manages receipt image selection and preparation.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/prepared_receipt_image.dart';
import '../domain/entities/receipt_image_source.dart';
import 'receipt_processing_providers.dart';

final receiptProcessingControllerProvider =
    AsyncNotifierProvider<ReceiptProcessingController, PreparedReceiptImage?>(
      ReceiptProcessingController.new,
    );

class ReceiptProcessingController extends AsyncNotifier<PreparedReceiptImage?> {
  @override
  FutureOr<PreparedReceiptImage?> build() {
    return null;
  }

  Future<PreparedReceiptImage?> selectImage(ReceiptImageSource source) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() {
      return ref.read(selectAndPrepareReceiptImageProvider)(source);
    });

    return state.asData?.value;
  }

  void clearImage() {
    state = const AsyncData(null);
  }
}
