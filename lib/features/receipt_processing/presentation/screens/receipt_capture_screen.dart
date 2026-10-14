import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router.dart';

import '../../application/receipt_processing_controller.dart';
import '../../domain/entities/prepared_receipt_image.dart';
import '../../domain/entities/receipt_image_source.dart';
import '../../application/receipt_extraction_controller.dart';
import '../../domain/entities/receipt_draft.dart';

class ReceiptCaptureScreen extends ConsumerWidget {
  const ReceiptCaptureScreen({super.key});

  Future<void> _selectImage(WidgetRef ref, ReceiptImageSource source) async {
    ref.read(receiptExtractionControllerProvider.notifier).clearDraft();

    await ref
        .read(receiptProcessingControllerProvider.notifier)
        .selectImage(source);
  }

  Future<void> _processReceipt(
    WidgetRef ref,
    PreparedReceiptImage image,
  ) async {
    await ref
        .read(receiptExtractionControllerProvider.notifier)
        .processReceipt(image);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final processingState = ref.watch(receiptProcessingControllerProvider);
    final preparedImage = processingState.asData?.value;
    final isPreparing = processingState.isLoading;
    final extractionState = ref.watch(receiptExtractionControllerProvider);
    final isExtracting = extractionState.isLoading;
    final isBusy = isPreparing || isExtracting;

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

    ref.listen<AsyncValue<ReceiptDraft?>>(receiptExtractionControllerProvider, (
      previous,
      next,
    ) async {
      final error = next.asError?.error;

      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'The receipt could not be processed. '
              'Please try again or enter the expense manually.',
            ),
          ),
        );
        return;
      }

      final draft = next.asData?.value;

      if (draft != null && context.mounted) {
        // Open the review screen after the receipt is processed successfully
        final confirmedDraft = await context.push<ReceiptDraft>(
          AppRoutes.reviewReceipt,
          extra: draft,
        );

        if (confirmedDraft != null && context.mounted) {
          // Return the confirmed receipt to the expense form.
          Navigator.of(context).pop(confirmedDraft);
        }
      }
    });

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
              onPressed: isBusy
                  ? null
                  : () => _selectImage(ref, ReceiptImageSource.camera),
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Take receipt photo'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: isBusy
                  ? null
                  : () => _selectImage(ref, ReceiptImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Choose from gallery'),
            ),
            if (preparedImage != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: isBusy
                    ? null
                    : () => _processReceipt(ref, preparedImage),
                icon: isExtracting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome_outlined),
                label: Text(
                  isExtracting ? 'Processing receipt...' : 'Process receipt',
                ),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: isBusy
                    ? null
                    : () {
                        ref
                            .read(receiptProcessingControllerProvider.notifier)
                            .clearImage();

                        ref
                            .read(receiptExtractionControllerProvider.notifier)
                            .clearDraft();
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
            if (isExtracting) ...[
              const SizedBox(height: 20),
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Extracting receipt information...'),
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
          '${image.width} x ${image.height} pixels'
          ' - ${sizeKilobytes.toStringAsFixed(1)} KB',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
