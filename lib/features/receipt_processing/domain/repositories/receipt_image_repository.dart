import '../entities/prepared_receipt_image.dart';
import '../entities/receipt_image_source.dart';

abstract interface class ReceiptImageRepository {
  Future<PreparedReceiptImage?> selectAndPrepareImage(
    ReceiptImageSource source,
  );
}
