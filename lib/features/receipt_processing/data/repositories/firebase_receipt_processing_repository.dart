import '../../domain/entities/prepared_receipt_image.dart';
import '../../domain/entities/receipt_draft.dart';
import '../../domain/repositories/receipt_processing_repository.dart';
import '../data_sources/firebase_receipt_processing_data_source.dart';

class FirebaseReceiptProcessingRepository
    implements ReceiptProcessingRepository {
  const FirebaseReceiptProcessingRepository(this._dataSource);

  final FirebaseReceiptProcessingDataSource _dataSource;

  @override
  Future<ReceiptDraft> processReceipt(PreparedReceiptImage image) async {
    final model = await _dataSource.processReceipt(image);
    return model.toDomain();
  }
}
