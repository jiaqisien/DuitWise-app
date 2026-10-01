import 'dart:typed_data';

import 'package:duitwise/features/receipt_processing/data/services/receipt_image_preparer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image_library;

void main() {
  group('ReceiptImagePreparer', () {
    test('rejects an empty image', () {
      expect(
        () => ReceiptImagePreparer.prepare(Uint8List(0)),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects unsupported image data', () {
      final invalidBytes = Uint8List.fromList([1, 2, 3, 4, 5]);

      expect(
        () => ReceiptImagePreparer.prepare(invalidBytes),
        throwsA(isA<FormatException>()),
      );
    });

    test('resizes and converts a large image to JPEG', () {
      final sourceImage = image_library.Image(width: 2400, height: 1200);

      image_library.fill(
        sourceImage,
        color: image_library.ColorRgb8(255, 255, 255),
      );

      final originalBytes = Uint8List.fromList(
        image_library.encodePng(sourceImage),
      );

      final result = ReceiptImagePreparer.prepare(originalBytes);

      expect(result.mimeType, 'image/jpeg');
      expect(result.width, 1600);
      expect(result.height, 800);
      expect(
        result.bytes.length,
        lessThanOrEqualTo(ReceiptImagePreparer.maximumOutputBytes),
      );
    });
  });
}
