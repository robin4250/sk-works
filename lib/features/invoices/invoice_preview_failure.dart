import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../international/language_controller.dart';

bool invoiceExpenseSourceChanged(Object? error) =>
    error is PostgrestException &&
        error.code == 'PT409' &&
        error.message == 'Expense document changed; reload' ||
    error is StateError &&
        const {
          '帳票の版・利用月が変わりました。再読み込みしてください。',
          '別途経費の内訳と請求書金額が一致しません。再読み込みしてください。',
        }.contains(error.message);

/// Scrolling failure content fits short iPhone viewports and enlarged text.
class InvoicePreviewFailure extends StatelessWidget {
  const InvoicePreviewFailure({
    super.key,
    required this.title,
    required this.message,
    required this.onRetry,
    this.error,
    this.onReloadSource,
    this.pdfReady = false,
  });
  final String title, message;
  final VoidCallback onRetry;
  final Object? error;
  final VoidCallback? onReloadSource;
  final bool pdfReady;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final sourceChanged = invoiceExpenseSourceChanged(error);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.picture_as_pdf_outlined, size: 44),
            const SizedBox(height: 12),
            Text(
              SkoLanguageController.tr(
                sourceChanged ? '請求書を再読み込みしてください' : title,
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              SkoLanguageController.tr(
                sourceChanged
                    ? '経費申請が変更・削除されました。一覧に戻り、最新の請求書を読み込んでください。'
                    : message,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: sourceChanged ? onReloadSource : onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(
                SkoLanguageController.tr(sourceChanged ? '一覧に戻って再読み込み' : '再試行'),
              ),
            ),
            if (pdfReady) ...[
              const SizedBox(height: 8),
              Text(
                SkoLanguageController.tr('下の印刷・保存共有ボタンから同じPDFを開くこともできます。'),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
