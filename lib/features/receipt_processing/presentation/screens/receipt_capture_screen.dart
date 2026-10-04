import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/receipt_processing_controller.dart';
import '../../domain/entities/prepared_receipt_image.dart';
import '../../domain/entities/receipt_image_source.dart';

class ReceiptCaptureScreen extends ConsumerWidget {
  const ReceiptCaptureScreen({super.key});

  Future<void> _selectImage(WidgetRef ref, ReceiptImageSource source) {
    return ref
        .read(receiptProcessingControllerProvider.notifier)
        .selectImage(source);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final processingState = ref.watch(receiptProcessingControllerProvider);
    final preparedImage = processingState.asData?.value;
    final isPreparing = processingState.isLoading;

    ref.listen<AsyncValue<PreparedReceiptImage?>>(
      receiptProcessingControllerProvider,
      (previous, next) {
        final error = next.asError?.error;

        if (error == null) {
          return;
        }

        final message = error.toString().replaceFirst('FormatException: ', '');

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      },
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Scan receipt')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Choose a receipt image',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Take a clear photo or select an existing image. '
              'You will review all extracted information before saving.',
            ),
            const SizedBox(height: 20),
            if (preparedImage == null)
              Container(
                height: 260,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.receipt_long_outlined, size: 64),
                      SizedBox(height: 12),
                      Text('No receipt selected'),
                    ],
                  ),
                ),
              )
            else
              _ReceiptPreview(image: preparedImage),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: isPreparing
                  ? null
                  : () => _selectImage(ref, ReceiptImageSource.camera),
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Take receipt photo'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: isPreparing
                  ? null
                  : () => _selectImage(ref, ReceiptImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Choose from gallery'),
            ),
            if (preparedImage != null) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: isPreparing
                    ? null
                    : () {
                        ref
                            .read(receiptProcessingControllerProvider.notifier)
                            .clearImage();
                      },
                icon: const Icon(Icons.close),
                label: const Text('Remove image'),
              ),
            ],
            if (isPreparing) ...[
              const SizedBox(height: 20),
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Preparing receipt image...'),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReceiptPreview extends StatelessWidget {
  const _ReceiptPreview({required this.image});

  final PreparedReceiptImage image;

  @override
  Widget build(BuildContext context) {
    final sizeKilobytes = image.bytes.length / 1024;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(
            image.bytes,
            width: double.infinity,
            height: 320,
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${image.width} × ${image.height} pixels'
          ' • ${sizeKilobytes.toStringAsFixed(1)} KB',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
