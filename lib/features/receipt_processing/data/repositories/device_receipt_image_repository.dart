import '../../domain/entities/prepared_receipt_image.dart';
import '../../domain/entities/receipt_image_source.dart';
import '../../domain/repositories/receipt_image_repository.dart';
import '../data_sources/receipt_image_picker_data_source.dart';
import '../services/receipt_image_preparer.dart';
import 'package:flutter/foundation.dart';

class DeviceReceiptImageRepository implements ReceiptImageRepository {
  const DeviceReceiptImageRepository(this._imagePickerDataSource);

  final ReceiptImagePickerDataSource _imagePickerDataSource;

  @override
  Future<PreparedReceiptImage?> selectAndPrepareImage(
    ReceiptImageSource source,
  ) async {
    final originalBytes = await _imagePickerDataSource.selectImage(source);

    if (originalBytes == null) {
      return null;
    }

    return compute(ReceiptImagePreparer.prepare, originalBytes);
  }
}
