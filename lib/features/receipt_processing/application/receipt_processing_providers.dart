import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/data_sources/receipt_image_picker_data_source.dart';
import '../data/repositories/device_receipt_image_repository.dart';
import '../domain/repositories/receipt_image_repository.dart';
import 'use_cases/select_and_prepare_receipt_image.dart';

final receiptImagePickerDataSourceProvider =
    Provider<ReceiptImagePickerDataSource>((ref) {
      return ReceiptImagePickerDataSource();
    });

final receiptImageRepositoryProvider = Provider<ReceiptImageRepository>((ref) {
  return DeviceReceiptImageRepository(
    ref.watch(receiptImagePickerDataSourceProvider),
  );
});

final selectAndPrepareReceiptImageProvider =
    Provider<SelectAndPrepareReceiptImage>((ref) {
      return SelectAndPrepareReceiptImage(
        ref.watch(receiptImageRepositoryProvider),
      );
    });
