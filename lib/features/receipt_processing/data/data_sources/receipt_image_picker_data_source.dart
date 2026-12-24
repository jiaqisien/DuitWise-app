// This data source selects receipt images from the camera or photo library.

import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../../domain/entities/receipt_image_source.dart';

class ReceiptImagePickerDataSource {
  ReceiptImagePickerDataSource({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  Future<Uint8List?> selectImage(ReceiptImageSource source) async {
    final selectedImage = await _imagePicker.pickImage(
      source: switch (source) {
        ReceiptImageSource.camera => ImageSource.camera,
        ReceiptImageSource.gallery => ImageSource.gallery,
      },
    );

    if (selectedImage == null) {
      return null;
    }

    return selectedImage.readAsBytes();
  }
}
