// This screen lets users select, preview and submit a receipt image.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../app/router.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../application/receipt_extraction_controller.dart';
import '../../application/receipt_processing_controller.dart';
import '../../domain/entities/prepared_receipt_image.dart';
import '../../domain/entities/receipt_draft.dart';
import '../../domain/entities/receipt_image_source.dart';

enum _ReceiptFailureAction { totalAmount, itemDetails }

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

  Future<void> _showProcessingFailureDialog(BuildContext context) async {
    final action = await showDialog<_ReceiptFailureAction>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final screenHeight = MediaQuery.sizeOf(dialogContext).height;
        final bottomInset = MediaQuery.viewInsetsOf(dialogContext).bottom;
        final isShortScreen = screenHeight < 500;

        return Dialog(
          backgroundColor: AppColours.paleYellow,
          clipBehavior: Clip.antiAlias,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 16,
          ),
          shape: RoundedRectangleBorder(
            side: const BorderSide(color: AppColours.ink, width: 1),
            borderRadius: BorderRadius.circular(19),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 340,
              maxHeight: screenHeight - bottomInset - 32,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                22,
                isShortScreen ? 8 : 14,
                22,
                isShortScreen ? 28 : 34,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      tooltip: 'Close',
                      visualDensity: isShortScreen
                          ? VisualDensity.compact
                          : VisualDensity.standard,
                      icon: Icon(
                        Icons.close,
                        color: AppColours.ink,
                        size: isShortScreen ? 24 : 28,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.warning_amber_rounded,
                    color: AppColours.coral,
                    size: isShortScreen ? 28 : 32,
                  ),
                  SizedBox(height: isShortScreen ? 4 : 6),
                  const Text(
                    'Oops! Scan unsuccessful',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColours.ink,
                      fontSize: 22,
                      letterSpacing: 0.75,
                    ),
                  ),
                  SizedBox(height: isShortScreen ? 8 : 12),
                  const Text(
                    'You can still add your expense manually',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColours.ink,
                      fontSize: 16,
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(height: isShortScreen ? 12 : 26),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(
                        dialogContext,
                      ).pop(_ReceiptFailureAction.totalAmount),
                      style: AppStyles.primaryActionButton,
                      icon: const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 18,
                      ),
                      label: const Text('Enter total amount'),
                    ),
                  ),
                  SizedBox(height: isShortScreen ? 8 : 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(
                        dialogContext,
                      ).pop(_ReceiptFailureAction.itemDetails),
                      style: AppStyles.primaryActionButton,
                      icon: const Icon(Icons.format_list_bulleted, size: 18),
                      label: const Text('Enter item details'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!context.mounted || action == null) {
      return;
    }

    if (action == _ReceiptFailureAction.totalAmount) {
      context.pop();
      return;
    }

    const manualDraft = ReceiptDraft(
      merchantName: '',
      transactionDate: null,
      lineItems: [],
      subtotalMinor: 0,
      taxMinor: 0,
      serviceChargeMinor: 0,
      totalMinor: 0,
      currency: 'MYR',
      categoryId: 'expense_other',
      aiAssisted: false,
    );

    final confirmedDraft = await context.push<ReceiptDraft>(
      AppRoutes.reviewReceipt,
      extra: manualDraft,
    );

    if (confirmedDraft != null && context.mounted) {
      context.pop(confirmedDraft);
    }
  }

  void _removeImage(WidgetRef ref) {
    ref.read(receiptProcessingControllerProvider.notifier).clearImage();
    ref.read(receiptExtractionControllerProvider.notifier).clearDraft();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final processingState = ref.watch(receiptProcessingControllerProvider);
    final preparedImage = processingState.asData?.value;
    final extractionState = ref.watch(receiptExtractionControllerProvider);
    final isPreparing = processingState.isLoading;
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
        await _showProcessingFailureDialog(context);
        return;
      }

      final draft = next.asData?.value;

      if (draft != null && context.mounted) {
        final confirmedDraft = await context.push<ReceiptDraft>(
          AppRoutes.reviewReceipt,
          extra: draft,
        );

        if (confirmedDraft != null && context.mounted) {
          Navigator.of(context).pop(confirmedDraft);
        }
      }
    });

    return AppPageScaffold(
      title: 'Scan receipt',
      onBack: () => context.pop(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(27, 17, 27, 48),
        children: [
          Text(
            preparedImage == null ? 'Snap it, track it!' : 'Selected image',
            style: const TextStyle(
              color: AppColours.ink,
              fontSize: 25,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            preparedImage == null
                ? 'Take a clear photo or upload a receipt from your gallery'
                : 'Make sure the receipt is clear and total amount is visible',
            style: const TextStyle(
              color: AppColours.ink,
              fontSize: 20,
              letterSpacing: 0.5,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 25),
          if (preparedImage == null) ...[
            const _EmptyReceiptPreview(),
            const SizedBox(height: 30),
            FilledButton.icon(
              onPressed: isBusy
                  ? null
                  : () => _selectImage(ref, ReceiptImageSource.camera),
              style: AppStyles.primaryActionButton,
              icon: const Icon(Icons.camera_alt_outlined, size: 19),
              label: const Text('Take receipt photo'),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: isBusy
                  ? null
                  : () => _selectImage(ref, ReceiptImageSource.gallery),
              style: AppStyles.neutralActionButton,
              icon: const Icon(Icons.photo_library_outlined, size: 19),
              label: const Text('Choose from gallery'),
            ),
          ] else ...[
            _ReceiptPreview(image: preparedImage),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: isBusy
                  ? null
                  : () => _processReceipt(ref, preparedImage),
              style: AppStyles.primaryActionButton,
              icon: isExtracting
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        color: AppColours.ink,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.auto_awesome_outlined, size: 18),
              label: Text(
                isExtracting ? 'Processing receipt...' : 'Process receipt',
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: isBusy ? null : () => _removeImage(ref),
              style: AppStyles.neutralActionButton,
              icon: const Icon(Icons.close, size: 17),
              label: const Text('Remove image'),
            ),
          ],
          if (isPreparing) ...[
            const SizedBox(height: 20),
            const Center(
              child: Column(
                children: [
                  CircularProgressIndicator(color: AppColours.ink),
                  SizedBox(height: 10),
                  Text(
                    'Preparing receipt image...',
                    style: TextStyle(
                      color: AppColours.ink,
                      fontSize: 18,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyReceiptPreview extends StatelessWidget {
  const _EmptyReceiptPreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 230,
      decoration: BoxDecoration(
        color: AppColours.background,
        border: Border.all(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined, color: AppColours.ink, size: 58),
            SizedBox(height: 14),
            Text(
              'No receipt selected',
              style: TextStyle(
                color: AppColours.ink,
                fontSize: 20,
                letterSpacing: 0.75,
              ),
            ),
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
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 310),
            child: Image.memory(
              image.bytes,
              width: double.infinity,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              semanticLabel: 'Selected receipt image',
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '${image.width} x ${image.height} pixels - ${sizeKilobytes.toStringAsFixed(1)} KB',
          softWrap: true,
          style: const TextStyle(
            color: AppColours.ink,
            fontSize: 18,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}
