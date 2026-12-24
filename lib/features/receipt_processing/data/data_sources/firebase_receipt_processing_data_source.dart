// This data source sends receipt images to the backend for AI extraction.

import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';

import '../../domain/entities/prepared_receipt_image.dart';
import '../models/receipt_draft_model.dart';

class FirebaseReceiptProcessingDataSource {
  const FirebaseReceiptProcessingDataSource(this._functions);

  final FirebaseFunctions _functions;

  Future<ReceiptDraftModel> processReceipt(PreparedReceiptImage image) async {
    final callable = _functions.httpsCallable(
      'processReceipt',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 35)),
    );

    final result = await callable.call<Object?>({
      'imageBase64': base64Encode(image.bytes),
      'mimeType': image.mimeType,
    });

    return ReceiptDraftModel.fromMap(result.data);
  }
}
