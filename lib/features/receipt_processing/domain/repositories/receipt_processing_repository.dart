import '../entities/prepared_receipt_image.dart';
import '../entities/receipt_draft.dart';

abstract interface class ReceiptProcessingRepository {
  Future<ReceiptDraft> processReceipt(PreparedReceiptImage image);
}
