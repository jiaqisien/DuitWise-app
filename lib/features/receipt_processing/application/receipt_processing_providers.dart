import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/data_sources/receipt_image_picker_data_source.dart';
import '../data/repositories/device_receipt_image_repository.dart';
import '../domain/repositories/receipt_image_repository.dart';
import 'use_cases/select_and_prepare_receipt_image.dart';
import '../../../core/data/firebase/firebase_providers.dart';
import '../data/data_sources/firebase_receipt_processing_data_source.dart';
import '../data/repositories/firebase_receipt_processing_repository.dart';
import '../domain/repositories/receipt_processing_repository.dart';
import 'use_cases/process_receipt.dart';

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

final firebaseReceiptProcessingDataSourceProvider =
    Provider<FirebaseReceiptProcessingDataSource>((ref) {
      return FirebaseReceiptProcessingDataSource(
        ref.watch(firebaseFunctionsProvider),
      );
    });

final receiptProcessingRepositoryProvider =
    Provider<ReceiptProcessingRepository>((ref) {
      return FirebaseReceiptProcessingRepository(
        ref.watch(firebaseReceiptProcessingDataSourceProvider),
      );
    });

final processReceiptProvider = Provider<ProcessReceipt>((ref) {
  return ProcessReceipt(ref.watch(receiptProcessingRepositoryProvider));
});
