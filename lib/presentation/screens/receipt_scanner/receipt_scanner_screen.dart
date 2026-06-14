import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/services/mistral_service.dart';
import '../../../providers/settings_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/loading_overlay.dart';

class ReceiptScannerScreen extends ConsumerStatefulWidget {
  const ReceiptScannerScreen({super.key});

  @override
  ConsumerState<ReceiptScannerScreen> createState() => _ReceiptScannerScreenState();
}

class _ReceiptScannerScreenState extends ConsumerState<ReceiptScannerScreen> {
  File? _image;
  bool _isProcessing = false;
  String? _error;
  final _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 85, maxWidth: 1200);
      if (picked != null) {
        setState(() {
          _image = File(picked.path);
          _error = null;
        });
      }
    } catch (e) {
      setState(() => _error = 'Failed to pick image. Please try again.');
    }
  }

  Future<void> _processReceipt() async {
    final settings = ref.read(settingsProvider);
    if (!settings.hasApiKey) {
      setState(() => _error = 'Please configure your Mistral API key in Settings first.');
      return;
    }
    if (_image == null) return;

    setState(() {
      _isProcessing = true;
      _error = null;
    });

    try {
      final service = MistralService(settings.mistralApiKey);
      final data = await service.extractReceiptData(_image!);

      if (!mounted) return;
      context.push('/add-expense', extra: {
        'merchantName': data.merchantName ?? '',
        'amount': data.amount ?? 0.0,
        'date': data.date?.toIso8601String() ?? DateTime.now().toIso8601String(),
        'category': data.category ?? 'Others',
        'receiptImagePath': _image!.path,
        'isFromScanner': true,
      });
    } catch (e) {
      final msg = e.toString().contains('401')
          ? 'Invalid API key. Check your Mistral API key in Settings.'
          : 'Failed to process receipt. Check your connection and try again.';
      setState(() => _error = msg);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Scan Receipt'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Capture or select a receipt image and let AI extract the expense details for you.',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              _ImagePreview(image: _image),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Camera',
                      variant: AppButtonVariant.outlined,
                      icon: Icons.camera_alt_rounded,
                      onPressed: () => _pickImage(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: 'Gallery',
                      variant: AppButtonVariant.outlined,
                      icon: Icons.photo_library_rounded,
                      onPressed: () => _pickImage(ImageSource.gallery),
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                _ErrorBanner(message: _error!),
              ],
              if (_image != null) ...[
                const SizedBox(height: 24),
                AppButton(
                  label: 'Extract with AI',
                  icon: Icons.auto_awesome_rounded,
                  onPressed: _processReceipt,
                  isLoading: _isProcessing,
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Fill Manually',
                  variant: AppButtonVariant.secondary,
                  icon: Icons.edit_rounded,
                  onPressed: () => context.push('/add-expense'),
                ),
              ],
              if (_image == null) ...[
                const SizedBox(height: 40),
                _HintCard(),
              ],
            ],
          ),
          if (_isProcessing) const LoadingOverlay(message: 'Analyzing receipt with AI...'),
        ],
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  final File? image;

  const _ImagePreview({this.image});

  @override
  Widget build(BuildContext context) {
    if (image == null) {
      return Container(
        height: 260,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.3),
            width: 2,
            strokeAlign: BorderSide.strokeAlignInside,
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_rounded, size: 56, color: AppColors.textLight),
            SizedBox(height: 12),
            Text('No receipt selected', style: TextStyle(color: AppColors.textLight, fontSize: 14)),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Image.file(
        image!,
        height: 280,
        width: double.infinity,
        fit: BoxFit.cover,
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(color: AppColors.error, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _HintCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: 18),
              SizedBox(width: 8),
              Text('AI will extract:', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 10),
          ...[
            'Merchant / Store name',
            'Date of purchase',
            'Total amount',
            'Expense category',
          ].map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, size: 14, color: AppColors.success),
                  const SizedBox(width: 8),
                  Text(item, style: AppTextStyles.bodyMedium),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
