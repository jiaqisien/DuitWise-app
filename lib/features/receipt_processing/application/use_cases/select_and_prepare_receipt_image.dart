import '../../domain/entities/prepared_receipt_image.dart';
import '../../domain/entities/receipt_image_source.dart';
import '../../domain/repositories/receipt_image_repository.dart';

class SelectAndPrepareReceiptImage {
  const SelectAndPrepareReceiptImage(this._repository);

  final ReceiptImageRepository _repository;

  Future<PreparedReceiptImage?> call(ReceiptImageSource source) {
    return _repository.selectAndPrepareImage(source);
  }
}
