import 'dart:typed_data';

import 'package:image/image.dart' as image_library;

class PreparedReceiptImage {
  const PreparedReceiptImage({
    required this.bytes,
    required this.mimeType,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final String mimeType;
  final int width;
  final int height;
}

abstract final class ReceiptImagePreparer {
  static const int maximumInputBytes = 10 * 1024 * 1024;
  static const int maximumOutputBytes = 4 * 1024 * 1024;
  static const int maximumDimension = 1600;

  static PreparedReceiptImage prepare(Uint8List originalBytes) {
    if (originalBytes.isEmpty) {
      throw const FormatException('The selected receipt image is empty.');
    }

    if (originalBytes.length > maximumInputBytes) {
      throw const FormatException(
        'The selected image is too large. Choose an image below 10 MB.',
      );
    }

    image_library.Image? decodedImage;

    try {
      decodedImage = image_library.decodeImage(originalBytes);
    } catch (_) {
      throw const FormatException(
        'The selected file is not a supported receipt image.',
      );
    }

    if (decodedImage == null) {
      throw const FormatException(
        'The selected file is not a supported receipt image.',
      );
    }

    var preparedImage = image_library.bakeOrientation(decodedImage);

    if (preparedImage.width > maximumDimension ||
        preparedImage.height > maximumDimension) {
      preparedImage = preparedImage.width >= preparedImage.height
          ? image_library.copyResize(preparedImage, width: maximumDimension)
          : image_library.copyResize(preparedImage, height: maximumDimension);
    }

    var compressedBytes = Uint8List.fromList(
      image_library.encodeJpg(preparedImage, quality: 80),
    );

    if (compressedBytes.length > maximumOutputBytes) {
      compressedBytes = Uint8List.fromList(
        image_library.encodeJpg(preparedImage, quality: 60),
      );
    }

    if (compressedBytes.length > maximumOutputBytes) {
      throw const FormatException(
        'The receipt image remains too large after compression.',
      );
    }

    return PreparedReceiptImage(
      bytes: compressedBytes,
      mimeType: 'image/jpeg',
      width: preparedImage.width,
      height: preparedImage.height,
    );
  }
}
