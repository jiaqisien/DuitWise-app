import '../../domain/entities/prepared_receipt_image.dart';
import '../../domain/entities/receipt_draft.dart';
import '../../domain/repositories/receipt_processing_repository.dart';

class ProcessReceipt {
  const ProcessReceipt(this._repository);

  final ReceiptProcessingRepository _repository;

  Future<ReceiptDraft> call(PreparedReceiptImage image) {
    return _repository.processReceipt(image);
  }
}
